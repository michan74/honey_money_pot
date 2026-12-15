# GAS（クラウドの頭脳）— Gmail → 状態 → /state

AP隔離WiFi・PC常時起動なしでも動くよう、**頭脳をGoogleのクラウド（Apps Script）に置く**構成。
Gmailのカード利用通知を読み、ジェム状態を算出して、デバイスがポーリングする `/state` を公開する。

```
[GAS 時間トリガー] 楽天カード通知メール → 台帳シートに追記（messageIdで重複排除）
[GAS doGet(全員公開)] reset_time以降の合計 → {gems_left,gems_lost,total_gems,epoch} をJSON
[デバイス] そのURLをポーリング → (gems_lost - dropped) 個だけサーボ
```

コード: [`honey_money_pot.gs`](honey_money_pot.gs)

## セットアップ（clasp＝ターミナルから push/deploy）

このフォルダ(`gas/`)を clasp プロジェクトにして、`honey_money_pot.gs` と `appsscript.json` を
そのまま push する。`appsscript.json` に Webアプリ設定（実行=自分 / アクセス=全員）と権限スコープ、
タイムゾーン(Asia/Tokyo)を定義済み。

### 事前準備（1回だけ・対話あり）
```bash
# clasp は導入済み（/opt/homebrew/bin/clasp, v3）
clasp login                     # ブラウザでGoogleにログイン＆許可
```
さらに **Apps Script API を自分のアカウントで有効化**（1回だけ）:
<https://script.google.com/home/usersettings> →「Google Apps Script API」をオン。

### プロジェクト作成 → push → デプロイ
```bash
cd gas
clasp create-script --type sheets --title "はちみつマネーポット"
#   → 新しいスプレッドシート＋バインドされたスクリプトが作られ、.clasp.json が生成される
#   （appsscript.json を上書きするか聞かれたら、こちらのを残す）
clasp push -f                   # honey_money_pot.gs と appsscript.json を反映
clasp create-deployment -d "v1" # ウェブアプリとしてデプロイ → /exec URLが有効に
clasp open-web-app              # デプロイURLをブラウザで開く（= /state のURL）
```
以降コードを直したら `clasp push` → `clasp create-deployment -d "vN"`（または `redeploy`）。

### 初期化とメール確認（スプレッドシート側で1回）
1. `clasp open-script` でエディタを開き、関数 **`initSheets`** を実行（Gmail権限に同意）
   → `ledger`／`config` シートができる
2. `config` の予算を確認（既定 budget_yen=50000 / yen_per_gem=1000）
3. **`SEARCH_QUERY` を実物に合わせる**（差出人・件名）。`fetchNewMail` を手動実行して
   `ledger` に行が入るか確認（利用日・金額・利用先が取れているか）
4. **トリガー**: `clasp open-script` → 時計アイコン → `fetchNewMail` を「時間主導・15分ごと」

> エディタに手でコピペする昔ながらの方法でもOK（その場合は上のデプロイ設定を手動で選ぶ）。
> `.clasp.json` / `.clasprc.json` は `.gitignore` 済み（scriptId・認証情報はコミットしない）。

## デバイス側

`secrets.h` の `HMP_URL` にデプロイURLを設定:
```
#define HMP_URL "https://script.google.com/macros/s/XXXX/exec"
```
ファームは対応済み: **https**（`WiFiClientSecure`+`setInsecure`）＋ **302リダイレクト追従**。
合言葉を使う場合は URL 末尾に `?token=...` を付ける。

## 認証まとめ

- **GAS → Gmail**: スクリプトが「自分として」動く。初回の許可ダイアログに同意するだけ（トークン管理不要）
- **デバイス → GAS**: ウェブアプリ=全員公開。返すのはジェム数だけ（残高・鍵は返さない）なので公開で可。
  不安なら `ACCESS_TOKEN` を設定して合言葉制にできる

## 運用

- **注ぎ直し（月初）**: スプレッドシートのメニュー「はちみつポット > 注ぎ直し」= `epoch+1`・`reset_time=今日`。
  台帳は消さず残り、集計は reset_time 以降だけを数える。デバイスは epoch 変化で `dropped=0`。
- **重複カウント**: 追記は messageId で重複排除、集計は毎回まるごと再計算（二重カウントしない）。
- **複数明細のメール**: 1通に複数取引があっても全部拾う（正規表現が繰り返しマッチ）。

## hmp（Python）との関係

- `hmp`(Phase 0) は**ローカルの手入力/テスト用**として残す（`hmp add` 等）。
- 本番の自動運用は**この GAS が頭脳**。`/state` のJSON形式は hmp serve と同一なので、デバイスから見れば
  どちらでも同じ（URLを差し替えるだけ）。

## 楽天カード メール書式（参考・2026時点）

本文に以下が含まれる前提でパースする（`honey_money_pot.gs` の正規表現）:
```
・利用日：2026/12/13
・利用先：〇〇スーパー
・利用金額：3,500円
```
書式が変わったら `txnRegex_()` と `SEARCH_QUERY` を調整。
