#!/usr/bin/env bash
# M5: seed `build <file.zp> [--emit-c <out.c>] [-o <exe>]
# [--cc <compiler>] [--emit-only]` emits C through the Zepa-owned
# bootstrap/b4/c_backend.zp imported by the seed chain
# (seed_entry.zp) and links it by invoking cc through process_run
# (direct exec, no shell, 10s cap). `--emit-c` alone stays
# emit-only (first-batch form); bare build and -o link. Declared
# divergences (no ZEPA_CC env, no MSVC/vcvars, no reproducibility
# normalization) are pinned in seed_entry.zp comments;
# self_hosted stays false (seed_self_build_gate.sh). This gate
# also pins the shared return dispatch ported from the Python
# backend: one zepa_return_dispatch switch whose cases exist only at
# user call sites, never one switch per return over every
# instruction (the seed subject would emit ~22M case lines).
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"
ZEPA_BIN="${ZEPA_BIN:-${ZAP_BIN:-bin/zepa}}"
if [ ! -x "$ZEPA_BIN" ] && [ -x "$ZEPA_BIN.exe" ]; then
    ZEPA_BIN="$ZEPA_BIN.exe"
fi
if [ ! -x "$ZEPA_BIN" ] && [ -x native/target/debug/zepa ]; then
    ZEPA_BIN=native/target/debug/zepa
fi
if [ ! -x "$ZEPA_BIN" ]; then
    echo "SKIP: No Zepa binary available for seed build emit-C gate"
    exit 0
fi
grep -Fq 'import "bootstrap/b4/c_backend.zp"' bootstrap/b4/seed_entry.zp \
    || { echo "FAIL: c_backend.zp not imported by seed chain"; exit 1; }
grep -Fq 'command == "build"' bootstrap/b4/seed_entry.zp \
    || { echo "FAIL: seed build command missing"; exit 1; }
grep -Fq 'self_hosted = false' bootstrap/contracts/VERSIONS.toml \
    || grep -Fq 'self_hosted=false' bootstrap/contracts/VERSIONS.toml \
    || { echo "FAIL: self_hosted must stay false"; exit 1; }
export ZEPA_BIN
PYTHON_BIN="${PYTHON_BIN:-python3}"
command -v "$PYTHON_BIN" >/dev/null 2>&1 || PYTHON_BIN=python
"$PYTHON_BIN" - <<'PYEOF'
import json, os, re, shutil, subprocess, tempfile
from pathlib import Path
ROOT = Path.cwd()
ZEPA = os.environ["ZEPA_BIN"]
cc = shutil.which("cc") or shutil.which("gcc") or shutil.which("clang")
assert cc, "no system C compiler"

many = "".join(f"fn f{i}(x):\n    return x + {i}\n" for i in range(30))
many += "let total = 0\n" + "".join(f"total = total + f{i}(1)\n" for i in range(30))
many += "say total\n"
# (name, source, expected stdout, expected dispatch cases = user call sites)
FIXTURES = [
    ("hello", 'fn double(x):\n    return x * 2\nsay double(21)\n', "42\n", 1),
    ("explicit_none", 'fn noop():\n    return none\nnoop()\nsay "done"\n', "done\n", 1),
    # M5 lowering-gap fixes: fall-off-end and bare return plain fns
    # (previously fell through / loaded variable `return`), and a
    # class program (class_def/field_*/method_call emission).
    ("falloff", 'fn noop():\n    say "in"\nnoop()\nsay "done"\n', "in\ndone\n", 1),
    ("bare_return", 'fn early():\n    return\n    say "never"\nearly()\nsay "after"\n', "after\n", 1),
    ("class_point",
     'class Point:\n    let x = 0\n    fn __init__(self, x):\n        self.x = x\n'
     '    fn get(self):\n        return self.x\n'
     'let p = Point(7)\nsay p.x\nsay p.get()\n', "7\n7\n", 2),
    ("many_returns", many, f"{sum(1 + i for i in range(30))}\n", 30),
    ("nested_calls",
     'fn inner(x):\n    return x + 1\nfn outer(x):\n    return inner(x) * 10\nsay outer(4)\n',
     "50\n", 2),
]
CALLS = []
for name, source, _out, _cases in FIXTURES:
    (ROOT / f".zepa-seed-build-{name}.zp").write_text(source, encoding="utf-8")
    CALLS.append(["build", f".zepa-seed-build-{name}.zp", "--emit-c", f".zepa-seed-build-{name}.c"])
