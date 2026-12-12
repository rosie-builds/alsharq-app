import 'models.dart';

/// Thrown by the data layer so screens can show one clean message.
class AppException implements Exception {
  AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AppException($code): $message';
}

/// Everything the UI needs from the backend. Two implementations:
/// [DemoRepository] (local sample data, no keys needed) and
/// [SupabaseRepository] (real project).
abstract class Repository {
  bool get isDemo;

  Stream<List<Category>> categories();
  Stream<List<MenuItem>> menuItems();
  Stream<List<Offer>> offers();
  Stream<RestaurantSettings> settings();

  /// Orders of the signed-in customer, newest first.
  Stream<List<Order>> orders();

  Future<void> placeOrder(OrderDraft draft);

  /// Returns the persisted session profile, or null.
  Future<Profile?> restoreSession();

  Future<Profile> signIn({required String email, required String password});

  Future<Profile> signUp({
    required String email,
    required String password,
    required String fullName,
    String phone = '',
  });

  Future<Profile> signInAsGuest();

  Future<void> signOut();

  Future<void> updateProfile(Profile profile);

  /// Uploads an image to the `menu` storage bucket and returns its public URL.
  Future<String> uploadMenuImage({required String fileName, required List<int> bytes});

  void dispose();
}
