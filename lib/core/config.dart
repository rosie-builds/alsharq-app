/// Build-time configuration.
///
/// The app runs on a local demo dataset when no Supabase keys are supplied.
/// To run against a real Supabase project, build with:
///
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// True when both keys were provided at build time.
  static bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  static const String appVersion = '2.0.0 (2)';

  /// Placeholder details — replace from the `settings` table / Supabase.
  static const String brandNameAr = 'مطعم الشرق';
  static const String brandNameEn = 'Al-Sharq Grill House';
  static const String brandLatin = 'MASHWAY AL-SHARQ';
}
