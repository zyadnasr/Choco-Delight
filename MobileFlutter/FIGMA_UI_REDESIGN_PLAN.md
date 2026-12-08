# Choco Delight Mobile — Figma UI Alignment Plan

## الهدف

إعادة بناء واجهة تطبيق Flutter لتطابق تصميم Choco Delight الموجود في Figma بصريًا ووظيفيًا، مع دعم:

- Arabic / RTL وEnglish / LTR.
- Light Mode وDark Mode.
- جميع حالات التحميل، الخطأ، الفراغ، النجاح، وعدم الاتصال.
- Android launcher icon وnative launch screen وFlutter splash بهوية Choco Delight.
- الحفاظ على التدفقات الحالية وAPI والـBusiness Rules بدون تعديل Prisma schema أو migrations.

مصدر التصميم الأساسي:

`https://www.figma.com/design/zIabOQeRsYJGQ48vti3Uc1/Choco-Delight?node-id=0-1&p=f&t=6ZJxdLgMpriqgGno-0`

صفحات التصميم الظاهرة في ملف Figma:

- `Brand Assets — Choco Delight`
- `01 — AR LIGHT — Arabic / Light Mode`
- `02 — AR DARK — Arabic / Dark Mode`
- `03 — EN LIGHT — English / Light Mode`
- `04 — EN DARK — English / Dark Mode`

## قواعد إلزامية لكل موديل ينفذ الخطة

- لا تعمل commit أو push.
- استخدم PowerShell.
- استخدم `npm.cmd` و`npx.cmd` عند الحاجة.
- استخدم `apply_patch` لأي تعديل في الملفات.
- لا تطبع Database credentials أو JWT secrets أو Environment values.
- لا تعدل Prisma schema أو migrations.
- لا تنشئ Order حقيقي أثناء الاختبار.
- لا تنشئ حسابًا حقيقيًا جديدًا إلا بتفويض صريح وبيانات اختبار مخصصة.
- لا تصلح Bug خارج المرحلة الحالية.
- قبل كل تعديل: اشرح السبب ونطاق التعديل.
- بعد كل تعديل Flutter شغّل بالترتيب:

  1. `dart format .`
  2. `flutter analyze`
  3. `flutter test`
  4. `flutter build apk --debug --no-pub`
  5. ثبّت APK واختبر التدفق المتأثر على Emulator.

- إذا أصبح Emulator offline أو اختفت نافذته أو ظهر Blocker يمنع الاختبار: توقف وأبلغ المستخدم.

## الوضع الحالي والمشاكل المعروفة

### التنفيذ الحالي

- Flutter app موجود في `D:\Choco Delight\MobileFlutter`.
- الواجهة الأساسية مجمعة بدرجة كبيرة في `lib/main.dart`.
- التطبيق يستخدم `material_ui` و`http` و`flutter_secure_storage`.
- الأصول الحالية داخل `MobileFlutter/assets` هي PNG/JPG، وتشمل `logo-light.png` و`logo-dark.png` و`symbol-light.png` و`symbol-dark.png`.
- Android manifest ما زال يستخدم `@mipmap/ic_launcher` من الأيقونات الحالية.
- launch resources الحالية تحتاج مراجعة لأنها لا تمثل هوية Choco Delight المطلوبة.
- تم تنفيذ سلوك RTL وترجمة عربية أساسية، لكنها تحتاج استكمالًا ومراجعة مقابل Figma.

### الفجوات المؤكدة من Manual QA والصور

- شعار التطبيق يظهر كصورة داخل Header مع اختلاف واضح في الخلفية/المقاس عن تصميم Figma.
- شكل Header وBottom Navigation لا يطابقان Figma.
- لا توجد هوية صحيحة للتطبيق خارج التطبيق على Android launcher.
- Splash الحالية تبدو كـFlutter/default branding وليست شاشة هوية Choco Delight.
- Sign in وCreate account لا يطابقان شاشات Figma.
- Forgot password غير مكتملة أو غير مطابقة للتصميم.
- التصميم العام الحالي ليس مطابقًا للـspacing والـtypography والـcards والـbuttons الموجودة في Figma.
- بعض النصوص الديناميكية القادمة من API تحتاج قرارًا واضحًا: ترجمة catalog data من الخادم أم mapping محلي مؤقت.

