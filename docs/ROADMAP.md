# Zepa Roadmap

Honest status: v2.13.0 is the Latest published release (2026-12-26,
master `f18556d`, 18 assets); registry index has 79 packages
live (signing pending, checksum-only); v2.14.0 is prepared for 2027-01-01
(B4 partial Linux+Windows, macOS pending; macOS asset pending); shipped CLI is still the Rust reference
(`self_hosted=false`). Language first — compiler correctness before
ecosystem features.

B4 status (literal): partial — CI #1380 Linux+Windows only, macOS pending (not full 3-platform B4, not full green); last full-evidence CI #1303 passed 20/20 on 2026-12-27 (pre-mega-9 master `6a471fa`) and does not certify this tree; shipped CLI is the Rust reference (`self_hosted=false`).

B4: Linux, Windows, and macOS evidence complete

## Now (compiler maturity)
- [ ] Parser completeness / arbitrary-input diagnostics parity (owned parser guard landed)
- [ ] Type inference depth + typed IR coverage
- [ ] Deterministic diagnostics everywhere (landed for named-args; sweep remaining)
- [ ] Seed / C-backend parity follow-ups (e.g. sorted `keys()`)

## Next (reliability + packages)
- [x] Package registry backend + `zepa add / search / publish --dry-run` (live; signing pending, signature `unverified`)
- [x] Official packages live (10, all 0.1.0): http, json, sqlite, test, log, env, datetime, csv, markdown, jwt
- [ ] Reproducible package resolution (offline, pinned)
- [ ] VM differential testing wired to seed

## Later (ecosystem + adoption)
- [ ] Self-hosting: Zepa builds itself (`self_hosted=true` only when proven)
- [ ] Zepa course on AtuThin, example gallery, Studio share links
- [ ] Registry/SDK hardening (npm 2FA + Trusted Publishing)

## RFC process
Language changes that affect syntax/semantics need an RFC:
1. Copy `docs/rfcs/0000-template.md` to `docs/rfcs/NNNN-short-name.md` in a PR.
2. Discuss in the PR + link a Discussion thread (EN/MM both welcome).
3. Maintainer accepts/rejects with reasons; accepted RFCs get a milestone.
Small fixes, docs, examples and tests need no RFC — just a PR.

## Milestones (GitHub)
Create: `compiler-maturity`, `packages-v1`, `self-hosting`, `docs-and-course`.
Issues/PRs are tagged to a milestone so progress is visible without asking.
