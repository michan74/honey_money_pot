"""状態の永続化（JSON）。

パス解決: 引数 > 環境変数 HMP_STATE > 既定 ~/.config/honey_money_pot/state.json
保存は一時ファイル→os.replace で原子的に行い、中断による破損を防ぐ。
"""

from __future__ import annotations

import json
import os
from pathlib import Path

from hmp.models import State

DEFAULT_PATH = Path.home() / ".config" / "honey_money_pot" / "state.json"


class StoreError(Exception):
    """状態ファイルの読み込み失敗など。"""


class Store:
    def __init__(self, path: Path | str | None = None):
        if path is not None:
            self.path = Path(path)
        elif os.environ.get("HMP_STATE"):
            self.path = Path(os.environ["HMP_STATE"])
        else:
            self.path = DEFAULT_PATH

    def load(self) -> State:
        """状態を読み込む。無ければ既定 State。壊れていれば StoreError。"""
        if not self.path.exists():
            return State()
        try:
            data = json.loads(self.path.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError) as e:
            raise StoreError(f"状態ファイルを読めません: {self.path}: {e}") from e
        if not isinstance(data, dict):
            raise StoreError(f"状態ファイルの形式が不正です: {self.path}")
        return State.from_dict(data)

    def save(self, state: State) -> None:
        """親ディレクトリを作成し、一時ファイル→rename で原子的に保存する。"""
        self.path.parent.mkdir(parents=True, exist_ok=True)
        tmp = self.path.with_suffix(self.path.suffix + ".tmp")
        tmp.write_text(
            json.dumps(state.to_dict(), ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        os.replace(tmp, self.path)
