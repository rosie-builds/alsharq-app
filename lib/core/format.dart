import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Money, date and identifier helpers.
///
/// Prices keep Western digits (clearer on a menu); dates are formatted by
/// `intl` per locale so Arabic gets «١٢ ديسمبر · ٧:٣٦ م» instead of a
/// hand-assembled string that bidi would scramble.
class Fmt {
  const Fmt._();

  static bool _dateLocalesReady = false;

  /// Loads the intl locale data used for dates. Called once from main();
  /// idempotent, so tests can call it too.
  static Future<void> ensureDateLocales() async {
    if (_dateLocalesReady) return;
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');
    _dateLocalesReady = true;
  }

  static final NumberFormat _money = NumberFormat('#,##0', 'en');
  static final NumberFormat _money2 = NumberFormat('#,##0.00', 'en');
  static final DateFormat _fallback = DateFormat('d MMM · HH:mm', 'en');

  static String money(num value) {
    if (value % 1 == 0) return _money.format(value);
    return _money2.format(value);
  }

  static String price(num value, String currency) => '${money(value)} $currency';

  /// Day, month, then time, in the reader's own language and digits.
  static String dateTime(DateTime? value, {required bool arabic}) {
    if (value == null) return '';
    final DateTime local = value.toLocal();
    try {
      final DateFormat format = arabic
          ? DateFormat('d MMMM · h:mm a', 'ar')
          : DateFormat('d MMM · h:mm a', 'en');
      return format.format(local);
    } catch (_) {
      // Locale data not loaded (e.g. a bare unit test): stay readable.
      return _fallback.format(local);
    }
  }

  static String shortNumber(int n) => n < 1000 ? '$n' : '${(n / 1000).toStringAsFixed(1)}k';

  /// Short order reference. Wrapped in a bidi isolate (LRI … PDI) so the hash
  /// stays on the number's side inside Arabic text instead of jumping to the
  /// end of the run.
  static String orderNumber(String id) {
    final String clean = id.replaceAll('-', '');
    final String tail = clean.length >= 6 ? clean.substring(clean.length - 6) : clean;
    return '\u2066#${tail.toUpperCase()}\u2069';
  }

  static String initials(String name) {
    final List<String> parts =
        name.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '؟';
    if (parts.length == 1) return parts.first.substring(0, 1);
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}';
  }
}
