# Choco Delight — Figma Screen Map / Phase 0 Audit

تاريخ المراجعة: 2026-12-04

## مصدر الحقيقة

Figma:

`https://www.figma.com/design/zIabOQeRsYJGQ48vti3Uc1/Choco-Delight?node-id=0-1&p=f&t=6ZJxdLgMpriqgGno-0`

الصفحات التي تم تأكيد وجودها في ملف Figma:

| الصفحة | النمط | اللغة | الاستخدام |
|---|---|---|---|
| `01 — AR LIGHT` | Light | Arabic / RTL | المرجع الأساسي للواجهة العربية الفاتحة |
| `02 — AR DARK` | Dark | Arabic / RTL | المرجع الأساسي للواجهة العربية الداكنة |
| `03 — EN LIGHT` | Light | English / LTR | المرجع الأساسي للواجهة الإنجليزية الفاتحة |
| `04 — EN DARK` | Dark | English / LTR | المرجع الأساسي للواجهة الإنجليزية الداكنة |

صفحة الأصول المؤكدة:

- `Brand Assets — Choco Delight`
- Primary Logo / Light Mode.
- Primary Logo / Dark Mode.
- Brand Symbol / Light Mode.
- Brand Symbol / Dark Mode.
- Product/brand imagery samples.

## ملاحظات الهوية من صفحة Brand Assets

- الشعار الأساسي يحتوي على الرمز + كلمة `Choco Delight`، وليس الرمز وحده.
- نسخة Light تستخدم surface دافئًا فاتحًا مع شعار بني/ذهبي.
- نسخة Dark تستخدم surface داكنًا جدًا مع شعار فاتح/ذهبي.
- الرمز المنفصل متاح لاستخدامات launcher/app icon أو المساحات الصغيرة.
- لا يجوز استخدام logo raster داخل بطاقة بلون مختلف عن surface.
- يجب اختيار asset حسب theme بدل تلوين PNG أو تمديده عشوائيًا.
- أبعاد كل SVG/asset النهائية يجب أخذها من Figma عند تنفيذ Phase 1، ثم حفظ نسخة محلية داخل المشروع.

## خريطة الشاشات

| ID | Figma target | Flutter الحالي | الحالة الحالية | أولوية |
|---|---|---|---|---|
| S00 | Brand/Launch | `SplashScreen` + native launch resources | الهوية لا تطابق Figma | P0 |
| S01 | Home / first screen | `HomePage` | يعمل وظيفيًا، layout مختلف | P0 |
| S02 | Categories | `CategoriesPage` | يعمل، cards وspacing مختلفان | P1 |
| S03 | Category products | `CategoryProductsPage` | يعمل، يحتاج مطابقة كاملة | P1 |
| S04 | Product details | `ProductPage` | يعمل، hierarchy/buttons مختلفون | P1 |
| S05 | Search | `SearchPage` | تم إصلاح navigation، التصميم يحتاج مطابقة | P1 |
| S06 | Cart | `CartPage` | يعمل، الشكل ليس Figma | P1 |
| S07 | Checkout | `CheckoutPage` | يعمل، يحتاج redesign للحالات والخطوات | P0 |
| S08 | Address | `AddressPage` | يعمل، يحتاج مطابقة form | P1 |
| S09 | Payment | `PaymentPage` | يعمل، يحتاج مطابقة cards/states | P1 |
| S10 | Sign in | `AuthPage(register: false)` | يحتاج إعادة بناء كاملة | P0 |
| S11 | Create account | `AuthPage(register: true)` | يحتاج إعادة بناء كاملة | P0 |
| S12 | Forgot password | غير موجود كتدفق مكتمل | يجب تحديد Frame/API قبل التنفيذ | P0 |
| S13 | Account | `AccountPage` | يعمل، hierarchy مختلف | P1 |
| S14 | Orders | `OrdersPage` | يعمل، states تحتاج مطابقة | P1 |
| S15 | Order details | `OrderDetailsPage` | يعمل، يحتاج مطابقة | P1 |
| S16 | Loyalty | `LoyaltyPage` | يعمل، يحتاج مطابقة cards/metrics | P1 |
| S17 | Settings | `SettingsPage` | يعمل، يحتاج مطابقة toggles/preferences | P1 |
| S18 | Makers | `MakersPage` | يعمل، يحتاج مطابقة list/cards | P1 |
| S19 | Maker details | `MakerDetailsPage` | يعمل، يحتاج مطابقة detail/products | P1 |

## Shared components المطلوب مطابقتها أولًا

| Component | Flutter الحالي | المطلوب من Figma |
|---|---|---|
| Brand logo | `Header` يستخدم `Image.asset` | asset صحيح، مقاس صحيح، بلا خلفية زائدة |
| Symbol/icon | غير موحد | Light/Dark asset حسب السياق |
| Header | `Header` | ترتيب، iconography، spacing، surface، hit areas |
| Bottom navigation | `BottomNav` / `NavigationBar` | الشكل المخصص، selected state، badge، RTL order |
| Top bar | `TopBar` | arrow placement، title style، margins |
| Primary button | Material `FilledButton` | radius، height، color، typography، pressed/disabled |
| Secondary button | Material `OutlinedButton` | border، radius، states |
| Card | `Card` / custom cards | radius، surface، border/shadow، padding |
| Text field | Material `TextField` | label/hint/error/focus/RTL geometry |
| Product card | `ProductCard` | image ratio، title، price، badges، tap state |
| Info/empty/error card | `InfoCard` | icon، hierarchy، color semantics |
| Quantity stepper | `IconButton` داخل `ListTile` | custom control مطابق للـFigma |

