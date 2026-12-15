"""データモデル: Entry / State（永続化） と PotView（計算結果）。

- 金額はすべて整数円。
- State が JSON に保存される唯一の状態。計算の正は spent_yen（entries は履歴のみ）。
"""

from __future__ import annotations

from dataclasses import dataclass, field, asdict


@dataclass
class Entry:
    """1 件の支出（履歴用。計算には使わない, D5=追加のみ）。"""
    yen: int
    at: str              # ISO8601
    memo: str = ""


@dataclass
class State:
    """永続化する状態全体。"""
    budget_yen: int = 50000      # 満タン額 (D1)
    yen_per_gem: int = 1000      # 1ジェム=¥1,000 (D1)
    spent_yen: int = 0           # 累計支出 (D2/D4: reset で 0)
    epoch: int = 0               # リセット世代（物理デバイスの注ぎ直し検知）
    entries: list[Entry] = field(default_factory=list)

    def to_dict(self) -> dict:
        return {
            "budget_yen": self.budget_yen,
            "yen_per_gem": self.yen_per_gem,
            "spent_yen": self.spent_yen,
            "epoch": self.epoch,
            "entries": [asdict(e) for e in self.entries],
        }

    @classmethod
    def from_dict(cls, d: dict) -> "State":
        defaults = cls()
        entries = [
            Entry(yen=int(e["yen"]), at=str(e.get("at", "")), memo=str(e.get("memo", "")))
            for e in d.get("entries", [])
        ]
        return cls(
            budget_yen=int(d.get("budget_yen", defaults.budget_yen)),
            yen_per_gem=int(d.get("yen_per_gem", defaults.yen_per_gem)),
            spent_yen=int(d.get("spent_yen", defaults.spent_yen)),
            epoch=int(d.get("epoch", defaults.epoch)),
            entries=entries,
        )


@dataclass
class PotView:
    """表示用に算出した値のまとめ（engine.view の出力）。"""
    budget_yen: int
    spent_yen: int
    remaining_yen: int
    total_gems: int
    gems_lost: int
    gems_left: int
    is_over: bool
