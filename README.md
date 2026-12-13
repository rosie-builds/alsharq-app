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
  widgets/     image, button, cards, status chip/timeline, delivery map (+
               schematic fallback), neon backdrop, active-order strip,
               skeletons, empty state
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

### Building on a small machine (2 GB RAM, 1 CPU)

`flutter build apk --release` dies here with "Gradle build daemon disappeared"
because the kernel kills the daemon. What worked on a 2 GB box:

```properties
# android/gradle.properties
org.gradle.jvmargs=-Xmx768m -XX:MaxMetaspaceSize=384m -XX:ReservedCodeCacheSize=128m -XX:+UseSerialGC
kotlin.daemon.jvmargs=-Xmx512m -XX:MaxMetaspaceSize=256m
org.gradle.daemon=false
org.gradle.parallel=false
org.gradle.workers.max=1
android.enableR8.fullMode=false
```

```bash
flutter build apk --release --no-shrink --target-platform android-arm64
```

Result: 24.0 MB arm64 APK, 88 s cold / 65 s warm, peak ~870 MB of 2 GB.
`--no-shrink` skips R8 (the step that needs the most memory) — the APK is larger
and not minified, but it is a normal release build signed with the debug key.
The `jni` plugin (pulled in by path_provider) compiles native code, so CMake and
Ninja must be present: `sdkmanager "cmake;3.22.1"` (GitHub's ubuntu-latest
runners already have both). On a normal machine leave the defaults and drop
`--no-shrink`.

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
- The route line is straight (no routing service), and the public OSM tile
  server is not meant for production traffic — see the map section.
- The demo kitchen advances order statuses on a timer (12s / 28s / 70s / 140s) so
  the tracker can be seen working; Supabase mode uses the real `status` column.

## الخريطة / The delivery map

The order tracker uses **flutter_map with OpenStreetMap raster tiles** — no key,
no account. It draws the restaurant and delivery pins, the route, a rider that
advances with the order status, and the required
«© OpenStreetMap contributors» attribution. Tiles are requested with the app's
package name as the user agent (`userAgentPackageName: 'com.alsharq.app'`), as
the OSM tile policy requires.

If tiles cannot be fetched (offline, blocked network, tile server down) the card
falls back to the in-app schematic route and says so, instead of showing an
empty grid. A single pre-flight tile request decides this in ~3.5s.

**What the route line is drawn from:** a straight path between the two
coordinates. There is no routing service in this build — OSRM/Valhalla would
give real street geometry. The model already carries it: `orders.route` (jsonb,
`[[lat,lng], …]`) and `Order.route` are read when present, so a routing call or
the courier app can fill it in without touching the widget.

Coordinates: the restaurant point comes from `settings.restaurant_lat/lng`. The
customer point is geocoded from the typed address with Nominatim (OSM) at
checkout — one request per order, best effort; if it fails the order still goes
through and the tracker shows the schematic.

**Licensing note:** OSM data is ODbL, the tiles are CC BY-SA 3.0. Fine for this
use with attribution, but if the app ever ships at real volume, switch to a
commercial tile provider or self-host tiles — the public tile server is not
meant for production traffic.

## المصادر / Credits

Photography and fonts are openly licensed; see [docs/CREDITS.md](docs/CREDITS.md).