## منهج التنفيذ

لا يتم تنفيذ كل التطبيق في تعديل واحد. كل مرحلة لها نطاق مستقل، ولقطة مرجعية من Figma، وتدفق اختبار واضح.

### المرحلة 0 — Baseline وFigma audit

الهدف: تثبيت مصدر الحقيقة قبل كتابة UI جديد.

المهام:

- مراجعة كل Frame مطلوب في صفحات AR/EN وLight/Dark.
- تسجيل أبعاد الشاشات، margins، paddings، radii، shadows، colors، font sizes، font weights، icon sizes.
- حصر كل الـassets المطلوبة: logo، symbol، launcher icon، splash artwork، product imagery، icons.
- ربط كل Frame بالـFlutter screen الحالية.
- حفظ جدول gap analysis داخل الخطة أو ملف منفصل.
- تحديد ما هو static asset وما هو API-driven data.

مخرجات المرحلة:

- `FIGMA_SCREEN_MAP.md` أو قسم محدث في هذا الملف.
- جدول `Figma frame → Flutter widget/screen → test case`.
- لا يتم تعديل الكود في هذه المرحلة.

بوابة القبول:

- لا يوجد Frame أساسي مجهول.
- كل mismatch له أولوية ونطاق واضح.

### المرحلة 1 — Brand assets وApp identity

الهدف: إصلاح الهوية قبل باقي الشاشات.

المهام:

- اختيار SVG/PNG الرسمي من صفحة Brand Assets بعد التأكد من أبعاده وشفافيته.
- إضافة نسخة logo مناسبة للخلفية الفاتحة ونسخة للخلفية الداكنة.
- عدم وضع SVG داخل wrapper يفرض `100% x 100%` إذا كان ذلك يغير أبعاده الأصلية.
- ضبط logo داخل Header بمقاس ومكان Figma، وليس كصورة عشوائية داخل Row.
- تجهيز Android adaptive launcher icon وforeground/background من الأصول الرسمية.
- تحديث `android/app/src/main/AndroidManifest.xml` فقط بعد تجهيز icon resources.
- مراجعة iOS AppIcon إن كان نطاق التسليم يشمل iOS.
- إعادة تصميم native launch screen في Android resources لتظهر هوية Choco Delight قبل تشغيل Flutter.
- إعادة تصميم Flutter Splash بنفس palette والـlogo والـspacing الموجود في Figma.
- تحديد هل الـsplash static أم animation، وعدم إضافة motion غير موجود في التصميم.

الملفات المحتملة:

- `assets/`
- `pubspec.yaml`
- `android/app/src/main/res/`
- `android/app/src/main/AndroidManifest.xml`
- `lib/main.dart` أو ملف splash مستقل بعد refactor.

بوابة القبول:

- launcher icon صحيح من Home screen.
- native launch screen لا يظهر فيها Flutter default branding.
- Flutter splash وHeader يستخدمان نفس الهوية والألوان.
- لا يوجد halo أو مستطيل خلف الشعار.

### المرحلة 2 — Design tokens وTypography

الهدف: منع اختلاف كل صفحة عن الأخرى.

المهام:

- إنشاء ملف tokens مركزي للألوان، الخلفيات، النصوص، الحدود، radii، spacing، elevations.
- تعريف Light وDark tokens منفصلين طبقًا لـFigma.
- مراجعة الخط المستخدم في Figma وتحديد أقرب font متاح أو إضافة font مرخص داخل assets.
- ضبط `ThemeData` و`ColorScheme` وعدم ترك ألوان hard-coded داخل الصفحات.
- إنشاء مكونات مشتركة:
  - `BrandLogo`
  - `AppScaffold`
  - `AppTopBar`
  - `AppBottomNav`
  - `PrimaryButton`
  - `SecondaryButton`
  - `DesignCard`
  - `SectionHeader`
  - `EmptyState`
  - `LoadingState`
  - `ErrorState`
  - `QuantityStepper`

