// =============================================================================
// honey_money_pot : サーボブラケット【本番 v2・2部品オープン式】
// -----------------------------------------------------------------------------
// v1(閉じた筒)の反省：シェルフが筒内部でサポート必須→ガタガタ／引き出し付けられない。
// v2：シェルフで上下2部品に分割し、側面は脚(柱3本)でオープン。
//
//   cradle（下）… サーボを吊るす台。平らなシェルフ＋脚3本。シェルフ裏に耳2本ネジ留め、
//                  本体は脚の間に“ぶら下がる”。側面オープン＝ビーズ落下＆引き出しアクセス可。
//   seat  （上）… 床(floor)の受け座リング。cradle のシェルフ上に被せて同心に載せ、
//                  床を正しい高さ(+3mm)に持ち上げる。
//
//   組み方: cradle にサーボを下から当てて耳2本ネジ → 軸にホーン(9mm) → seat を被せる
//           → seat に floor 落とし込み → rotor → cover。ケーブルは脚の隙間から。
//
//   印刷（サポート不要）:
//     cradle … シェルフを下（ベッド面）にして置く＝脚が上向きに伸びる。使う時は上下反転。
//     seat   … そのまま平置き。
//
//   ⚠ 実測反映: ear_span=28 / shaft_off=5 / shaft_up=10.5（耳面〜軸先端）
//   寸法根拠: escapement_servo.scad / docs/physical_design.md §5・§7-2d
// =============================================================================

/* [表示] */
part = "all";   // ["all","cradle","seat"]

/* [escapement 側（escapement_servo.scad と一致）] */
D          = 10;
pocket_clr = 2.0;
pocket_R   = 12;
drop_angle = 90;
fit        = 0.3;
e_wall     = 3;
floor_th   = 3;
horn_cut   = 9;

/* [サーボ DG90（実測）] */
ear_span    = 28;
screw_pilot = 1.8;
shaft_off   = 5;
shaft_up    = 10.5;

/* [ブラケット] */
leg_h     = 20;    // 脚の高さ（サーボ本体のぶら下がり分。浮くなら短く）
leg_d     = 6;     // 脚の太さ
shelf_th  = 3;
seat_lip  = 4;     // 床の横ずれ止め縁
engage    = 1.5;   // 軸先端が床上面より上に出る量（rotor溝へ）

$fn = 72;

// --- escapement 由来（floor 外径）---
pocket_d  = D + pocket_clr;
rotor_dia = 2*(pocket_R + pocket_d/2 + 2);
inner_dia = rotor_dia + 2*fit;
outer_dia = inner_dia + 2*e_wall;      // ≈46.1

// --- 寸法 ---
shelf_od  = 46;                         // シェルフ径（穴のフチ残りを確保）
leg_r     = 20;                         // 脚の配置半径（広めで安定）
shaft_hole = 6.5;                       // シェルフの軸穴（軸φ5＋余裕。ホーンは後付け）
bead_hole  = pocket_d + 1;              // シェルフのビーズ落下穴（φ13＝floor dropと同じ。軸穴との壁を確保）
// 耳面=シェルフ裏。shaft_tip = shelf_bottom + shaft_up。seat は shelf_top に載り床を riser2 持ち上げる。
// 望む: shaft_tip = floor_top + engage = (shelf_top + riser2 + floor_th) + engage
//   shelf_top = shelf_bottom + shelf_th なので → riser2 = shaft_up - shelf_th - floor_th - engage
riser2     = max(1, shaft_up - shelf_th - floor_th - engage);   // =10.5-3-3-1.5=3
seat_od    = outer_dia + 2*3;           // 受け座 外径 ≈52（skirtでshelf径46を咥える）
floor_fit  = outer_dia + 2*fit;         // 床が入る内径 ≈46.7
bore_open  = outer_dia - 2*4;           // 中央開口（ビーズ/軸が通る・床リムだけ受ける）≈38
skirt_h    = 5;                         // seat が shelf を咥える深さ（同心出し）

module at(r, ang) rotate([0,0,ang]) translate([r,0,0]) children();

// ---- 下部：サーボ台（シェルフ＋脚3本）----
// 使う向き：z=0=床(机)、脚↑シェルフ、シェルフ裏に耳。印刷は上下反転（シェルフをベッドに）
module cradle() {
  difference() {
    union() {
      translate([0,0,leg_h]) cylinder(d=shelf_od, h=shelf_th);        // シェルフ
      for (a=[60,180,300]) at(leg_r,a) cylinder(d=leg_d, h=leg_h+0.1); // 脚3本
      for (a=[60,180,300]) at(leg_r,a) cylinder(d=leg_d+3, h=1.5);     // 接地パッド
    }
    translate([0,0,leg_h-0.1]) cylinder(d=shaft_hole, h=shelf_th+0.2); // 軸穴
    at(ear_span/2 - shaft_off, 0)  translate([0,0,leg_h-0.1]) cylinder(d=screw_pilot, h=shelf_th+0.2);
    at(-ear_span/2 - shaft_off, 0) translate([0,0,leg_h-0.1]) cylinder(d=screw_pilot, h=shelf_th+0.2);
    at(pocket_R, drop_angle) translate([0,0,leg_h-0.1]) cylinder(d=bead_hole, h=shelf_th+0.2); // ビーズ落下
  }
}

// ---- 上部：床の受け座（shelf に被せる）----
// z=0=skirt下端。skirtでshelf外周を咥えて同心。床は上のボアに落とし込む
module seat() {
  difference() {
    cylinder(d=seat_od, h=skirt_h + riser2 + seat_lip);
    translate([0,0,-0.1]) cylinder(d=shelf_od+0.5, h=skirt_h+0.1);               // skirt（shelf咥え）
    translate([0,0,-0.1]) cylinder(d=bore_open, h=skirt_h+riser2+seat_lip+0.2);  // 中央開口（ビーズ/軸）
    translate([0,0,skirt_h+riser2]) cylinder(d=floor_fit, h=seat_lip+0.1);       // 床の受け座
  }
}

// ---- レイアウト ----
if (part == "cradle")    cradle();
else if (part == "seat") seat();
else {
  cradle();
  color("tan") translate([0,0,leg_h+shelf_th - skirt_h + 0.01]) seat();   // shelf上に被さる
}
