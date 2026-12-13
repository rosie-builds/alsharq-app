// Renders the real screens with Flutter's test renderer at phone size and
// writes PNGs under tool/screenshots/. This is a *rendered* run (Skia, real
// widgets, bundled fonts and photos), not a capture from a physical device.
//
//   flutter test tool/screenshots_test.dart --update-goldens
//
// Run from the project root. Not part of `flutter test` (which only runs test/).
import 'dart:io';

import 'package:alsharq_app/core/theme.dart';
import 'package:alsharq_app/data/demo_repository.dart';
import 'package:alsharq_app/data/models.dart';
import 'package:alsharq_app/data/repository.dart';
import 'package:alsharq_app/screens/auth_screen.dart';
import 'package:alsharq_app/screens/cart_screen.dart';
import 'package:alsharq_app/screens/checkout_screen.dart';
import 'package:alsharq_app/screens/home_shell.dart';
import 'package:alsharq_app/screens/menu_screen.dart';
import 'package:alsharq_app/screens/order_detail_screen.dart';
import 'package:alsharq_app/screens/profile_screen.dart';
import 'package:alsharq_app/screens/splash_screen.dart';
import 'package:alsharq_app/state/app_scope.dart';
import 'package:alsharq_app/state/app_state.dart';
import 'package:alsharq_app/widgets/delivery_map.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Size _phone = Size(390, 844);

const List<String> _imageAssets = <String>[
  'assets/brand/logo.png',
  'assets/images/hero.jpg',
  'assets/images/mixed_grill.jpg',
  'assets/images/kebab.jpg',
  'assets/images/kofta.jpg',
  'assets/images/chicken.jpg',
  'assets/images/hummus.jpg',
  'assets/images/mutabbal.jpg',
  'assets/images/mezze_platter.jpg',
  'assets/images/fattoush.jpg',
  'assets/images/tabbouleh.jpg',
  'assets/images/falafel.jpg',
  'assets/images/shawarma.jpg',
  'assets/images/mandi.jpg',
  'assets/images/kunafa.jpg',
  'assets/images/baklava.jpg',
  'assets/images/tea.jpg',
  'assets/images/lemon_mint.jpg',
  'assets/images/coffee.jpg',
];

/// Delegates everything to the demo repository except the menu streams, which
/// never emit — used to photograph the loading skeletons.
class _SlowRepository implements Repository {
  _SlowRepository(this._inner);

  final DemoRepository _inner;

  @override
  Stream<List<MenuItem>> menuItems() => const Stream<List<MenuItem>>.empty();

  @override
  Stream<List<Category>> categories() => const Stream<List<Category>>.empty();

  @override
  Stream<List<Offer>> offers() => _inner.offers();
  @override
  Stream<RestaurantSettings> settings() => _inner.settings();
  @override
  Stream<List<Order>> orders() => _inner.orders();
  @override
  Future<void> placeOrder(OrderDraft draft) => _inner.placeOrder(draft);
  @override
  Future<Profile?> restoreSession() => _inner.restoreSession();
  @override
  Future<Profile> signIn({required String email, required String password}) =>
      _inner.signIn(email: email, password: password);
  @override
  Future<Profile> signUp({
    required String email,
    required String password,
    required String fullName,
    String phone = '',
  }) =>
      _inner.signUp(email: email, password: password, fullName: fullName, phone: phone);
  @override
  Future<Profile> signInAsGuest() => _inner.signInAsGuest();
  @override
  Future<void> signOut() => _inner.signOut();
  @override
  Future<void> updateProfile(Profile profile) => _inner.updateProfile(profile);
  @override
  Future<String> uploadMenuImage({required String fileName, required List<int> bytes}) =>
      _inner.uploadMenuImage(fileName: fileName, bytes: bytes);
  @override
  bool get isDemo => true;
  @override
  void dispose() {}
}

