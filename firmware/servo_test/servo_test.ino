// =============================================================================
// servo_test : サーボ配線の動作確認用（WiFi・hmp serve 不要）
// -----------------------------------------------------------------------------
// FEED_ANGLE と DROP_ANGLE の間を一定間隔で往復させ続ける。
// 角度・パルス幅は honey_money_pot_device.ino と同じ値にしている。
//
// 配線:
//   サーボ茶=GND → XIAO GND / 赤=5V → XIAO VUSB / 橙=信号 → XIAO D0
// =============================================================================

#include <ESP32Servo.h>

#define SERVO_PIN    2       // XIAO の D0=GPIO2
#define FEED_ANGLE   0
#define DROP_ANGLE   90
#define SWING_MS     450     // 片道の待ち時間(ms)
#define PAUSE_MS     4100    // 1往復ごとの休み(ms)。片道2回と合わせて約5秒周期
#define SERVO_MIN_US 500     // 0°のパルス幅
#define SERVO_MAX_US 2400    // 180°のパルス幅

Servo servo;
long count = 0;

void setup() {
  Serial.begin(115200);
  delay(1000);
  Serial.println("servo_test start");

  servo.setPeriodHertz(50);
  servo.attach(SERVO_PIN, SERVO_MIN_US, SERVO_MAX_US);
  servo.write(FEED_ANGLE);
  delay(1000);
}

void loop() {
  count++;
  Serial.printf("[%ld] -> DROP %d deg\n", count, DROP_ANGLE);
  servo.write(DROP_ANGLE);
  delay(SWING_MS);

  Serial.printf("[%ld] -> FEED %d deg\n", count, FEED_ANGLE);
  servo.write(FEED_ANGLE);
  delay(SWING_MS);

  delay(PAUSE_MS);
}
