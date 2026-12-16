# CAD / 3Dプリント部品

実際に印刷して組み立てた STL を置いている。設計は OpenSCAD と Tinkercad の併用で進め、
最終的に組んだ部品が以下（ファイル名は制作時のもの）。寸法の考え方は
[`../docs/physical_design.md`](../docs/physical_design.md) / [`../docs/dimensions.md`](../docs/dimensions.md)。
組み上がりの写真は [`../docs/img/`](../docs/img/)。

## ポット本体（頭・見せる部分）
| ファイル | 部品 |
|----------|------|
| `pot_cover1.stl` | ポット外殻 その1 |
| `pot_cover2_20261211.stl` | ポット外殻 その2 |
| `pot_cover3_20261211.stl` | ポット外殻 その3 |
| `pot_sheet.stl` | ポットの中の背景 |


## 機構（縦軸ディスク式エスカープメント）
| ファイル | 部品 |
|----------|------|
| `dram_20261209.stl` | ロータ（回転ディスク） |
| `futa_20261209.stl` | フタ（天井/カバー）|
| `cover.stl` | カバー |
| `dai2.stl` | 台座 |

## 台座・引き出し
| ファイル | 部品 |
|----------|------|
| `futa_4.stl` | 台座 上 |
| `dai_shita.stl` | 台座 下 |
| `dai_waku_oku.stl` | 台座 枠（奥）|
| `dai_waku_temae.stl` | 台座 枠（手前）|
| `kago.stl` | かご（ビーズ受け） |
| `hako_2.stl` | つっかえ箱 |
| `tukkae_2.stl` | つっかえ/ストッパー |


## テスト部品（検証用・本体には使わない）
| ファイル | 部品 |
|----------|------|
| `chamber_test.scad` / `chamber_test.stl` | 窓に50個ぴったり入るか検証したトレイ（唯一残した設計ソース） |
| `chamber_solid.stl` | 窓チャンバーのソリッド（ポットをくり抜く時のベース） |

## メモ
- 設計の経緯（縦軸ディスク式の採用理由・単粒化の調整など）は `docs/physical_design.md`。
- 旧 OpenSCAD ソース（escapement/funnel/servo_mount 等）は不採用のため削除済み（git履歴に残存）。
