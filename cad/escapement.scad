// =============================================================================
// honey_money_pot : ロータリー単粒エスカープメント（手回し検証治具 v2）
// -----------------------------------------------------------------------------
// イメージ: 「ポケットにビーズ → ロータを床(floor)にはめる → つまみを回す」
//   床(floor)  … drop穴＋外周リム（ロータの受け皿＆芯出し）
//   ロータ(rotor) … 1ポケット＋中心つまみ軸（天井を貫通して上に出る）
//   天井(cover) … feed穴＋中心穴（つまみ軸の軸受け＝ふた）
//
// 動作（1スイング=1個）:
//   0°  : ポケットが feed穴(天井)の真下 → ビーズが1個ストンと入る
//   90° : ポケットが drop穴(床)に重なる → ビーズが1個だけ下に落ちる
//   移動中は天井/床の無垢部がフタになり後続ビーズをブロック＝単粒化
//
// 使い方:
//   1. part を "floor"/"rotor"/"cover" で各STL書き出し → 印刷（平置き・サポート不要）
//   2. rotor を floor に落とし込み、cover を被せる（つまみ軸が cover 中心穴から出る）
//   3. cover の feed穴にビーズを数個入れ、上のつまみを 0→90→0 と回す
//   4. 1往復でちょうど1個 drop穴から落ちればOK
//        2個落ちる → rot_cover を小さく / 渋い → fit や pocket_clr を +0.1〜0.2
//   ※ サーボ(DG90)版は後工程: つまみ軸を floor 下のサーボホーン連結に置換。
//   ※ 寸法根拠: docs/dimensions.md（D=10）
// =============================================================================

/* [表示] */
part = "all";      // ["all","floor","rotor","cover"]

/* [基準] */
D = 10;            // ビーズ直径（実測 mm）

/* [クリアランス] */
pocket_clr = 2.0;  // pocket径 = D + pocket_clr（詰まるなら↑。feed/drop穴12.5未満なら床/天井は据え置き可）
rot_cover  = 1.4;  // ロータ上面↔天井 の隙間（< D。後続ビーズ侵入を防ぐ）。縦が渋い時↑
fit        = 0.3;  // 一般嵌合しろ（床リム内径・天井軸穴）
rotor_slack = 0.25; // ロータだけ痩せさせる量（渋い時↑。床/天井は再印刷不要）

/* [ジオメトリ] */
pocket_R   = 12;   // ポケット中心半径
drop_angle = 90;   // feed(0°)→drop穴 の角度
rotor_th   = D - 0.4; // ロータ厚（Dより薄く＝縦の渋さを抜く。bead頭が0.4mm出るだけ。rot_coverで cavity_h=11維持）
wall       = 3;    // 外周リム肉厚
floor_th   = 2.5;
cover_th   = 2.5;
shaft_d    = 5;    // 中心つまみ軸（天井の中心穴 φshaft_d+fit を素通りする太さ）
// ※ 旧版は上端に太い丸つまみ(φ10)を付けていたが、天井の中心穴(φ5.3)を通れず組立不能だった。
//   → つまみを廃止し、軸はφ5のまま貫通。上端の一文字溝をコイン/マイナスドライバーで回す。

$fn = 96;

// --- 派生 ---
pocket_d  = D + pocket_clr;
rim_ref   = 2*(pocket_R + pocket_d/2 + 2);     // 基準径（ポケットの外に肉厚2）
rotor_dia = rim_ref - 2*rotor_slack;           // ロータ外径（痩せしろで渋さを抜く）
inner_dia = rim_ref + 2*fit;                   // リム内径（床は従来どおり＝再印刷不要）
outer_dia = inner_dia + 2*wall;                // 外径
cavity_h  = rotor_th + rot_cover;              // 床上面〜天井下面
shaft_top = rotor_th + rot_cover + cover_th + 8;   // 軸の上端（ロータ基準）

module at(r, ang) rotate([0,0,ang]) translate([r,0,0]) children();

// ---- 床（drop穴＋外周リム） ----
module floor() {
  difference() {
    union() {
      cylinder(d=outer_dia, h=floor_th);
      // 外周リム（ロータをはめ込み、天井を受ける）
      translate([0,0,floor_th])
        difference() {
          cylinder(d=outer_dia, h=cavity_h);
          translate([0,0,-0.1]) cylinder(d=inner_dia, h=cavity_h+0.2);
        }
    }
    // drop穴（床の貫通穴）
    at(pocket_R, drop_angle) translate([0,0,-0.1])
      cylinder(d=pocket_d+1, h=floor_th+0.2);
  }
}

// ---- ロータ（1ポケット＋中心軸。上端の溝をコイン/ドライバーで回す） ----
module rotor() {
  difference() {
    union() {
      cylinder(d=rotor_dia, h=rotor_th);                 // 円盤
      cylinder(d=shaft_d, h=shaft_top);                  // 中心軸（φshaft_d で天井を素通り）
    }
    // ポケット（貫通穴）feed角0に配置
    at(pocket_R, 0) translate([0,0,-0.1]) cylinder(d=pocket_d, h=rotor_th+0.2);
    // 軸上端に 回し用の一文字溝（コイン/マイナスドライバーを掛ける）
    translate([0,0,shaft_top-1]) cube([shaft_d+1, 1.5, 2], center=true);
  }
}

// ---- 天井（feed穴＋中心穴＝軸受け） ----
module cover() {
  difference() {
    cylinder(d=outer_dia, h=cover_th);
    // feed穴（角0）
    at(pocket_R, 0) translate([0,0,-0.1]) cylinder(d=pocket_d+1, h=cover_th+0.2);
    // 中心穴（つまみ軸が通る＝軸受け）
    translate([0,0,-0.1]) cylinder(d=shaft_d+fit, h=cover_th+0.2);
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
