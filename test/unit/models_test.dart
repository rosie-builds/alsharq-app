import 'package:alsharq_app/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderStatus', () {
    test('parses every database value', () {
      expect(OrderStatus.parse('pending'), OrderStatus.pending);
      expect(OrderStatus.parse('confirmed'), OrderStatus.confirmed);
      expect(OrderStatus.parse('preparing'), OrderStatus.preparing);
      expect(OrderStatus.parse('on_the_way'), OrderStatus.onTheWay);
      expect(OrderStatus.parse('delivered'), OrderStatus.delivered);
      expect(OrderStatus.parse('cancelled'), OrderStatus.cancelled);
    });

    test('falls back to pending for unknown values', () {
      expect(OrderStatus.parse(null), OrderStatus.pending);
      expect(OrderStatus.parse('something-else'), OrderStatus.pending);
    });

    test('round-trips through dbValue', () {
      for (final OrderStatus status in OrderStatus.values) {
        expect(OrderStatus.parse(status.dbValue), status);
      }
    });

    test('tracker order is pending → confirmed → preparing → on the way → delivered', () {
      expect(OrderStatus.flow, <OrderStatus>[
        OrderStatus.pending,
        OrderStatus.confirmed,
        OrderStatus.preparing,
        OrderStatus.onTheWay,
        OrderStatus.delivered,
      ]);
      expect(OrderStatus.preparing.flowIndex, 2);
    });
  });

  group('CartLine', () {
    test('line total multiplies unit price by quantity', () {
      final CartLine line = CartLine(
        itemId: 'adana',
        nameAr: 'كباب أضنة',
        nameEn: 'Adana Kebab',
        unitPrice: 265,
        image: null,
        quantity: 3,
      );
      expect(line.lineTotal, 795);
    });

    test('survives a json round trip', () {
      final CartLine line = CartLine(
        itemId: 'hummus',
        nameAr: 'حمص',
        nameEn: 'Hummus',
        unitPrice: 75,
        image: 'assets/images/hummus.jpg',
        quantity: 2,
      );
      final CartLine copy = CartLine.fromJson(line.toJson());
      expect(copy.itemId, line.itemId);
      expect(copy.quantity, 2);
      expect(copy.unitPrice, 75);
      expect(copy.name(false), 'Hummus');
    });
  });

  group('MenuItem', () {
    test('reports a discount only when compare-at is higher', () {
      const MenuItem discounted = MenuItem(
        id: 'x',
        categoryId: 'grill',
        nameAr: 'أ',
        nameEn: 'A',
        price: 420,
        compareAtPrice: 480,
      );
      const MenuItem plain = MenuItem(
        id: 'y',
        categoryId: 'grill',
        nameAr: 'ب',
        nameEn: 'B',
        price: 420,
        compareAtPrice: 400,
      );
      expect(discounted.hasDiscount, isTrue);
      expect(plain.hasDiscount, isFalse);
    });
  });

  group('Order.fromMap', () {
    test('reads the Supabase row shape including the items snapshot', () {
      final Order order = Order.fromMap(<String, dynamic>{
        'id': '7a1c2f10-0000-4000-8000-000000000001',
        'status': 'preparing',
        'customer_name': 'محمد',
        'phone': '01000000000',
        'address': 'المحلة',
        'payment_method': 'cash',
        'subtotal': 690,
        'delivery_fee': 20,
        'total': 710,
        'created_at': '2026-12-12T17:00:00Z',
        'items': <dynamic>[
          <String, dynamic>{
            'item_id': 'adana',
            'name_ar': 'كباب أضنة',
            'name_en': 'Adana Kebab',
            'unit_price': 265,
            'quantity': 2,
          },
        ],
      });

      expect(order.status, OrderStatus.preparing);
      expect(order.total, 710);
      expect(order.items.single.name(true), 'كباب أضنة');
      expect(order.itemCount, 2);
      expect(order.createdAt.toUtc().hour, 17);
    });

    test('tolerates a missing items snapshot', () {
      final Order order = Order.fromMap(<String, dynamic>{
        'id': 'x',
        'status': 'pending',
        'customer_name': 'ن',
        'phone': '1',
        'address': 'ع',
        'payment_method': 'cash',
        'subtotal': 0,
        'delivery_fee': 0,
        'total': 0,
        'created_at': '2026-12-12T17:00:00Z',
      });
      expect(order.items, isEmpty);
      expect(order.itemCount, 0);
    });
  });

  group('OrderDraft', () {
    test('adds the delivery fee to the subtotal', () {
      final OrderDraft draft = OrderDraft(
        customerName: 'محمد',
        phone: '0100',
        address: 'المحلة',
        paymentMethod: 'cash',
        deliveryFee: 20,
        lines: <CartLine>[
          CartLine(itemId: 'a', nameAr: 'أ', nameEn: 'A', unitPrice: 100, image: null, quantity: 2),
          CartLine(itemId: 'b', nameAr: 'ب', nameEn: 'B', unitPrice: 50, image: null, quantity: 1),
        ],
      );
      expect(draft.subtotal, 250);
      expect(draft.total, 270);
    });
  });
}
