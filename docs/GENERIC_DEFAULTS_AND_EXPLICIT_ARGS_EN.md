# Generic defaults and explicit type arguments — decision record

Status: explicit arguments implemented (mega-12 static parity);
generic defaults **not implemented**, pending owner decision.
`self_hosted=false` unchanged.

## Explicit type arguments (implemented)

`identity<number>(42)` and `box.id<text>("s")` are accepted by the
Rust parser (AST `type_args`, absent when empty), the owned parser,
typed IR, and — since mega-12 — the Rust static checker, which
previously found an empty callee name before `(` and skipped
validation entirely.

Rules, matching the owned typechecker (`bootstrap/b2/typecheck.zp`):

- The explicit list pins the substitution first; argument inference
  must agree with it. `identity<text>(42)` is
  `argument 'value' for 'identity' expects text, got number`.
- The list must name every declared parameter exactly once:
  `function 'pair' expects 2 type arguments, got 1`. Partial lists
  stay rejected until generic defaults are decided (below).
- Explicit arguments on a non-generic callee are an arity error:
  `function 'plain' expects 0 type arguments, got 1` (Rust and
  owned b2, mega-12).
- Each explicit argument must be a writable annotation
  (`number`, `list<number>`, `map<text, number>`, ...); otherwise
  `unknown type annotation '<name>'`. Class names are not writable
  annotations yet, so `identity<Point>(p)` is rejected the same way
  `let x: Point` is.
- The pinned return type flows into let/return/argument checking.
- Diagnostics point at the callee name (line and column).

Fixtures: `bootstrap/fixtures/typecheck/explicit_generic_call.zp`
(valid), `explicit_generic_conflict.zp`,
`explicit_generic_arity.zp`, `explicit_generic_non_generic.zp`.
Gate: `scripts/bootstrap/verify_b1_frontend_parity.sh`.

## Generic defaults (decision needed, not implemented)

`fn f<T = number>(value: T) -> T:` is rejected on every surface
(Rust, owned, Python; all prefix forms since mega-11) with
`invalid generic type parameter 'T = number'`. Fixture:
`bootstrap/fixtures/typecheck/generic_default_deferred.zp`.

Recommended semantics if the owner approves defaults:

1. Trailing only: once a parameter has a default, every later
   parameter must have one (`<T = number, U>` is an error).
2. A default must be a writable annotation and may reference
   earlier parameters only (`<T, U = list<T>>` valid;
   `<T = U, U>` invalid), mirroring parameter-default scoping.
3. Explicit partial lists fill left-to-right, then defaults fill
   the rest: `pair<number>(1, "x")` with `<T, U = text>` pins
   `T=number, U=text`. This is the only change to the explicit
   arity rule above.
4. Inference still wins over a default when an argument determines
   the parameter; the default applies only when inference leaves
   it unbound (today that is the "inconsistent substitution"
   error, e.g. a parameter used only in the return type).
5. AST JSON gains `type_defaults` (parallel to `type_params`,
   absent when no defaults, matching the `type_args`/`else_branch`
   convention); typed IR, LSP hover/signature help, owned parser
   and b2 typechecker, and the Python host must land in the same
   batch, with a B4 full-evidence rerun.

Until that decision, defaults and partial explicit lists fail
closed with the diagnostics above — never silently ignored.
