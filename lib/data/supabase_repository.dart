import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';
import 'repository.dart';

/// Real backend: Supabase Postgres + Auth + Storage.
/// Schema and policies live in `supabase/schema.sql`.
class SupabaseRepository implements Repository {
  SupabaseRepository();

  SupabaseClient get _db => Supabase.instance.client;

  @override
  bool get isDemo => false;

  @override
  Stream<List<Category>> categories() => _db
      .from('categories')
      .stream(primaryKey: <String>['id'])
      .order('sort')
      .map((List<Map<String, dynamic>> rows) => rows.map(Category.fromMap).toList());

  @override
  Stream<List<MenuItem>> menuItems() => _db
      .from('menu_items')
      .stream(primaryKey: <String>['id'])
      .order('sort')
      .map((List<Map<String, dynamic>> rows) => rows.map(MenuItem.fromMap).toList());

  @override
  Stream<List<Offer>> offers() => _db
      .from('offers')
      .stream(primaryKey: <String>['id'])
      .order('sort')
      .map((List<Map<String, dynamic>> rows) => rows.map(Offer.fromMap).toList());

  @override
  Stream<RestaurantSettings> settings() => _db
      .from('settings')
      .stream(primaryKey: <String>['id'])
      .eq('id', 'main')
      .map((List<Map<String, dynamic>> rows) =>
          rows.isEmpty ? const RestaurantSettings() : RestaurantSettings.fromMap(rows.first));

  @override
  Stream<List<Order>> orders() {
    final String? uid = _db.auth.currentUser?.id;
    if (uid == null) return Stream<List<Order>>.value(const <Order>[]);
    return _db
        .from('orders')
        .stream(primaryKey: <String>['id'])
        .eq('user_id', uid)
        .order('created_at')
        .map((List<Map<String, dynamic>> rows) =>
            rows.map(Order.fromMap).toList().reversed.toList());
  }

  @override
  Future<void> placeOrder(OrderDraft draft) async {
    final User? user = _db.auth.currentUser;
    if (user == null) {
      throw AppException('not_signed_in', code: 'not_signed_in');
    }
    try {
      final Map<String, dynamic> row = await _db
          .from('orders')
          .insert(<String, dynamic>{
            'user_id': user.id,
            'customer_name': draft.customerName,
            'phone': draft.phone,
            'address': draft.address,
            'notes': draft.notes,
            'payment_method': draft.paymentMethod,
            'status': OrderStatus.pending.dbValue,
            'subtotal': draft.subtotal,
            'delivery_fee': draft.deliveryFee,
            'total': draft.total,
            'items': draft.lines.map((CartLine l) => l.toJson()).toList(),
            if (draft.destination != null) ...<String, dynamic>{
              'delivery_lat': draft.destination!.lat,
              'delivery_lng': draft.destination!.lng,
            },
            if (draft.route != null)
              'route': draft.route!.map((GeoPoint p) => p.toJson()).toList(),
          })
          .select()
          .single();

      final String orderId = row['id'].toString();
      await _db.from('order_items').insert(
        draft.lines
            .map((CartLine l) => <String, dynamic>{
                  'order_id': orderId,
                  'menu_item_id': l.itemId,
                  'name_ar': l.nameAr,
                  'name_en': l.nameEn,
                  'unit_price': l.unitPrice,
                  'quantity': l.quantity,
                  'line_total': l.lineTotal,
                })
            .toList(),
      );
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code);
    } on AuthException catch (e) {
      throw AppException(e.message, code: e.code);
    }
  }

  @override
  Future<Profile?> restoreSession() async {
    final User? user = _db.auth.currentUser;
    if (user == null) return null;
    return _profileFor(user);
  }

  @override
  Future<Profile> signIn({required String email, required String password}) async {
    try {
      final AuthResponse res =
          await _db.auth.signInWithPassword(email: email.trim(), password: password);
      final User? user = res.user;
      if (user == null) throw AppException('no_user');
      return _profileFor(user);
    } on AuthException catch (e) {
      throw AppException(e.message, code: e.code);
    }
  }

  @override
  Future<Profile> signUp({
    required String email,
    required String password,
    required String fullName,
    String phone = '',
  }) async {
    try {
      final AuthResponse res = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, dynamic>{'full_name': fullName.trim(), 'phone': phone.trim()},
      );
      final User? user = res.user;
      if (user == null) throw AppException('no_user');
      await _db.from('profiles').upsert(<String, dynamic>{
        'id': user.id,
        'full_name': fullName.trim(),
        'phone': phone.trim(),
      });
      return Profile(id: user.id, fullName: fullName.trim(), phone: phone.trim(), email: email.trim());
    } on AuthException catch (e) {
      throw AppException(e.message, code: e.code);
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code);
    }
  }

  @override
  Future<Profile> signInAsGuest() async {
    try {
      final AuthResponse res = await _db.auth.signInAnonymously();
      final User? user = res.user;
      if (user == null) throw AppException('no_user');
      return Profile(id: user.id, isGuest: true);
    } on AuthException catch (e) {
      throw AppException(e.message, code: e.code);
    }
  }

  @override
  Future<void> signOut() async {
    await _db.auth.signOut();
  }

  @override
  Future<void> updateProfile(Profile profile) async {
    try {
      await _db.from('profiles').upsert(<String, dynamic>{
        'id': profile.id,
        'full_name': profile.fullName,
        'phone': profile.phone,
        'address': profile.address,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code);
    }
  }

  @override
  Future<String> uploadMenuImage({required String fileName, required List<int> bytes}) async {
    try {
      final String path = 'menu/${DateTime.now().millisecondsSinceEpoch}_$fileName';
      await _db.storage.from('menu').uploadBinary(
            path,
            Uint8List.fromList(bytes),
            fileOptions: const FileOptions(upsert: true),
          );
      return _db.storage.from('menu').getPublicUrl(path);
    } on StorageException catch (e) {
      throw AppException(e.message, code: e.statusCode);
    }
  }

  Future<Profile> _profileFor(User user) async {
    try {
      final Map<String, dynamic>? row = await _db
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (row == null) {
        final String name =
            (user.userMetadata?['full_name'] as String?) ?? (user.email ?? '').split('@').first;
        return Profile(
          id: user.id,
          fullName: name,
          phone: (user.userMetadata?['phone'] as String?) ?? '',
          email: user.email ?? '',
          isGuest: user.isAnonymous,
        );
      }
      return Profile(
        id: user.id,
        fullName: (row['full_name'] ?? '') as String,
        phone: (row['phone'] ?? '') as String,
        address: (row['address'] ?? '') as String,
        email: user.email ?? '',
        isGuest: user.isAnonymous,
      );
    } on PostgrestException {
      return Profile(id: user.id, email: user.email ?? '', isGuest: user.isAnonymous);
    }
  }

  @override
  void dispose() {}
}