## State matrix لكل شاشة

كل Screen يجب مراجعتها في الحالات التالية قبل اعتبارها مكتملة:

- AR Light.
- AR Dark.
- EN Light.
- EN Dark.
- Loading.
- Empty.
- API error.
- Disabled/invalid input حيث ينطبق.
- Keyboard open للـAuth/Search/Address/Coupon.
- System back وtop-bar back.
- Small viewport وfont scale أكبر.

## البيانات والأصول

### Assets موجودة حاليًا في Flutter

- `assets/logo-light.png`
- `assets/logo-dark.png`
- `assets/symbol-light.png`
- `assets/symbol-dark.png`
- `assets/chocolate-product-source.jpg`
- `assets/dark-bars.png`
- `assets/gift-box.png`
- `assets/praline-box.png`
- `assets/truffles.png`

### Gap يحتاج حسمًا في Phase 1

- لا يوجد SVG ظاهر ضمن `MobileFlutter/assets` في وقت المراجعة.
- يجب مقارنة PNG الحالية مع أصول Figma الأصلية قبل إعادة استخدامها.
- يجب تحديد asset launcher منفصل عن asset داخل Header.
- يجب تحديد launch artwork الفعلي من Figma، وعدم استخدام Flutter default launch screen.
- صور المنتجات القادمة من API تبقى dynamic؛ لا تستبدل بأصول Figma الثابتة إلا إذا كانت مطابقة تمامًا.

## Gap analysis الحالي

### P0 — يمنع اعتبار الهوية مطابقة

- Native launcher icon لا يعكس هوية Choco Delight بالشكل المطلوب.
- Native launch screen وFlutter splash لا يطابقان Brand Assets.
- Header/logo لا يطابقان primary logo slot في Figma.
- Sign in/Create account/Forgot password ليست مطابقة لتصميم Figma.
- Checkout من أهم الشاشات التجارية ويحتاج إعادة بناء بصرية قبل التسليم.

### P1 — اختلافات واضحة في كل الاستخدامات

- Bottom Navigation مختلف عن التصميم.
- Cards وbuttons وtext fields تعتمد بدرجة كبيرة على Material defaults.
- spacing وtypography وcorner radii غير مركزية في tokens.
- Dark mode وRTL يحتاجان مراجعة على مستوى كل component، وليس فقط Directionality.
- بعض النصوص القادمة من API تحتاج سياسة ترجمة منفصلة عن النصوص الثابتة.

### P2 — تحسينات بعد التطابق الأساسي

- motion/transitions إن كانت موجودة في Prototype.
- semantics/accessibility labels.
- font scale والـsmall screens.
- micro-states مثل pressed/hover/focus إن كانت مطلوبة للمنصات الأخرى.

## مخرجات Phase 0

- هذا الملف: خريطة الشاشات والمكونات والفجوات.
- `FIGMA_UI_REDESIGN_PLAN.md`: خطة التنفيذ المرحلية.
- لا يوجد تعديل على Dart أو Android أو assets في Phase 0.

## شروط الانتقال إلى Phase 1

- اعتماد ترتيب الأولويات P0/P1.
- تأكيد asset المصدر الرسمي للـlogo والـsymbol والـlauncher.
- تحديد Frame المرجعي لكل شاشة auth وsplash وhome.
- تحديد هل Forgot password مطلوب بتدفق API حقيقي أم شاشة تصميمية فقط.
- بدء Phase 1 بالأصول والهوية فقط، ثم تشغيل فحوصات Flutter واختبار startup/launcher قبل الانتقال للـtokens.

## Phase 0 Audit — 2026-12-05

طريقة التحقق: Figma مفتوح على ملف Choco Delight، صفحات `01 — AR LIGHT` و`02 — AR DARK` و`03 — EN LIGHT` و`04 — EN DARK` ظاهرة في Layers، وFrame المرجع المحدد بعرض 430px. تم تشغيل `flutter run -d emulator-5554` والتقاط startup وHome فعليًا على Android Emulator API 37. لا تُعد أي نتيجة Passed قبل إكمال screenshot comparison لكل صف وثيم.

