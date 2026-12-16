// =============================================================================
// honey_money_pot : XIAO ESP32-C3 ファーム（開ループ・ポーリング）
// -----------------------------------------------------------------------------
// HMP_URL（GAS の Webアプリ /exec。将来 hmp serve でも可）が返す JSON
//   {gems_lost, total_gems, epoch} を 10秒ごとにポーリングし、「落とすべき総数」と
//   「自分が落とした数(dropped)」の差分だけサーボを1スイングさせてビーズを落とす。
// dropped / epoch は Preferences(NVS) に保存し、停電復帰でも二重落下しない。
//
// 機構: 縦軸ディスク式エスカープメント（1スイング=1個）。
//       振り角は下の DROP_ANGLE（実機に合わせ 45° に設定）。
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
#include <WiFiClientSecure.h>   // httpsに必要
#include <ArduinoJson.h>
#include <ESP32Servo.h>
#include <Preferences.h>

// WIFI_SSID / WIFI_PASS / HMP_URL を定義する。
#include "secrets.h"

// ---- ★設定（ここを自分の環境に合わせる）------------------------------------
#define SERVO_PIN   2        // XIAO の D0=GPIO2。橙(信号)を接続
#define POLL_MS     10000    // ポーリング間隔(ms)。実験中は10秒。本番は半日(=43200000)程度でOK

// サーボ角（機構に合わせて調整）
#define FEED_ANGLE  0        // feed（ビーズを受ける位置）
#define DROP_ANGLE  45       // drop（ビーズを落とす位置）= escapement の drop_angle（実機で45に調整）
#define SWING_MS    450      // 片道の待ち時間(ms)。渋ければ伸ばす
#define DROP_GAP_MS 2000     // 連続で落とす時、ビーズ1個ごとの間隔(ms)。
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
// 動かす時だけ attach し、終わったら detach して保持電流を切る（唸り・発熱・ストール防止）
void swingOnce() {
  servo.attach(SERVO_PIN);
  servo.write(DROP_ANGLE);
  delay(SWING_MS);
  servo.write(FEED_ANGLE);
  delay(SWING_MS);
  servo.detach();          // ここで通電を切る＝待機中は無励磁
}

// /state を取得して必要分だけ落とす
void pollAndDrop() {
  connectWiFi();
  if (WiFi.status() != WL_CONNECTED) return;

  HTTPClient http;
  http.setConnectTimeout(6000);
  http.setTimeout(6000);
  // https(トンネル)なら TLS クライアント、http(LAN直) なら素のクライアント
  WiFiClientSecure sclient;
  WiFiClient       pclient;
  String url = HMP_URL;
  bool ok;
  if (url.startsWith("https")) {
    sclient.setInsecure();        // 証明書検証はスキップ（ホビー用途）
    ok = http.begin(sclient, url);
  } else {
    ok = http.begin(pclient, url);
  }
  if (!ok) { Serial.println("http.begin failed"); return; }
  http.setFollowRedirects(HTTPC_FORCE_FOLLOW_REDIRECTS);  // GAS は302で googleusercontent へ飛ぶ

  int code = http.GET();
  if (code != 200) { Serial.printf("GET %d\n", code); http.end(); return; }

  String payload = http.getString();   // chunked転送を正しくデコード（getStreamだと生チャンクが混ざる）
  http.end();

  JsonDocument doc;
  DeserializationError err = deserializeJson(doc, payload);
  if (err) {
    Serial.printf("json: %s | body=%.120s\n", err.c_str(), payload.c_str());
    return;
  }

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
    nvsSave();                          // 1個ごとに保存して停電に強く
    if (need > 0) delay(DROP_GAP_MS);   // 次の1個まで“間”をあける（バタバタ防止）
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
  servo.attach(SERVO_PIN);   // servo_test と同じ既定レンジ（45°で落ちる設定に合わせる）
  servo.write(FEED_ANGLE);   // 初期位置へ一度だけ動かす
  delay(600);
  servo.detach();            // 以後は待機中=無励磁（唸り・発熱・ストール防止）

  connectWiFi();
}

void loop() {
  pollAndDrop();
  delay(POLL_MS);
}
