# Zepa v2.14.0 — release notes

Language, registry, editor, and self-hosting progress since v2.13.0.
Published 2026-12-30 as Latest (master `d06d705`). B4 evidence is partial (Linux+Windows, CI #1396 22/22), macOS pending — not full 3-platform B4, not full green; last full 3-platform evidence CI #1303 on `6a471fa`; `self_hosted=false`.

## Highlights

- **Registry: 79 packages live** at
  https://zepalang-dev.github.io/zepa-packages/index.json
  (re-verify the count live on release day). Signature policy + index
  cache + cache verify: `zepa search`/`info`, `add`,
  `publish --dry-run`, and dependency resolution load the index through
  one policy — a sibling `index.json.asc` is fetched when present;
  absent = warn and proceed checksum-only; malformed = fail closed;
  `--require-signature` / `ZEPA_REGISTRY_REQUIRE_SIGNATURE=1` fails
  closed on absent/unverifiable signatures;
  `ZEPA_REGISTRY_SIGNING_FINGERPRINT` pins a 40-hex fingerprint.
  Search/info cache the index (TTL `ZEPA_REGISTRY_CACHE_TTL`, default
  1h; `--offline`/`--refresh`; stale fallback with warning; resolution
  never uses the cache). New `zepa registry cache verify [--json]`
  re-hashes cached artifacts and exits non-zero on corruption.
- **M5 self-hosting integration landed on master.** The M5 dynamic
  runtime, `list_dir` (builtin manifest 63), seed, and lowering
  (manifest 77) work landed together with the compiler-finish batch.
  The integration fixpoint passed locally: seed2 and seed3 outputs are
  byte-identical. This is seed parity progress, not self-hosting: the
  shipped CLI is still the Rust reference and `self_hosted=false`
  until CI/B4 evidence and the docs flip say otherwise.
- **H0 `web_serve` capability fix.** The web-serving host capability
  gate was corrected in the same landing batch, so `web_serve` follows
  the same capability policy as the other host capabilities.
- **Compiler generic defaults.** Generic type parameters can now carry
  default type arguments, alongside the sharper static checking below.
- **Static checking sharper.** Operand diagnostics in `zepa check`
  (e.g. `1 + "a"`, `not 1` are type errors; unknown/generic operands
  never flagged), method/field/nominal inference, lexicographic text
  ordering parity across Rust runtime, C backend, and static checker.
- **Parser/diagnostics parity.** Diagnostics/span fixture census
  Rust == Python 56/56; string-aware splitters in the owned parser;
  `await`/`not` precedence and left associativity aligned;
  function-prefix parity; `while`/`else` parity.
- **Editor/LSP.** References, prepareRename, documentHighlight
  (file-local); `zepa test --json` envelope (schema `zepa.test` v1).
  The VS Code extension is **v0.3.0** on the Marketplace — it versions
  separately from the language, so there is no "extension 2.14.0".
- **Quality/security.** `#![forbid(unsafe_code)]` in the native
  runtime and binary; RustSec audit across native/host/WASM lockfiles;
  benchmark provenance `git_dirty`; fuzz seed corpus 9→15 with a
  contract check. libFuzzer targets are still not run in CI — no
  continuous-fuzzing claim.

## B4 status — partial, read exactly

B4 evidence for this tree is **partial**: CI **#1396** (22/22) covers
**Linux + Windows**; the **macOS leg is pending** (runner budget —
there is no budget to top up, so macOS was excluded by decision, not
by a pass). This is not full 3-platform B4 and not "full green". The
last full 20/20 was #1303 on pre-mega-9 master, which does not
certify this release. Cancelled/skipped ≠ passed. Full B4 will be
re-earned only when macOS evidence runs and passes on this tree;
until then this section stands.

## Downloads — macOS pending

Linux x86_64 and Windows x86_64 archives are the published downloads
for this release, with SHA-256 checksums. The **macOS arm64 archive
(`zepa-2.14.0-macos-arm64.tar.gz`) is pending** and not yet
downloadable; the README lists its name for the release line with a
pending note. A missing mac asset is not a broken link — it has not
been built yet.

## Honest boundaries

- Shipped CLI is the **Rust reference**; `self_hosted=false`. Zepa
  does not yet build itself, even though the M5 integration fixpoint
  passed locally (seed2=seed3 byte-identical).
- **Registry signing pending.** The live index is checksum-only; no
  `index.json.asc` is published yet and there is no OpenPGP verifier
  in this build, so a present signature reports `unverified`, never
  `verified`. `--require-signature` fails closed until maintainer
  signing and a verifier land.
- Clean-machine verification covers Linux and Windows; macOS is not
  verified while its asset is pending.

## Verify

Download your platform archive + `.sha256`, verify the checksum,
extract, and run `zepa --version` (expect `2.14.0`). Then
`zepa search json`, `zepa info json`, and in a project
`zepa add json` / `zepa add sqlite` / `zepa add jwt`. A
checksum-only warning about the unsigned index is expected. Docs:
https://zepalang-dev.github.io/Zepa-Docs/ (capital Z/D).
