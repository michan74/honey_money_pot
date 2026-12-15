/**
 * はちみつマネーポット — Google Apps Script（頭脳をクラウドに）
 * -----------------------------------------------------------------------------
 * - fetchNewMail (時間トリガー): 楽天カードの利用通知メールを台帳シートに追記。
 *     messageId で重複排除（同じメールを2回“追記”しない）。
 * - doGet (ウェブアプリ): reset_time 以降の金額合計から
 *     {gems_left, gems_lost, total_gems, epoch} を JSON で返す（デバイスがポーリング）。
 * - resetPot: 注ぎ直し（epoch+1・reset_time=今日）。
 *
 * セットアップ:
 *  1. Googleスプレッドシートを新規作成 → 拡張機能 > Apps Script にこのコードを貼る
 *  2. initSheets を一度実行（シート作成＋Gmail権限の許可ダイアログに同意）
 *  3. SEARCH_QUERY を自分の楽天カードメールに合わせて確認（差出人・件名）
 *  4. デプロイ > 新しいデプロイ > 種類=ウェブアプリ
 *       実行するユーザー: 自分 / アクセスできるユーザー: 全員
 *     → 出た /exec URL をデバイスの HMP_URL に設定
 *  5. トリガー（左の時計アイコン）> fetchNewMail を「時間主導・15分ごと」で追加
 */

// ==== 設定 ====
// 楽天カード利用通知の検索条件（差出人/件名は実物に合わせて微調整）
const SEARCH_QUERY = 'from:(rakuten-card.co.jp) subject:(カード利用のお知らせ) newer_than:40d';
// 合言葉。空なら誰でも可。設定するとデバイスは ?token=... が必要
const ACCESS_TOKEN = '';

const LEDGER = 'ledger';
const CONFIG = 'config';

// 1通の中に複数明細があっても拾う（利用日→利用先→…→利用金額 の順）
function txnRegex_() {
  return /利用日[：:]\s*(\d{4}\/\d{1,2}\/\d{1,2})[\s\S]*?利用先[：:]\s*([^\r\n]+)[\s\S]*?利用金額[：:]\s*([\d,]+)\s*円/g;
}

function ss_() { return SpreadsheetApp.getActiveSpreadsheet(); }

function getConfig_() {
  const vals = ss_().getSheetByName(CONFIG).getDataRange().getValues();
  const c = {};
  for (let i = 1; i < vals.length; i++) c[vals[i][0]] = vals[i][1];
  return c;
}

function setConfig_(key, value) {
  const sh = ss_().getSheetByName(CONFIG);
  const vals = sh.getDataRange().getValues();
  for (let i = 1; i < vals.length; i++) {
    if (vals[i][0] === key) { sh.getRange(i + 1, 2).setValue(value); return; }
  }
  sh.appendRow([key, value]);
}

/** 初期化: シートと既定設定を作り、Gmail権限を許可する。 */
function initSheets() {
  const ss = ss_();
  const L = ss.getSheetByName(LEDGER) || ss.insertSheet(LEDGER);
  if (L.getLastRow() === 0) L.appendRow(['利用日', '金額', '利用先', 'messageId']);
  const C = ss.getSheetByName(CONFIG) || ss.insertSheet(CONFIG);
  if (C.getLastRow() === 0) {
    C.appendRow(['key', 'value']);
    C.appendRow(['budget_yen', 50000]);
    C.appendRow(['yen_per_gem', 1000]);
    C.appendRow(['epoch', 0]);
    C.appendRow(['reset_time', todayMidnight_()]);
  }
  GmailApp.getInboxUnreadCount(); // 権限許可のため一度Gmailに触れる
  SpreadsheetApp.getUi().alert('初期化完了。SEARCH_QUERY を確認し、デプロイとトリガーを設定してください。');
}