بوابة القبول:

- تغيير theme token واحد ينعكس في كل الشاشات.
- Light/Dark لا يغيران layout أو يؤديان إلى contrast ضعيف.

### المرحلة 3 — App shell وNavigation

الهدف: جعل الإطار العام مطابقًا لـFigma قبل الصفحات الداخلية.

المهام:

- إعادة بناء Header حسب Figma: logo، account، language، theme، spacing، hit areas.
- إعادة بناء Bottom Navigation حسب التصميم، لا باستخدام الشكل الافتراضي إذا كان يختلف عن Figma.
- مطابقة selected/unselected states وbadge للـCart.
- دعم RTL الحقيقي: ترتيب العناصر، اتجاه الأسهم، مواضع badges، transitions.
- تحديد navigation model واضح بدل switch ضخم داخل `main.dart` عند الحاجة.
- ضبط SafeArea وkeyboard insets وscroll behavior.

بوابة القبول:

- Header وBottom Nav يطابقان Frames الأربعة.
- كل عنصر قابل للمس بمساحة مناسبة.
- لا يوجد overflow في RTL أو Dark mode.

### المرحلة 4 — Localization وRTL/LTR

الهدف: ترجمة فعلية وليست مجرد قلب اتجاه.

المهام:

- نقل النصوص إلى localization source مركزي، ويفضل `arb` + Flutter localization إذا لم يتعارض مع بنية المشروع.
- إضافة مفاتيح لكل النصوص الثابتة، رسائل validation، حالات API، empty states، buttons، labels.
- عدم ترجمة أسماء المنتجات/الصناع القادمة من API إلا بعد قرار product واضح.
- إضافة Arabic copy مطابق لصفحة Figma AR، وليس ترجمة حرفية غير مناسبة.
- مراجعة pluralization مثل item/items وproduct/products وpoints.
- مراجعة اتجاه الأيقونات والأسهم، وليس النص فقط.
- اختبار تبديل اللغة من كل نقطة تسمح بها Figma.

بوابة القبول:

- AR LIGHT وAR DARK يعرضان النصوص العربية بالكامل في الشاشات المشمولة.
- EN LIGHT وEN DARK يحتفظان بالإنجليزية.
- لا توجد كلمات إنجليزية غير مقصودة داخل labels أو buttons أو errors.

### المرحلة 5 — Home وCatalog وSearch

الهدف: مطابقة أول تجربة للمستخدم.

المهام:

- إعادة بناء Home حسب Frame Figma: hero/header، greeting، search، category sections، maker sections، best sales.
- مطابقة card image crop وaspect ratio وtitle/price placement.
- ربط Search screen بتصميمه الحقيقي بدل TextField inline فقط.
- حالات Search: empty query، loading، results، no results، API error.
- Categories list/grid حسب Figma.
- Category products screen.
- Product details screen: image، title، rating، price، quantity، Add to cart، wholesale note.

بوابة القبول:

- Home/Category/Product/Search screenshots تقارب Figma على Emulator بنفس viewport.
- Search يفتح من Home، يعرض النتائج، ويفتح Product details.
- الصور لا تتمدد أو تقص بشكل يخالف Figma.

### المرحلة 6 — Auth وAccount

الهدف: إصلاح كل شاشات الهوية والحساب.

المهام:

- Sign in مطابق لـFigma AR/EN Light/Dark.
- Create account مطابق.
- Forgot password: تحديد هل endpoint موجود أم يلزم empty state واضح؛ عدم اختراع API غير موجود.
- Password visibility، validation، loading، API errors، keyboard behavior.
- Account screen، role، orders، loyalty، settings.
- حفظ الجلسة بدون تسريب token.
- بعد Sign out: مسح بيانات session-only مثل العنوان المحلي من الذاكرة.

بوابة القبول:

- كل حالات auth مطابقة بصريًا.
- الأخطاء مفهومة ومترجمة.
- لا يظهر عنوان أو بيانات مستخدم سابق في Guest state.

