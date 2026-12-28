# for/else — spec decision record

Status: **not implemented**, pending owner decision. LANG-021
covers `while ... else:` only. `self_hosted=false` unchanged.

## Current behavior (fail closed)

```zepa
for item in [1]:
    say item
else:
    say "done"
```

is rejected by the Rust reference with
`for/else is not supported yet (pending spec decision) at line 3`
(mega-12; previously a generic unexpected-else error). An `else:`
at the for indent can only belong to the for loop — an enclosing
if/while else sits at that statement's own smaller indent — so
the diagnostic names the construct and the else line. Fixture:
`bootstrap/fixtures/typecheck/for_else_deferred.zp`.

## Recommendation: mirror while/else

If approved, `for ... else:` should behave exactly like the
shipped while/else (LANG-021), with "condition goes false"
replaced by "iterable exhausted":

- The else block runs when the loop finishes without `break`,
  including an empty iterable (zero iterations still runs else).
- `break` skips the else block; `continue` does not affect it.
- `return`/`raise` inside the body or the else block propagate
  normally; the else block is not inside this loop, so a
  `break`/`continue` there targets an enclosing loop (the same
  rule validate_flow already applies to while/else).
- The loop binding keeps its last value in the else block
  (unbound if the iterable was empty — reading it is the usual
  undefined-variable error, not a special case).

## Implementation checklist (one batch, all surfaces)

1. Rust AST: `Stmt::For` gains `else_branch: Option<Program>`;
   AST JSON emits `else_branch` only when present (while/else
   convention). Evaluator + static checker + typed IR carry it;
   typed-IR else body is a nested scope like while/else.
2. Owned parser (`bootstrap/b1/parser.zp`) and Python host emit
   the same node shape; seed lowering patches `break` past the
   else block exactly as it does for while/else.
3. Fixtures: parser pair (`for_else_syntax`, `for_without_else`)
   in the Rust==Python census, runtime cases (exhausted, empty,
   break, nested break-in-else), typecheck case (else body is
   checked), diagnostics case (break in else with no enclosing
   loop).
4. Docs EN/MM + CURRENT_STATUS in the same batch; B4
   full-evidence rerun after landing (parser surface).

Until the owner approves, for/else stays rejected as above —
never parsed-and-ignored on any surface.
