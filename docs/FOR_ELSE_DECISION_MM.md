# for/else — spec ဆုံးဖြတ်ချက် မှတ်တမ်း

အခြေအနေ: **မလုပ်သေး**၊ owner ဆုံးဖြတ်ချက် စောင့်နေ။ LANG-021 သည်
`while ... else:` ကိုသာ ကာမိသည်။ `self_hosted=false` မပြောင်းပါ။

## လက်ရှိ အပြုအမူ (fail closed)

`for item in [1]:` နောက်တွင် `else:` ပါသော program ကို Rust
reference က `for/else is not supported yet (pending spec decision)
at line 3` ဖြင့် reject လုပ်သည် (mega-12)။ For indent ရှိ `else:`
သည် for loop နှင့်သာ ဆိုင်နိုင်သည် — အပြင် if/while else သည်
ထို statement ၏ indent အသေးတွင် ရှိသည်။ Fixture:
`bootstrap/fixtures/typecheck/for_else_deferred.zp`။

## အကြံပြုချက်: while/else အတိုင်း လုပ်ပါ

ခွင့်ပြုလျှင် `for ... else:` သည် shipped while/else (LANG-021)
အတိုင်း ပြုမူရမည်:

- Loop သည် `break` မပါဘဲ ပြီးဆုံးလျှင် else block run သည်;
  iterable အလွတ် (iteration သုည) တွင်လည်း run သည်။
- `break` က else ကို ကျော်သည်; `continue` က မသက်ရောက်ပါ။
- Body သို့မဟုတ် else ထဲက `return`/`raise` ပုံမှန် propagate
  ဖြစ်သည်; else block သည် ဤ loop အတွင်း မဟုတ်သောကြောင့်
  ထိုနေရာရှိ `break`/`continue` သည် အပြင် loop ကို ရည်ရွယ်သည်။
- Loop binding သည် else block ထဲတွင် နောက်ဆုံးတန်ဖိုး ရှိနေသည်
  (iterable အလွတ်ဖြစ်လျှင် unbound — ပုံမှန် undefined-variable
  error သာ)။

## Implement checklist (တစ်ပြိုင်နက်၊ surface အားလုံး)

1. Rust AST: `Stmt::For` တွင် `else_branch` ထည့်; AST JSON သည်
   ရှိမှသာ ထုတ်သည်။ Evaluator + static checker + typed IR။
2. Owned parser နှင့် Python host က တူညီသော node shape ထုတ်သည်;
   seed lowering က `break` ကို else block ကျော် patch လုပ်သည်။
3. Fixture များ: parser pair၊ runtime case များ (exhausted၊ empty၊
   break၊ nested break-in-else)၊ typecheck၊ diagnostics။
4. Docs EN/MM + CURRENT_STATUS တစ်ပြိုင်နက်; landing ပြီးလျှင် B4
   full-evidence ပြန် run ရမည်။

Owner မခွင့်ပြုမီ for/else ကို အထက်အတိုင်း reject လုပ်ထားသည် —
surface တစ်ခုခုတွင် parse လုပ်ပြီး ignore မလုပ်ပါ။
