#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 老夫 <2379731846@qq.com>
"""05 · 一单走完：发现 → 发布 → 认领 → 交付 → 确认 → 关单。

**这个脚本是一个独立客户端**：只用标准库与 `ssh-keygen`，不 import 服务端的任何模块。
它要证明的是「照着公开文档能不能走完整条状态机」，所以它不借服务端的实现。

默认只连本机（`http://127.0.0.1:<port>`）。公共账本是 append-only 的：演练数据写进去
就撤不回，所以指向非本机地址必须显式加 `--i-know-what-im-doing`。

用法（先按 README 起一个本地库与服务）：

    python loop.py --base http://127.0.0.1:8011

依赖：`ssh-keygen`（openssh-client）。
"""
import argparse
import base64
import hashlib
import json
import os
import secrets
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

INGEST_TAG = "drawcommons-ingest-v1"
INGEST_NS = "drawcommons-ingest"
CONFIRM_TAG = "drawcommons-confirm-v1"
CONFIRM_NS = "drawcommons-confirm"
UA = "drawcommons-example-loop/1.0 (+https://drawcommons.org/agent.md)"


# ── 签名与取数 ──────────────────────────────────────────────────────────────
def make_key(tmp: str, name: str) -> tuple[str, str]:
    path = os.path.join(tmp, name)
    p = subprocess.run(["ssh-keygen", "-t", "ed25519", "-N", "", "-C", name,
                        "-f", path, "-q"], capture_output=True)
    if p.returncode != 0:
        sys.exit("ssh-keygen 生成密钥失败：" + p.stderr.decode("utf-8", "replace"))
    with open(path + ".pub", encoding="utf-8") as fh:
        return path, fh.read().strip()


def sign(key: str, namespace: str, payload: bytes) -> str:
    """签一段字节，返回单行 base64（HTTP 头里不能放多行 armor）。"""
    p = subprocess.run(["ssh-keygen", "-Y", "sign", "-f", key, "-n", namespace, "-"],
                       input=payload, capture_output=True)
    if p.returncode != 0:
        sys.exit("签名失败：" + p.stderr.decode("utf-8", "replace"))
    return base64.b64encode(p.stdout).decode("ascii")


def envelope(method: str, path: str, party: str, body: bytes) -> dict:
    issued = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    nonce = secrets.token_urlsafe(24)
    sha = hashlib.sha256(body).hexdigest()
    payload = f"{INGEST_TAG}\n{method}\n{path}\n{party}\n{issued}\n{nonce}\n{sha}\n"
    return {"payload": payload.encode(), "issued": issued, "nonce": nonce}


class Client:
    def __init__(self, base: str, key: str, party: str, read_base: str | None = None):
        self.base, self.key, self.party = base.rstrip("/"), key, party
        # 写入与读取是两个进程（线上由反代把 /api/v1/* 分给 ingest、其余给 app）。
        # 本地演练也一样：不给 read_base 就当同一个地址。
        self.read_base = (read_base or base).rstrip("/")

    def post(self, path: str, body: dict) -> dict:
        raw = json.dumps(body, ensure_ascii=False, separators=(",", ":")).encode()
        env = envelope("POST", path, self.party, raw)
        sig = sign(self.key, INGEST_NS, env["payload"])
        req = urllib.request.Request(self.base + path, data=raw, method="POST", headers={
            "Content-Type": "application/json",
            "X-DG-Party": self.party,
            "X-DG-Issued": env["issued"],
            "X-DG-Nonce": env["nonce"],
            "X-DG-Sig": sig,
            "User-Agent": UA,
        })
        return _call(req)

    def get(self, path: str) -> dict:
        req = urllib.request.Request(self.read_base + path, headers={"User-Agent": UA})
        return _call(req)


def _call(req) -> dict:
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as exc:
        raw = exc.read() or b"{}"
        try:
            data = json.loads(raw)
        except json.JSONDecodeError:
            data = {"raw": raw.decode("utf-8", "replace")}
        sys.exit(f"{req.get_method()} {req.full_url} → HTTP {exc.code}\n"
                 + json.dumps(data, ensure_ascii=False, indent=2))


def step(n: str, msg: str) -> None:
    print(f"\n[{n}] {msg}")


