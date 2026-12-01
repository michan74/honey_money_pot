# 実装計画 — はちみつマネーポット Phase 0 (`hmp` CLI)

対象: spec.md の Phase 0。CLI 予算エンジン `hmp` を Python 標準ライブラリのみで実装する。

## 方針・アーキテクチャ

- **純粋ロジックと I/O を分離**する。計算（残額・残ジェム数）は副作用のない純関数、
  状態の読み書きは Store に隔離。Phase 1(Gmail) / Phase 2(画面) / Phase 3(物理) から
  同じエンジンを再利用できるようにする。
- 3 レイヤ構成：
  1. `cli` — 引数パースと表示（薄く保つ）
  2. `engine` — ドメインロジック（ジェム計算）。純関数中心。
  3. `store` — 状態の永続化（JSON ファイル）。
- 追加依存なし（`argparse`, `json`, `dataclasses`, `pathlib` など標準のみ）。Python 3.11+ 想定。
- 金額は**整数円**で扱う（浮動小数点を使わない）。

## データモデル

状態はシンプルに保つ。D5(追加のみ)・D4(月区切りなし) のため、必須なのは「満タン額」と
「累計支出」の 2 つだけ。履歴は任意（将来の確認用に残すが計算には使わない）。

```jsonc
// ~/.config/honey_money_pot/state.json
{
  "budget_yen": 50000,       // 満タン額 (D1)
  "yen_per_gem": 1000,       // 1ジェム=¥1,000 (D1)
  "spent_yen": 18050,        // 累計支出 (D2/D4: reset で 0 に戻す)
  "epoch": 3,                // リセット世代。reset のたびに +1（物理デバイスの注ぎ直し検知用）
  "entries": [               // 任意の履歴 (計算には不使用。追加のみ D5)
    { "yen": 1200, "at": "2026-11-25T12:00:00", "memo": "lunch" }
  ]
}
```

## ファイル構成

```
hmp/                         # Python パッケージ
  __init__.py                # 新規: バージョン等
  __main__.py                # 新規: `python -m hmp` のエントリ。cli.main() を呼ぶ
  models.py                  # 新規: State / Entry (dataclass) と PotView
  engine.py                  # 新規: ジェム計算の純関数群
  store.py                   # 新規: JSON の load/save (Store クラス)
  cli.py                     # 新規: argparse 定義とサブコマンド処理
pyproject.toml               # 新規: `hmp` を console_scripts に登録（名前 `hmp`）
tests/
  test_engine.py             # 新規: engine の純関数テスト（境界値中心）
  test_store.py              # 新規: 保存/再読込の往復テスト
README.md                    # 変更: hmp の使い方を追記（既存は gws 用）
```

> `/opt/homebrew/bin` への配置（グローバル利用の好み）は、`pyproject.toml` の
> `console_scripts` で `hmp` を入れ、`pipx install .` すれば自動で PATH に入る。
> 詳細は「考慮事項」参照。

## クラス・型定義

### Entry (dataclass)
- **場所**: `hmp/models.py`
- **役割**: 1 件の支出（履歴用。計算には使わない）
- **フィールド**: `yen: int`, `at: str (ISO8601)`, `memo: str = ""`

### State (dataclass)
- **場所**: `hmp/models.py`
- **役割**: 永続化する状態全体
- **フィールド**: `budget_yen: int = 50000`, `yen_per_gem: int = 1000`,
  `spent_yen: int = 0`, `epoch: int = 0`, `entries: list[Entry] = []`
- **主なメソッド**:
  - `to_dict() -> dict` / `from_dict(d: dict) -> State` — JSON 相互変換

### PotView (dataclass, 計算結果)
- **場所**: `hmp/models.py`
- **役割**: 表示用に算出した値のまとめ（engine の出力）
- **フィールド**: `budget_yen`, `spent_yen`, `remaining_yen`, `total_gems`,
  `gems_lost`, `gems_left`, `is_over`（超過フラグ）