| Screen | Figma Frame | Flutter route/widget | Theme | Language | Expected | Actual | Mismatch | Severity | Suggested fix | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| Splash / startup | Brand Assets + launch reference | `SplashScreen` + Android launch resources | Light | AR | Brand launch artwork and logo proportions match | Native/Flutter startup rendered with brown surface and symbol; direct Figma asset match not yet established | Asset, spacing, and launcher/native transition still need direct comparison | P0 | Audit official logo/symbol assets, launcher icon, native splash, and Flutter splash as one identity flow | Failed |
| Home / shell | Home frame in `01 — AR LIGHT` | `HomePage` + `Header` + `BottomNav` | Light | AR | Header, hero, sections, cards and navigation match the 430px frame | Home rendered and usable on Emulator | Header hierarchy, card crop/spacing, typography, and bottom navigation differ visibly from the Figma reference | P0 | Fix shared shell and Home using measured Figma values | Failed |
| Categories | Categories frame | `CategoriesPage` | Light | AR | Figma category grid/list and spacing | Not manually opened in this audit pass | No screenshot comparison evidence | P1 | Capture and compare before editing | Pending |
| Category products | Category products frame | `CategoryProductsPage` | Light | AR | Product grid, filters, card ratio match | Not manually opened in this audit pass | No screenshot comparison evidence | P1 | Capture and compare before editing | Pending |
| Product details | Product details frame | `ProductPage` | Light | AR | Image, title, rating, price, quantity, CTA hierarchy match | Not manually opened in this audit pass | No screenshot comparison evidence | P1 | Capture and compare before editing | Pending |
| Search | Search frame | `SearchPage` | Light | AR | Search states and results/details flow match | Not manually opened in this audit pass | No screenshot comparison evidence | P1 | Test empty/loading/results/no-results/error states | Pending |
| Cart | Cart frame | `CartPage` | Light | AR | Cart rows, stepper, totals and empty state match | Not manually opened in this audit pass | No screenshot comparison evidence | P1 | Capture populated and empty states without placing an order | Pending |
| Checkout | Checkout frame | `CheckoutPage` | Light | AR | Steps, address, payment, coupon and totals match | Not manually opened in this audit pass | No screenshot comparison evidence; Place Order intentionally not tested | P0 | Compare guest/signed-in UI and validation without submission | Pending |
| Address / Payment | Address and payment frames | `AddressPage` / `PaymentPage` | Light | AR | Form geometry, cards, keyboard and validation match | Not manually opened in this audit pass | No screenshot comparison evidence | P1 | Test form and keyboard states without real submission | Pending |
| Auth | Sign in / Create account / Forgot password frames | `AuthPage` | Light | AR | Auth hierarchy, validation and translated errors match | Not manually opened; no real account created | No screenshot comparison evidence | P0 | Use non-submitting validation/error checks; confirm Forgot password API scope | Pending |
| Account / Orders / Loyalty / Settings | Corresponding frames | `AccountPage` / `OrdersPage` / `LoyaltyPage` / `SettingsPage` | Light | AR | Cards, metrics, preferences and states match | Not manually opened in this audit pass | No screenshot comparison evidence | P1 | Capture each state before changing code | Pending |
| Makers / Maker details | `AR LIGHT · Merchant Collections` / `AR LIGHT · Merchant Details` | `MakersPage` / `MakerDetailsPage` | Light | AR | Warm surface, maker identity, image-led cards, stats/offer hierarchy and products match | Emulator opened both flows; Makers shows a plain text `ActionCard`, Maker Details shows a generic hero plus flat text rows | Missing maker imagery/card hierarchy, product imagery, stats/offer treatment; raw English strings clip/mix inside RTL layout | P1 | Replace generic cards with Figma-shaped maker and product cards while preserving API data and navigation | Failed |
| All implemented screens | Same frames in `02`/`03`/`04` | Same widgets | Dark/Light | AR/EN | Four-state visual parity | Figma four pages confirmed; only AR Light Home was run/captured | Dark mode, LTR, and remaining screen states unverified | P1 | Run the full 4-way matrix before marking Passed | Pending |

### Audit evidence and gate

- Emulator: `sdk gphone64 x86 64`, Android 17 / API 37, viewport reported by Android logs as 1080×2400; Figma reference frame width 430.
- Build/install: `flutter run -d emulator-5554` completed and installed `app-debug.apk`.
- Startup screenshot: captured outside Flutter UI; no default Flutter logo was observed, but exact Figma identity match is not proven.
- Home screenshot: captured in AR Light after startup; functional rendering confirmed, visual parity not confirmed.
- Order Details remains Pending; no real Order was created and no Place Order/Confirm action was pressed.
- No code or Android resource was changed during this audit pass.

### Makers patch verification — 2026-12-05

- `MakersPage` and `MakerDetailsPage` were rebuilt with image-led cards, maker identity, rating/product stats, a structured hero, and product cards.
- Verification sequence completed: `dart format .`, `flutter analyze`, `flutter test`, `flutter build apk --debug --no-pub`; APK installed successfully on `emulator-5554`.
- Manual flow completed: Home → Makers → Maker Details. Navigation, image rendering, back affordance, and product card layout were visible and usable.
- Result remains `Failed` for visual parity: English API content still mixes/clips in the AR viewport, and the four theme/language matrix is not yet verified. This is a P1 follow-up, not a blocker for the tested flow.
- Cold-start recheck: after installing the generated APK and launching it directly with `adb/launcher`, the native splash transitioned to Home after the expected startup window. The earlier apparent blocker was an observation taken too early; Native Splash is not blocked by this test, but exact Figma identity parity remains unapproved.

