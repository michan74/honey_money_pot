"""CLI: argparse でサブコマンドを定義し、Store↔engine を繋いで表示する。

サブコマンド: add / status / reset / budget / serve
エンジンと Store は薄く呼ぶだけ。表示は render() に分離（テスト可能に）。
"""

from __future__ import annotations

import argparse
import sys

from hmp import engine
from hmp.models import PotView
from hmp.store import Store, StoreError

GEM = "🍯"
BAR_CAP = 25  # バー表示の最大個数（長すぎ防止）


def render(v: PotView) -> str:
    """PotView から status 表示文字列を組み立てる。"""
    lines = [
        f"{GEM} はちみつマネーポット",
        f"  予算     ¥{v.budget_yen:,}  (満タン {v.total_gems} {GEM})",
        f"  使った   ¥{v.spent_yen:,}  (-{v.gems_lost} {GEM})",
        f"  残り     ¥{v.remaining_yen:,}  ({v.gems_left} {GEM})",
    ]
    bar = GEM * min(v.gems_left, BAR_CAP) + ("…" if v.gems_left > BAR_CAP else "")
    lines.append(f"  [{bar}] x{v.gems_left}")
    if v.is_over:
        lines.append(f"  ⚠ 予算オーバー ¥{v.spent_yen - v.budget_yen:,}")
    return "\n".join(lines)


def cmd_add(args, store: Store) -> int:
    if args.yen <= 0:
        print("金額は正の整数で指定してください", file=sys.stderr)
        return 2
    state = store.load()
    state = engine.add_spend(state, args.yen, memo=args.memo or "")
    store.save(state)
    print(render(engine.view(state)))
    return 0


def cmd_status(args, store: Store) -> int:
    print(render(engine.view(store.load())))
    return 0


def cmd_reset(args, store: Store) -> int:
    state = store.load()
    if not args.yes:
        ans = input("注ぎ直し（満タンに戻す）しますか？ [y/N]: ").strip().lower()
        if ans not in ("y", "yes"):
            print("中止しました")
            return 0
    state = engine.reset(state)
    store.save(state)
    print(f"満タンに戻しました（epoch={state.epoch}）")
    print(render(engine.view(state)))
    return 0


def cmd_budget(args, store: Store) -> int:
    if args.yen <= 0:
        print("満タン額は正の整数で指定してください", file=sys.stderr)
        return 2
    state = store.load()
    state = engine.set_budget(state, args.yen)
    store.save(state)
    print(render(engine.view(state)))
    return 0


def cmd_serve(args, store: Store) -> int:
    """GET /state で現在の状態を JSON 公開する読み取り専用サーバ（デバイスがポーリング）。"""
    import json
    from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):  # noqa: N802
            if self.path.split("?", 1)[0] != "/state":
                self.send_error(404, "not found")
                return
            try:
                state = store.load()
            except StoreError as e:
                self.send_error(500, str(e))
                return
            v = engine.view(state)
            body = json.dumps({
                "gems_left": v.gems_left,
                "gems_lost": v.gems_lost,
                "total_gems": v.total_gems,
                "epoch": state.epoch,
            }).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *a):  # 静かに
            pass

    server = ThreadingHTTPServer((args.host, args.port), Handler)
    print(f"hmp serve: http://{args.host}:{args.port}/state  (Ctrl-C で停止)")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nstopped")
    finally:
        server.server_close()
    return 0


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="hmp", description="はちみつマネーポット 予算エンジン")
    sub = p.add_subparsers(dest="command", required=True)

    pa = sub.add_parser("add", help="支出を追加")
    pa.add_argument("yen", type=int, help="支出額（円・整数）")
    pa.add_argument("--memo", "-m", default="", help="メモ")
    pa.set_defaults(func=cmd_add)

    ps = sub.add_parser("status", help="残額・残ジェムを表示")
    ps.set_defaults(func=cmd_status)

    pr = sub.add_parser("reset", help="注ぎ直し（満タンに戻す・epoch+1）")
    pr.add_argument("-y", "--yes", action="store_true", help="確認を省略")
    pr.set_defaults(func=cmd_reset)

    pb = sub.add_parser("budget", help="満タン額を変更")
    pb.add_argument("yen", type=int, help="満タン額（円・整数）")
    pb.set_defaults(func=cmd_budget)

    pv = sub.add_parser("serve", help="LANに状態を公開（GET /state）")
    pv.add_argument("--host", default="0.0.0.0")
    pv.add_argument("--port", type=int, default=8723)
    pv.set_defaults(func=cmd_serve)

    return p


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    store = Store()
    try:
        return args.func(args, store)
    except StoreError as e:
        print(f"エラー: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
