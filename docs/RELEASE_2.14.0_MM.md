# Zepa v2.14.0 — release notes

v2.13.0 နောက်ပိုင်း language၊ registry၊ editor နှင့် self-hosting
တိုးတက်မှု။ 2026-12-30 တွင် Latest အဖြစ် publish ပြီး (master `d06d705`)။ B4 အထောက်အထား partial (Linux+Windows, CI #1396 22/22), macOS ကျန်သေး — full 3-platform B4 မဟုတ်၊ full green မဟုတ်; နောက်ဆုံး full 3-platform အထောက်အထား CI #1303 (`6a471fa`); `self_hosted=false`။

## အဓိကအချက်များ

- **Registry: package 79 ခု live** —
  https://zepalang-dev.github.io/zepa-packages/index.json
  (release နေ့တွင် count live ပြန်စစ်ပါ)။ Signature policy + index
  cache + cache verify: `zepa search`/`info`၊ `add`၊
  `publish --dry-run` နှင့် dependency resolution တို့သည် index ကို
  policy တစ်ခုတည်းဖြင့် load လုပ်သည် — `index.json.asc` ရှိလျှင်
  fetch; မရှိလျှင် warning ဖြင့် checksum-only ဆက်; malformed
  ဖြစ်လျှင် fail closed; `--require-signature` /
  `ZEPA_REGISTRY_REQUIRE_SIGNATURE=1` တွင် signature မရှိ/verify
  မရလျှင် fail closed; `ZEPA_REGISTRY_SIGNING_FINGERPRINT` ဖြင့်
  40-hex fingerprint pin လုပ်နိုင်သည်။ Search/info index cache
  (TTL default 1h; `--offline`/`--refresh`; stale fallback warning
  နှင့်; resolution က cache မသုံးပါ)။ အသစ်
  `zepa registry cache verify [--json]` — cached artifact တိုင်းကို
  ပြန် hash လုပ်ပြီး ပျက်စီးမှုရှိလျှင် non-zero exit။
- **M5 self-hosting integration master ပေါ် ရောက်ပြီး။** M5 dynamic
  runtime၊ `list_dir` (builtin manifest 63)၊ seed နှင့် lowering
  (manifest 77) တို့သည် compiler-finish batch နှင့်အတူ ရောက်ပြီး။
  Integration fixpoint local pass: seed2 နှင့် seed3 output
  byte-identical ဖြစ်သည်။ ဤသည်မှာ seed parity တိုးတက်မှုသာ
  ဖြစ်ပြီး self-hosting မဟုတ်သေးပါ: ထုတ်ဝေသော CLI သည် Rust
  reference ပင် ဖြစ်ပြီး CI/B4 အထောက်အထားနှင့် docs flip မရှိမချင်း
  `self_hosted=false` ဖြစ်သည်။
- **H0 `web_serve` capability fix။** Web-serving host capability
  gate ကို landing batch ထဲတွင် ပြင်ပြီး ဖြစ်သဖြင့် `web_serve`
  သည် အခြား host capability များနှင့် policy တူညီစွာ လိုက်နာသည်။
- **Compiler generic defaults။** Generic type parameter များတွင်
  default type argument ထည့်နိုင်ပြီ။
- **Static checking ပိုထက်။** `zepa check` operand diagnostics
  (`1 + "a"`၊ `not 1` တို့ type error; unknown/generic ကို
  မဖမ်းပါ)၊ method/field/nominal inference၊ text ordering parity။
- **Parser/diagnostics parity။** Diagnostics/span fixture census
  Rust == Python 56/56; owned parser string-aware splitter များ;
  `await`/`not` precedence နှင့် left associativity;
  function-prefix parity; `while`/`else` parity။
- **Editor/LSP။** References၊ prepareRename၊ documentHighlight
  (file-local); `zepa test --json` (schema `zepa.test` v1)။ VS Code
  extension သည် Marketplace တွင် **v0.3.0** ဖြစ်ပြီး language
  နှင့် version သီးခြားဖြစ်သည် — "extension 2.14.0" မရှိပါ။
- **Quality/security။** Native runtime + binary တွင်
  `#![forbid(unsafe_code)]`; RustSec audit lockfile သုံးခုလုံး;
  benchmark provenance `git_dirty`; fuzz seed corpus 9→15။
  libFuzzer ကို CI တွင် မပြေးသေး — continuous-fuzzing ဟု မဆိုရ။

## B4 အခြေအနေ — partial၊ အတိအကျ ဖတ်ပါ

ဤ tree အတွက် B4 အထောက်အထားသည် **partial** ဖြစ်သည်: CI
**#1396** (22/22) သည် **Linux + Windows** ကို လွှမ်းခြုံပြီး **macOS leg
ကျန်သေးသည်** (runner budget မရှိသဖြင့် mac ကို ဆုံးဖြတ်ချက်ဖြင့်
ချန်ထားခြင်းဖြစ်ပြီး အောင်မြင်ခြင်း မဟုတ်ပါ)။ ဤသည်မှာ full
3-platform B4 မဟုတ်သကဲ့သို့ "full green" လည်း မဟုတ်ပါ။
နောက်ဆုံး full 20/20 သည် #1303 (pre-mega-9 master) ဖြစ်ပြီး ဤ
release ကို မလွှမ်းခြုံပါ။ Cancelled/skipped ≠ passed။ macOS
အထောက်အထား ဤ tree တွင် ပြေးပြီး အောင်မြင်မှသာ full B4
ပြန်ရမည်။

## Download — macOS ကျန်သေး

Linux x86_64 နှင့် Windows x86_64 archive များသည် ဤ release ၏
download များဖြစ်ပြီး SHA-256 checksum ပါသည်။ **macOS arm64
archive (`zepa-2.14.0-macos-arm64.tar.gz`) ကျန်သေးပြီး** download
လုပ်၍ မရသေးပါ; README တွင် release line အတွက် အမည်ကို pending
မှတ်ချက်နှင့်တကွ ဖော်ပြထားသည်။ mac asset မရှိခြင်းသည် link
ပျက်ခြင်း မဟုတ်ပါ — မတည်ဆောက်ရသေးခြင်း ဖြစ်သည်။

## ရိုးသားသော နယ်နိမိတ်များ

- ထုတ်ဝေသော CLI သည် **Rust reference**; `self_hosted=false`။
  M5 integration fixpoint local pass (seed2=seed3 byte-identical)
  ဖြစ်သော်လည်း Zepa က သူ့ကိုယ်သူ မတည်ဆောက်နိုင်သေးပါ။
- **Registry signing ကျန်သေးသည်။** Live index checksum-only;
  `index.json.asc` မတင်ရသေး၊ OpenPGP verifier မပါသဖြင့်
  signature ရှိလျှင်ပင် `unverified` သာ ပြပြီး `verified` ဟု
  ဘယ်တော့မှ မဆိုပါ။ `--require-signature` သည် maintainer
  signing + verifier မရောက်မချင်း fail closed ဖြစ်သည်။
- Clean-machine verification သည် Linux နှင့် Windows ကိုသာ
  လွှမ်းခြုံသည်; macOS asset ကျန်နေစဉ် macOS ကို မစစ်ရသေးပါ။

## စစ်ဆေးရန်

Platform archive + `.sha256` download လုပ်၊ checksum စစ်၊ extract
ပြီး `zepa --version` run ပါ (`2.14.0` မျှော်လင့်ပါ)။ ပြီးလျှင်
`zepa search json`၊ `zepa info json`၊ project ထဲတွင်
`zepa add json` / `zepa add sqlite` / `zepa add jwt` စမ်းပါ။
Unsigned index checksum-only warning ပြခြင်းသည် မျှော်လင့်ရသော
အပြုအမူဖြစ်သည်။ Docs:
https://zepalang-dev.github.io/Zepa-Docs/ (Z/D အကြီး)။