### المرحلة 7 — Cart وCheckout

الهدف: توحيد واجهة الشراء مع الحفاظ على قواعد الأمان.

المهام:

- Cart card، quantity stepper، totals، empty state.
- Checkout steps والـdelivery address والـpayment method.
- Guest checkout وsigned-in checkout بشكل منفصل بصريًا وبيانيًا.
- Coupon field وحالات valid/invalid/minimum/expired/usage limit.
- لا يتم تنفيذ Place Order في UI QA؛ يتم اختبار الوصول إلى confirmation فقط بدون إرسال.
- مراجعة wholesale MOQ ورسائل server validation.

بوابة القبول:

- totals صحيحة في كل حالة.
- كوبون صالح يغير subtotal/total بدون Order.
- كوبون فاشل يمسح أي كوبون سابق ولا يترك discount وهميًا.
- العنوان لا يتسرب بين المستخدم والضيف.

### المرحلة 8 — Orders وLoyalty وMakers وSettings

الهدف: إنهاء الشاشات الثانوية بنفس النظام البصري.

المهام:

- Orders list/details، loading/error/empty.
- Loyalty summary، points، rewards، member offers.
- Makers list/details/products.
- Settings: Dark mode، RTL، notifications، preferences.
- مطابقة labels والcards والspacing مع Figma.

بوابة القبول:

- كل screen لها Light/Dark وAR/EN states.
- Back navigation ثابت من Android system back وtop bar.

### المرحلة 9 — Responsive وAccessibility وMotion

المهام:

- اختبار الشاشات الصغيرة والكبيرة والـfont scale.
- Semantics labels للأيقونات والأزرار.
- contrast وfocus/keyboard navigation حيث ينطبق.
- hit targets لا تقل عن المقاس العملي المناسب.
- مراجعة animations مقابل Prototype Figma فقط.
- منع النصوص من overflow أو clipping في AR/EN.

### المرحلة 10 — Visual QA وRegression

لكل شاشة:

1. شغّل التطبيق على Emulator نظيف.
2. اختبر EN LIGHT.
3. اختبر EN DARK.
4. اختبر AR LIGHT.
5. اختبر AR DARK.
6. التقط screenshot بنفس viewport.
7. قارن مع Frame Figma.
8. سجّل mismatch مع severity وسبب وملف الإصلاح.
9. أعد التدفق الوظيفي المتأثر.

قائمة التدفقات النهائية:

- Splash/startup.
- Home/header/bottom nav.
- Categories/products/product details.
- Search/no results/result/details.
- Cart/badge/quantities.
- Checkout/guest/signed-in/address/payment/coupon.
- Sign in/create account/forgot password.
- Orders/order details.
- Account/loyalty/settings.
- Makers/maker details.
- RTL/LTR.
- Light/Dark.
- API loading/errors/offline.

## ترتيب التنفيذ المقترح

1. Phase 0: Figma audit.
2. Phase 1: assets, launcher icon, native splash, Flutter splash.
3. Phase 2: tokens and shared components.
4. Phase 3: app shell and navigation.
5. Phase 4: localization and RTL/LTR.
6. Phase 5: Home/catalog/search.
7. Phase 6: auth/account.
8. Phase 7: cart/checkout.
9. Phase 8: orders/loyalty/makers/settings.
10. Phase 9: accessibility/responsive/motion.
11. Phase 10: full visual regression and release checklist.

## Definition of Done

- كل Frame أساسي في Figma له شاشة Flutter مقابلة.
- لا يوجد default Flutter logo أو default launch screen.
- launcher icon مطابق للأصل.
- Logo لا يحتوي خلفية غير مقصودة ولا اختلافًا عن لون surface.
- كل النصوص الثابتة مترجمة في AR وموجودة في localization source.
- RTL يقلب layout والأيقونات ذات الاتجاه، وليس النصوص فقط.
- Light/Dark مطابقان للـtokens في Figma.
- كل API state له loading/error/empty/success UI.
- Search وAuth وCheckout مطابقة وظيفيًا وبصريًا.
- لا يوجد Order حقيقي أثناء QA.
- `dart format .` ناجح.
- `flutter analyze` بلا issues.
- `flutter test` ناجح.
- `flutter build apk --debug --no-pub` ناجح.
- Manual QA النهائي موثق بتقرير Passed/Failed/Blocked/Bugs.
- لا يوجد commit أو push إلا بتعليمات منفصلة وصريحة من صاحب المشروع.