### Order audit evidence — 2026-12-05

- `OrdersPage` was opened on the Emulator in guest state. The empty/sign-in-required state rendered and bottom navigation remained usable.
- `OrderDetailsPage` was not opened with fabricated data. Its only meaningful populated state requires `selectedOrder`, which requires a real order response; no Order was created and no Place Order/Confirm action was pressed.
- Result: Orders empty state remains `Pending` for visual parity; Order Details remains `Pending` by policy, not `Passed`.

### Shared shell patch verification — 2026-12-05

- Updated shared `Header`, `TopBar`, `BottomNav`, and `_BottomNavItem` in `lib/main.dart` with consistent warm surfaces, rounded controls, clearer selected state, preserved Semantics labels, and RTL-safe back affordance.
- Verification sequence completed after the patch: `dart format .`, `flutter analyze`, `flutter test`, `flutter build apk --debug --no-pub`; APK installed on `emulator-5554`.
- Manual flow completed: cold start → Home selected state → Orders selected state → Android system back → Account → Home via BottomNav. All tested transitions rendered and remained tappable.
- Result: shared shell functional check Passed; visual parity remains Pending until AR Dark, EN Light, and EN Dark are captured against their Figma frames.

### Identity patch verification — 2026-12-05

- Launcher Icon: replaced the default Flutter mipmap path with Choco Delight adaptive/round resources backed by the official symbol vector and cocoa background; `android:icon` and `android:roundIcon` now point to the branded mipmap resources.
- Native Splash: Light API 21+ and Android 12+ resources now use the light launch surface, with a dedicated night override using the dark launch surface. Flutter Splash continues to use the local Figma splash logo asset.
- Verification sequence completed: `dart format .`, `flutter analyze`, `flutter test`, `flutter build apk --debug --no-pub`; APK installed successfully on `emulator-5554`.
- Manual Android check: the branded icon was visible in the App Drawer, launching it displayed the branded Native Splash, and cold start reached Home without Flutter run.
- Result: Launcher/native startup functional check Passed. Exact Figma visual parity and AR Dark cold-start screenshot remain Pending.

### Tokens and typography verification — 2026-12-05

- Added centralized `AppColors`, `AppSpacing`, `AppRadii`, and `AppTypography` roles in `lib/core/theme/app_theme.dart`.
- Connected the shared shell to the token baseline without changing routes, API behavior, or data models.
- Verification sequence completed: `dart format .`, `flutter analyze`, `flutter test`, `flutter build apk --debug --no-pub`; APK installed on `emulator-5554`.
- Manual check: cold start reached Home; Home hierarchy, search field, selected BottomNav state, and primary Arabic text remained visible and tappable.
- Result: token baseline functional check Passed; full visual parity and all four theme/language screenshots remain Pending.

### Responsive and accessibility verification — 2026-12-05

- Emulator font scale was raised from `1.0` to `1.3` and restored to `1.0` after testing.
- Home and Orders were manually checked at the larger scale; headings, search, hero, empty state, TopBar, and BottomNav remained readable and tappable without visible clipping.
- Added explicit accessibility labels/tooltips for Home notifications and the shared `ProductCard`, while preserving existing BottomNav Semantics.
- Result: responsive/accessibility smoke check Passed for Home and Orders; full-screen matrix, small viewport, keyboard states, and screen-reader traversal remain Pending.

### Visual regression — Home theme pass — 2026-12-05

- First AR Dark comparison exposed a real P1 mismatch: Home used Light hardcoded text, surfaces, borders, and the Light maker symbol.
- Updated Home theme-sensitive components (`_HomeHeader`, `_HomeSearch`, `_HomeSectionTitle`, `_MakerStrip`, `_CategoryChips`, `_OfferStrip`, `_FeaturedProductStrip`) to use `ColorScheme` and the correct Light/Dark symbol asset.
- Manual verification after APK install: AR Dark Home rendered with readable contrast and dark surfaces; returning to AR Light preserved the light layout and navigation.
- Result: AR Dark/AR Light Home pass improved and functional regression check Passed; EN Light/EN Dark and remaining screens remain Pending.

### Figma measured values and fresh emulator recheck — 2026-12-05

مصدر القياس: Figma MCP/Inspector من الملف نفسه، وليس تقديرًا بصريًا.

| Reference | Measured Figma value | Flutter verification |
|---|---|---|
| `AR LIGHT · Splash` | `430 × 844`; background `#4B2616`; content horizontal padding `24`; logo group width `120`; logo-to-tagline gap `28`; tagline `Cairo Regular 15px`, line-height `22.5px`; tagline color `#FFFDF8`; decorative stroke `rgba(255,253,248,0.13)` | Cold start on Emulator showed branded splash and then Home. Functional startup Passed; visual parity remains Failed because the observed logo/tagline placement and decorative treatment do not yet match the measured Frame exactly. |
| `AR LIGHT · Home` | `415 × 1383`; background `#F9F5ED`; horizontal padding `24`; bottom padding `100`; header height `72`; search height `50`; search radius `16`; hero radius `22`; surface `#FFFDF8`; primary text `#2C1D15`; secondary text `#806D60`; card border `rgba(75,38,22,0.16)` | Fresh APK installed and Home opened on the same Emulator. Color baseline now uses the measured values. Layout/typography/card proportions still differ from the Figma Frame, so Home remains Failed for visual parity. |

