// =============================================================================
// honey_money_pot : 50個フィット テストピース（丸窓・浅型トレイ）
// -----------------------------------------------------------------------------
// 目的: 薄型チャンバーの「見える面(窓)」に、ビーズ50〜60個が1層で収まるか確認。
//       窓は真四角ではなく、ポットのお腹に沿った“丸い輪郭”（＝本番のアクリル窓形状）。
//
// 使い方:
//   1. F6 → Export STL → 印刷（平置き・サポート不要）
//   2. ビーズを流し込み、1層に収まるか／50個・60個の埋まり具合を目視
//   3. 大きさは inner_w/inner_h、丸みは corner_r で調整して再印刷
//   ※ この輪郭が ②アクリル窓・①前シェル開口 と共通になる（形を合わせる）
//   ※ 寸法根拠は docs/dimensions.md（実測: 100個=85×125mm/1層、D=10）
// =============================================================================

/* [基準] */
D = 10;            // ビーズ直径（実測 mm）

/* [窓サイズ（＝チャンバーの見える面）] */
inner_w   = 70;    // 内寸 幅（横）
inner_h   = 80;    // 内寸 高さ（縦）
corner_r  = 26;    // 角の丸み半径（大きいほど丸い＝お腹っぽい）。最大 min(w,h)/2

/* [トレイ] */
wall      = 2;     // 側壁・底の肉厚
layer_gap = 2;     // 1層の余裕（壁高 = D + layer_gap）
grid      = true;  // 内底に10mm方眼（数えやすく）

/* [ソリッド版] Tinkercad等で中身を自分で抜く用 */
solid       = false;  // true で空洞なしの塊を出力
solid_depth = 0;      // 0=トレイと同じ厚み(wall+wall_h)。>0 で指定厚み(前後の彫りしろ確保)

$fn = 96;

wall_h   = D + layer_gap;          // 12mm：ビーズが1層しか入らない高さ
outer_w  = inner_w + 2*wall;
outer_h  = inner_h + 2*wall;
outer_r  = corner_r + wall;

// 角丸長方形（2D）: 縮めて膨らませると外角が丸くなる
module rrect(w, h, r)
  offset(r=r) offset(delta=-r) square([w, h], center=true);

// --- ソリッド版（空洞なしの塊。中身は使う人が差し引く） ---
if (solid) {
  h = (solid_depth > 0) ? solid_depth : (wall + wall_h);
  linear_extrude(h) rrect(outer_w, outer_h, outer_r);
}

// --- トレイ本体（底＋丸い壁、上面開放） ---
if (!solid)
difference() {
  linear_extrude(wall + wall_h) rrect(outer_w, outer_h, outer_r);
  translate([0, 0, wall])
    linear_extrude(wall_h + 1) rrect(inner_w, inner_h, corner_r);
}

// --- 参考: 10mm方眼（内底、丸い窓の内側だけに表示） ---
if (grid && !solid)
  translate([0, 0, wall])
  intersection() {
    linear_extrude(0.6) rrect(inner_w, inner_h, corner_r);
    union() {
      for (x = [-inner_w/2 : 10 : inner_w/2])
        translate([x - 0.2, -inner_h/2, 0]) cube([0.4, inner_h, 0.6]);
      for (y = [-inner_h/2 : 10 : inner_h/2])
        translate([-inner_w/2, y - 0.2, 0]) cube([inner_w, 0.4, 0.6]);
    }
  }
