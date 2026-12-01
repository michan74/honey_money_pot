// =============================================================================
// honey_money_pot : 縦軸ディスク式 単粒エスカープメント【本番・サーボ版 v1】
// -----------------------------------------------------------------------------
// 手回し治具 escapement.scad のサーボ駆動版（方式A＝ホーン短縮・下面直結）。
//   床(floor)   … drop穴＋外周リム＋中心ボア（サーボ軸＋短縮ホーンが下から通る）
//   ロータ(rotor)… 1ポケット(貫通)＋下面に一文字ホーン溝＋中心ハブ逃げ（上軸なし）
//   天井(cover) … feed穴のみ（中心は無垢）。リムに被せる
//   （サーボ固定ブラケットは別工程：実機DG90の採寸後に設計）
//
// 方式Aの肝：手持ちホーン(一文字32mm)は長すぎてビーズ落下経路(半径12)と干渉する。
//   → ホーンを約 horn_cut(=9mm) に切る。掃く半径4.5mm < pocket_R12 で完全分離。
//   → 向き調整不要・最小サイズ。ホーンはロータ下面の溝で回す（ネジ締結は不要：
//      ロータは床と天井に挟まれて抜けない）。
//
// 動作（1スイング=1個）: 0°=feed(天井穴の下でビーズ1個受) → drop_angle=drop穴で真下落下。
//
// 印刷: 各部品とも穴が垂直になる向き（平置き）でサポート最小。
//   part="floor"/"rotor"/"cover" で個別STL。"all"=分解プレビュー。
//
// ⚠ クリアランス（pocket_clr/rot_cover/fit）は escapement.scad と同値。
//    手回し単粒化テストで確定したら両方を更新すること。
//    寸法根拠: docs/dimensions.md / docs/physical_design.md §4・§6
// =============================================================================

/* [表示] */
part = "all";      // ["all","floor","rotor","cover"]

/* [基準] */
D = 10;            // ビーズ直径（実測 mm）

/* [クリアランス] ※ escapement.scad と同期。単粒化テストで確定 */
pocket_clr = 2.0;  // pocket径 = D + pocket_clr（詰まるなら↑。feed/drop穴12.5未満なら床/天井は据え置き可）
rot_cover  = 1.4;  // ロータ上面↔天井 の隙間（< D。後続ビーズ侵入を防ぐ）。縦が渋い時↑
fit        = 0.3;  // 一般嵌合しろ（床リム内径）
rotor_slack = 0.25; // ロータだけ痩せさせる量（渋い時↑。床/天井は再印刷不要）

/* [ジオメトリ] ※ escapement.scad と同期 */
pocket_R   = 12;   // ポケット中心半径
drop_angle = 90;   // feed(0°)→drop穴 の角度（90〜180で可）
rotor_th   = D - 0.4; // ロータ厚（Dより薄く＝縦の渋さを抜く。rot_coverで cavity_h維持）
wall       = 3;    // 外周リム肉厚
floor_th   = 3;    // 床厚（中心ボアまわりの強度に +0.5）
cover_th   = 2.5;

/* [サーボ連結（方式A：短縮ホーン）] 実測で調整（docs/physical_design.md §4.4） */
horn_cut = 9;      // ホーンを切る全長（半分=4.5mm < pocket_R で干渉回避）
arm_w    = 5;      // ホーンのアーム幅（根本5）
horn_t   = 1.5;    // ホーンの板厚
hub_d    = 7;      // ホーン中心ハブ径

$fn = 96;

// --- 派生（escapement.scad と一致） ---
pocket_d  = D + pocket_clr;                 // 11.5
rim_ref   = 2*(pocket_R + pocket_d/2 + 2);  // 39.5（基準径）
rotor_dia = rim_ref - 2*rotor_slack;        // ロータ外径（痩せしろで渋さを抜く）
inner_dia = rim_ref + 2*fit;                // 40.1（リム内径＝床は従来どおり）
outer_dia = inner_dia + 2*wall;             // 46.1
cavity_h  = rotor_th + rot_cover;           // 11（床上面〜天井下面）

// --- ホーン溝／ボア 派生 ---
slot_len   = horn_cut + 1;        // 下面一文字溝 長さ（アーム方向）
slot_w     = arm_w + 0.4;         // 溝 幅
slot_dep   = horn_t + 0.6;        // 溝 深さ
hub_rec_d  = hub_d + 0.6;         // 中心ハブ逃げ 径
hub_rec_h  = 5;                   // 中心ハブ逃げ 深さ（ハブ+ネジ頭、rotor_th未満）
bore_d     = max(horn_cut, hub_d) + 1;  // 床 中心ボア（短縮ホーン掃き＋ハブが通る）=10

module at(r, ang) rotate([0,0,ang]) translate([r,0,0]) children();

// ---- 床（drop穴＋外周リム＋中心ボア） ----
module floor() {
  difference() {
    union() {
      cylinder(d=outer_dia, h=floor_th);
      translate([0,0,floor_th])
        difference() {
          cylinder(d=outer_dia, h=cavity_h);
          translate([0,0,-0.1]) cylinder(d=inner_dia, h=cavity_h+0.2);  // リム内側
        }
    }
    // drop穴（床の貫通穴）
    at(pocket_R, drop_angle) translate([0,0,-0.1])
      cylinder(d=pocket_d+1, h=floor_th+0.2);
    // 中心ボア（サーボ軸＋短縮ホーン＋ハブが下から通る・貫通）
    translate([0,0,-0.1]) cylinder(d=bore_d, h=floor_th+0.2);
  }
}

// ---- ロータ（1ポケット＋下面ホーン溝＋中心ハブ逃げ。上軸なし） ----
module rotor() {
  difference() {
    cylinder(d=rotor_dia, h=rotor_th);                         // 円盤
    // ポケット（貫通穴）feed角0に配置
    at(pocket_R, 0) translate([0,0,-0.1]) cylinder(d=pocket_d, h=rotor_th+0.2);
    // 下面：一文字ホーン溝（底面から掘る。中心を通る）
    translate([0,0,-0.1]) linear_extrude(slot_dep+0.1)
      square([slot_len, slot_w], center=true);
    // 下面：中心ハブ逃げ（ハブ＋ネジ頭。溝より深く）
    translate([0,0,-0.1]) cylinder(d=hub_rec_d, h=hub_rec_h+0.1);
  }
}

// ---- 天井（feed穴のみ。中心は無垢） ----
module cover() {
  difference() {
    cylinder(d=outer_dia, h=cover_th);
    at(pocket_R, 0) translate([0,0,-0.1]) cylinder(d=pocket_d+1, h=cover_th+0.2);
  }
}

// ---- レイアウト ----
if (part == "floor")      floor();
else if (part == "rotor") rotor();
else if (part == "cover") cover();
else {
  // 分解プレビュー（下から 床→ロータ→天井）
  floor();
  translate([0,0,floor_th]) color("gold")                    rotor();
  translate([0,0,floor_th+cavity_h+14]) color("saddlebrown") cover();
}