تعديل القيم المؤكدة تم حصره في `lib/core/theme/app_theme.dart`، مع إبقاء القيم غير المقروءة من Inspector Pending وعدم استنتاجها.

### Fresh APK/manual evidence — 2026-12-05

- Verification sequence after the token change completed in order: `dart format .`, `flutter analyze`, `flutter test`, `flutter build apk --debug --no-pub`.
- `flutter analyze`: no issues. `flutter test`: all tests passed. Debug APK build: succeeded.
- APK installed on `sdk gphone64 x86 64` / Android API 37 using `adb install -r`.
- Cold start was exercised from the launcher. Branded splash rendered, then Home rendered after startup; no real account or Order was created.
- Result: startup functional check Passed; Splash visual parity Failed; AR Light Home visual parity Failed; other theme/language/screen rows remain Pending until separately captured and compared.

### Catalog audit continuation — Categories and Category Products — 2026-12-05

| Screen | Figma Frame | Flutter route/widget | Theme | Language | Expected | Actual | Mismatch | Severity | Suggested fix | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| Categories | `AR LIGHT · Category Browser` (`4:3011`, `430×844`, fill `#F9F5ED`) | `CategoriesPage` | Light | AR | Header, filter chips, category grid/list, spacing and custom bottom navigation match | Opened on Emulator after Home → Categories; category list and filter chips render and are tappable | Header/back/search geometry, row density, chip proportions, card radius/border, typography and bottom-nav proportions differ from Figma; some maker names remain English in AR | P1 | Rebuild Categories from measured Figma geometry while preserving category data and navigation | Failed |
| Category Products | `AR LIGHT · Category Products` (`4:1953`, `430×1666.4`, corner radius `28`) | `CategoryProductsPage` | Light | AR | Product grid, image ratio, filters, price/rating hierarchy and scroll state match | Frame is present in Figma and route/widget exists; Emulator route was not reached from the current seeded category list during this pass | No valid Emulator screenshot comparison for this frame yet | P1 | Reach through a deterministic seeded category/product path, then capture and compare without changing data | Pending |

Evidence notes:

- Android system Back from Categories returned to Home and remained functional.
- No Order, account, or external mutation was created during this catalog audit.
- Category Products remains Pending rather than Passed because a Figma Frame alone is insufficient without an Emulator screenshot of the same state.

### Search, Orders, and Account audit continuation — 2026-12-05

| Screen | Figma Frame | Flutter route/widget | Theme | Language | Expected | Actual | Mismatch | Severity | Suggested fix | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| Search / initial state | Search reference was not uniquely identifiable in the visible AR LIGHT layer set | `SearchPage` | Light | AR | Search header, field, filters, empty/loading/results/error states match a named Figma frame | Opened from Home; initial empty state rendered. Keyboard opened successfully and did not visibly clip the screen | No unique Figma Frame was available for a same-state visual comparison; keyboard copy and hierarchy remain unverified against design | P1 | Identify the exact Search Frame in Figma, then compare empty/results/error states | Pending |
| Orders / guest empty | `AR LIGHT · My Orders — Empty` | `OrdersPage` | Light | AR | Empty/sign-in-required card, header and selected navigation match | Opened from bottom navigation; guest empty state rendered and Android Back returned to Home | Visual comparison against the exact empty Frame is not yet captured; current bottom navigation/card proportions differ from the Figma catalog shell | P1 | Capture the exact Figma empty frame and tune shared shell/empty-state geometry | Pending |
| Account / guest | `AR LIGHT · Profile` | `AccountPage` | Light | AR | Profile card, loyalty summary, settings grid, sign-out and guest handling match | Account screen rendered with profile/loyalty/settings cards; no account was created and no external mutation occurred | Figma-vs-Emulator screenshot pair not yet captured; exact card spacing, iconography and typography remain unverified | P1 | Capture Profile Frame at 430px and compare each card/state | Pending |

Manual safety evidence:

- Search keyboard was opened and dismissed with Android Back; no real account or Order was created.
- Orders stayed in guest/empty state; Order Details remains Pending by policy.
- No Place Order, Confirm, password submission, or account creation was pressed.

### Settings and Loyalty audit continuation — 2026-12-05