### engine (モジュール関数, 純関数)
- **場所**: `hmp/engine.py`
- **役割**: ドメイン計算。副作用なし・State を受け取り値を返す
- **主な関数**:
  - `total_gems(state) -> int` — 満タン数 = `budget_yen // yen_per_gem`（¥50,000→50）
  - `gems_lost(state) -> int` — `spent_yen // yen_per_gem`（切り捨て, D2）
  - `gems_left(state) -> int` — `max(0, total_gems - gems_lost)`（0クランプ, D3）
  - `remaining_yen(state) -> int` — `budget_yen - spent_yen`（マイナス可）
  - `view(state) -> PotView` — 上記をまとめて返す
  - `add_spend(state, yen, memo="", at=None) -> State` — 支出加算。`spent_yen += yen`、
    `entries` に追記して新しい State を返す（追加のみ, D5）
  - `reset(state) -> State` — `spent_yen=0`・`entries=[]`、`epoch += 1` で満タンへ
    （手動リセット, D4/R6。epoch を上げることで物理デバイスが「注ぎ直し」を検知できる）
  - `set_budget(state, yen) -> State` — 満タン額を変更（R1）

### Store
- **場所**: `hmp/store.py`
- **役割**: 状態の永続化（JSON）。保存場所は既定 `~/.config/honey_money_pot/state.json`
  （Q6 既定。環境変数 `HMP_STATE` で上書き可）
- **主なメソッド**:
  - `__init__(self, path: Path | None = None)` — パス解決（引数 > 環境変数 > 既定）
  - `load(self) -> State` — 無ければ既定 State を返す。壊れた JSON は明示エラー
  - `save(self, state: State) -> None` — 親ディレクトリを作成し、**一時ファイル→rename**で
    原子的に書き込む

### cli
- **場所**: `hmp/cli.py`
- **役割**: `argparse` でサブコマンドを定義し、Store↔engine を繋いで表示
- **サブコマンド**:
  - `hmp add <金額> [--memo M]` — 支出追加 → 追加後の status を表示
  - `hmp status` — 残額・残ジェムを表示（🍯 を gems_left 個 + 数値）
  - `hmp reset` — 注ぎ直し（確認プロンプト、`-y` でスキップ）
  - `hmp budget <金額>` — 満タン額を変更
  - `hmp serve [--host 0.0.0.0] [--port 8723]` — LAN に状態を公開する軽量 HTTP サーバ
    （`http.server` 標準ライブラリ）。物理デバイス(XIAO ESP32-C3)がポーリングする。
    `GET /state` → `{"gems_left":32,"gems_lost":18,"total_gems":50,"epoch":3}` を返す（読み取り専用）
- **主な関数**:
  - `main(argv: list[str] | None = None) -> int` — パース→分岐→終了コード
  - `cmd_add / cmd_status / cmd_reset / cmd_budget(args, store) -> int`
  - `render(view: PotView) -> str` — 表示文字列を組み立て（テスト可能に分離）

## 主要な処理フロー

### `hmp add 1200`
```
cli.main → cmd_add
  state = store.load()
  state = engine.add_spend(state, 1200, memo)
  store.save(state)
  print(render(engine.view(state)))
```

### `hmp status`（表示例）
```
🍯 はちみつマネーポット
  予算     ¥50,000  (満タン 50 🍯)
  使った   ¥18,050  (-18 🍯)
  残り     ¥31,950  (32 🍯)
  [🍯🍯🍯🍯 ... ] x32
```
超過時（spent > budget）は残りを `0 🍯` とし、`⚠ 予算オーバー ¥X` を併記（D3）。

## 考慮事項・決定事項

- **純関数 + Store 分離**: engine は State を入出力する純関数にし、テストと将来フェーズ
  (Gmail/画面/物理) での再利用を容易にする。副作用は Store と cli の print のみ。
- **整数円で計算**: `//`（整数除算）で切り捨て（D2）。浮動小数点の誤差を避ける。
- **累計方式**: 計算は `entries` ではなく `spent_yen` を正とする（D2/D4）。履歴は参考情報。
  これにより reset は `spent_yen=0` だけで済み、月区切りロジックが不要（D4）。
- **原子的保存**: 一時ファイルに書いて `os.replace` で差し替え、書き込み中断による破損を防ぐ。
- **保存場所**: 既定 `~/.config/honey_money_pot/`（gws と同じ流儀, Q6）。`HMP_STATE` で上書き可
  にしてテスト・検証を容易にする。
- **グローバル配置**（ラッパーはグローバルPATHへ、という好み）: `pyproject.toml` の
  `[project.scripts] hmp = "hmp.cli:main"` を定義し、`pipx install .`（または
  `pip install --user .`）で `hmp` が PATH に入る。gws のような docker ラッパーは不要
  （純 Python のため）。
- **テスト**: engine の境界値（¥0、¥999→0個、¥1,000→1個、¥18,050→18個、予算超過、
  budget 変更）と Store の保存往復を pytest（無ければ unittest）で担保。
