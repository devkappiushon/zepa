# Generic default နှင့် explicit type argument — ဆုံးဖြတ်ချက် မှတ်တမ်း

အခြေအနေ: explicit argument ကို implement လုပ်ပြီး (mega-12 static
parity); generic default ကို Rust compiler တွင် implement လုပ်ပြီး
(finish batch: parser၊ AST `type_defaults`၊ static checker၊ typed
IR)။ Owned parser/b2 နှင့် Python host က default ကို reject
လုပ်နေဆဲ — divergence ကို gate များတွင် pin လုပ်ထားသည်၊ B4
full-evidence ပြန် run လိုသည်။ `self_hosted=false` မပြောင်းပါ။

## Explicit type argument (implement လုပ်ပြီး)

`identity<number>(42)` နှင့် `box.id<text>("s")` ကို Rust parser
(AST `type_args`)၊ owned parser၊ typed IR နှင့် mega-12 မှစ၍ Rust
static checker က လက်ခံသည်။ အရင်က static checker သည် `(` ရှေ့တွင်
callee name အလွတ်တွေ့ပြီး validation ကို လုံးဝ ကျော်သွားခဲ့သည်။

စည်းမျဉ်းများ (owned typechecker `bootstrap/b2/typecheck.zp` နှင့် တူ):

- Explicit list က substitution ကို အရင် pin လုပ်သည်; argument
  inference က သဘောတူရမည်။ `identity<text>(42)` သည်
  `argument 'value' for 'identity' expects text, got number`။
- List တွင် declared parameter အားလုံး တစ်ကြိမ်စီ ပါရမည်:
  `function 'pair' expects 2 type arguments, got 1`။ Partial list ကို
  generic default ဆုံးဖြတ်သည်အထိ reject လုပ်ထားသည်။
- Non-generic callee တွင် explicit argument သည် arity error:
  `function 'plain' expects 0 type arguments, got 1`။
- Explicit argument တိုင်းသည် ရေးလို့ရသော annotation ဖြစ်ရမည်;
  မဟုတ်လျှင် `unknown type annotation '<name>'`။ Class name သည်
  annotation အဖြစ် မရေးရသေးသောကြောင့် `identity<Point>(p)` ကိုလည်း
  reject လုပ်သည်။
- Pin လုပ်ထားသော return type သည် let/return/argument checking ထဲ
  စီးဝင်သည်။ Diagnostic သည် callee name ၏ line/column ကို ညွှန်သည်။

Fixture များ: `explicit_generic_call.zp` (valid)၊
`explicit_generic_conflict.zp`၊ `explicit_generic_arity.zp`၊
`explicit_generic_non_generic.zp` (typecheck fixture folder ထဲ)။
Gate: `scripts/bootstrap/verify_b1_frontend_parity.sh`။

## Generic default (Rust လုပ်ပြီး၊ owned/Python ကျန်)

`fn f<T = number>(value: T) -> T:` ကို Rust parser၊ static
checker၊ typed IR နှင့် runtime က လက်ခံသည်။ Owned parser/b2 နှင့်
Python host က `invalid generic type parameter 'T = number'` ဖြင့်
reject လုပ်နေဆဲ (pinned divergence)။ Fixture များ:
`generic_default_valid.zp`၊ `generic_default_non_trailing.zp`၊
`generic_default_later_reference.zp`။

Implement လုပ်ထားသော semantics:

1. နောက်ဆုံးပိုင်းသာ: default ရှိသော parameter နောက်တွင် ရှိသမျှ
   parameter အားလုံး default ရှိရမည်။
2. Default သည် ရေးလို့ရသော annotation ဖြစ်ပြီး ရှေ့ parameter များကိုသာ
   ရည်ညွှန်းနိုင်သည် (`<T, U = list<T>>` valid)။
3. Explicit partial list သည် ဘယ်မှ ညာသို့ ဖြည့်ပြီး ကျန်တာကို
   default က ဖြည့်သည်။
4. Argument က parameter ကို ဆုံးဖြတ်ပေးလျှင် inference က default
   ထက် ဦးစားပေးသည်; default သည် inference မဆုံးဖြတ်နိုင်မှသာ
   သက်ရောက်သည်။
5. AST JSON တွင် `type_defaults` ပါပြီး (default မရှိလျှင် မပါ)။
   ကျန်သေးသည်: owned parser + b2၊ Python host၊ LSP hover/
   signature display၊ B4 full-evidence ပြန် run။

မမှန်သော default (non-trailing၊ self/later reference၊ ရေးမရသော
annotation) သည် named diagnostic ဖြင့် fail-closed ဖြစ်သည်။
