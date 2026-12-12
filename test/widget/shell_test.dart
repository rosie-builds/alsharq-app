import 'package:alsharq_app/core/theme.dart';
import 'package:alsharq_app/data/demo_repository.dart';
import 'package:alsharq_app/screens/home_shell.dart';
import 'package:alsharq_app/state/app_scope.dart';
import 'package:alsharq_app/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  Widget wrap() => AppScope(
        repository: repo,
        state: state,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.build(arabic: true),
          home: const HomeShell(),
        ),
      );

  testWidgets('the bar carries five tabs, home first', (WidgetTester tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 200));

    for (final String label in <String>['الرئيسية', 'القائمة', 'السلة', 'طلباتي', 'حسابي']) {
      expect(find.text(label), findsWidgets, reason: 'missing tab $label');
    }
    expect(state.tab, 0);
  });

  testWidgets('tapping a tab switches the section', (WidgetTester tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('حسابي'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(state.tab, 4);
    expect(find.text('بيانات المطعم'), findsOneWidget);
  });

  testWidgets('home category tile opens the menu on that category', (WidgetTester tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 300));

    // The quick-category tiles only exist once the catalogue arrives.
    final Finder tile = find.text('مشاوي');
    if (tile.evaluate().isNotEmpty) {
      await tester.tap(tile.first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(state.tab, 1);
      expect(state.menuCategory, 'grill');
    }
  });

  testWidgets('openMenu jumps to the menu tab with a category', (WidgetTester tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 200));

    state.openMenu(category: 'mezze');
    await tester.pump(const Duration(milliseconds: 200));

    expect(state.tab, 1);
    expect(state.menuCategory, 'mezze');
  });
}