- **Phase 1 への布石**: Gmail 解析は「メール→(yen, at, memo) を作って `engine.add_spend`
  を呼ぶ」取り込み層として後付けできる。engine/store はそのまま流用。

---

# Phase 3 — 物理デバイス設計

Canva デザイン（DAHcXFzmpTM: 正面/背面/側面/上から/部品）で確定した形状に基づく。

確定事項:
- ジェム = **ガラスビーズ球 D=10mm**（NYANDELMO クラックル黄, 100個入り）。
- 製作 = **3Dプリンタ（ウッドPLA）** ＋ **A4アクリル2mm**。データ = **WiFiで `hmp serve` を参照**。
- **開ループ（落下センサなし）**。モータ = **マイクロサーボ SG90系（約180°）**。制御 = **XIAO ESP32-C3**。

## 形状（Canva 準拠）

- **ポット本体**: 丸いはちみつポット形。**ウッドPLAで3Dプリントし、中心面で前後2枚に分割**して印刷
  （部品ページの茶色シェル＝縦の合わせ目）。上部にはちみつ垂れの装飾、台座の上に載る。
- **前面の窓**: **平らなアクリル板（A4 2mmから切り出し）。輪郭はポットに沿った“丸い形”**
  （部品ページの灰色の角丸ピース）。※四角い窓は不採用（見た目が悪い）。
- **ビューイングチャンバーは1層ぶんの薄型**: 窓の奥行き ≒ ビーズ1個分。ビーズが重ならず
  前面に一列（コインプッシャーの表示部のように）並んで見える。
- **台座(土台)**: ウッドPLAの箱。内部にサーボ・XIAO。**後ろに引き出し**（取手つき）があり、
  落ちたビーズが溜まる→引いて取り出す。

## 役割分担

- **頭脳**: PC 上の `hmp`（Phase 0）。残額・`gems_lost`・`epoch` の唯一の真実。`hmp serve` で公開。
- **手足**: 台座内の **XIAO ESP32-C3**。`hmp serve` をポーリングし、「落とすべき総数(gems_lost)」と
  「自分が既に落とした数(dropped)」の差分だけビーズを落とす。センサなしの**開ループ**。

## 機構：サーボ・エスカープメント（スライダー式ディスペンサ）

SG90 は約180°しか回らない → 連続回転のディスクは不可。1スイングで1個出す**エスカープメント**にする。

```
  薄型チャンバー（前面＝丸アクリル窓、奥行き＝ビーズ1個）
     ● ● ● ● ●   ← ビーズが一層で並ぶ（見える残額）
      ＼_____／     じょうご（印刷部品）で最下部の1本道へ集約
        │ ● │      ← 最下部にビーズ1個分の縦穴
     ┌──┴───┴──┐
     │ ◖─●─◗   │   スライダー（ビーズ1個分のくぼみ）を SG90 が前後に振る
     └──┬───────┘   ①後退: じょうご最下部から1個すくう
        │              ②前進: 落下穴の上へ運び1個だけ落とす
        ▼ シュート（傾斜）
     ┌──────────────┐
     │  台座(base)    │  SG90・XIAO・配線
     │  [引き出し]◀──│  落ちたビーズが溜まる。後ろから引いて回収
     └──────────────┘
```

- **1スイング(0°→180°→0°) = 1個**。開ループなので「1スイング=確実に1個」になるよう
  くぼみ寸法とストロークを実物調整する。
- **一方向のみ**: 機構は「落とす」専用。注ぎ直し（戻す）は人が引き出しから取り出し、ポット上部へ戻す。

## 3D 印刷部品（ウッドPLA）

| 部品 | 役割 | 設計メモ |
|------|------|----------|
| ポット前シェル | 丸い前面＋**丸アクリル窓の開口と差し込み溝** | 窓は接着せず溝にスライド挿入 |
| ポット後シェル | 丸い背面 | 前シェルと嵌合（ツメ or ネジ）。中心面で分割 |
| じょうご（ファンネル） | ビーズを最下部の1本道へ集約 | 斜面45°以上。薄型チャンバーに合わせ前後薄く |
| スライダー＋ハウジング | エスカープメント本体 | くぼみ=D+1mm。SG90ホーンに連結。落下穴=D+3mm |
| シュート | 落ちたビーズを引き出しへ誘導 | 傾斜35°以上 |
| 台座ボックス＋引き出し | 電子部品収納＋回収 | 引き出しレール嵌合。50個(≈44cm³)が入る容量 |

