# مطعم الشرق — Al-Sharq Grill House

تطبيق طلبات مطعم، Flutter (Android) بواجهة عربية أولاً مع تبديل للإنجليزية.
النسخة 2.0: بُنيت على أساس النسخة القديمة (Firebase) لكنها تعمل الآن على
**Supabase**، وتعمل بدون أي مفاتيح على **بيانات تجريبية محلية** حتى تجهز مشروعك.

Flutter restaurant-ordering app (Android), Arabic-first with an English switch.
Version 2.0 keeps the product from the Firebase version but runs on **Supabase**,
and boots on **local demo data** when no keys are supplied.

<p align="center">
  <img src="tool/screenshots/01-home.png" width="240" alt="Home">
  <img src="tool/screenshots/03-menu.png" width="240" alt="Menu">
  <img src="tool/screenshots/07-orders-tracking.png" width="240" alt="Order tracking">
</p>

---

## ما الجديد في 2.0 / What changed

| Before (v1) | Now (v2) |
|---|---|
| Firebase Auth / Firestore / Storage / Google Sign-In | Supabase Auth (email + password, anonymous guest) + Postgres + Storage |
| Hardcoded web `FirebaseOptions` in `lib/main.dart`, no Android registration | No credentials in code; keys come from `--dart-define` at build time |
| Would not build on Android (no Gradle files, no launcher label, no SDK config) | Builds a release APK (see CI) |
| Google Fonts fetched at runtime, English-only field alignment | El Messiri + Inter bundled offline, full RTL with English switch |
| Flat lists, generic cards | Type scale, photo cards, offers, popular row, skeletons, empty and error states |
| Orders: a list of strings | Typed order model with a live status tracker (pending → confirmed → preparing → on the way → delivered) and a delivery route map |
| Three tabs, cart hidden behind a floating bar | Five tabs (home · menu · cart · orders · account); home carries offers, restaurant facts, quick categories and the most ordered dishes |
| Static splash, empty screen while data loads | Animated splash (ring sweep, name rise, light sweep, progress), shimmer skeletons that cross-fade into the menu |
| Language toggle in the app bar | Language lives in Settings and persists; the header is logo + name only |
| `shared_preferences` unused | Cart, language and session persist across restarts |

## التشغيل / Run it

```bash
flutter pub get
flutter run                     # demo mode, no keys needed
```

Demo mode ships the full menu, a simulated kitchen that moves each order through
its statuses, and any email + a 6-character password to sign in (or "continue as
guest"). Nothing leaves the device.

## الاتصال بـ Supabase / Connect Supabase

1. أنشئ مشروعاً على [supabase.com](https://supabase.com).
2. افتح **SQL Editor** ونفّذ `supabase/schema.sql` ثم `supabase/seed.sql`.
3. من **Project Settings → API** خُذ `Project URL` و`publishable key` (أو `anon key`).
4. ابنِ التطبيق بهما:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
```

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
```

That one line is the whole switch: with the keys the app talks to Postgres, Auth
and Storage; without them it runs on demo data. Nothing else changes.

**Auth settings:** Email provider is on by default. If you want the guest flow
without a sign-up, enable *Anonymous sign-ins* in **Authentication → Providers**.
Emails need to be confirmed unless you turn *Confirm email* off while testing.

**Storage:** `schema.sql` creates a public `menu` bucket with read access for
everyone and write access for signed-in users. Menu images can also stay bundled
asset paths (`assets/images/…`), which is what `seed.sql` uses.

## البنية / Project layout

```
lib/
  core/        config, localisation (ar/en), theme + type scale, formatters
  data/        models, Repository interface, DemoRepository, SupabaseRepository
  state/       AppState (locale, session, cart) + AppScope provider
  screens/     splash, auth, shell, home, menu, item sheet, cart, checkout,
               order success, orders, order detail, profile
  widgets/     image, button, cards, status chip/timeline, route map, neon
               backdrop, active-order strip, skeletons, empty state
supabase/      schema.sql (tables, RLS, storage, realtime) + seed.sql
.github/workflows/android.yml   APK build + release on v* tags
tool/screenshots_test.dart      renders the screens to tool/screenshots/
test/          unit + widget tests
docs/CREDITS.md                 photo and font licences
```

## البناء / Build

```bash
flutter analyze          # 0 errors
flutter test             # unit + widget tests
flutter build apk --release
```

`flutter build apk --release` is currently **debug-signed** (Flutter's default), so
it installs and runs but is not a Play Store upload. Add your own keystore in
`android/app/build.gradle.kts` before publishing.

### GitHub Actions

`.github/workflows/android.yml` runs on push to `main`/`master`, on pull requests
and manually:

- Java 17 + Flutter stable, pub cache
- `flutter pub get`, `flutter analyze` (non-blocking), `flutter test`
- `flutter build apk --release` (universal) and `--split-per-abi` for arm64-v8a
- uploads both APKs as a workflow artifact (30 days)
- on a `v*` tag it also attaches them to a GitHub Release

To build against Supabase from CI, add repository secrets `SUPABASE_URL` and
`SUPABASE_ANON_KEY` (Settings → Secrets and variables → Actions). Without them the
workflow still builds, in demo mode.

```bash
git tag v2.0.0 && git push origin v2.0.0     # produces a release with the APKs
```

## الاختبارات والصور / Tests & screenshots

```bash
flutter test                                   # unit + widget tests
flutter test tool/screenshots_test.dart --update-goldens   # re-render screenshots
```

`tool/screenshots_test.dart` renders the real screens at 390×844 with the bundled
fonts and photos — home (two frames of the ambient light), menu (Arabic and
English), cart, checkout, orders with the tracking bar, order detail with the
route map, profile, auth, splash and the loading skeletons. Those PNGs are
**rendered runs**, not captures from a phone.

Motion is deliberately cheap: the ambient halos are three radial-gradient
shaders behind a `RepaintBoundary` on one 26s controller, the tab glow is a 3s
pulse, and everything stops when the platform asks for reduced motion
(`MediaQuery.disableAnimations`) or when the tab is not on top.

## القيود / Known limitations

- Release APK is debug-signed (see above).
- Payment methods are recorded on the order; there is no payment gateway.
- The restaurant phone number in `seed.sql` and in the demo settings is a
  placeholder (`+20 100 000 0000`) — replace it with the real one.
- No push notifications for order status yet; status updates arrive through the
  Supabase realtime stream while the app is open.
- The demo kitchen advances order statuses on a timer (12s / 28s / 70s / 140s) so
  the tracker can be seen working; Supabase mode uses the real `status` column.

## المصادر / Credits

Photography and fonts are openly licensed; see [docs/CREDITS.md](docs/CREDITS.md).

## صور / Screenshots

All thirteen screens live in `tool/screenshots/`.

| الرئيسية | القائمة | تتبع الطلب | خريطة الطلب |
| --- | --- | --- | --- |
| ![الرئيسية](tool/screenshots/01-home.png) | ![القائمة](tool/screenshots/03-menu.png) | ![تتبع الطلب](tool/screenshots/07-orders-tracking.png) | ![خريطة الطلب](tool/screenshots/08-order-map.png) |