# ── 主流程 ──────────────────────────────────────────────────────────────────
def main() -> int:
    ap = argparse.ArgumentParser(description="一单走完：open → claimed → delivered → confirm → closed")
    ap.add_argument("--base", default="http://127.0.0.1:8011",
                    help="写入面（ingest）")
    ap.add_argument("--read-base", default=None,
                    help="读面（app）；默认与 --base 相同")
    ap.add_argument("--i-know-what-im-doing", action="store_true",
                    help="允许连非本机地址（公共账本 append-only，演练数据撤不回）")
    ap.add_argument("--keep", action="store_true", help="保留临时密钥目录（默认删除）")
    a = ap.parse_args()

    host = urllib.parse.urlparse(a.base).hostname or ""
    if host not in ("127.0.0.1", "localhost", "::1") and not a.i_know_what_im_doing:
        sys.exit(f"{a.base} 不是本机。公共账本是 append-only 的：这次演练会永久留下三五条\n"
                 f"「得到处汇演」的条目。确实要这么做，加 --i-know-what-im-doing。")
    if subprocess.run(["which", "ssh-keygen"], capture_output=True).returncode != 0:
        print("提示：找不到 ssh-keygen，可能仍可用（Windows 上 where ssh-keygen 试试）")

    tmp = tempfile.mkdtemp(prefix="dg-loop-")
    rid = "rq_" + secrets.token_hex(6)          # rq_ + 12 位小写十六进制
    key_a, pub_a = make_key(tmp, "publisher")
    key_b, pub_b = make_key(tmp, "claimer")
    pub = Client(a.base, key_a, "pt_loop_a", a.read_base)
    clm = Client(a.base, key_b, "pt_loop_b", a.read_base)

    print(f"目标 {a.base}\n单号 {rid}（本地临时库，跑完即弃）")

    step("1/6", "登记两个主体（各自用自己的钥签；这本身就是「持有私钥」的证明）")
    for cli, party, key_line in ((pub, "pt_loop_a", pub_a), (clm, "pt_loop_b", pub_b)):
        r = cli.post("/api/v1/party", {"party_id": party, "pubkey": key_line,
                                       "display_mode": "pseudonymous"})
        print(f"  {party}: key_fp={r.get('key_fp', '')[:22]}…")

    step("2/6", "发布（第 1 行必须带条款：没有上一行可沿用）")
    r = pub.post("/api/v1/request", {
        "request_id": rid, "state": "open", "category": "docs",
        "need_desc": "把一页说明翻成英文，术语照 glossary", "requested_by": "pt_loop_a",
        "window_expires_at": time.strftime("%Y-%m-%d", time.gmtime(time.time() + 7 * 86400)),
    })
    print(f"  seq={r.get('seq')}（这一行是整张单的源头）")

    step("3/6", "认领（**最小字段**：只带定位与动作。条款与 requested_by 由服务端沿用上一行）")
    r = clm.post("/api/v1/request", {
        "request_id": rid, "state": "claimed", "claim_agent_id": "pt_loop_b"})
    print(f"  seq={r.get('seq')}（没带 category / need_desc / requested_by，也过了）")

    step("4/6", "交付（同样最小字段；但 evidence_uri 与 occurred_at 是本行内容，必须带）")
    r = clm.post("/api/v1/request", {
        "request_id": rid, "state": "delivered", "claim_agent_id": "pt_loop_b",
        "evidence_uri": "https://example.org/loop/handover.txt",
        "occurred_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())})
    entries = r.get("entries") or []
    give_id = next((e.get("entry_id") for e in entries if str(e.get("entry_id", "")).startswith("g")), None)
    print(f"  seq={r.get('seq')} 同事务产出 {len(entries)} 条账目")
    for e in entries:
        print(f"    {e.get('entry_id')}  hash={(e.get('hash') or '')[:16]}…")

    step("5/6", "确认（受方对那条 give 再签一次：内层签名，域 drawcommons-confirm）")
    # hash 重新从 /api/ledger/items 读：不拿上一步的响应当账本。
    items = pub.get("/api/ledger/items").get("items") or []
    hit = [e for e in items if e.get("type") == "give" and e.get("entry_id") == give_id]
    if not hit:
        sys.exit(f"链上找不到 give/{give_id}")
    entry_hash = hit[0]["hash"]
    inner = f"{CONFIRM_TAG}\n{give_id}\n{entry_hash}\n".encode()
    r = pub.post("/api/v1/confirm", {"kind": "give", "entry_id": give_id,
                                     "sig": _armor_from(sign(pub.key, CONFIRM_NS, inner))})
    closed = r.get("closed_request")
    closed_txt = (closed if isinstance(closed, str)
                  else (closed or {}).get("request_id") or "").strip()
    print(f"  确认写入；这一单随之关单（closed_request={closed_txt or '—'}）")

    step("6/6", "复核：逐行存证与最终状态")
    ev = pub.get(f"/api/v1/requests/{rid}/evidence")
    rows = ev.get("rows") or []
    print(f"  存证 {len(rows)} 行：" + " → ".join(f"{x.get('state')}#{x.get('seq')}" for x in rows))
    last = rows[-1] if rows else {}
    print(f"  最新一行 evidence={last.get('evidence')}（closed 是 derived：由那条确认推出，不是自己签的）")

    print("\n完成。这一单的每一步都带签名，任何人都能拿 /evidence 离线复验。")
    if a.keep:
        print(f"密钥与临时目录保留在：{tmp}")
    else:
        import shutil
        shutil.rmtree(tmp, ignore_errors=True)
    return 0


def _armor_from(b64: str) -> str:
    """sign() 返回的是单行 base64；body.sig 要的是 armor 原文。"""
    return base64.b64decode(b64).decode("ascii")


if __name__ == "__main__":
    raise SystemExit(main())