| Screen | Figma Frame | Flutter route/widget | Theme | Language | Expected | Actual | Mismatch | Severity | Suggested fix | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| Settings | `AR LIGHT · Settings` | `SettingsPage` | Light | AR | Grouped preference cards, language selector, theme switch, notification state and bottom navigation match | Opened from Account; sections, Arabic language selection and theme switch rendered and remained tappable | Exact Figma screenshot pair still missing; spacing/iconography not approved | P1 | Capture Figma Settings frame and compare card geometry/state-by-state | Pending |
| Settings | `AR LIGHT · Settings` | `SettingsPage` | Dark | AR | Dark surfaces, text contrast, switches and navigation match | Dark mode toggled on Emulator and returned to Light | Settings cards stayed predominantly light on a dark page, producing a clear theme mismatch | P1 | Add dark surface/border/icon tokens to every Settings card and retest AR Dark | Failed |
| Loyalty | `AR LIGHT · Loyalty — State Overview` | `LoyaltyPage` | Light | AR | Loyalty summary/points/rewards states match; guest state is deliberate | Guest Loyalty state opened without account creation; sign-in-required card rendered | Exact Figma guest-state screenshot pair not yet captured | P1 | Compare guest and authenticated design states without creating a real account | Pending |

Safety: dark mode was restored to Light after the check. No account, Order, or external mutation was created.

### Auth/Checkout blocker audit — 2026-12-05

Figma evidence:

- `AR LIGHT · Sign In — Variant 02` node `4:177`, Frame `430×844`, background `#F9F5ED`, content horizontal padding `24px`, inputs `46px` high with `14px` radius, input surface `#F4EBDC`, primary button `#4B2616`, primary heading `Cairo ExtraBold 23px`, muted paragraph `Cairo Regular 14px`.
- `AR LIGHT · Create Account` node `4:6`, Frame `430×844`; the Frame includes full name, mobile, email, password, consent checkbox, and primary create-account CTA.

| Screen/flow | Expected | Actual | Blocker | Status |
|---|---|---|---|---|
| Sign in | Open Auth from a visible app entry point, then test validation/keyboard without submitting | Header control produced a ripple but did not navigate to Auth; no other safe guest entry reached `AuthPage` | Auth route is not reachable from the current seeded Emulator state | Blocked |
| Create account | Reach from Sign in and test local validation only | Cannot reach Sign in/Create Account through the current UI | Same Auth entry blocker; no real account may be created as a workaround | Blocked |
| Forgot password | Reach from Sign in and test UI-only state | Cannot reach Sign in | Same Auth entry blocker; no API submission attempted | Blocked |
| Cart → Checkout | Reach with a local/populated cart and test address/payment/coupon without Place Order | Current Emulator flow did not expose a reachable product/add-to-cart path; Checkout could not be entered safely | No seeded local cart fixture and no safe product route available in this pass | Blocked |

Required unblocker before continuing these tests:

1. Fix or expose the existing guest navigation entry to `AuthPage` (likely the Home header `onAccount` route) without changing API behavior; or provide a safe, non-submitting QA route/fixture.
2. Provide a local seeded cart fixture or a reachable product/add-to-cart flow; do not create an Order.
3. Rebuild/install and retest the affected flow on Emulator before marking any Auth/Checkout screen.

No code was changed during this blocker check. No account, Order, Place Order, Confirm, or credential submission was performed.

### Auth/Checkout unblock verification — 2026-12-05

Scope of the fix: `lib/main.dart` only.

- Guest Account in Bottom Navigation now routes to the existing `AuthPage`/Sign in screen instead of opening a guest Account screen.
- A debug-only `QA Cart` action seeds one in-memory product from the local catalog fixture and opens Cart. It is guarded by `kDebugMode`, does not call an API, and does not create an Order.
- Product Details Add to Cart now opens Cart after the in-memory add, preserving the existing cart behavior and avoiding a dead-end CTA.

Verification sequence completed after the Flutter changes: `dart format .`, `flutter analyze`, `flutter test`, `flutter build apk --debug --no-pub`; all succeeded. APK installed successfully on the Android Emulator.

Manual Emulator evidence:

| Flow | Result | Status |
|---|---|---|
| Guest Bottom Navigation → Account | Opened Sign in screen | Passed functionally; visual parity remains Failed/Pending against all four Figma variants |
| Sign in → Create Account | Create Account opened from the existing switch link | Passed functionally; visual parity remains Failed/Pending |
| Home → QA Cart | Local in-memory product appeared in Cart | Passed functionally; QA-only control is not release UI |
| Cart → Checkout | Checkout opened with the local item and totals | Passed functionally; no Order submission |
| Checkout → Address | Address screen opened | Passed functionally; save/submit not exercised |
| Checkout → Payment | Payment screen opened and methods rendered | Passed functionally; no real payment or confirmation |

Safety: no real account, Order, Place Order, Confirm, payment, or credential submission was performed. The previous Auth/Checkout Blocker is resolved for safe UI QA; visual parity work remains open.

### Auth visual verification after unblock — 2026-12-05

The earlier Blocked rows above describe the pre-fix state. They are superseded for reachability by the evidence below.

| Screen | Figma Frame | Emulator evidence | Result | Status |
|---|---|---|---|---|
| Sign in | `AR LIGHT · Sign In — Variant 02` (`4:177`) | Guest Bottom Navigation → Account opened Sign in on the installed APK; logo, badge, heading, two inputs, CTA and secondary action rendered | Reachability passed; remaining pixel-level comparison and AR Dark/EN Light/EN Dark evidence are still open | Pending |
| Create Account | `AR LIGHT · Create Account` (`4:6`) | Sign in → Create Account opened on the installed APK; full name, mobile, email, password, consent checkbox and CTA rendered | Reachability passed; remaining pixel-level comparison and other theme/language evidence are still open | Pending |

