#!/usr/bin/env bash
# Frontend/backend parity residuals (mega-11 team B):
# - Python host span parity: call/list/map parts after the first
#   rebased to the first part's column, member span was
#   ".name"-only, grouped binary span included '('.
# - Rust AST JSON lacked `payload` on say/raise/expression
#   (owned/Python emit it; b2 typecheck reads it directly) and
#   member span length was target-only.
# - Owned parser splitters were not string-aware:
#   len("a, b") split at the comma inside the literal
#   (unknown_local downstream), "x and y" split as a binary op.
# - await/not precedence: owned/Python parsed `await y + 1` as
#   await(y + 1); Rust prefix operand is postfix-only.
# - async/visibility/export class+trait methods fell through to
#   invalid_statement (owned) / expression (Python); generic
#   defaults were only rejected for bare `fn`.
# - import explicit/alias, try catch binding, text escapes and
#   the 3.14 numeric-dot diagnostic diverged across surfaces.
# Fixture census after this batch: Rust .ast.json == Python
# .python.ast.json for all 56 parser fixtures.
# Mega-12 section 6: explicit generic static validation,
# generic-default/for-else fail-closed pins, function-local
# class scoping, typed-IR local non-leak.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"
ZEPA_BIN="${ZEPA_BIN_OVERRIDE:-${ZAP_BIN_OVERRIDE:-${ZEPA_BIN:-${ZAP_BIN:-native/target/release/zepa}}}}"
if [[ ! -x "$ZEPA_BIN" ]]; then
  if [[ -x native/target/debug/zepa ]]; then
    ZEPA_BIN=native/target/debug/zepa
  else
    printf 'frontend parity gate: no zepa binary (build native first)\n' >&2
    exit 1
  fi
fi
ZEPA_BIN="$ZEPA_BIN" python3 - <<'PYEOF'
import glob
import importlib.util
import json
import os
import subprocess
import sys
import tempfile

ROOT = os.getcwd()
BIN = os.environ["ZEPA_BIN"]
failures = 0

def check(name, ok, detail=""):
    global failures
    print(("PASS " if ok else "FAIL ") + name + ("" if ok else f": {detail}"))
    if not ok:
        failures += 1

def run_zepa(args, source=None):
    path = None
    try:
        if source is not None:
            with tempfile.NamedTemporaryFile(
                "w", suffix=".zp", dir=ROOT, delete=False
            ) as handle:
                handle.write(source)
                path = handle.name
            args = args + [os.path.basename(path)]
        return subprocess.run([BIN] + args, cwd=ROOT, capture_output=True, text=True)
    finally:
        if path:
            os.unlink(path)

# 1. Fixture census: Rust == Python for every parser fixture.
same = diff = 0
for ast_path in sorted(glob.glob("bootstrap/fixtures/parser/*.ast.json")):
    if ".python." in ast_path:
        continue
    py_path = ast_path.replace(".ast.json", ".python.ast.json")
    if not os.path.exists(py_path):
        continue
    if json.load(open(ast_path)) == json.load(open(py_path)):
        same += 1
    else:
        diff += 1
check("fixture census rust==python", diff == 0 and same >= 56, f"same={same} diff={diff}")

# 2. Rust runtime + AST shapes.
result = run_zepa(["run"], 'say len("a, b")\nsay "x and y"\n')
check("rust string comma/operator", result.returncode == 0 and result.stdout == "4\nx and y\n",
      result.stdout + result.stderr)
result = run_zepa(["bootstrap", "ast"], 'let value = obj.name\nsay value\n')
try:
    doc = json.loads(result.stdout)
    member = doc["ast"]["statements"][0]["value"]
    say = doc["ast"]["statements"][1]
    ok = member["span"]["length"] == 8 and say["payload"] == say["value"]
except Exception as error:  # noqa: BLE001
    ok, doc = False, str(error)
check("rust member span + say payload", ok, str(doc)[:300])

# 3. Owned parser probes (one runner invocation).
probes = [
    'say len("a, b")\n',
    "let x = await y + 1\nlet z = not y and w\n",
    "class C:\n    async fn m(self):\n        return 1\n    private fn n(self):\n        return 2\n",
    "async fn f<T = number>(x):\n    return x\n",
    'import app.core as core\ntry:\n    raise "oops"\ncatch error:\n    say error\nlet t = "a\\nb"\n',
]
runner = 'import "bootstrap/b1/parser.zp"\n' + "".join(
    f"say parse_general({json.dumps(src)}, \"probe.zp\")\n" for src in probes
)
result = run_zepa(["run"], runner)
out = result.stdout
check("owned string comma", result.returncode == 0 and '"value":"a, b"' in out, out[:300] + result.stderr)
check("owned await/not precedence",
      '"kind":"binary","left":{"kind":"await"' in out
      and '"kind":"binary","left":{"kind":"unary","op":"not"' in out, out[:400])
check("owned async/private methods",
      '"is_async":true,"kind":"function","name":"m"' in out
      and '"name":"n"' in out and '"visibility":"private"' in out
      and "invalid_statement" not in out, out[:400])