(ROOT / ".zepa-seed-build-bad.zp").write_text("let = =\n", encoding="utf-8")
(ROOT / ".zepa-seed-build-db.zp").write_text(
    'let db = db_open(":memory:")\nsay "db-ok"\n', encoding="utf-8")
CALLS += [["build", ".zepa-seed-build-absent.zp"], ["build"],
          ["build", ".zepa-seed-build-bad.zp", "--emit-c", ".zepa-seed-build-bad.c"],
          ["--help"],
          ["build", ".zepa-seed-build-hello.zp", "-o", ".zepa-seed-build-hello-exe"],
          ["build", ".zepa-seed-build-hello.zp"],
          ["build", ".zepa-seed-build-hello.zp", "--cc", "zepa-no-such-cc-xyz",
           "-o", ".zepa-seed-build-never-exe"],
          ["build", ".zepa-seed-build-hello.zp", "--cc", "cl.exe",
           "-o", ".zepa-seed-build-never-exe"],
          ["build", ".zepa-seed-build-db.zp", "-o", ".zepa-seed-build-db-exe"]]
# One zepa process for every dispatch: importing the seed chain is
# the expensive part, the dispatches themselves are not.
driver = ROOT / ".zepa-seed-build-driver.zp"
driver.write_text('import "bootstrap/b4/seed_entry.zp"\n' + "".join(
    f"say json(seed_dispatch({json.dumps(args)}))\n" for args in CALLS), encoding="utf-8")
try:
    r = subprocess.run([ZEPA, "run", str(driver)], cwd=str(ROOT),
                       capture_output=True, text=True, timeout=900)
finally:
    driver.unlink(missing_ok=True)
assert r.returncode == 0, f"driver failed: {r.stdout} {r.stderr}"
results = [json.loads(line) for line in r.stdout.strip().splitlines()]
assert len(results) == len(CALLS), f"{len(results)} results != {len(CALLS)} calls"

