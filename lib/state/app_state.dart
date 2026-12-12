import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models.dart';
import '../data/repository.dart';

/// App-wide state: locale, session and cart. Small enough to stay a single
/// [ChangeNotifier] and be provided through [AppScope].
class AppState extends ChangeNotifier {
  AppState(this.repo);

  final Repository repo;

  static const String _localeKey = 'locale';
  static const String _cartKey = 'cart_v2';

  Locale _locale = const Locale('ar');
  Profile? _profile;
  List<CartLine> _cart = <CartLine>[];
  bool _ready = false;
  int _tab = 0;
  RestaurantSettings _settings = const RestaurantSettings();
  StreamSubscription<RestaurantSettings>? _settingsSub;

  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';
  Profile? get profile => _profile;
  bool get ready => _ready;
  int get tab => _tab;

  /// Category pre-selected when the menu tab opens ('all' = everything).
  String _menuCategory = 'all';
  String get menuCategory => _menuCategory;

  /// Jumps to the menu tab with a category already selected.
  void openMenu({String category = 'all'}) {
    _menuCategory = category;
    _tab = 1;
    notifyListeners();
  }
  RestaurantSettings get settings => _settings;

  void setTab(int index) {
    if (index == _tab) return;
    _tab = index;
    notifyListeners();
  }

  List<CartLine> get cart => List<CartLine>.unmodifiable(_cart);
  bool get signedIn => _profile != null;

  int get cartCount => _cart.fold<int>(0, (int sum, CartLine line) => sum + line.quantity);
  double get subtotal => _cart.fold<double>(0, (double sum, CartLine line) => sum + line.lineTotal);
  bool get cartIsEmpty => _cart.isEmpty;

  Future<void> boot() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? code = prefs.getString(_localeKey);
    _locale = Locale(code == 'en' ? 'en' : 'ar');
    final String? rawCart = prefs.getString(_cartKey);
    if (rawCart != null) {
      try {
        final List<dynamic> decoded = jsonDecode(rawCart) as List<dynamic>;
        _cart = decoded
            .map((dynamic e) => CartLine.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _cart = <CartLine>[];
      }
    }
    _settingsSub = repo.settings().listen((RestaurantSettings value) {
      _settings = value;
      notifyListeners();
    }, onError: (Object _) {});
    try {
      _profile = await repo.restoreSession();
    } catch (_) {
      _profile = null;
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    if (locale.languageCode == _locale.languageCode) return;
    _locale = locale;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, locale.languageCode);
  }

  Future<void> toggleLanguage() =>
      setLocale(Locale(_locale.languageCode == 'ar' ? 'en' : 'ar'));

  // ------------------------------------------------------------------ cart

  void add(MenuItem item, {int quantity = 1}) {
    final int index = _cart.indexWhere((CartLine l) => l.itemId == item.id);
    if (index >= 0) {
      _cart[index].quantity += quantity;
    } else {
      _cart.add(CartLine(
        itemId: item.id,
        nameAr: item.nameAr,
        nameEn: item.nameEn,
        unitPrice: item.price,
        image: item.image,
        quantity: quantity,
      ));
    }
    _afterCartChange();
  }

  void setQuantity(String itemId, int quantity) {
    final int index = _cart.indexWhere((CartLine l) => l.itemId == itemId);
    if (index < 0) return;
    if (quantity <= 0) {
      _cart.removeAt(index);
    } else {
      _cart[index].quantity = quantity;
    }
    _afterCartChange();
  }

  void removeLine(String itemId) => setQuantity(itemId, 0);

  void clearCart() {
    _cart = <CartLine>[];
    _afterCartChange();
  }

  int quantityOf(String itemId) {
    final int index = _cart.indexWhere((CartLine l) => l.itemId == itemId);
    return index < 0 ? 0 : _cart[index].quantity;
  }

  void _afterCartChange() {
    notifyListeners();
    _persistCart();
  }

  Future<void> _persistCart() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cartKey,
      jsonEncode(_cart.map((CartLine l) => l.toJson()).toList()),
    );
  }

  // ------------------------------------------------------------------ session

  Future<void> signIn({required String email, required String password}) async {
    _profile = await repo.signIn(email: email, password: password);
    notifyListeners();
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    String phone = '',
  }) async {
    _profile = await repo.signUp(
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
    );
    notifyListeners();
  }

  Future<void> continueAsGuest() async {
    _profile = await repo.signInAsGuest();
    notifyListeners();
  }

  Future<void> signOut() async {
    await repo.signOut();
    _profile = null;
    _cart = <CartLine>[];
    notifyListeners();
    await _persistCart();
  }

  Future<void> saveProfile(Profile updated) async {
    await repo.updateProfile(updated);
    _profile = updated;
    notifyListeners();
  }

  @override
  void dispose() {
    _settingsSub?.cancel();
    repo.dispose();
    super.dispose();
  }
}
