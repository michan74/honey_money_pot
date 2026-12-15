"""ドメインロジック（ジェム計算）。副作用なしの純関数群。

State を受け取り、値 or 新しい State を返す（入力の State は変更しない）。
整数円・整数除算で切り捨て（D2）。
"""

from __future__ import annotations

from dataclasses import replace
from datetime import datetime

from hmp.models import Entry, State, PotView


def total_gems(state: State) -> int:
    """満タン数 = budget_yen // yen_per_gem（¥50,000→50）。"""
    if state.yen_per_gem <= 0:
        return 0
    return state.budget_yen // state.yen_per_gem


def gems_lost(state: State) -> int:
    """落ちたジェム数 = spent_yen // yen_per_gem（切り捨て, D2）。"""
    if state.yen_per_gem <= 0:
        return 0
    return state.spent_yen // state.yen_per_gem


def gems_left(state: State) -> int:
    """残ジェム数 = max(0, total - lost)（0クランプ, D3）。"""
    return max(0, total_gems(state) - gems_lost(state))


def remaining_yen(state: State) -> int:
    """残額 = budget_yen - spent_yen（マイナス可）。"""
    return state.budget_yen - state.spent_yen


def view(state: State) -> PotView:
    """表示用の値をまとめて返す。"""
    return PotView(
        budget_yen=state.budget_yen,
        spent_yen=state.spent_yen,
        remaining_yen=remaining_yen(state),
        total_gems=total_gems(state),
        gems_lost=gems_lost(state),
        gems_left=gems_left(state),
        is_over=state.spent_yen > state.budget_yen,
    )


def add_spend(state: State, yen: int, memo: str = "", at: str | None = None) -> State:
    """支出を加算した新しい State を返す（spent_yen 加算＋entries 追記, D5）。"""
    at = at or datetime.now().isoformat(timespec="seconds")
    new_entries = list(state.entries) + [Entry(yen=yen, at=at, memo=memo)]
    return replace(state, spent_yen=state.spent_yen + yen, entries=new_entries)


def reset(state: State) -> State:
    """注ぎ直し: spent_yen=0・entries=[]・epoch+1 の新しい State を返す（D4/R6）。"""
    return replace(state, spent_yen=0, entries=[], epoch=state.epoch + 1)


def set_budget(state: State, yen: int) -> State:
    """満タン額を変更した新しい State を返す（R1）。"""
    return replace(state, budget_yen=yen)