## Audit Gate — 2026-12-05

Phase 0 audit has started and is not complete. The Emulator and Figma are available, but only startup and AR Light Home have been captured in this pass. Therefore no implemented screen is Passed. The recorded P0 findings are: startup/identity assets, Home shared shell/header/bottom navigation, Auth, and Checkout. Remaining screens and all AR Dark/EN Light/EN Dark states are Pending until they have their own Figma-vs-Emulator screenshots.

The next authorized implementation step after completing the remaining audit rows is Phase 1 in this order: Makers, Maker Details, Order Details review without creating an Order, shared Header/Bottom Navigation, Launcher Icon, native/Flutter Splash, tokens/typography, responsive/accessibility, then full visual regression. Before the first code change, document the affected screen, evidence, changed files, reason, and manual Emulator test plan.

### Makers audit evidence — 2026-12-05

- `MakersPage`: opened on Android Emulator. The current `ActionCard` exposes maker name/tagline/count as a flat list row with no maker image or Figma-level hierarchy.
- `MakerDetailsPage`: opened without creating data. The current screen uses a generic fallback hero and plain `Text`/`ActionCard` rows; mixed English content clips in the Arabic viewport.
- Figma reference inspected: `AR LIGHT · Merchant Collections` and the adjacent merchant/detail composition. The reference uses warm cream surfaces, image-led product cards, a stronger maker identity block, and deliberate stats/offer hierarchy.
- Approved scope for the next patch: `lib/main.dart` only; preserve `MakerService`, endpoints, navigation callbacks, and product tap behavior.

### Order Details audit gate — 2026-12-05

The Orders empty state was manually opened on the Android Emulator. Order Details remains Pending because entering its populated state would require a real Order; QA must not create one. The next implementation scope is now the shared Header and Bottom Navigation, followed by launcher icon/native splash parity review.

### Shared shell verification — 2026-12-05

The shared shell patch is functionally verified on the Android Emulator. Home and Orders selected states, TopBar back affordance, Android system back, and navigation back to Home were exercised. The next scope is launcher icon and native/Flutter splash parity, while the four-way theme/language visual matrix remains open.

### Identity verification — 2026-12-05

Launcher Icon and Native Splash are now functionally verified from the Android App Drawer and direct cold start. The remaining identity gate is visual comparison against the Figma splash frame in Light/Dark and confirmation of the full four-way theme/language matrix.

### Tokens and typography — 2026-12-05

The first token baseline is now centralized in `lib/core/theme/app_theme.dart` and consumed by the shared shell. This is a foundation pass, not a claim of full visual completion; the next QA gate remains the four-state visual regression and responsive/accessibility review.

### Responsive/accessibility smoke check — 2026-12-05

Home and Orders remained usable at Android `font_scale=1.3`, and the emulator was restored to `1.0`. The next gate is full visual regression across AR/EN Light/Dark plus small viewport and keyboard checks.

### Visual regression start — 2026-12-05

The first Home theme pass found and corrected a P1 dark-mode contrast/surface mismatch. AR Dark and AR Light Home were rechecked after the patch. The full EN/AR four-state matrix and the remaining screens are still open.

### Figma measured-token pass — 2026-12-05

The Figma Inspector confirmed the following reference values for the AR Light Splash/Home frames: `#4B2616` cocoa, `#F9F5ED` page background, `#FFFDF8` light surface, `#2C1D15` primary text, `#806D60` muted text, `24px` horizontal page padding, and `100px` bottom padding on Home. These values were applied only to `lib/core/theme/app_theme.dart`.

