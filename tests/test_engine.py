"""engine の純関数テスト（境界値中心）。"""

from hmp import engine
from hmp.models import State


def test_total_gems():
    assert engine.total_gems(State(budget_yen=50000, yen_per_gem=1000)) == 50


def test_gems_lost_floor():
    # ¥0→0, ¥999→0, ¥1,000→1, ¥18,050→18（切り捨て, D2）
    assert engine.gems_lost(State(spent_yen=0)) == 0
    assert engine.gems_lost(State(spent_yen=999)) == 0
    assert engine.gems_lost(State(spent_yen=1000)) == 1
    assert engine.gems_lost(State(spent_yen=18050)) == 18


def test_gems_left_clamped_to_zero():
    # 予算超過でも残は 0 クランプ（D3）
    s = State(budget_yen=50000, spent_yen=60000)
    assert engine.gems_left(s) == 0


def test_remaining_yen_can_be_negative():
    s = State(budget_yen=50000, spent_yen=60000)
    assert engine.remaining_yen(s) == -10000


def test_view_over_flag():
    assert engine.view(State(spent_yen=60000)).is_over is True
    assert engine.view(State(spent_yen=40000)).is_over is False


def test_add_spend_is_pure_and_appends():
    s0 = State()
    s1 = engine.add_spend(s0, 1200, memo="lunch", at="2026-11-25T12:00:00")
    # 入力は不変
    assert s0.spent_yen == 0
    assert s0.entries == []
    # 出力に反映
    assert s1.spent_yen == 1200
    assert len(s1.entries) == 1
    assert s1.entries[0].yen == 1200
    assert s1.entries[0].memo == "lunch"


def test_add_spend_accumulates():
    s = State()
    s = engine.add_spend(s, 1000, at="x")
    s = engine.add_spend(s, 500, at="y")
    assert s.spent_yen == 1500
    assert len(s.entries) == 2


def test_reset_zeroes_and_bumps_epoch():
    s = State(spent_yen=18050, epoch=2, entries=[])
    s = engine.add_spend(s, 1000, at="z")
    r = engine.reset(s)
    assert r.spent_yen == 0
    assert r.entries == []
    assert r.epoch == 3
    assert r.budget_yen == s.budget_yen  # 予算は保持


def test_set_budget():
    s = engine.set_budget(State(), 30000)
    assert s.budget_yen == 30000
    assert engine.total_gems(s) == 30
