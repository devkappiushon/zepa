# Zepa v2.14.0 — release notes

<!-- DRAFT mega-12 local pre-do: version v2.14.0 pending Smith decision; fill brackets from tagged-tree evidence, remove this comment at landing. -->

## Highlights

- **Registry signature policy + index cache + cache verify.**
  `zepa search`/`info`, `add`, `publish --dry-run`, and dependency
  resolution load the index through one policy: a sibling
  `index.json.asc` is fetched when present; absent = warn and proceed
  checksum-only; present but malformed = fail closed;
  `--require-signature` / `ZEPA_REGISTRY_REQUIRE_SIGNATURE=1` makes
  any absent or unverifiable signature fail closed;
  `ZEPA_REGISTRY_SIGNING_FINGERPRINT` pins a 40-hex fingerprint.
  Search/info cache the remote index (TTL
  `ZEPA_REGISTRY_CACHE_TTL`, default 1h; `--offline`/`--refresh`;
  stale-cache fallback with warning; resolution never uses the
  cache). JSON output gains `index_signature` and `index_cache`.
  Armor parsing is strict (exactly one block, strict base64/CRC),
  a verifier-reported signer fingerprint must normalize or the load
  fails closed, and the cached `.asc` is bound to cache metadata by
  SHA-256. New: `zepa registry cache verify [--json]` re-hashes
  every cached artifact against its content-addressed name and exits
  non-zero on corruption. Maintainer signing runbook:
  `docs/REGISTRY_SIGNING_RUNBOOK_EN.md`.
- **Registry: 10 packages live** at
  https://zepalang-dev.github.io/zepa-packages/index.json
  (`test`, `json`, `log`, `sqlite`, `jwt`, `csv`, `http`, `math`,
  `time`, `validation`, all 0.1.0; `sqlite`/`jwt` need
  `zepa >=2.13.0`) [re-verify list/count live on release day].
- **Static checking gets sharper.** Operand diagnostics in
  `zepa check` (e.g. `1 + "a"`, `not 1` are type errors;
  unknown/generic operands never flagged), method/field/nominal
  static inference, typed-IR work, lexicographic text ordering
  parity across Rust runtime, C backend, and static checker.
- **Parser/diagnostics parity closed.** Diagnostics/span fixture
  census Rust == Python **56/56**; string-aware splitters in the
  owned parser (commas/operators inside string literals no longer
  split expressions); `await`/`not` precedence and left
  associativity aligned; function-prefix parity
  (`export`/`public`/`private`/`protected`/`async` combinations);
  `while`/`else` parity across Rust/owned/Python.
- **Editor/LSP.** References, prepareRename, and documentHighlight
  (file-local, same shadowing rules as rename); VS Code extension
  registers reference/highlight/document-symbol providers and
  surfaces prepareRename errors; `zepa test --json` envelope
  (schema `zepa.test` v1); LSP hover/definition mid-word.
  [VS Code Marketplace listing: `[state exactly — do not claim a
  Marketplace publish that has not happened]`.]
- **Self-hosting steps (seed parity, not self-hosted).** Seed CLI
  M1–M4 parity work [state exact forms proven on tagged tree;
  M5 was BLOCKED at mega-10 — do not claim it], seed VM/C
  try + builtin + `db_*` parity gates, opcode manifest 69.
- **Quality/security hardening.** `#![forbid(unsafe_code)]` in the
  native runtime and binary; RustSec audit now covers all three
  lockfiles (native, host, WASM/Studio); benchmark provenance
  records `git_dirty` and the regression checker rejects
  inconsistent summaries; fuzz seed corpus grown (9→15) with a
  contract check. libFuzzer targets are still **not** run in CI —
  no continuous-fuzzing claim.
- **Examples + Studio.** Ten new runnable examples
  (`rest-api-sqlite-jwt`, `cli-notes`, `csv-datetime-report`,
  `env-http-client-mock`, `markdown-blog`, `structured-logging`,
  `log-analyzer`, `expense-ledger`, `flashcard-srs`,
  `safe-agent-tools`) [re-verify check/test/run on release binary];
  Zepa Studio WASM playground synced [version/tests exact on day;
  Studio shows 19 packages vs 10 live in registry — reconcile or
  state both numbers with their meanings, never merge them].

## B4 status — read exactly

B4 acceptance-contract certification was last re-earned in
full-evidence CI **#1303 (20/20) on pre-mega-9 master**. Mega-9,
mega-10, and mega-11 changed parser/VM/C-backend surfaces after
#1303, so #1303 does **not** certify this release. This release
claims B4 only if a fresh full-evidence run on the tagged tree
passes 20/20: [run `#____`, verdict `____`]. Fast-tier CI alone is
not B4 proof; cancelled/skipped ≠ passed. If the fresh run has not
passed, publish this section as: "B4 re-certification for this tree
is pending; last 20/20 was #1303 (pre-mega-9)."

## Honest boundaries

- The shipped CLI is the **Rust reference**; `self_hosted=false`.
  Zepa does not yet build itself. B4 covers the B4 acceptance
  contract, not production Zepa-only ownership. Seed CLI parity is
  partial (M5 blocked at last record).
- **Registry signing is pending.** The live index is checksum-only;
  no `index.json.asc` is published yet, no fingerprint is baked
  into the binary, and this build has no OpenPGP verifier, so a
  present signature reports `unverified`, never `verified`.
  `--require-signature` will fail closed until maintainer signing
  + verifier land.
- Clean-machine verification: [platforms done / pending — exact;
  see `CLEAN_MACHINE.md`. A platform not run is "not verified".]
- Known residuals: [trim from tagged tree — e.g. owned-LSP parity
  for new LSP features, Go SDK smoke unproven, expression-span
  line convention open, `for`/`else` decision-prep only].

## Verify

Download the archive for your platform plus its `.sha256`, verify
the checksum (and detached signature where published), extract,
run `zepa --version` (expect `2.14.0` [or Smith's final number]).
Then: `zepa search json`, `zepa info json`, and in a project
`zepa add json` / `zepa add sqlite` / `zepa add jwt`. A
checksum-only warning about the unsigned index is expected.
Docs: https://zepalang-dev.github.io/Zepa-Docs/ (capital Z/D).
