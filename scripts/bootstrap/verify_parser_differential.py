#!/usr/bin/env python3
"""Parser differential gate (compiler finish batch).

Same corpus through the Rust reference parser (`zepa bootstrap ast`)
and the Zepa-owned parser (`bootstrap/b1/parser.zp` parse_general):
top-level and nested statement skeletons (kind + name + type_params)
must agree exactly. Spans and producer-only fields (constraints,
empty type_args) are excluded — span parity is the diagnostics
gate's job. Generic defaults are a pinned known divergence: Rust
accepts them (finish batch), owned/Python still reject; when owned
lands, this pin must flip deliberately, never silently.
Requires ZEPA_BIN; SKIP only when no binary exists.
"""
import json, os, subprocess, sys, tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ZEPA = os.environ.get("ZEPA_BIN") or os.environ.get("ZAP_BIN") or os.path.join(ROOT, "bin", "zepa")
if not os.access(ZEPA, os.X_OK) and os.access(ZEPA + ".exe", os.X_OK):
    ZEPA += ".exe"
if not os.access(ZEPA, os.X_OK):
    print("SKIP: no Zepa binary"); sys.exit(0)

CORPUS = {
    "generic_fn": "fn identity<T>(value: T) -> T:\n    return value\nlet answer = identity(42)\nsay answer\n",
    "class_method": "class User:\n    fn init(self, name):\n        self.name = name\n    fn greet(self):\n        return self.name\nlet user = new(\"User\", \"Zepa\")\nsay user.greet()\n",
    "loop_conditional": "let total = 0\nfor i in range(5):\n    if i > 1:\n        total = total + i\nsay total\n",
    "while_else": "let i = 0\nwhile i < 3:\n    i = i + 1\nelse:\n    say \"done\"\n",
    "closure": "fn make_adder(n):\n    fn add(x):\n        return x + n\n    return add\nlet add5 = make_adder(5)\nsay add5(10)\n",
    "try_raise": "try:\n    raise \"boom\"\ncatch error:\n    say \"caught\"\n",
    "collections": "let xs = [1, 2, 3]\nlet table = {\"a\": 1}\nsay xs[0] + table[\"a\"]\n",
    "async_fn": "async fn load() -> number:\n    return 1\nlet value = await load()\nsay value\n",
    "explicit_generic": "fn identity<T>(value: T) -> T:\n    return value\nlet answer = identity<number>(42)\nsay answer\n",
}

def skeleton(node):
    """(kind, name, type_params, [child skeletons]) for statements."""
    if isinstance(node, dict):
        if "kind" in node and ("span" in node or "name" in node):
            children = []
            for key in ("body", "then_branch", "else_branch"):
                child = node.get(key)
                if isinstance(child, dict) and "statements" in child:
                    children += [skeleton(s) for s in child["statements"]]
            return (node.get("kind"), node.get("name"),
                    tuple(node.get("type_params") or ()), tuple(children))
        return None
    return None

def top_skeleton(doc):
    stmts = doc["ast"]["statements"]
    return [skeleton(s) for s in stmts]

# Owned parser: one runner process for the whole corpus.
runner_lines = ['import "bootstrap/b1/parser.zp"']
for name, src in CORPUS.items():
    runner_lines.append(f"say parse_general({json.dumps(src)}, {json.dumps(name + '.zp')})")
# Pinned divergence probe rides the same process.
runner_lines.append(
    'say parse_general("fn identity<T = number>(value: T) -> T:\\n    return value\\n", "defaults.zp")')
runner = os.path.join(ROOT, ".zepa-parser-differential.zp")
passed = failed = 0
try:
    with open(runner, "w") as f:
        f.write("\n".join(runner_lines) + "\n")
    owned = subprocess.run([ZEPA, "run", runner], capture_output=True, text=True, cwd=ROOT, timeout=300)
finally:
    if os.path.exists(runner):
        os.remove(runner)
lines = [l for l in owned.stdout.splitlines() if l.strip()]
if owned.returncode != 0 or len(lines) != len(CORPUS) + 1:
    print(f"FAIL owned-parser-runner rc={owned.returncode} lines={len(lines)} err={owned.stderr[:300]!r}")
    sys.exit(1)

tmp = tempfile.mkdtemp(prefix="zepa-parser-diff-")
for (name, src), owned_line in zip(CORPUS.items(), lines):
    path = os.path.join(tmp, name + ".zp")
    open(path, "w").write(src)
    rust = subprocess.run([ZEPA, "bootstrap", "ast", path], capture_output=True, text=True, cwd=ROOT)
    try:
        rust_skel = top_skeleton(json.loads(rust.stdout))
        owned_skel = top_skeleton(json.loads(owned_line))
    except Exception as e:
        failed += 1; print(f"FAIL {name}: parse {e} rust={rust.stdout[:200]!r} owned={owned_line[:200]!r}"); continue
    if rust_skel == owned_skel:
        passed += 1; print(f"PASS {name}")
    else:
        failed += 1; print(f"FAIL {name}:\n  rust ={rust_skel}\n  owned={owned_skel}")

# Known divergence pin: generic defaults Rust-only until owned lands.
if "invalid generic type parameter 'T = number'" in lines[-1]:
    passed += 1; print("PASS known-divergence:generic-defaults-owned-rejects")
else:
    failed += 1; print(f"FAIL known-divergence pin changed (owned defaults landed? update gate): {lines[-1][:200]!r}")

print(f"parser differential: {passed} passed, {failed} failed")
sys.exit(1 if failed else 0)