The Auth controls were not submitted. No account or credential was created.

### Settings Dark Mode verification — 2026-12-05

| Screen | Previous evidence | Change | Emulator evidence | Status |
|---|---|---|---|---|
| Settings · AR Light | Settings had been opened previously; exact parity was pending | Replaced fixed Light-only card, border, text, icon, choice, switch and notice colors with Theme `ColorScheme` roles | QA Settings opened on the installed APK; Light cards rendered correctly | Passed functionally; visual parity remains Pending against the exact Figma frame |
| Settings · AR Dark | Previous audit recorded Light cards on a dark page | Same scoped Settings component update | Dark toggle changed page, cards, borders and text to dark surfaces; state was restored to Light | Passed functionally; exact Figma pixel comparison remains Pending |

QA Settings is Debug-only and does not call Preferences API for the guest state. No account, Order, or external mutation was created.

### Global color tokenization — first batch — 2026-12-05

- Audit found approximately 325 color literals in `lib/main.dart`; the dominant values were Light-only cocoa, surface, ink and muted colors.
- Added dynamic ThemeData roles for cards, inputs, dividers and switches in `lib/core/theme/app_theme.dart`.
- Converted the Search empty state to `ColorScheme` roles.
- Rebuilt and installed the APK, then manually verified Home → QA Settings → Dark toggle → Light restore on Android Emulator.
- Result: first shared-theme batch Passed functionally. Full-page color migration remains open and must continue in small verified batches; no screen is visually Passed yet.

### Auth color tokenization — second batch — 2026-12-05

- Auth header, badge, headings, subtitles, validation errors, inputs, primary CTA and secondary CTA now use `ColorScheme` roles.
- The dark `primary` token was adjusted centrally to a lighter cocoa accent so Auth CTA contrast remains readable on the dark surface.
- Verification: APK rebuilt/installed; guest Account → Sign in rendered in Light and Dark; Dark CTA contrast was rechecked; state restored to Light.
- Result: Auth theme behavior Passed functionally. Exact four-way Figma pixel parity remains Pending. Cart and Checkout are the next tokenization batch.

### Cart color tokenization — third batch — 2026-12-05

- Cart title, navigation control, progress steps, address/payment cards, product rows, wholesale note, summary and empty state now use `ColorScheme` roles.
- Verification: APK rebuilt/installed; QA Cart rendered in Light and Dark; Cart → Checkout remained reachable; no Place Order or Confirm action was pressed.
- Result: Cart theme behavior Passed functionally. Exact Figma pixel parity remains Pending. Checkout component colors are the next batch.

### Checkout color tokenization — fourth batch — 2026-12-05

- Checkout header, progress steps, brand card, address/payment cards, product rows, wholesale note, coupon panel, summary, error text and bottom CTA now use Theme `ColorScheme` roles.
- Central dark primary contrast is shared with Auth and Cart.
- Verification: APK rebuilt/installed; Cart → Checkout was opened in Light and Dark; Address/Payment navigation remained available; Place Order/Confirm was not pressed.
- Result: Checkout theme behavior Passed functionally. Exact four-way Figma pixel parity remains Pending. Address and Payment are next tokenization targets.

### Address and Payment color tokenization — fifth batch — 2026-12-05

- Address map, header, bottom sheet, inputs, ChoiceChips, checkbox, errors and save CTA now derive colors from the active Theme.
- Payment header, security notice, method cards, disabled states, selected state, footer and CTA now derive colors from the active Theme.
- Verification: Checkout → Address and Checkout → Payment were opened in Light and Dark on the installed APK; address save and payment confirmation were not executed.
- Result: Address and Payment theme behavior Passed functionally. Exact four-way Figma pixel parity remains Pending. Remaining hardcoded colors are primarily in account/catalog/order/legacy detail widgets and will be handled in later batches.

Additional validation evidence:

- On the installed APK, Create Account → primary CTA with all fields empty stayed on the same screen and displayed a local Arabic validation message.
- The consent checkbox is now required locally before the existing `onSubmit` callback can run.
- No credential, account, or API submission was made during this check.

### Account, Orders and Loyalty color tokenization — sixth batch — 2026-12-05

- Account/Profile cards, loyalty balance card, profile actions and sign-out control now use active `ColorScheme` roles for surfaces, borders, text, icons and CTA states.
- Orders shell, loading indicator, order cards and guest/error/empty states now use active `ColorScheme` roles; status colors remain semantic status accents.
- Loyalty shell, points balance, progress indicator, preview cards, coupons empty state and guest/error states now use active `ColorScheme` roles.
- Scope stayed limited to `lib/main.dart`; no account, order, payment or API mutation was added.

Verification evidence:

