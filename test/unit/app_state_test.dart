import 'package:alsharq_app/data/demo_repository.dart';
import 'package:alsharq_app/data/models.dart';
import 'package:alsharq_app/state/app_state.dart';
import 'package:flutter/material.dart';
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

const MenuItem _hummus = MenuItem(
  id: 'hummus',
  categoryId: 'mezze',
  nameAr: 'حمص',
  nameEn: 'Hummus',
  price: 75,
  image: 'assets/images/hummus.jpg',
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

  test('starts empty, in Arabic, with the demo catalogue available', () async {
    expect(state.isArabic, isTrue);
    expect(state.cartIsEmpty, isTrue);
    expect(state.cartCount, 0);
    expect(state.subtotal, 0);
    final List<MenuItem> items = await repo.menuItems().first;
    expect(items.length, greaterThanOrEqualTo(15));
  });

  test('adding the same dish twice merges into one line', () {
    state.add(_kebab);
    state.add(_kebab);
    expect(state.cart.length, 1);
    expect(state.cartCount, 2);
    expect(state.subtotal, 530);
    expect(state.quantityOf('adana'), 2);
  });

  test('quantity changes recalculate the subtotal', () {
    state.add(_kebab);
    state.add(_hummus);
    state.setQuantity('adana', 3);
    expect(state.subtotal, 265 * 3 + 75);
    state.setQuantity('adana', 0);
    expect(state.quantityOf('adana'), 0);
    expect(state.cart.length, 1);
    expect(state.subtotal, 75);
  });

  test('cart survives a restart', () async {
    state.add(_kebab, quantity: 2);
    final AppState reloaded = AppState(repo);
    await reloaded.boot();
    expect(reloaded.cartCount, 2);
    expect(reloaded.subtotal, 530);
  });

  test('language switch flips direction and persists', () async {
    await state.setLocale(const Locale('en'));
    expect(state.isArabic, isFalse);
    final AppState reloaded = AppState(repo);
    await reloaded.boot();
    expect(reloaded.isArabic, isFalse);
  });

  test('demo sign-in creates a profile and sign-out clears the cart', () async {
    await state.signIn(email: 'mo@example.com', password: 'secret123');
    expect(state.profile?.displayName, 'Mo');
    state.add(_kebab);
    await state.signOut();
    expect(state.profile, isNull);
    expect(state.cartIsEmpty, isTrue);
  });

  test('demo sign-in rejects a short password', () async {
    expect(
      () => state.signIn(email: 'mo@example.com', password: '123'),
      throwsA(isA<Exception>()),
    );
  });
}
