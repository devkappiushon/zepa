# Generic defaults and explicit type arguments — decision record

Status: explicit arguments implemented (mega-12 static parity);
generic defaults implemented in the Rust compiler (finish batch:
parser, AST `type_defaults`, static checker, typed IR). The owned
parser/b2 typechecker and Python host still reject defaults — that
divergence is pinned in `verify_parser_differential.py` and
`verify_b1_frontend_parity.sh` until those surfaces land, and a B4
full-evidence rerun is required before landing. `self_hosted=false`
unchanged.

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
- The list names parameters left-to-right. A partial list is
  accepted only when every remaining parameter has a default
  (below); otherwise `function 'pair' expects 2 type arguments,
  got 1`.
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

## Generic defaults (Rust implemented; owned/Python pending)

`fn f<T = number>(value: T) -> T:` is accepted by the Rust parser,
static checker, typed IR, and runtime. The owned parser/b2 and the
Python host still reject it with
`invalid generic type parameter 'T = number'` (pinned divergence).
Fixtures: `generic_default_valid.zp`,
`generic_default_non_trailing.zp`,
`generic_default_later_reference.zp` (typecheck fixture folder).

Semantics as implemented:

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
5. AST JSON carries `type_defaults` (parallel to `type_params`,
   absent when no defaults, matching the `type_args`/`else_branch`
   convention). Still owed: owned parser + b2 typechecker, Python
   host, LSP hover/signature display of defaults, and a B4
   full-evidence rerun before landing.

Invalid defaults (non-trailing, self/later reference, unwritable
annotation) fail closed with named diagnostics — never silently
ignored.
