#!/usr/bin/env python3
"""Diagnostics JSON schema freeze gate (compiler finish batch).

Validates live `zepa check/test/fmt/lint/doctor --json` envelopes
(ok, failure, and usage-error forms) against the frozen
schema_version 1 schemas in docs/schemas/. Stdlib only: implements
the JSON-Schema subset those files use (required, type, const, enum,
pattern, minimum, minLength, items, local $ref). A schema edit that
renames/removes a v1 field, or a CLI change that breaks the frozen
shape, fails here instead of silently breaking machine consumers.
Requires ZEPA_BIN (or a default binary); SKIP only when none exists.
"""
import json, os, re, subprocess, sys, tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ZEPA = os.environ.get("ZEPA_BIN") or os.environ.get("ZAP_BIN") or os.path.join(ROOT, "bin", "zepa")
if not os.access(ZEPA, os.X_OK) and os.access(ZEPA + ".exe", os.X_OK):
    ZEPA += ".exe"
if not os.access(ZEPA, os.X_OK):
    print("SKIP: no Zepa binary"); sys.exit(0)

SCHEMAS = {}
for name in os.listdir(os.path.join(ROOT, "docs", "schemas")):
    if name.endswith(".schema.json"):
        with open(os.path.join(ROOT, "docs", "schemas", name)) as f:
            SCHEMAS[name] = json.load(f)

def check(value, schema, path, errors):
    ref = schema.get("$ref")
    if ref:
        return check(value, SCHEMAS[ref], path, errors)
    if "const" in schema and value != schema["const"]:
        errors.append(f"{path}: const {schema['const']!r} != {value!r}")
    if "enum" in schema and value not in schema["enum"]:
        errors.append(f"{path}: {value!r} not in enum {schema['enum']}")
    types = schema.get("type")
    if types:
        types = [types] if isinstance(types, str) else types
        ok = any(
            (t == "object" and isinstance(value, dict))
            or (t == "array" and isinstance(value, list))
            or (t == "string" and isinstance(value, str))
            or (t == "boolean" and isinstance(value, bool))
            or (t == "integer" and isinstance(value, int) and not isinstance(value, bool))
            or (t == "null" and value is None)
            for t in types)
        if not ok:
            errors.append(f"{path}: type {types} != {type(value).__name__} {value!r}")
            return
    if isinstance(value, dict):
        for key in schema.get("required", []):
            if key not in value:
                errors.append(f"{path}: missing required '{key}'")
        for key, sub in schema.get("properties", {}).items():
            if key in value:
                check(value[key], sub, f"{path}.{key}", errors)
    if isinstance(value, list) and "items" in schema:
        for i, item in enumerate(value):
            check(item, schema["items"], f"{path}[{i}]", errors)
    if isinstance(value, str):
        if "pattern" in schema and not re.search(schema["pattern"], value):
            errors.append(f"{path}: {value!r} !~ {schema['pattern']}")
        if len(value) < schema.get("minLength", 0):
            errors.append(f"{path}: shorter than minLength")
    if isinstance(value, int) and not isinstance(value, bool):
        if value < schema.get("minimum", value):
            errors.append(f"{path}: below minimum")

passed = failed = 0
def run_case(name, args, schema_name, expect_rc):
    global passed, failed
    p = subprocess.run([ZEPA] + args, capture_output=True, text=True, cwd=ROOT)
    try:
        doc = json.loads(p.stdout)
    except Exception as e:
        failed += 1; print(f"FAIL {name}: not JSON ({e}) out={p.stdout[:200]!r} err={p.stderr[:200]!r}"); return
    errors = []
    check(doc, SCHEMAS[schema_name], "$", errors)
    if p.returncode != expect_rc:
        errors.append(f"exit {p.returncode} != {expect_rc}")
    if doc.get("ok") is not (expect_rc == 0):
        errors.append(f"ok={doc.get('ok')} disagrees with exit {p.returncode}")
    if errors:
        failed += 1; print(f"FAIL {name}: {'; '.join(errors)}")
    else:
        passed += 1; print(f"PASS {name}")

tmp = tempfile.mkdtemp(prefix="zepa-schema-")
good = os.path.join(tmp, "good.zp"); open(good, "w").write("let value: number = 1\nsay value\n")
bad = os.path.join(tmp, "bad.zp"); open(bad, "w").write('let value: number = "two"\n')
proj = os.path.join(tmp, "proj"); os.makedirs(proj)
open(os.path.join(proj, "zepa.toml"), "w").write('[package]\nname = "proj"\nversion = "0.1.0"\nmain = "main.zp"\n')
open(os.path.join(proj, "main.zp"), "w").write("say 1\n")
open(os.path.join(proj, "main_test.zp"), "w").write('assert(1 == 1, "one")\n')

run_case("check-ok", ["check", "--json", proj], "zepa-check.schema.json", 0)
run_case("check-type-error", ["check", "--json", bad], "zepa-check.schema.json", 1)
run_case("check-usage", ["check", "--json", "--bogus"], "zepa-check.schema.json", 2)
run_case("test-ok", ["test", proj, "--json"], "zepa-test.schema.json", 0)
empty = os.path.join(tmp, "empty"); os.makedirs(empty)
run_case("test-none", ["test", empty, "--json"], "zepa-test.schema.json", 1)
run_case("fmt-check", ["fmt", "--check", "--json", good], "zepa-fmt.schema.json", 0)
run_case("fmt-usage", ["fmt", "--json"], "zepa-fmt.schema.json", 2)
run_case("lint-ok", ["lint", "--json", good], "zepa-lint.schema.json", 0)
run_case("lint-usage", ["lint", "--json"], "zepa-lint.schema.json", 2)
run_case("doctor", ["doctor", "--json", proj], "zepa-doctor.schema.json", 0)

print(f"diagnostics schema freeze: {passed} passed, {failed} failed")
sys.exit(1 if failed else 0)
