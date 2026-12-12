import 'package:alsharq_app/core/theme.dart';
import 'package:alsharq_app/data/demo_repository.dart';
import 'package:alsharq_app/data/models.dart';
import 'package:alsharq_app/screens/auth_screen.dart';
import 'package:alsharq_app/screens/cart_screen.dart';
import 'package:alsharq_app/state/app_scope.dart';
import 'package:alsharq_app/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const MenuItem _kebab = MenuItem(
  id: 'adana',
  categoryId: 'grill',
  nameAr: 'كباب أضنة',
  nameEn: 'Adana Kebab',
  price: 265,
  image: 'assets/images/kebab.jpg',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DemoRepository repo;
  late AppState state;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    repo = DemoRepository();
    state = AppState(repo);
    await state.boot();
  });

  tearDown(() => state.dispose());

  Widget wrap(Widget child) => AppScope(
        repository: repo,
        state: state,
        child: MaterialApp(
          locale: state.locale,
          supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.build(arabic: true),
          home: child,
        ),
      );

  testWidgets('sign-in screen validates before calling the backend', (WidgetTester tester) async {
    await tester.pumpWidget(wrap(const AuthScreen()));
    await tester.pumpAndSettle();

    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(find.text('البريد الإلكتروني'), findsOneWidget);

    await tester.tap(find.text('تسجيل الدخول').last);
    await tester.pumpAndSettle();

    expect(find.text('هذا الحقل مطلوب'), findsWidgets);
    expect(state.signedIn, isFalse);
  });

  testWidgets('empty cart offers a way back to the menu', (WidgetTester tester) async {
    await tester.pumpWidget(wrap(const CartScreen()));
    await tester.pumpAndSettle();

    expect(find.text('السلة فارغة'), findsOneWidget);
    expect(find.text('تصفح القائمة'), findsOneWidget);
  });

  testWidgets('cart shows the line, the fee and the total', (WidgetTester tester) async {
    state.add(_kebab, quantity: 2);
    await tester.pumpWidget(wrap(const CartScreen()));
    await tester.pumpAndSettle();

    expect(find.text('كباب أضنة'), findsOneWidget);
    expect(find.text('530 ج.م'), findsWidgets);
    expect(find.text('20 ج.م'), findsOneWidget);
    expect(find.text('550 ج.م'), findsOneWidget);
    expect(find.text('إتمام الطلب'), findsOneWidget);
  });

  testWidgets('language switch renders English copy', (WidgetTester tester) async {
    await state.setLocale(const Locale('en'));
    await tester.pumpWidget(wrap(const CartScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(find.text('Browse the menu'), findsOneWidget);
  });
}
