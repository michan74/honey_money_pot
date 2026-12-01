# CAD（3Dモデル）

はちみつマネーポットの物理部品を **OpenSCAD**（パラメトリック＝コードで寸法駆動）で定義する。
`D`（ビーズ径, 実測10mm）を変えれば全体が追従する。寸法の根拠は `docs/dimensions.md`。

## セットアップ

```bash
brew install --cask openscad
```

## 機構は「縦軸ディスク式(A)」に確定

本番機構は**縦軸ディスク式**（`escapement.scad` ベース）。詳細は
[`../docs/physical_design.md`](../docs/physical_design.md) §0・§4。
横軸ドラム案・スライダー案は**不採用**（下記「旧案」）。

## ファイル（採用＝縦軸ディスク）

| ファイル | 内容 | 状態 |
|----------|------|------|
| `escapement.scad` | 縦軸ディスク単粒エスカープメント（床/ロータ/天井） | ✅ **手回し検証治具**。まず印刷して単粒化を検証 |
| `escapement_servo.scad` | 本番サーボ版（方式A＝ホーン短縮・下面直結）床/ロータ/天井 | ✅ v1。ロータ下面にホーン溝・床に中心ボア。クリアランスは治具テストで確定 |
| `pot.scad` | ポット前後シェル＋アクリル窓 | 🚧 v1ドラフト（接合方法・位置決め突起 未確定） |
| `servo_mount.scad` | サーボブラケット v2＝2部品オープン式（`servo_cradle`＋`servo_seat`） | ✅ v2。シェルフで分割しサポート不要・側面開放（引き出しアクセス可）。耳28/軸off5/shaft_up10.5 |
| `funnel.scad` | 薄型チャンバー最下部のじょうご（70→12mm・55°・1列スロート） | ✅ v1。inlet_w はチャンバー底内幅に合わせ要調整 |
| （今後）`base.scad` | 台座箱＋引き出し（真下落下を積む） | — |

> ⚠ `escapement.scad`（治具）は中心軸が**上向きの手回しつまみ**。`escapement_servo.scad`（本番）は
> 軸を廃し**ロータ下面のホーン溝**で回す。両者の `pocket_clr/rot_cover/fit` は同値＝単粒化テストで
> 確定したら**両方**更新する。方式A＝手持ちホーンを約9mmに切って使う（physical_design.md §4.4）。

## 旧案について

横軸ドラム式・スライダー式は不採用。CAD／図／画像は整理時に削除済みで、不採用の経緯のみ
[`../docs/physical_design.md`](../docs/physical_design.md) 付録Z に残している。

## STL の書き出し

GUI: OpenSCAD で開く → 右の `part` を `rotor`/`floor`/`cover` に切替 → `F6`（レンダリング）→
`File > Export > Export as STL`。

CLI（1部品ずつ）:
```bash
OSCAD=/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD
"$OSCAD" -o escapement_rotor.stl -D 'part="rotor"' escapement.scad
"$OSCAD" -o escapement_floor.stl -D 'part="floor"' escapement.scad
"$OSCAD" -o escapement_cover.stl -D 'part="cover"' escapement.scad
```

## 最初の検証（最重要）

エスカープメント3部品を印刷し、**「1スイング=1個」**を確認する。

1. `floor` の上に `rotor` を載せ、中心穴でサーボホーン（or 手回しノブ）に固定。
2. `cover` を外周リムに被せる。`cover` の feed穴にビーズを数個供給。
3. ロータを `0° → 90° → 0°` と振る。**1往復でちょうど1個** drop穴から落ちればOK。
4. 2個落ちる/詰まる → `docs/dimensions.md` のクリアランス（`rot_cover`, `pocket_d`,
   `shaft_d`）を調整して再印刷。印刷公差の現物合わせが肝。

## 印刷設定の目安

- 材料: ウッドPLA。ノズル 0.4mm、層 0.2mm。
- ロータ/床/天井は **サポート不要**な向きで配置（穴は垂直）。
- 公差がきつい場合は `fit` を +0.1 ずつ増やす。
