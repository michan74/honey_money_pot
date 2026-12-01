// =============================================================================
// honey_money_pot : XIAO ESP32-C3 ファーム（開ループ・ポーリング）
// -----------------------------------------------------------------------------
// PC の `hmp serve` が公開する GET /state → {gems_lost, epoch, total_gems} を
// 10秒ごとにポーリングし、「落とすべき総数」と「自分が落とした数(dropped)」の差分だけ
// サーボを 1スイング（FEED→DROP→FEED）させてビーズを落とす。
// dropped / epoch は Preferences(NVS) に保存し、停電復帰でも二重落下しない。
//
// 機構: 縦軸ディスク式エスカープメント（1スイング=1個）。drop は 0°→90°→0°。
//       （design.md の「0°→180°」はドラム旧案の表記。最終機構は 90°）
//
// 必要ライブラリ（Arduino IDE / arduino-cli でインストール）:
//   - ESP32 ボードパッケージ（Seeed XIAO ESP32C3 を選択）
//   - ESP32Servo        （Kevin Harrington）
//   - ArduinoJson       （Benoit Blanchon, v6/v7）
//
// 配線（docs/materials.md）:
//   サーボ茶=GND → XIAO GND / 赤=5V → XIAO 5V / 橙=信号 → XIAO SERVO_PIN
//   （XIAO は USB-C 5V 給電。落ちるなら 5V-GND 間に 470〜1000µF を追加）
// =============================================================================

#include <WiFi.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>
#include <Preferences.h>

// ---- ★設定（ここを自分の環境に合わせる）------------------------------------
#define WIFI_SSID   "YOUR_WIFI_SSID"
#define WIFI_PASS   "YOUR_WIFI_PASS"
#define HMP_URL     "http://192.168.1.10:8723/state"   // PC の hmp serve の host:port

#define SERVO_PIN   2        // XIAO の D0=GPIO2。橙(信号)を接続
#define POLL_MS     10000    // ポーリング間隔(ms)

// サーボ角（機構に合わせて調整）
#define FEED_ANGLE  0        // feed（ビーズを受ける位置）
#define DROP_ANGLE  90       // drop（ビーズを落とす位置）= escapement の drop_angle
#define SWING_MS    450      // 片道の待ち時間(ms)。渋ければ伸ばす
#define SERVO_MIN_US 500     // 0°のパルス幅
#define SERVO_MAX_US 2400    // 180°のパルス幅
// ----------------------------------------------------------------------------

Servo servo;
Preferences prefs;

long dropped     = 0;    // この epoch で落とした数
long savedEpoch  = -1;   // 最後に見た epoch

void nvsSave() {
  prefs.putLong("dropped", dropped);
  prefs.putLong("epoch", savedEpoch);
}

void connectWiFi() {
  if (WiFi.status() == WL_CONNECTED) return;
  Serial.print("WiFi connecting");
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  unsigned long t0 = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - t0 < 20000) {
    delay(300); Serial.print(".");
  }
  Serial.println(WiFi.status() == WL_CONNECTED ? " ok" : " FAILED");
}

// サーボ1スイング = ビーズ1個
void swingOnce() {
  servo.write(DROP_ANGLE);
  delay(SWING_MS);
  servo.write(FEED_ANGLE);
  delay(SWING_MS);
}

// /state を取得して必要分だけ落とす
void pollAndDrop() {
  connectWiFi();
  if (WiFi.status() != WL_CONNECTED) return;

  HTTPClient http;
  http.setConnectTimeout(4000);
  http.setTimeout(4000);
  if (!http.begin(HMP_URL)) { Serial.println("http.begin failed"); return; }

  int code = http.GET();
  if (code != 200) { Serial.printf("GET %d\n", code); http.end(); return; }

  JsonDocument doc;
  DeserializationError err = deserializeJson(doc, http.getStream());
  http.end();
  if (err) { Serial.printf("json: %s\n", err.c_str()); return; }

  long gemsLost  = doc["gems_lost"]  | 0;
  long totalGems = doc["total_gems"] | 0;
  long epoch     = doc["epoch"]      | 0;

  // reset（注ぎ直し）検知: epoch が変わったら dropped=0
  if (epoch != savedEpoch) {
    savedEpoch = epoch;
    dropped = 0;
    nvsSave();
    Serial.printf("epoch -> %ld (dropped reset)\n", epoch);
  }

  // まだ落とすべき数（総数で上限クランプ＝空振り防止）
  long need = min(gemsLost, totalGems) - dropped;
  Serial.printf("gems_lost=%ld total=%ld dropped=%ld need=%ld\n",
                gemsLost, totalGems, dropped, need);

  while (need > 0) {
    swingOnce();
    dropped += 1;
    need    -= 1;
    nvsSave();            // 1個ごとに保存して停電に強く
  }
}

void setup() {
  Serial.begin(115200);
  delay(300);

  prefs.begin("hmp", false);
  dropped    = prefs.getLong("dropped", 0);
  savedEpoch = prefs.getLong("epoch", -1);
  Serial.printf("boot: dropped=%ld epoch=%ld\n", dropped, savedEpoch);

  ESP32PWM::allocateTimer(0);
  servo.setPeriodHertz(50);
  servo.attach(SERVO_PIN, SERVO_MIN_US, SERVO_MAX_US);
  servo.write(FEED_ANGLE);   // 初期位置

  connectWiFi();
}

void loop() {
  pollAndDrop();
  delay(POLL_MS);
}