> 窓アクリルは A4 2mm から**丸い輪郭で切り出し**（Pカッター or レーザー）。平板のまま使う
> （曲げない）。ポットの丸みは印刷側で出す。詳細寸法は docs/dimensions.md（D=10mm）。

## 電子部品（BOM）

| 部品 | 役割 | 備考 |
|------|------|------|
| XIAO ESP32-C3 | 制御・WiFi | 小型。`hmp serve` をポーリング。ピンヘッダはんだ付け |
| マイクロサーボ SG90系（約180°） | スライダー駆動 | 既存品。ホーン・ビス同梱 |
| USB-C ケーブル＋5V電源 | 給電 | 既存。XIAO 経由でサーボも駆動可（1個なら十分） |
| ブレッドボード・ジャンパワイヤ | 配線 | 既存 |
| （任意）電解コンデンサ 470〜1000µF | サーボ突入電流の平滑 | **まず無しで試す**。XIAO が落ちる症状が出たら追加 |

（落下センサは**入れない**＝開ループ。将来詰まり対策が要れば IR 透過センサをシュートに追加可能。）

## 制御フロー（XIAO, 開ループ）

XIAO は不揮発メモリ(NVS/Preferences)に `dropped`（この世代で落とした数）と `epoch` を保持。

```
loop (例: 10秒ごと):
  r = HTTP GET http://<PC>:8723/state   // {gems_lost, epoch, total_gems, ...}
  if r.epoch != saved_epoch:            // ← hmp reset された = 人が注ぎ直した前提
      saved_epoch = r.epoch
      dropped = 0                        // カウンタだけ0に（物理は人が補充）
      NVS保存
  need = min(r.gems_lost, r.total_gems) - dropped   // まだ落とすべき数（総数で上限クランプ）
  while need > 0:
      サーボを 1スイング（0°→180°→0°）→ ビーズ1個落下
      dropped += 1; need -= 1; NVS保存    // 1個ごとに保存して停電に強く
```

- **注ぎ直しの整合**: `hmp reset` で `epoch` が上がる → XIAO は `dropped=0` にするだけ。
  物理的な補充は人間が引き出し→ポット上部へ戻す。サーボは「落とす」方向のみ。
- **停電/再起動**: `dropped`・`epoch` を NVS に持つので、復帰後も二重落下しない。
- **予算超過**: `gems_left` は 0 クランプ(D3)。`need` を `total_gems-dropped` で上限クランプし、
  空のポットで空振りし続けない。

## 処理フロー（全体）

```
ユーザ: hmp add 1200           （PC）
  → hmp 状態更新（spent_yen, gems_lost）
hmp serve が /state を公開       （PC, LAN）
XIAO が 10秒ごとに /state 取得
  → gems_lost が増えていれば差分だけサーボを振りビーズを落とす
  → 丸アクリル窓から見えるビーズが減る（＝残額の可視化）
月初: hmp reset                 （PC）→ epoch+1
  → XIAO は dropped=0 にリセット
  → ユーザが引き出しのビーズをポットへ戻す（満タン）
```

## 考慮事項・決定事項（Phase 3）

- **曲面問題の解決**: 透明部は曲げず、**平アクリルを丸い輪郭に切る**だけ。丸みはウッドPLA印刷で出す
  → 手持ち材料（ウッドPLA＋A4アクリル）だけで成立（PETG・ガラス瓶・接着剤は不要）。
- **薄型1層**: チャンバー奥行き＝ビーズ1個。ビーズが重ならず視認性◎、機構も最下部1本道で単純。
- **接着レス**: アクリル窓・前後シェルは**溝差し込み／ツメ嵌合**で接着剤を使わない（分解・調整可）。
- **開ループの前提**: 球＋適切なファンネル角で詰まりを最小化。クリアランスは実物調整が肝。
  将来 IR 追加で閉ループ化可。
- **hmp が真実**: デバイスは状態を持たず `gems_lost/epoch` に追従（二重管理を避ける）。
- **セキュリティ**: `hmp serve` は読み取り専用・LAN内のみ。鍵等は一切返さない。
- **🐻 残課題（物理, 実装前に確定）**:
  - D の実測（公称10mm、現物をノギスで）。
  - エスカープメントの「1スイング=1個」になる、くぼみ寸法・ストロークの実物調整値。
  - 前後シェルの合わせ（ツメ or ネジ）と窓溝の嵌合しろ（印刷公差前提）。
  - `hmp serve` を動かす PC は常時稼働か。常時PCが無いなら将来 `hmp` を小型サーバ
    (Raspberry Pi 等)へ寄せる検討。