| Screen / flow | Emulator evidence | Status |
|---|---|---|
| Orders · guest · AR Light | Installed APK → Home → Orders; Arabic guest state rendered with header, empty card and bottom navigation | Passed functionally; exact Figma parity remains Pending |
| Orders · guest · AR Dark | QA Settings dark toggle changed Settings to dark, but navigating to Orders returned a Light-rendered route; this is a cross-route theme-state blocker, not accepted as a screen pass | Blocked |
| Account/Profile | Guest bottom navigation intentionally opens Auth; no real account was created | Pending safe QA route |
| Loyalty | Requires authenticated token for the content state; no real account/token was created | Pending safe QA route |

Required verification sequence after the Flutter edit completed: `dart format .`, `flutter analyze` (no issues), `flutter test`, `flutter build apk --debug --no-pub`; the resulting APK installed successfully on the Android Emulator.

Bugs:

- Page/flow: Settings → Home/Orders theme propagation.
- Steps: Open QA Settings, toggle Dark, navigate to Orders from the shared bottom navigation.
- Expected: Orders uses the AR Dark surface, text, borders and controls.
- Actual: Settings shows Dark, but Orders renders Light surfaces.
- Console/API error: none observed; no API request or mutation involved.
- Priority: P1 because it prevents reliable Dark-mode visual verification across routes.

Recommended next step: isolate and fix the shared theme-state propagation, then add Debug-only QA routes for Account/Profile and Loyalty so their guest-safe states can be verified without creating an account.

### Theme state propagation fix — 2026-12-05

- Root cause confirmed in `lib/main.dart`: Settings used a `VoidCallback` that toggled the app theme, while Settings also maintained its own target value. This could leave the shared `MaterialApp.themeMode` out of sync during route navigation.
- Changed the shared callback to `ValueChanged<bool>` and pass the requested final value from Settings. Home still uses a normal toggle by sending `!dark`.
- Verification sequence: `dart format .`, `flutter analyze`, `flutter test` (`2/2` passed), `flutter build apk --debug --no-pub`; APK installed successfully.
- Emulator evidence: QA Settings → Dark → Orders kept the Dark theme after navigation and rendered the dark Orders shell, card, icon surface and bottom navigation. QA Settings → Light restored the Light theme.
- Result: the previous Dark propagation blocker is resolved functionally. Exact Figma four-variant visual parity remains Pending.

### Debug startup blocker and Account/Loyalty QA routes — 2026-12-05

- Startup blocker diagnosis: Android logcat showed no crash or Dart exception, but severe first-frame starvation (`Skipped 254/364 frames`, approximately six-second frame stalls) while Debug initialized catalog/network and storage services.
- Debug-only startup now uses the local catalog fixture immediately, skips checkout-config network initialization, and skips session restoration. Release startup behavior remains unchanged.
- Added Debug-only `QA Account` and `QA Loyalty` controls. They open `AccountPage(user: null)` and `LoyaltyPage(token: null)` without creating an account, token, Order or API mutation.
- QA controls are width-constrained and wrapped to the Emulator viewport so all four controls remain visible.

Manual Emulator evidence after APK reinstall:

| Screen / state | Evidence | Status |
|---|---|---|
| Startup → Home | Splash completed after the Debug startup isolation; Home and all QA controls became reachable | Passed functionally |
| Account/Profile · AR Light | QA Account opened the guest-safe Profile layout with account card, points card, action grid and sign-out control | Passed functionally; Figma parity Pending |
| Account/Profile · AR Dark | QA Account opened after shared Dark toggle; surfaces, borders, text and points card rendered Dark | Passed functionally; Figma parity Pending |
| Loyalty · AR Light | QA Loyalty opened the guest-safe sign-in message and coupons empty state | Passed functionally; Figma parity Pending |
| Loyalty · AR Dark | QA Loyalty opened after shared Dark toggle; message card, coupons card and navigation rendered Dark | Passed functionally; Figma parity Pending |
| Theme restore | QA Settings returned the Emulator to Light after Dark verification | Passed |

No real account, token, Order, payment, credential or external mutation was used.

### Categories and Search dark surface tokenization — 2026-12-06

- Categories browser header, filter chips, maker directory cards, icon buttons, borders and text now derive from the active `ColorScheme`.
- Category Products shared header, search shell and product cards now derive their main surfaces, borders, text, icons and controls from the active `ColorScheme`.
- Search header, input fill, back button, category chips, empty state and result labels now derive from the active `ColorScheme`.
- Brand/semantic accents such as the chocolate hero, product badges and rating stars remain intentionally branded rather than being replaced by neutral surface tokens.

Verification:

- `dart format .` completed.
- `flutter analyze` completed with no issues.
- `flutter test` completed with 2/2 tests passing.
- `flutter build apk --debug --no-pub` completed and APK installation succeeded.
- Emulator Light: Categories rendered with the expected Light surfaces and cards after the patch.
- Emulator Dark: the affected screens were audited before the patch and showed the original Light-only surfaces; the patch removes those literals from the affected components. A final Dark toggle transition on this run was delayed by the emulator Settings interaction and is not marked as a final visual Pass until repeated successfully.

Status: Categories and Search functional verification Passed; exact Figma parity and final post-patch Dark screenshot evidence remain Pending.
