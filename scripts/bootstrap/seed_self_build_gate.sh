#!/usr/bin/env bash
# Self-host roadmap M5: seed self-build gate (PREPARED, NOT PASSING).
#
# The real self-hosting test is: the seed binary compiles the seed
# program (bootstrap/b4/seed_main.zp import chain) to C, invokes a C
# compiler, and the resulting binary passes the same seed CLI gates
# (verify_b4_seed_cli_m2_m4.sh + B4 evidence) with no Python and no
# Rust in the loop. That is not achievable today, so this gate
# reports BLOCKED with the concrete missing pieces instead of
# faking a pass. self_hosted stays false until every step below is
# green on 3 platforms. Not CI-wired; exit 3 = blocked (distinct
# from 1 = regression) so a future wiring cannot silently pass.
#
# Integrated M5 A+B+C+D (2026-12-29): dynamic runtime, list_dir manifest63, seed build cc, lowering class/falloff opcode77. Remaining: process_run deadline, seed2 acceptance, seed3 fixpoint, 3-platform. self_hosted=false.
#  Done since mega-9: C db_* sqlite linkage (mega-10 gate 38),
#  guest assert(cond[, message]) in both C emitters (mega-12,
#  scripts/bootstrap/verify_b4_c_backend_assert.sh), and
#  process_run(command, [args][, timeout_ms]) -- direct exec, no
#  shell, capability-gated, configurable deadline (timeout_ms arg
#  > ZEPA_PROCESS_TIMEOUT_MS env > 10000 ms default, cap
#  3600000 ms), 1MiB/UTF-8 contract -- in the seed VM and
#  both C emitters (2026-12-28,
#  scripts/bootstrap/verify_b4_c_backend_process_run.sh), so a
#  seed-built binary can invoke `cc`, and list_dir(path) sorted
#  entry names in the Rust host + seed VM + both C emitters
#  (manifest 63, scripts/bootstrap/verify_b4_c_backend_list_dir.sh),
#  so `zepa test <dir>` discovers *_test.zp files. Remaining
#  blockers are the permanent-until-proven ones below (deadline,
#  seed2 acceptance, seed3 fixpoint).
#
# Landing sequence when 1-2 exist:
#  a. `zepa build <file.zp> [-o out]` in seed_dispatch: resolve
#     imports, seed_compile_program_checked, c_backend emit,
#     write_text .c, exec cc, propagate exit code.
#  b. This gate: seed1 = shipped seed; seed1 build seed_main.zp
#     -o seed2; seed2 --version/check/test smoke; seed2 build
#     seed_main.zp -o seed3; seed2/seed3 outputs byte-identical
#     on the M2-M4 gate corpus; then B4 full-evidence rerun.
#  c. Only then flip bootstrap/contracts/VERSIONS.toml
#     self_hosted and CURRENT_STATUS, with 3-platform evidence.
set -uo pipefail
ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$ROOT_DIR"
# The seed-build cc link needs far more than the 10s process_run
# default (cc ~22s user on the seed subject): the seed_entry cc
# invocation must request it explicitly as
# process_run(compiler, cc_args, 120000) (and the retry likewise).
# This env default covers any 2-argument process_run caller this
# gate drives, so a seed build run from here also gets >=120s.
export ZEPA_PROCESS_TIMEOUT_MS="${ZEPA_PROCESS_TIMEOUT_MS:-120000}"

blocked=0
check_missing() {
    # $1 label, $2 grep pattern, $3 file(s)
    if grep -Fq "$2" $3; then
        echo "READY:   $1"
    else
        echo "BLOCKED: $1"
        blocked=1
    fi
}

echo "M5 seed self-build gate (prepared; honest status below)"
grep -Fq 'self_hosted = false' bootstrap/contracts/VERSIONS.toml \
    && echo "STATUS:  self_hosted=false (correct until this gate passes)" \
    || echo "STATUS:  self_hosted not false -- investigate before trusting any pass"
check_missing "c_backend.zp imported by seed chain" \
    'import "bootstrap/b4/c_backend.zp"' bootstrap/b4/seed_entry.zp
check_missing "seed build command in dispatch" \
    'command == "build"' bootstrap/b4/seed_entry.zp
check_missing "seed build invokes cc via process_run" \
    'process_run(compiler, cc_args)' bootstrap/b4/seed_entry.zp
check_missing "process_run builtin in seed VM" \
    'name == "process_run"' bootstrap/b3/vm.zp
check_missing "process_run in owned C manifest" \
    '"process_run"' bootstrap/b4/c_backend.zp
check_missing "process_run in Python C specs" \
    '"process_run":' host/zepa-bootstrap/c_backend.py
check_missing "configurable process_run deadline (env/arg)" \
    'ZEPA_PROCESS_TIMEOUT_MS' native/src/evaluator.rs
check_missing "list_dir builtin in seed VM" \
    'name == "list_dir"' bootstrap/b3/vm.zp
check_missing "list_dir in owned C manifest" \
    '"list_dir"' bootstrap/b4/c_backend.zp
check_missing "list_dir in Python C specs" \
    '"list_dir":' host/zepa-bootstrap/c_backend.py
check_missing "assert in owned C manifest" \
    '"assert"' bootstrap/b4/c_backend.zp
check_missing "assert in Python C specs" \
    '"assert":' host/zepa-bootstrap/c_backend.py
check_missing "db_* in owned C manifest" \
    '"db_open"' bootstrap/b4/c_backend.zp
check_missing "class_def in owned C manifest" \
    '"class_def"' bootstrap/b4/c_backend.zp
check_missing "method_call in owned C manifest" \
    '"method_call"' bootstrap/b4/c_backend.zp
check_missing "class_def in Python C supported ops" \
    '"class_def"' host/zepa-bootstrap/c_backend.py
check_missing "fall-off epilogue in seed lowering" \
    'Fall-off epilogue' bootstrap/b4/seed_lowering.zp
check_missing "fall-off epilogue in host lowering" \
    'Fall-off epilogue' host/zepa-bootstrap/compile.py
# Permanent-until-proven blockers (no grep can prove these):
echo "READY:   dynamic owned C runtime (A: growable, handle stride 2^28; gate verify_b4_dynamic_runtime.sh)"
echo "BLOCKED: stage2 seed2 acceptance + process_run deadline for cc link (integration pending proof)"
echo "BLOCKED: reproducibility normalization + MSVC/env compiler discovery (external compile_c contract until binary-IO/env)"
echo "BLOCKED: stage3 fixpoint byte-identical + 3-platform evidence"
blocked=1

if [ "$blocked" -ne 0 ]; then
    echo "RESULT: BLOCKED (exit 3) -- seed cannot rebuild itself yet; see header for landing sequence"
    exit 3
fi
echo "RESULT: prerequisites present -- implement steps a-c in the header, then make this gate execute them"
exit 3