The required Flutter verification sequence and Emulator installation succeeded. Manual cold-start evidence confirms the branded splash transitions to Home. This does not close visual QA: Splash and Home remain Failed for exact visual parity, while all untested EN/AR and screen-state combinations remain Pending.

## خطة الإصلاح التنفيذية الكاملة مقابل Figma — 2026-12-05

هذه الخطة هي مرجع التنفيذ التالي. لا تُغلق أي شاشة على أنها Passed إلا بعد وجود: Frame Figma محدد، Screenshot من Emulator بنفس viewport، مقارنة موثقة، وتدفق يدوي ناجح.

### 1. بوابة القياس من Figma

لكل شاشة قبل تعديلها:

1. تحديد الصفحة: `AR LIGHT` أو `AR DARK` أو `EN LIGHT` أو `EN DARK`.
2. تحديد اسم الـFrame وnode-id وعدم استخدام تخمين بصري.
3. تسجيل: أبعاد Frame، fill، padding، gap، radii، border، shadow، typography، icon size، image crop، والنصوص.
4. تحديد الحالات المطلوبة: initial، loading، empty، error، success، disabled، keyboard، validation.
5. ربط القياسات بملف Flutter والـroute والـwidget.
6. إذا تعذر الوصول إلى Frame أو API state، تكون الحالة `Pending` أو `Blocked` ولا يتم اختراع قيمة.

القيم المؤكدة حتى الآن:

| Token/Frame | القيمة المقروءة من Figma | مكان التطبيق |
|---|---|---|
| AR Light Splash | `430×844`, background `#4B2616` | Native/Flutter splash |
| AR Light Home | `415×1383`, background `#F9F5ED` | Home scaffold |
| Home page padding | `24px` يمين/يسار، `100px` أسفل | Home content |
| Light surface | `#FFFDF8` | cards, search, buttons |
| Primary ink | `#2C1D15` | headings and primary labels |
| Muted text | `#806D60` | secondary labels |
| Card border | `rgba(75,38,22,0.16)` | Light cards |
| Splash tagline | Cairo Regular `15px`, line-height `22.5px`, color `#FFFDF8` | Flutter splash |

### 2. ترتيب الإصلاح حسب الأولوية

#### P0 — قبل أي تحسينات تفصيلية

1. Splash/native startup والـlauncher icon: مطابقة الخلفية، الشعار، tagline، ornament، transition، وLight/Dark resources.
2. Shared Header وBottom Navigation: ترتيب RTL/LTR، selected state، badge، hit targets، back behavior.
3. Auth: Sign in، Create account، Forgot password، validation، keyboard، error/loading.
4. Checkout: الوصول إلى checkout، address، payment، coupon، totals، validation، دون Place Order.

#### P1 — المطابقة البصرية الأساسية

1. Home.
2. Categories وCategory Products وProduct Details.
3. Search.
4. Cart.
5. Account/Profile وSettings وLoyalty.
6. Makers وMaker Details.
7. Orders empty/list states.
8. Dark mode وEN/LTR لكل الشاشات.

#### P2 — بعد إغلاق P0/P1

1. Accessibility semantics والـcontrast.
2. Font scale وsmall viewport.
3. Focus/pressed/disabled/motion states.
4. تحسين API copy للمحتوى العربي القادم من الخادم.

### 3. خطة التنفيذ التفصيلية لكل مجموعة

#### المجموعة A — الهوية وShell

الملفات المحتملة: `lib/core/theme/app_theme.dart`، `lib/main.dart`، `assets/`، `pubspec.yaml`، `android/app/src/main/res/`، `AndroidManifest.xml`.

الخطوات:

1. تثبيت tokens المقروءة من Figma في ملف مركزي.
2. فصل `BrandLogo` و`BrandSymbol` مع اختيار Light/Dark asset حسب الثيم.
3. إعادة بناء Header كـcomponent مشترك وليس Row خاص بكل صفحة.
4. إعادة بناء Bottom Navigation حسب Frame: surface، radius، selected pill، labels، badge.
5. ضبط `SafeArea` وkeyboard insets وsystem back.
6. مطابقة Native Splash وFlutter Splash على Android API 21 وAPI 31+.
7. اختبار launcher icon من App Drawer وcold start.

