"""Store の保存/再読込 往復テスト。"""

import json

import pytest

from hmp import engine
from hmp.models import State
from hmp.store import Store, StoreError


def test_load_default_when_missing(tmp_path):
    s = Store(tmp_path / "nope.json").load()
    assert s == State()  # 既定


def test_save_load_roundtrip(tmp_path):
    path = tmp_path / "state.json"
    store = Store(path)
    s = engine.add_spend(State(), 18050, memo="x", at="2026-11-25T12:00:00")
    s = engine.reset(s)                      # epoch=1, spent=0
    s = engine.add_spend(s, 1200, at="t")
    store.save(s)
    assert path.exists()
    loaded = store.load()
    assert loaded.spent_yen == 1200
    assert loaded.epoch == 1
    assert len(loaded.entries) == 1
    assert loaded.entries[0].yen == 1200


def test_save_is_atomic_no_tmp_left(tmp_path):
    path = tmp_path / "state.json"
    Store(path).save(State())
    # 一時ファイルが残らない
    assert not (tmp_path / "state.json.tmp").exists()


def test_corrupt_json_raises(tmp_path):
    path = tmp_path / "state.json"
    path.write_text("{ not valid json", encoding="utf-8")
    with pytest.raises(StoreError):
        Store(path).load()


def test_env_var_path(tmp_path, monkeypatch):
    path = tmp_path / "env.json"
    monkeypatch.setenv("HMP_STATE", str(path))
    store = Store()              # 引数なし→環境変数
    store.save(engine.set_budget(State(), 30000))
    assert json.loads(path.read_text())["budget_yen"] == 30000
