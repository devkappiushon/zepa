#!/usr/bin/env python3
"""Diagnostics parity, strict tier (compiler finish batch).

Tightens verify_diagnostics_parity.sh (code+kind+severity+line):
here Human, JSON, and LSP must also agree on the exact message
text, and on column wherever the producers share a span source.
Two fixtures pin the known column divergence (JSON reports the
statement column 1, LSP points at the offending token) so fixing
the JSON producer flips the pin deliberately. Generic-default
diagnostics are included: the new surface must not drift.
Requires ZEPA_BIN; SKIP only when no binary exists.
"""
import json, os, subprocess, sys, tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ZEPA = os.environ.get("ZEPA_BIN") or os.environ.get("ZAP_BIN") or os.path.join(ROOT, "bin", "zepa")
if not os.access(ZEPA, os.X_OK) and os.access(ZEPA + ".exe", os.X_OK):
    ZEPA += ".exe"
if not os.access(ZEPA, os.X_OK):
    print("SKIP: no Zepa binary"); sys.exit(0)

# (name, source, column_parity) — column_parity False pins the
# known JSON-column-1 vs LSP-token-column divergence.
FIXTURES = [
    ("type_annotation_line2", 'let ok: number = 1\nlet value: number = "two"\n', False),
    ("type_unknown_signature", "fn bad(value: unknown_type) -> number:\n    return 1\n", False),
    ("syntax_missing_bracket", "let values = [1, 2\n", True),
    ("type_return_mismatch", 'fn load() -> number:\n    return "bad"\n', True),
    ("type_call_arity", "fn add(a, b):\n    return a + b\nsay add(1)\n", True),
    ("generic_default_return", 'fn wrap<T, U = text>(value: T, fallback: U = "x") -> U:\n    return 1\n', True),
    ("generic_partial_no_default",
     'fn pair<T, U>(left: T, right: U) -> T:\n    return left\nlet r = pair<number>(1, "x")\n', True),
]

lsp = subprocess.Popen([ZEPA, "lsp"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                       stderr=subprocess.PIPE, cwd=ROOT)
def send(msg):
    body = json.dumps(msg, separators=(",", ":")).encode()
    lsp.stdin.write(b"Content-Length: %d\r\n\r\n" % len(body) + body); lsp.stdin.flush()
def recv():
    headers = {}
    while True:
        line = lsp.stdout.readline()
        if not line:
            raise RuntimeError("LSP closed: " + lsp.stderr.read().decode(errors="replace"))
        if line in (b"\r\n", b"\n"):
            break
        k, v = line.decode("ascii").rstrip("\r\n").split(":", 1); headers[k.lower()] = v.strip()
    return json.loads(lsp.stdout.read(int(headers["content-length"])).decode())
send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {}}); recv()

passed = failed = 0
def report(ok, name, detail=""):
    global passed, failed
    if ok:
        passed += 1; print(f"PASS {name}")
    else:
        failed += 1; print(f"FAIL {name} {detail}")

tmp = tempfile.mkdtemp(prefix="zepa-diag-strict-")
for name, src, column_parity in FIXTURES:
    d = os.path.join(tmp, name); os.makedirs(d)
    open(os.path.join(d, "zepa.toml"), "w").write(
        f'[package]\nname = "{name}"\nversion = "0.1.0"\nmain = "main.zp"\n')
    open(os.path.join(d, "main.zp"), "w").write(src)
    human = subprocess.run([ZEPA, "check", d], capture_output=True, text=True, cwd=ROOT)
    human_text = human.stdout + human.stderr
    doc = json.loads(subprocess.run([ZEPA, "check", "--json", d],
                                     capture_output=True, text=True, cwd=ROOT).stdout)
    send({"jsonrpc": "2.0", "method": "textDocument/didOpen",
          "params": {"textDocument": {"uri": f"file:///{name}.zp", "version": 1, "text": src}}})
    items = recv()["params"]["diagnostics"]
    match = [i for i in items if i.get("code") == doc.get("code")]
    report(bool(match), f"{name}:lsp-present", f"json={doc.get('code')} lsp={[i.get('code') for i in items]}")
    if not match:
        continue
    item = match[0]
    report(item.get("message") == doc.get("message"), f"{name}:message-exact",
           f"json={doc.get('message')!r} lsp={item.get('message')!r}")
    report(doc.get("message", "") in human_text, f"{name}:human-message",
           f"human={human_text[:200]!r}")
    start = item["range"]["start"]
    report(start["line"] == doc.get("line", 0) - 1, f"{name}:line-exact",
           f"json_line={doc.get('line')} lsp_line={start['line']}")
    if column_parity:
        report(start["character"] == doc.get("column", 0) - 1, f"{name}:column-exact",
               f"json_col={doc.get('column')} lsp_char={start['character']}")
    else:
        report(doc.get("column") == 1 and start["character"] > 0,
               f"{name}:known-divergence-column",
               f"json_col={doc.get('column')} lsp_char={start['character']}")

lsp.stdin.close()
print(f"diagnostics parity strict: {passed} passed, {failed} failed")
sys.exit(1 if failed else 0)