معيار القبول: لا اختلاف P0 في Header/Shell/Splash، ولا overflow في AR/LTR أو Dark.

#### المجموعة B — Home/Catalog/Search

الملفات المحتملة: `lib/main.dart`، components/tokens، assets الخاصة بالصور.

الخطوات:

1. Home: header `72px`، search `50px` radius `16`، hero radius `22`، sections، maker cards، category grid، product cards.
2. Categories: filter chips، قائمة/شبكة makers، back/search controls، row heights والـspacing.
3. Category Products: product grid، image ratio، badge، price/rating، scroll content بطول Frame.
4. Product Details: image hero، title، rating، price، quantity، CTA، wholesale note.
5. Search: empty query، keyboard، loading، results، no-results، API error، product navigation.
6. مراجعة الصور: `BoxFit` وcrop وaspect ratio مقابل Figma، دون استبدال API images بأصول ثابتة غير مطابقة.

معيار القبول: Screenshot لكل شاشة في الأربع حالات، وتدفق Home → Search → Result → Product يعمل.

#### المجموعة C — Auth/Account

الملفات المحتملة: `lib/main.dart`، localization files إن أضيفت، auth service فقط عند الحاجة.

الخطوات:

1. مطابقة Sign in Variant 01/02 في Figma.
2. مطابقة Create Account.
3. تحديد Forgot Password: endpoint حقيقي موجود أم UI-only state؛ لا اختراع endpoint.
4. تنفيذ validation محلي فقط أثناء QA: required، email، password، confirmation.
5. اختبار loading/error دون إرسال بيانات حقيقية.
6. اختبار keyboard وpassword visibility وRTL/LTR.
7. Account guest/authenticated states دون إنشاء حساب جديد.
8. Settings: dark/light، language، notifications، privacy، sign-out.
9. Loyalty: guest state ثم authenticated state إن توفرت جلسة اختبار موجودة مسبقًا فقط.

معيار القبول: لا أسرار مطبوعة، لا حساب جديد، ولا بيانات مستخدم سابق تظهر في guest state.

#### المجموعة D — Cart/Checkout

الملفات المحتملة: `lib/main.dart`، cart/checkout services عند الحاجة، tokens/components.

الخطوات:

1. Cart empty وpopulated state ببيانات محلية أو موجودة مسبقًا فقط.
2. Quantity stepper، remove، subtotal، discount، total.
3. Checkout stepper وaddress وpayment cards.
4. Coupon states: valid، invalid، expired، minimum، usage limit.
5. Address validation وkeyboard وerror state.
6. Payment selection UI فقط؛ لا charge حقيقي.
7. اختبار الوصول إلى confirmation دون الضغط على Place Order أو Confirm.
8. التحقق من عدم تسرب العنوان بين guest/user.

معيار القبول: الحسابات الحسابية صحيحة، وكل الحالات قابلة للمراجعة دون إنشاء Order حقيقي.

#### المجموعة E — Orders/Makers/Details

الملفات المحتملة: `lib/main.dart`، maker components، order widgets.

الخطوات:

1. Orders: loading، API error، empty guest، empty authenticated، list.
2. Order Details: مراجعة Frame والبنية فقط؛ يبقى Pending إذا احتاج Order حقيقي.
3. Makers: image-led cards، maker identity، stats، offer، product cards.
4. Maker Details: hero، stats، products، back، RTL/LTR.
5. معالجة أسماء API الإنجليزية داخل AR: عدم ترجمتها تلقائيًا دون قرار product؛ منع clipping وoverflow.

معيار القبول: Makers/Maker Details يطابقان Figma بصريًا، وOrder Details لا يُعلن Passed دون بيانات اختبار آمنة موجودة مسبقًا.

### 4. مصفوفة الاختبار الإلزامية

لكل شاشة مكتملة بصريًا:

