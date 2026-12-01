// =============================================================================
// honey_money_pot : ポット本体（前シェル＋後シェル＋アクリル窓）v1 ドラフト
// -----------------------------------------------------------------------------
// ぷっくら蜂蜜瓶風の前シルエット。薄型（奥行 chamber=12mm=ビーズ1層）。
// 上に投入口（補充用）。台座には載せるだけ（着脱）。
//
//   back_shell  … 後ろ半分＝背面＋側壁＋底（ビーズが溜まる皿）。上に投入口
//   front_shell … 前半分＝窓の開口＋アクリルを受ける段差（ラベット）
//   acrylic     … 平らな窓板（A4 2mm から丸く切る形）。印刷しない＝切り出し用の形
//
// 2D輪郭は X(幅)-Y(高さ)。深さは Z。表示は part で切替。形は要調整のドラフト。
//   ※ 窓 70×80・丸み26 は実測確定（50個ぴったり）。docs/dimensions.md
// =============================================================================

/* [表示] */
part = "all";   // ["all","back_shell","front_shell","acrylic","outline"]

/* [窓（確定）] */
win_w = 70; win_h = 80; win_r = 26;

/* [ぷっくら外形] */
rim      = 13;              // 窓まわりの縁幅 → お腹の大きさ
belly_w  = win_w + 2*rim;   // 96
belly_h  = win_h + 2*rim;   // 106
belly_r  = win_r + rim;     // 39（かなり丸い＝ぷっくら）
neck_w   = 56;              // 首（投入口）の幅
neck_h   = 20;              // 首の高さ
neck_r   = 12;

/* [厚み・奥行] */
chamber  = 12;   // 内寸 奥行（ビーズ1層）
back_wall= 3;    // 背面厚
side_wall= 3;    // 側壁厚
fr_t     = 4;    // 前シェル（フレーム）厚
acr_t    = 2;    // アクリル厚
acr_rab  = 2;    // アクリルを受ける段差（ラベット）の掛かり
fit      = 0.3;

$fn = 96;

depth_back = back_wall + chamber;   // 後シェルの深さ(Z) = 15

// 角丸長方形（2D）
module rrect(w, h, r) offset(r=r) offset(delta=-r) square([w, h], center=true);

// 蜂蜜瓶の輪郭（お腹＋首）。首の上端が投入口になる
module jar_outline() {
  union() {
    rrect(belly_w, belly_h, belly_r);                              // お腹
    translate([0, belly_h/2 + neck_h/2 - 6, 0])                    // 首（お腹に少し食い込ませる）
      rrect(neck_w, neck_h, neck_r);
  }
}

// 窓の輪郭（前シェルの開口・アクリルの形の元）
module win_outline() rrect(win_w, win_h, win_r);

// ---- 後シェル（背面＋側壁＋底、上に投入口、前は開放） ----
module back_shell() {
  difference() {
    linear_extrude(depth_back) jar_outline();                      // 中実プリズム
    // 内側の空洞（前=+Z 開放。背面厚 back_wall 残す）
    translate([0,0,back_wall]) linear_extrude(chamber+0.1)
      offset(-side_wall) jar_outline();
    // 投入口（首の上端を開ける＝上から注げる）
    translate([0, belly_h/2 + neck_h, 0])
      cube([neck_w - 2*side_wall, neck_h*2, (depth_back)*2], center=true);
  }
}

// ---- 前シェル（窓フレーム＋アクリルのラベット） ----
module front_shell() {
  difference() {
    linear_extrude(fr_t) jar_outline();                            // 前板
    // 窓の抜き（表側 acr_rab を残して段差、裏側は貫通）
    translate([0,0,-0.1]) linear_extrude(fr_t - acr_t)             // 表側の見え窓（小）
      win_outline();
    translate([0,0,fr_t - acr_t]) linear_extrude(acr_t + 0.1)      // 裏側のアクリル座ぐり（大）
      offset(acr_rab + fit) win_outline();
    // 投入口も前板側は開ける
    translate([0, belly_h/2 + neck_h, 0])
      cube([neck_w - 2*side_wall, neck_h*2, fr_t*3], center=true);
  }
}

// ---- アクリル窓（切り出し用の形。印刷しない） ----
module acrylic() linear_extrude(acr_t) offset(acr_rab) win_outline();

// ---- レイアウト ----
if (part == "back_shell")       back_shell();
else if (part == "front_shell") front_shell();
else if (part == "acrylic")     acrylic();
else if (part == "outline")     linear_extrude(1) jar_outline();   // 輪郭確認
else {
  // 分解プレビュー（Z方向に展開）: 後→アクリル→前
  color([0.70,0.50,0.30]) back_shell();
  color([0.9,0.85,0.4,0.5]) translate([0,0,depth_back+6]) acrylic();
  color([0.55,0.38,0.22]) translate([0,0,depth_back+14]) front_shell();
}
