# ファーム（XIAO ESP32-C3）

PC の `hmp serve` をポーリングし、`gems_lost` の増分だけサーボを 1スイングさせる開ループ制御。
スケッチ: [`honey_money_pot_device/honey_money_pot_device.ino`](honey_money_pot_device/honey_money_pot_device.ino)

## 1. 準備（Arduino IDE）

1. ボードマネージャに ESP32 を追加 → **Seeed Studio XIAO ESP32C3** を選択
2. ライブラリをインストール
   - ライブラリはほかの人が書いて配っている部品のプログラム。スケッチ先頭の `#include <ESP32Servo.h>` などで使う
   - 入れていないと、書き込み時に `Compilation error: ESP32Servo.h: No such file or directory` のようなエラーになる
   - 入れ方
     1. 左端のアイコンから「ライブラリマネージャ」（本が並んだ形）を開く。メニューからは「スケッチ → ライブラリをインクルード → ライブラリを管理…」
     2. 検索欄にライブラリ名を入れ、下の「入れるもの」の作者名と合うものの「インストール」を押す
   - 入れるもの
     - **ESP32Servo**（Kevin Harrington）: サーボの制御。`servo_test` でも使う
     - **ArduinoJson**（Benoit Blanchon, v6/v7）: `hmp serve` の JSON の読み取り
3. XIAO のピンヘッダをはんだ付け（未実装なら）、外付けアンテナを装着

## 2. 設定

### WiFi と接続先（`secrets.h`）

WiFi のパスワードなどはリポジトリに入れないため、スケッチとは別の `secrets.h` に書きます。`secrets.h` は `.gitignore` の対象です。

1. `honey_money_pot_device/secrets.h.example` を、同じフォルダに `secrets.h` という名前でコピーする
2. `secrets.h` の値を書き換える

| 定義 | 内容 |
|------|------|
| `WIFI_SSID` / `WIFI_PASS` | 自宅WiFi（XIAOとPCは同一LAN） |
| `HMP_URL` | `http://<PCのIP>:8723/state`（PCで `hmp serve` を起動しておく） |

### サーボ（スケッチ冒頭の ★設定）

| 定義 | 内容 |
|------|------|
| `SERVO_PIN` | サーボ信号(橙)をつなぐピン。既定 `2`（XIAO の D0=GPIO2） |
| `FEED_ANGLE` / `DROP_ANGLE` | 0° / 90°（機構に合わせて微調整） |
| `SWING_MS` | 片道の待ち。渋ければ伸ばす |

## 3. 配線

| サーボ線 | XIAO |
|---------|------|
| 茶 GND | GND |
| 赤 5V | 5V |
| 橙 信号 | `SERVO_PIN`（既定 D0/GPIO2） |

XIAO が落ちる（突入電流）なら 5V-GND 間に 470〜1000µF（materials.md #5）。

## 4. 書き込み & 動作確認

1. PC: `hmp serve` 起動 → ブラウザで `http://<PCのIP>:8723/state` が JSON を返すか確認
2. XIAO に書き込み → シリアルモニタ(115200)でログ確認
3. PC: `hmp add 1000` → 10秒以内にサーボが1スイング（ビーズ1個落下）すればOK
4. `hmp reset` → `epoch` が上がり `dropped=0`（注ぎ直し扱い。二重落下しない）

## メモ

- 開ループ（落下センサ無し）。「1スイング=確実に1個」は機構側の単粒化テストで担保する。
- `dropped`/`epoch` は NVS 保存。停電・再起動後も二重落下しない。
- `need = min(gems_lost, total_gems) - dropped` で上限クランプ＝空ポットで空振りしない。
