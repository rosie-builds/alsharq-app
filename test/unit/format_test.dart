import 'package:alsharq_app/core/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    await Fmt.ensureDateLocales();
  });

  group('dates', () {
    final DateTime moment = DateTime(2026, 12, 12, 19, 36);

    test('Arabic reads day, Arabic month, then time with an Arabic meridiem', () {
      final String ar = Fmt.dateTime(moment, arabic: true);
      expect(ar, contains('ديسمبر'));
      expect(ar, contains('12'));
      expect(ar.indexOf('ديسمبر'), greaterThan(ar.indexOf('12')),
          reason: 'day comes before the month');
      expect(ar, contains('7:36'));
      expect(ar, contains('م'), reason: 'Arabic PM marker');
      expect(ar, isNot(contains('Dec')));
    });

    test('English keeps the English month and a 12-hour clock', () {
      final String en = Fmt.dateTime(moment, arabic: false);
      expect(en, contains('Dec'));
      expect(en, contains('12'));
      expect(en.indexOf('Dec'), greaterThan(en.indexOf('12')));
      expect(en, contains('PM'));
    });

    test('empty for a null date', () {
      expect(Fmt.dateTime(null, arabic: true), isEmpty);
    });
  });

  group('order numbers', () {
    test('keeps the hash attached to the number inside RTL text', () {
      final String ref = Fmt.orderNumber('demo-9f2c41ab77');
      expect(ref.startsWith('\u2066'), isTrue, reason: 'opens a bidi isolate');
      expect(ref.endsWith('\u2069'), isTrue, reason: 'closes the isolate');
      final String inner = ref.substring(1, ref.length - 1);
      expect(inner, '#41AB77');
      expect(inner.indexOf('#'), 0, reason: 'hash precedes the digits');
    });

    test('short ids are used whole', () {
      expect(Fmt.orderNumber('abc').contains('#ABC'), isTrue);
    });
  });

  test('prices keep Western digits and thousands separators', () {
    expect(Fmt.money(1250), '1,250');
    expect(Fmt.price(420, 'ج.م'), '420 ج.م');
    expect(Fmt.money(12.5), '12.50');
  });
}
