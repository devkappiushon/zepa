# Zepa v2.14.0 — release notes

<!-- DRAFT mega-12 local pre-do: version v2.14.0 pending Smith decision; fill brackets from tagged-tree evidence, remove this comment at landing. -->

## အဓိကအချက်များ

- **Registry signature policy + index cache + cache verify။**
  `zepa search`/`info`၊ `add`၊ `publish --dry-run` နှင့် dependency
  resolution တို့သည် index ကို policy တစ်ခုတည်းဖြင့် load လုပ်သည်:
  sibling `index.json.asc` ရှိလျှင် fetch; မရှိလျှင် warning ဖြင့်
  checksum-only ဆက်; malformed ဖြစ်လျှင် fail closed;
  `--require-signature` / `ZEPA_REGISTRY_REQUIRE_SIGNATURE=1` တွင်
  signature မရှိ/verify မရလျှင် fail closed;
  `ZEPA_REGISTRY_SIGNING_FINGERPRINT` ဖြင့် 40-hex fingerprint pin
  လုပ်နိုင်သည်။ Search/info index cache (TTL default 1h;
  `--offline`/`--refresh`; stale fallback warning နှင့်; resolution
  က cache မသုံးပါ)။ Armor parsing တင်းကြပ်ပြီး cached `.asc` ကို
  SHA-256 ဖြင့် cache metadata နှင့် ချည်ထားသည်။ အသစ်:
  `zepa registry cache verify [--json]` — cached artifact တိုင်းကို
  ပြန် hash လုပ်ပြီး ပျက်စီးမှုရှိလျှင် non-zero exit။
- **Registry: package 10 ခု live** —
  https://zepalang-dev.github.io/zepa-packages/index.json
  (`test`, `json`, `log`, `sqlite`, `jwt`, `csv`, `http`, `math`,
  `time`, `validation`, အားလုံး 0.1.0; `sqlite`/`jwt` က
  `zepa >=2.13.0` လိုသည်) [release နေ့တွင် live ပြန်စစ်ပါ]။
- **Static checking ပိုထက်။** `zepa check` operand diagnostics
  (`1 + "a"`၊ `not 1` တို့ type error; unknown/generic ကို မဖမ်းပါ)၊
  method/field/nominal inference၊ text ordering parity။
- **Parser/diagnostics parity ပိတ်ပြီး။** Diagnostics/span fixture
  census Rust == Python **56/56**; owned parser string-aware
  splitter များ; `await`/`not` precedence နှင့် left associativity;
  function-prefix parity; `while`/`else` parity။
- **Editor/LSP။** References၊ prepareRename၊ documentHighlight
  (file-local); VS Code provider များ; `zepa test --json`။
  [VS Code Marketplace အခြေအနေ အတိအကျ ရေးပါ — မတင်ရသေးလျှင်
  တင်ပြီးဟု မဆိုရ။]
- **Self-hosting အဆင့်များ (seed parity၊ self-hosted မဟုတ်သေး)။**
  Seed CLI M1–M4 [tagged tree တွင် သက်သေပြပြီး form အတိအကျ;
  M5 က mega-10 တွင် BLOCKED — ရပြီဟု မဆိုရ]၊ seed VM/C parity gate
  များ၊ opcode manifest 77။
- **Quality/security။** Native runtime တွင်
  `#![forbid(unsafe_code)]`; RustSec audit lockfile သုံးခုလုံး
  (native/host/WASM); benchmark provenance `git_dirty`; fuzz seed
  corpus 9→15။ libFuzzer ကို CI တွင် **မပြေးသေး** —
  continuous-fuzzing ဟု မဆိုရ။
- **Examples + Studio။** Runnable example အသစ် ဆယ်ခု
  [release binary ဖြင့် ပြန်စစ်ပါ]; Studio WASM sync
  [version/test အတိအကျ; Studio တွင် package 19 ပြပြီး registry
  live က 10 — နှစ်ခုကို မရောရ၊ အဓိပ္ပာယ်ခွဲရေးပါ]။

## B4 အခြေအနေ — အတိအကျ ဖတ်ပါ

B4 acceptance-contract certification ကို နောက်ဆုံး ပြန်ရရှိသည်မှာ
full-evidence CI **#1303 (20/20)၊ pre-mega-9 master တွင်** ဖြစ်သည်။
Mega-9/10/11 က parser/VM/C-backend surface များ ပြောင်းထားသဖြင့်
#1303 သည် ဤ release ကို **မလွှမ်းခြုံပါ**။ Tagged tree တွင်
full-evidence အသစ် 20/20 အောင်မှသာ B4 ဟု ဆိုနိုင်သည်:
[run `#____`၊ verdict `____`]။ Fast CI တစ်ခုတည်းသည် B4
အထောက်အထား မဟုတ်ပါ; cancelled/skipped ≠ passed။ မအောင်သေးလျှင်
"B4 re-certification ကျန်သေးသည်; နောက်ဆုံး 20/20 က #1303
(pre-mega-9)" ဟု ရေးပါ။

## ရိုးသားသော နယ်နိမိတ်များ

- ထုတ်ဝေသော CLI သည် **Rust reference**; `self_hosted=false`။
  Zepa က သူ့ကိုယ်သူ မတည်ဆောက်နိုင်သေးပါ။
- **Registry signing ကျန်သေးသည်။** Live index checksum-only;
  `index.json.asc` မတင်ရသေး၊ fingerprint binary ထဲ မပါသေး၊
  OpenPGP verifier မပါသဖြင့် signature ရှိလျှင်ပင် `unverified`
  သာ ပြပြီး `verified` ဟု ဘယ်တော့မှ မဆိုပါ။
- Clean-machine verification: [platform ပြီးပြီး/ကျန် အတိအကျ;
  `CLEAN_MACHINE.md` ကြည့်ပါ]။
- Residual များ: [tagged tree မှ ပြင်ပါ]။

## စစ်ဆေးရန်

Platform archive + `.sha256` download လုပ်၊ checksum စစ်၊ extract
ပြီး `zepa --version` run ပါ (`2.14.0` မျှော်လင့်ပါ [သို့မဟုတ်
Smith ၏ နောက်ဆုံးနံပါတ်])။ ပြီးလျှင် `zepa search json`၊
project ထဲတွင် `zepa add json` / `zepa add sqlite` /
`zepa add jwt` စမ်းပါ။ Unsigned index checksum-only warning
ပြခြင်းသည် မျှော်လင့်ရသော အပြုအမူဖြစ်သည်။
Docs: https://zepalang-dev.github.io/Zepa-Docs/ (Z/D အကြီး)။