| المحور | الحالات |
|---|---|
| Language | AR RTL، EN LTR |
| Theme | Light، Dark |
| Data | loading، success، empty، API error |
| Interaction | top back، Android back، primary CTA، secondary CTA |
| Input | keyboard، validation، disabled، focus |
| Device | نفس viewport Figma، font scale `1.0` ثم `1.3` |
| Safety | بلا Order حقيقي، بلا حساب جديد، بلا secrets في logs |

تسلسل التحقق بعد كل تعديل Flutter، دون تغيير:

1. `dart format .`
2. `flutter analyze`
3. `flutter test`
4. `flutter build apk --debug --no-pub`
5. `adb install -r build\app\outputs\flutter-apk\app-debug.apk`
6. cold start ثم اختبار التدفق المتأثر يدويًا على Emulator.
7. Screenshot وUI inspection وتسجيل النتيجة.

### 5. سجل الإصلاحات المطلوب لكل شاشة

لكل patch يجب تسجيل:

- الشاشة والـFigma Frame والـnode-id.
- الدليل: Screenshot/Inspector/Emulator.
- المشكلة المثبتة، وليس تخمينًا.
- الملفات التي ستتغير ولماذا.
- ما لن يتغير: API، route، model، business rule.
- خطوات الاختبار اليدوي.
- النتيجة: Passed / Failed / Blocked / Pending.
- Bugs: الخطوات، المتوقع، الفعلي، console/API error، الأولوية.

### 6. ترتيب العمل الفعلي من الآن

1. إغلاق Audit Frames المتبقية: Auth، Checkout، Address، Payment، Cart، Makers، Maker Details، EN/AR Dark/Light.
2. إصلاح P0: Shell ثم Auth ثم Checkout ثم Splash parity.
3. تشغيل build/install/manual verification بعد كل patch.
4. إصلاح P1 بالترتيب: Home → Catalog → Search → Cart → Account/Settings/Loyalty → Makers.
5. مراجعة Order Details بدون إنشاء Order؛ يظل Pending عند غياب بيانات آمنة.
6. استخراج EN/LTR وDark tokens المقروءة من Figma وتطبيقها مركزيًا.
7. تنفيذ responsive/accessibility/motion بعد ثبات layout.
8. Full visual regression matrix وتحديث `FIGMA_SCREEN_MAP.md`.
9. لا إعلان نهائي قبل إغلاق كل blocker ووجود Evidence لكل Passed.

### 7. Definition of Done النهائية

- كل شاشة لها Frame Figma محدد أو حالة Pending موثقة بسبب واضح.
- كل P0 مغلق ومختبر على Emulator.
- Light/Dark وAR/EN مطابقة في layout وtypography وcolors وicons وcards.
- لا launcher/native splash mismatch.
- لا overflow أو clipping في RTL/LTR أو font scale.
- Auth وCheckout يعملان في الحالات المسموح اختبارها دون account/order حقيقي.
- Order Details يظل Pending عند الحاجة إلى Order حقيقي.
- `dart format .` و`flutter analyze` و`flutter test` و`flutter build apk --debug --no-pub` ناجحة بعد آخر تعديل.
- آخر APK مثبت ومختبر يدويًا.
- التقرير النهائي يحتوي Passed/Failed/Blocked/Pending/Bugs/Recommended next step.
- لا commit ولا push.

### Auth/Checkout unblock completed — 2026-12-05

تم تنفيذ بوابة QA الآمنة المطلوبة في `lib/main.dart`: guest Account يفتح Auth، وdebug-only `QA Cart` يزرع منتجًا في الذاكرة، كما أن Add to Cart يفتح Cart. تم تشغيل أوامر التحقق الأربعة، تثبيت APK، واختبار Auth → Create Account وQA Cart → Checkout → Address/Payment على Emulator دون إنشاء Account أو Order أو تنفيذ Place Order/Confirm.

الحالة: blocker الوظيفي مغلق، بينما المطابقة البصرية لشاشات Auth وCheckout وAddress وPayment ما زالت Pending/Failed حتى مقارنة كل Frame في AR/EN Light/Dark.