/** 時間トリガー: 新着カードメールを台帳に追記（重複はスキップ）。戻り値=追記した行数。 */
function fetchNewMail() {
  const L = ss_().getSheetByName(LEDGER);
  const data = L.getDataRange().getValues();
  const seen = new Set();
  for (let i = 1; i < data.length; i++) seen.add(String(data[i][3])); // 既存messageId

  const rows = [];
  const re = txnRegex_();
  GmailApp.search(SEARCH_QUERY, 0, 50).forEach(function (t) {
    t.getMessages().forEach(function (m) {
      const id = m.getId();
      if (seen.has(id)) return;              // このメールは処理済み
      const body = m.getPlainBody();
      let found = false, mt;
      re.lastIndex = 0;
      while ((mt = re.exec(body)) !== null) {
        const date = mt[1];
        const store = mt[2].trim();
        const yen = parseInt(mt[3].replace(/,/g, ''), 10);
        rows.push([date, yen, store, id]);     // [利用日, 金額, 利用先, messageId]
        found = true;
      }
      if (!found) {
        // 解析できなくても再処理を避けるため記録（金額0）
        const d = Utilities.formatDate(m.getDate(), Session.getScriptTimeZone(), 'yyyy/MM/dd');
        rows.push([d, 0, '(解析不可)', id]);
      }
      seen.add(id);
    });
  });
  if (rows.length) L.getRange(L.getLastRow() + 1, 1, rows.length, 4).setValues(rows);
  return rows.length;
}

function parseDate_(s) {
  if (s instanceof Date) return s;
  const m = String(s).match(/(\d{4})\/(\d{1,2})\/(\d{1,2})/);
  return m ? new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3])) : null;
}

function todayMidnight_() {
  const n = new Date();
  return new Date(n.getFullYear(), n.getMonth(), n.getDate());
}

/** reset_time 以降の合計からジェム状態を算出（毎回まるごと再計算＝重複の心配なし）。 */
function computeState_() {
  const c = getConfig_();
  const budget = Number(c.budget_yen) || 0;
  const perGem = Number(c.yen_per_gem) || 1000;
  const epoch = Number(c.epoch) || 0;
  const resetTime = parseDate_(c.reset_time) || new Date(0);

  const data = ss_().getSheetByName(LEDGER).getDataRange().getValues();
  let spent = 0;
  for (let i = 1; i < data.length; i++) {
    const d = parseDate_(data[i][0]);
    if (d && d >= resetTime) spent += Number(data[i][1]) || 0;
  }
  const total = perGem > 0 ? Math.floor(budget / perGem) : 0;
  const lost = perGem > 0 ? Math.floor(spent / perGem) : 0;
  return {
    gems_left: Math.max(0, total - lost),
    gems_lost: lost,
    total_gems: total,
    epoch: epoch,
    spent_yen: spent,
    budget_yen: budget,
  };
}

/** ウェブアプリ: デバイスがポーリングする /state 相当。 */
function doGet(e) {
  if (ACCESS_TOKEN && (!e || !e.parameter || e.parameter.token !== ACCESS_TOKEN)) {
    return json_({ error: 'forbidden' });
  }
  const s = computeState_();
  return json_({
    gems_left: s.gems_left,
    gems_lost: s.gems_lost,
    total_gems: s.total_gems,
    epoch: s.epoch,
  });
}

function json_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}

/** 注ぎ直し: epoch+1・reset_time=今日。台帳は消さず残す（SUMが基準線で絞る）。 */
function resetPot() {
  setConfig_('epoch', (Number(getConfig_().epoch) || 0) + 1);
  setConfig_('reset_time', todayMidnight_());
  SpreadsheetApp.getUi().alert('満タンに戻しました（epoch+1）。引き出しのビーズをポット上部へ戻してください。');
}

/** スプレッドシートに操作メニューを追加。 */
function onOpen() {
  SpreadsheetApp.getUi().createMenu('はちみつポット')
    .addItem('いま取り込む (fetchNewMail)', 'fetchNewMail')
    .addItem('注ぎ直し (reset)', 'resetPot')
    .addItem('初期化 (initSheets)', 'initSheets')
    .addToUi();
}