check("owned generic default rejected (async)",
      "invalid generic type parameter 'T = number'" in out, out[:400])
check("owned import/try/text-escape",
      '"alias":"core","explicit":true' in out
      and '"binding":"error"' in out
      and '"value":"a\\nb"' in out, out[-500:])

# 4. Python host probes.
spec = importlib.util.spec_from_file_location(
    "parser_host", os.path.join(ROOT, "host/zepa-parser-host/parser.py")
)
host = importlib.util.module_from_spec(spec)
spec.loader.exec_module(host)
expr = host._parse_expression_str("await y + 1", 1)
check("python await precedence", expr["kind"] == "binary" and expr["left"]["kind"] == "await", str(expr))
expr = host._parse_expression_str('outer(1, 2, inner(3))', 1)
cols = [a["value"]["span"]["column"] for a in expr["args"]]
check("python call arg span columns", cols == [7, 10, 13], str(cols))
ast_text = host.parse_ast(probes[2], "probe.zp")
check("python async/private methods",
      '"is_async":true' in ast_text and '"visibility":"private"' in ast_text, ast_text[:300])
diag = host.parse_ast("let ratio = 3.14\n", "probe.zp")
check("python numeric-dot diagnostic",
      "expected member name after '.', got Number(14)" in diag, diag[:300])

# 5. Seed source-level db (string SQL with commas/parens).
runner = (
    'import "bootstrap/b4/runner_entry.zp"\n'
    "say json(runner_run_source(%s))\n"
) % json.dumps(
    'let db = db_open(":memory:")\n'
    'let c = db_exec(db, "CREATE TABLE tasks (id INTEGER PRIMARY KEY, title TEXT)", [])\n'
    'say c["changes"]\n'
)
result = run_zepa(["run"], runner)
check("seed source db_exec SQL string",
      result.returncode == 0 and '"output":[0]' in result.stdout,
      result.stdout[:300] + result.stderr)

# 6. Mega-12: explicit generic args statically validated,
# generic defaults accepted by Rust (owned pinned divergent), for/else fail closed,
# function-local class scoped, typed-IR locals do not leak.
def check_source(name, source, ok_when, needle=""):
    result = run_zepa(["check", "--json"], source)
    text = result.stdout + result.stderr
    ok = (result.returncode == 0) if ok_when == "pass" else (result.returncode != 0 and needle in text)
    check(name, ok, text[:300])

check_source("explicit generic valid",
             "fn identity<T>(value: T) -> T:\n    return value\nlet r: number = identity<number>(42)\n", "pass")
check_source("explicit generic conflict",
             open("bootstrap/fixtures/typecheck/explicit_generic_conflict.zp").read(),
             "fail", "expects text, got number")
check_source("explicit generic arity",
             open("bootstrap/fixtures/typecheck/explicit_generic_arity.zp").read(),
             "fail", "expects 2 type arguments, got 1")
check_source("explicit generic non-generic",
             open("bootstrap/fixtures/typecheck/explicit_generic_non_generic.zp").read(),
             "fail", "expects 0 type arguments, got 1")
# Generic defaults: Rust static checker accepts (finish batch);
# owned parser rejection is pinned separately above until it lands.
check_source("generic default valid",
             open("bootstrap/fixtures/typecheck/generic_default_valid.zp").read(),
             "pass")
check_source("generic default non-trailing",
             open("bootstrap/fixtures/typecheck/generic_default_non_trailing.zp").read(),
             "fail", "without a default follows a parameter with a default")
check_source("generic default later reference",
             open("bootstrap/fixtures/typecheck/generic_default_later_reference.zp").read(),
             "fail", "invalid generic type parameter default")
check_source("for/else deferred",
             open("bootstrap/fixtures/typecheck/for_else_deferred.zp").read(),
             "fail", "for/else is not supported yet")
result = run_zepa(["run"],
                  "fn make(seed):\n    class Local:\n        public let value = seed\n        fn get(self):\n            return self.value\n    let local = new(\"Local\")\n    say local.get()\n    return local\nlet a = make(41)\nlet b = make(99)\nsay a.value\nsay b.value\n")
check("function-local class scoped capture",
      result.returncode == 0 and result.stdout == "41\n99\n41\n99\n",
      result.stdout + result.stderr)
result = run_zepa(["bootstrap", "typed-ir"],
                  "fn make() -> number:\n    class Local:\n        let item: text = \"x\"\n    let inside = new(\"Local\")\n    return 1\nlet leaked = new(\"Local\")\n")
check("typed-ir local class does not leak",
      result.returncode == 0 and '"inferred_type":"Local"' in result.stdout
      and '"inferred_type":"unknown"' in result.stdout,
      result.stdout[:300] + result.stderr)

if failures:
    print(f"frontend parity gate: {failures} failure(s)")
    sys.exit(1)
print("frontend parity gate passed (generic defaults: Rust-only, owned divergence pinned)")
PYEOF