Future<void> _loadFonts() async {
  final FontLoader icons = FontLoader('MaterialIcons');
  final File sdkFont = File(
    '${Platform.environment['FLUTTER_ROOT'] ?? '/tmp/sdk/flutter'}'
    '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (sdkFont.existsSync()) {
    icons.addFont(Future<ByteData>.value(ByteData.sublistView(sdkFont.readAsBytesSync())));
  } else {
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  }
  await icons.load();

  const Map<String, List<String>> families = <String, List<String>>{
    'ElMessiri': <String>['Regular', 'Medium', 'SemiBold', 'Bold'],
    'Inter': <String>['Regular', 'Medium', 'SemiBold', 'Bold'],
  };
  for (final MapEntry<String, List<String>> entry in families.entries) {
    final FontLoader loader = FontLoader(entry.key);
    for (final String weight in entry.value) {
      loader.addFont(rootBundle.load('assets/fonts/${entry.key}-$weight.ttf'));
    }
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DemoRepository repo;
  late AppState state;

  setUpAll(() async {
    await _loadFonts();
    // The test runner has no network, so the real OSM tiles for this area were
    // pre-fetched to disk and are served from there. Same widget, same tiles.
    DeliveryMapCard.debugTileProvider = FileTileProvider();
    DeliveryMapCard.debugTileUrlTemplate = '/tmp/osm-tiles/{z}/{x}/{y}.png';
    DeliveryMapCard.debugSkipPreflight = true;
    DeliveryMapCard.debugInitialZoom = 15;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    repo = DemoRepository();
    state = AppState(repo);
    await state.boot();
    await state.signIn(email: 'mo@example.com', password: 'secret123');
  });

  tearDown(() => state.dispose());

  Widget wrap(Widget child, {bool arabic = true, Repository? repository}) => AppScope(
        repository: repository ?? repo,
        state: state,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(arabic ? 'ar' : 'en'),
          supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.build(arabic: arabic),
          home: child,
        ),
      );

  Future<void> shoot(
    WidgetTester tester,
    Widget child,
    String name, {
    bool arabic = true,
    Repository? repository,
    List<int> pumpMs = const <int>[250, 250, 250, 250],
  }) async {
    tester.view.physicalSize = _phone * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(child, arabic: arabic, repository: repository));
    final BuildContext ctx = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      for (final String asset in _imageAssets) {
        await precacheImage(AssetImage(asset), ctx);
      }
    });
    for (final int ms in pumpMs) {
      await tester.pump(Duration(milliseconds: ms));
    }
    // Map tiles are decoded through real file I/O, which only advances inside
    // runAsync; give it a moment, then paint the result.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 120));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screenshots/$name.png'));
  }

  testWidgets('01 home', (WidgetTester tester) async {
    await shoot(tester, const HomeShell(), '01-home');
  });

  testWidgets('02 home, later frame of the ambient light', (WidgetTester tester) async {
    await shoot(tester, const HomeShell(), '02-home-ambient-frame', pumpMs: <int>[250, 250, 6000]);
  });

  testWidgets('03 menu', (WidgetTester tester) async {
    state.setTab(1);
    await shoot(tester, const HomeShell(), '03-menu');
  });

  testWidgets('04 menu english', (WidgetTester tester) async {
    state.setTab(1);
    await shoot(tester, const HomeShell(), '04-menu-english', arabic: false);
  });

  testWidgets('05 cart', (WidgetTester tester) async {
    state.add(const MenuItem(
      id: 'mixed-grill',
      categoryId: 'grill',
      nameAr: 'مشكل مشاوي الشرق',
      nameEn: 'Al-Sharq Mixed Grill',
      price: 420,
      image: 'assets/images/mixed_grill.jpg',
    ));
    state.add(const MenuItem(
      id: 'hummus',
      categoryId: 'mezze',
      nameAr: 'حمص بالطحينة',
      nameEn: 'Hummus with Tahini',
      price: 75,
      image: 'assets/images/hummus.jpg',
    ), quantity: 2);
    state.setTab(2);
    await shoot(tester, const HomeShell(), '05-cart');
  });

  testWidgets('06 checkout', (WidgetTester tester) async {
    state.add(const MenuItem(
      id: 'adana',
      categoryId: 'grill',
      nameAr: 'كباب أضنة',
      nameEn: 'Adana Kebab',
      price: 265,
      image: 'assets/images/kebab.jpg',
    ), quantity: 2);
    await shoot(tester, const CheckoutScreen(), '06-checkout');
  });

  testWidgets('07 orders with the live tracking bar', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await repo.placeOrder(OrderDraft(
        customerName: 'محمد',
        phone: '0100 000 0000',
        address: 'شارع الجمهورية، المحلة الكبرى',
        paymentMethod: 'كاش عند الاستلام',
        deliveryFee: 20,
        lines: <CartLine>[
          CartLine(
            itemId: 'mixed-grill',
            nameAr: 'مشكل مشاوي الشرق',
            nameEn: 'Al-Sharq Mixed Grill',
            unitPrice: 420,
            image: 'assets/images/mixed_grill.jpg',
          ),
          CartLine(
            itemId: 'adana',
            nameAr: 'كباب أضنة',
            nameEn: 'Adana Kebab',
            unitPrice: 270,
            image: 'assets/images/kebab.jpg',
          ),
        ],
      ));
    });
    state.setTab(3);
    await shoot(tester, const HomeShell(), '07-orders-tracking',
        pumpMs: <int>[250, 250, 250, 1500]);
  });

  testWidgets('07b orders in english', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await repo.placeOrder(OrderDraft(
        customerName: 'Mo',
        phone: '0100 000 0000',
        address: 'Gomhoria Street, Mahalla',
        paymentMethod: 'Cash on delivery',
        deliveryFee: 20,
        lines: <CartLine>[
          CartLine(
            itemId: 'mixed-grill',
            nameAr: 'مشكل مشاوي الشرق',
            nameEn: 'Al-Sharq Mixed Grill',
            unitPrice: 420,
            image: 'assets/images/mixed_grill.jpg',
          ),
        ],
      ));
    });
    state.setTab(3);
    await shoot(tester, const HomeShell(), '07b-orders-english',
        arabic: false, pumpMs: <int>[250, 250, 250, 1500]);
  });

  testWidgets('08 order detail with the route map', (WidgetTester tester) async {
    final Order order = Order(
      id: 'demo-9f2c41ab77',
      status: OrderStatus.onTheWay,
      customerName: 'محمد',
      phone: '0100 000 0000',
      address: 'شارع الجمهورية، المحلة الكبرى',
      paymentMethod: 'كاش عند الاستلام',
      subtotal: 690,
      deliveryFee: 20,
      total: 710,
      createdAt: DateTime.now().subtract(const Duration(minutes: 18)),
      destination: const GeoPoint(30.9778, 31.1742),
      items: const <OrderItemLine>[
        OrderItemLine(nameAr: 'مشكل مشاوي الشرق', nameEn: 'Al-Sharq Mixed Grill', unitPrice: 420, quantity: 1),
        OrderItemLine(nameAr: 'كباب أضنة', nameEn: 'Adana Kebab', unitPrice: 270, quantity: 1),
      ],
    );
    await shoot(tester, OrderDetailScreen(order: order), '08-order-map');
  });

  testWidgets('09 profile with language in settings', (WidgetTester tester) async {
    state.setTab(4);
    await shoot(tester, const HomeShell(), '09-profile');
  });

  testWidgets('10 auth', (WidgetTester tester) async {
    await shoot(tester, const AuthScreen(), '10-auth');
  });

  testWidgets('11 splash', (WidgetTester tester) async {
    await shoot(tester, const SplashScreen(), '11-splash', pumpMs: <int>[700, 500]);
    // Let the splash's navigation timer fire so the test ends with no pending
    // timers (the captured frame is already written).
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('12 menu skeleton while Supabase data lands', (WidgetTester tester) async {
    final _SlowRepository slow = _SlowRepository(repo);
    await shoot(
      tester,
      const Scaffold(body: MenuScreen()),
      '12-menu-skeleton',
      repository: slow,
      pumpMs: <int>[200, 400],
    );
  });
}
