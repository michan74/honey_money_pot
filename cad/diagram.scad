// =============================================================================
// honey_money_pot : エスカープメント動作ダイアグラム（真上から）
//   ポケット(＋ビーズ)が FEED から DROP へ移動する様子。印刷部品ではない。
//
// ★ 動きを見る方法（OpenSCAD）:
//   1. このファイルを OpenSCAD で開く
//   2. メニュー View > Animate（下にアニメパネルが出る）
//   3. FPS=20, Steps=60 くらいを入力 → ビーズが feed⇄drop を往復するのが見える
//   （$t が 0→1 に動くと theta が 0→90→0 とスイングする）
// =============================================================================

// アニメ時は $t から角度を作る（0→90→0）。CLIで -D theta=N すれば固定も可。
theta = 90 * (1 - abs(1 - 2*$t));   // ロータ角度（0=feed, 90=drop）
D = 10;
pocket_R = 12;
drop_angle = 90;
$fn = 72;

module at(r, ang) rotate([0,0,ang]) translate([r,0,0]) children();

// 外周ハウジング（薄いリング・灰）
color([0.85,0.85,0.85]) linear_extrude(1) difference(){ circle(d=46); circle(d=40); }

// FEED マーカー（青・上からビーズが入る位置, 角0）
color("steelblue") at(pocket_R, 0) linear_extrude(1.2) difference(){ circle(d=13); circle(d=10.5); }
// DROP マーカー（赤・下へ落ちる位置, 角90）
color("firebrick") at(pocket_R, drop_angle) linear_extrude(1.2) difference(){ circle(d=13); circle(d=10.5); }

// ロータ（金・穴＝ポケット）＋ ビーズ
translate([0,0,1.2]) {
  color([0.95,0.78,0.2]) linear_extrude(3)
    difference(){
      circle(d=38);
      at(pocket_R, theta) circle(d=D+1.5);   // ポケット穴
      circle(d=6);                            // 中心軸穴
    }
  // ビーズ（琥珀の球）
  color([1,0.72,0.15]) at(pocket_R, theta) translate([0,0,1.5+D/2-1]) sphere(d=D);
}

// 中心軸
color([0.4,0.4,0.4]) cylinder(d=5, h=5);

// 回転方向の矢印（feed→drop）
color("black")
for (a = [5 : 8 : drop_angle-5])
  at(pocket_R+13, a) cylinder(d=1.2, h=0.6);
color("black") at(pocket_R+13, drop_angle-5) linear_extrude(0.6)
  rotate(drop_angle+90) polygon([[0,0],[-3,2],[-3,-2]]);

// ラベル
color("steelblue") at(pocket_R, -22) linear_extrude(0.6) text("FEED (入)", size=4, halign="center");
color("firebrick") rotate(drop_angle) at(pocket_R, 22) linear_extrude(0.6) text("DROP (出)", size=4, halign="center");