try:
    for (name, _source, want_out, want_cases), result in zip(FIXTURES, results):
        assert result["exit_code"] == 0, f"{name}: {result}"
        assert any("emitted C:" in line for line in result["lines"]), result
        assert any("native link skipped (emit-only)" in line for line in result["lines"]), result
        c_path = ROOT / f".zepa-seed-build-{name}.c"
        c_text = c_path.read_text(encoding="utf-8")
        assert c_text.count("switch (zepa_return_target)") == 1, name
        cases = re.findall(r"case (\d+): goto zepa_label_(\d+);", c_text)
        assert all(a == b for a, b in cases), f"{name}: case/label mismatch {cases}"
        assert len(cases) == want_cases, \
            f"{name}: {len(cases)} dispatch cases != {want_cases} user call sites"
        with tempfile.TemporaryDirectory(prefix="zepa-seed-build-") as td:
            exe = Path(td) / "prog"
            r = subprocess.run([cc, str(c_path), "-o", str(exe), "-lm", "-lsqlite3"],
                               capture_output=True, text=True, timeout=300)
            if r.returncode != 0:  # sqlite may be absent; fixtures need no db
                r = subprocess.run([cc, str(c_path), "-o", str(exe), "-lm"],
                                   capture_output=True, text=True, timeout=300)
            assert r.returncode == 0, f"{name}: cc failed {r.stderr}"
            r = subprocess.run([str(exe)], capture_output=True, text=True, timeout=60)
            assert r.returncode == 0, f"{name}: exit {r.returncode} {r.stderr}"
            assert r.stdout.replace("\r\n", "\n") == want_out, \
                f"{name}: {r.stdout!r} != {want_out!r}"
        print(f"PASS seed-build/{name} ({len(cases)} dispatch cases)")
    (missing, usage, bad, help_result, linked, bare, bad_cc, msvc,
     db_linked) = results[len(FIXTURES):]
    assert missing["exit_code"] == 1 and "file_not_found" in missing["lines"][0], missing
    print("PASS seed-build/missing_file")
    assert usage["exit_code"] == 2 and "build requires" in usage["lines"][0], usage
    print("PASS seed-build/usage")
    assert bad["exit_code"] == 1 and "syntax_error" in bad["lines"][0], bad
    assert not (ROOT / ".zepa-seed-build-bad.c").exists()
    print("PASS seed-build/syntax_error")
    assert "zepa build <file.zp>" in help_result["lines"][0], help_result
    assert "-o <exe>" in help_result["lines"][0], help_result
    print("PASS seed-build/help_lists_build")
    # Link path: seed build itself invoked cc via process_run.
    assert linked["exit_code"] == 0, linked
    assert any(line.startswith("linked: .zepa-seed-build-hello-exe")
               for line in linked["lines"]), linked
    exe = ROOT / ".zepa-seed-build-hello-exe"
    if not exe.exists() and (ROOT / ".zepa-seed-build-hello-exe.exe").exists():
        exe = ROOT / ".zepa-seed-build-hello-exe.exe"
    r = subprocess.run([str(exe)], capture_output=True, text=True, timeout=60)
    assert r.returncode == 0 and r.stdout.replace("\r\n", "\n") == "42\n", r
    print("PASS seed-build/link_via_process_run")
    assert bare["exit_code"] == 0, bare
    assert any(line.startswith("linked: .zepa-seed-build-hello (")
               for line in bare["lines"]), bare
    print("PASS seed-build/bare_build_links_default")
    assert bad_cc["exit_code"] == 1, bad_cc
    assert any("cc_start_failed" in line for line in bad_cc["lines"]), bad_cc
    print("PASS seed-build/cc_start_failed")
    assert msvc["exit_code"] == 2, msvc
    assert any("cc_unsupported_msvc" in line for line in msvc["lines"]), msvc
    print("PASS seed-build/msvc_rejected_declared")
    assert db_linked["exit_code"] == 0, db_linked
    assert any(line.startswith("linked: .zepa-seed-build-db-exe")
               for line in db_linked["lines"]), db_linked
    db_exe = ROOT / ".zepa-seed-build-db-exe"
    if not db_exe.exists() and (ROOT / ".zepa-seed-build-db-exe.exe").exists():
        db_exe = ROOT / ".zepa-seed-build-db-exe.exe"
    r = subprocess.run([str(db_exe)], capture_output=True, text=True, timeout=60)
    assert r.returncode == 0 and r.stdout.replace("\r\n", "\n") == "db-ok\n", r
    print("PASS seed-build/sqlite_link_marker")
finally:
    for name, _s, _o, _c in FIXTURES:
        (ROOT / f".zepa-seed-build-{name}.zp").unlink(missing_ok=True)
        (ROOT / f".zepa-seed-build-{name}.c").unlink(missing_ok=True)
    (ROOT / ".zepa-seed-build-bad.zp").unlink(missing_ok=True)
    (ROOT / ".zepa-seed-build-bad.c").unlink(missing_ok=True)
    for extra in (".zepa-seed-build-hello-exe", ".zepa-seed-build-hello-exe.exe",
                  ".zepa-seed-build-hello", ".zepa-seed-build-hello.exe",
                  ".zepa-seed-build-db.zp", ".zepa-seed-build-db.c",
                  ".zepa-seed-build-db-exe", ".zepa-seed-build-db-exe.exe",
                  ".zepa-seed-build-never-exe"):
        (ROOT / extra).unlink(missing_ok=True)
PYEOF
echo "PASS: seed build emit-C + cc link via process_run (emit-only form kept, shared return dispatch)"
