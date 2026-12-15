// =============================================================================
// honey_money_pot : じょうご（ファンネル）④  v1
// -----------------------------------------------------------------------------
// 薄型ビューイングチャンバー（奥行12mm=ビーズ1層）の最下部。幅広の山を 1列(D+2)
// に絞り、下端スロートから escapement の feed穴へビーズを1個ずつ送る。
//
//   断面はチャンバーと同じ薄型（前後 depth=12mm, 1層）。
//   正面(幅)は inlet_w → throat_w へ斜面 slope°(≧45) で収束 → 下端に1列スロート。
//   背面は閉（beadを受ける皿）、前面は開（前シェル/アクリルが塞ぐ）。
//
// 組付け前提（重要）:
//   出口はじょうご中心(x=0)に置く。escapement の feed穴は中心から pocket_R=12 偏心
//   なので、エスカープメントを 12mm ずらして feed穴が出口直下に来るよう台座で位置決めする
//   （じょうごを左右対称＝低く保つため）。
//
// 印刷: 背面を下にして平置き（スロートが上）か、背面を底にして立てて置く。サポートは
//   斜面次第。part は単一部品。
//   ※ 寸法根拠: docs/dimensions.md §2-3 / docs/physical_design.md §7-5
// =============================================================================

/* [基準] */
D = 10;            // ビーズ直径（実測 mm）

/* [ジオメトリ] */
inlet_w  = 70;     // 上端(入口)の幅＝チャンバー底の内幅に合わせる（要調整）
throat_w = D + 6;  // 下端スロート幅＝16mm（アーチ詰まり対策で広め。単粒化は下流のescapementが担う）
slope    = 62;     // 収束斜面の角度（水平から。急ほど滑って溜まらない）
throat_h = 4;      // 下端スロート高さ（長い細トンネルは詰まるので短く）
depth    = D + 2;  // 奥行内寸＝チャンバーと同じ12mm（ビーズ1層）

/* [肉厚] */
wall     = 2.5;    // 側壁・スロート壁
back     = 2.5;    // 背面板（前面は開）

$fn = 64;

// --- 派生 ---
run    = (inlet_w - throat_w) / 2;     // 片側の水平収束量
conv_h = run * tan(slope);             // 収束区間の高さ
H      = throat_h + conv_h;            // 内側の全高（出口y=0 〜 入口y=H）

// 内側（ビーズが通る領域）の輪郭（x=幅, y=高さ）
module interior_2d() {
  polygon([
    [-throat_w/2, 0],            [throat_w/2, 0],
    [throat_w/2, throat_h],      [inlet_w/2, H],
    [-inlet_w/2, H],             [-throat_w/2, throat_h]
  ]);
}

// 外形（内側を wall ぶん太らせる）
module outer_2d() offset(delta=wall) interior_2d();

// y∈[0,H] に収めるトリム（入口=上・出口=下 を開ける）
module trim_rect() translate([-(inlet_w/2+wall+2), 0]) square([inlet_w+2*wall+4, H]);

module funnel() {
  union() {
    // 背面板（皿の底）
    linear_extrude(back) intersection() { outer_2d(); trim_rect(); }
    // 側壁＋スロート壁（前面は開、入口・出口も開）
    translate([0,0,back]) linear_extrude(depth)
      intersection() {
        difference() { outer_2d(); interior_2d(); }
        trim_rect();
      }
  }
}

funnel();
