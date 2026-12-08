// =============================================================================
// honey_money_pot : ポット外形シェル（ぷっくり蜂蜜瓶）— 外形ソリッドのみ
// -----------------------------------------------------------------------------
// 「ビーズ室の抜き取り（中空化・窓・投入口・じょうご接続）は使う人がやる」前提で、
// ポットの“外形の塊”だけを出す。前後の面は平ら（アクリル窓・接合しやすい）、周囲の
// エッジだけ丸めて“ぷっくり”感を出す薄型レンズ状。
//
//   ・窓70×80・丸み26 は確定（chamber_test で50個フィット検証済み）
//   ・お腹 = 窓 + 縁rim、首 = 投入口
//   ・depth(前後厚)はビーズ1層12mm + 壁ぶん。抜き取り時に内寸を決めてください
//
//   使い方: part="body" で外形ソリッド。彫り込み用に chamber_cavity()/win_cut()/neck_cut()
//           を用意（下部コメント参照）。自分で difference() して中空化してください。
//   寸法根拠: docs/dimensions.md / docs/physical_design.md §8
// =============================================================================

/* [表示] */
part = "body";    // ["body","outline","withguides"]

/* [窓（確定）] */
win_w = 70; win_h = 80; win_r = 26;

/* [外形] */
rim      = 13;              // 窓まわりの縁幅 → お腹の大きさ
belly_w  = win_w + 2*rim;   // 96
belly_h  = win_h + 2*rim;   // 106
belly_r  = win_r + rim;     // 39（ぷっくり）
neck_w   = 56;             // 首（投入口）の幅
neck_h   = 20;             // 首の高さ
neck_r   = 12;
neck_drop= 6;              // 首をお腹に食い込ませる量

/* [厚み] */
depth    = 16;             // 前後の厚み（外形）。ビーズ1層12mm + 壁。抜き取り時に内寸決定
edge_r   = 4;             // 周囲エッジの丸め（ぷっくり）。前後面は平らのまま

$fn = 96;

// 角丸長方形（2D）
module rrect(w, h, r) offset(r=r) offset(delta=-r) square([w, h], center=true);

// 蜂蜜瓶の輪郭（お腹＋首）
module jar_outline() {
  union() {
    rrect(belly_w, belly_h, belly_r);
    translate([0, belly_h/2 + neck_h/2 - neck_drop, 0]) rrect(neck_w, neck_h, neck_r);
  }
}

// 外形ソリッド：前後面は平ら＋周囲エッジを edge_r で丸める（minkowski）
module pot_body() {
  minkowski() {
    linear_extrude(depth - 2*edge_r) offset(delta=-edge_r) jar_outline();
    sphere(r = edge_r, $fn = 24);
  }
}

// ---- 抜き取り用ガイド（使う人が difference() で引く。ここでは引かない）----
// ※ 値は目安。壁厚・アクリル座ぐりは好みで調整してください。
wall     = 3;    // 側壁・背面厚の目安
chamber  = 12;   // ビーズ室の奥行（1層）

// ビーズ室の中空（お腹の内側。前=+Z 側を開けて使うなら front_open を調整）
module chamber_cavity() {
  translate([0, 0, wall])
    linear_extrude(chamber) offset(delta=-wall) rrect(belly_w, belly_h, belly_r);
}
// 窓抜き（前面。アクリル座ぐりは別途）
module win_cut() {
  translate([0, 0, -1]) linear_extrude(depth + 2) rrect(win_w, win_h, win_r);
}
// 投入口抜き（首の上端を開ける）
module neck_cut() {
  translate([0, belly_h/2 + neck_h - 2, wall])
    cube([neck_w - 2*wall, neck_h*2, chamber], center=false);
}

// ---- レイアウト ----
if (part == "outline")        linear_extrude(1) jar_outline();
else if (part == "withguides") {
  pot_body();
  // 彫り込み位置の目安を半透明で重ねて表示（確認用・印刷には出ない）
  %chamber_cavity();
  %win_cut();
}
else pot_body();   // 既定：外形ソリッドのみ
