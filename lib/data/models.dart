/// Domain models shared by the demo and Supabase data sources.
library;

String _pick(bool arabic, String ar, String en) => arabic ? ar : en;

/// A latitude/longitude pair, kept in the data layer so models stay independent
/// of the map package.
class GeoPoint {
  const GeoPoint(this.lat, this.lng);

  final double lat;
  final double lng;

  static GeoPoint? fromRow(Object? lat, Object? lng) {
    final double? a = double.tryParse('${lat ?? ''}');
    final double? b = double.tryParse('${lng ?? ''}');
    if (a == null || b == null) return null;
    return GeoPoint(a, b);
  }

  List<double> toJson() => <double>[lat, lng];

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}

class Category {
  const Category({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.sort = 0,
  });

  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final int sort;

  String name(bool arabic) => _pick(arabic, nameAr, nameEn);

  factory Category.fromMap(Map<String, dynamic> m) => Category(
        id: m['id'].toString(),
        slug: (m['slug'] ?? '') as String,
        nameAr: (m['name_ar'] ?? '') as String,
        nameEn: (m['name_en'] ?? m['name_ar'] ?? '') as String,
        sort: (m['sort'] as num?)?.toInt() ?? 0,
      );
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.categoryId,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.image,
    this.compareAtPrice,
    this.isAvailable = true,
    this.isPopular = false,
    this.isSpicy = false,
    this.isVegetarian = false,
    this.isNew = false,
    this.calories,
    this.sort = 0,
  });

  final String id;
  final String categoryId;
  final String nameAr;
  final String nameEn;
  final double price;
  final double? compareAtPrice;
  final String descriptionAr;
  final String descriptionEn;
  final String? image;
  final bool isAvailable;
  final bool isPopular;
  final bool isSpicy;
  final bool isVegetarian;
  final bool isNew;
  final int? calories;
  final int sort;

  String name(bool arabic) => _pick(arabic, nameAr, nameEn);
  String description(bool arabic) => _pick(arabic, descriptionAr, descriptionEn);
  bool get hasDiscount => compareAtPrice != null && compareAtPrice! > price;

  factory MenuItem.fromMap(Map<String, dynamic> m) => MenuItem(
        id: m['id'].toString(),
        categoryId: (m['category_id'] ?? '').toString(),
        nameAr: (m['name_ar'] ?? '') as String,
        nameEn: (m['name_en'] ?? m['name_ar'] ?? '') as String,
        price: (m['price'] as num?)?.toDouble() ?? 0,
        compareAtPrice: (m['compare_at_price'] as num?)?.toDouble(),
        descriptionAr: (m['description_ar'] ?? '') as String,
        descriptionEn: (m['description_en'] ?? m['description_ar'] ?? '') as String,
        image: m['image_url'] as String?,
        isAvailable: m['is_available'] != false,
        isPopular: m['is_popular'] == true,
        isSpicy: m['is_spicy'] == true,
        isVegetarian: m['is_vegetarian'] == true,
        isNew: m['is_new'] == true,
        calories: (m['calories'] as num?)?.toInt(),
        sort: (m['sort'] as num?)?.toInt() ?? 0,
      );
}

class Offer {
  const Offer({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    this.subtitleAr = '',
    this.subtitleEn = '',
    this.image,
    this.discountPercent = 0,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String? image;
  final int discountPercent;

  String title(bool arabic) => _pick(arabic, titleAr, titleEn);
  String subtitle(bool arabic) => _pick(arabic, subtitleAr, subtitleEn);

  factory Offer.fromMap(Map<String, dynamic> m) => Offer(
        id: m['id'].toString(),
        titleAr: (m['title_ar'] ?? '') as String,
        titleEn: (m['title_en'] ?? m['title_ar'] ?? '') as String,
        subtitleAr: (m['subtitle_ar'] ?? '') as String,
        subtitleEn: (m['subtitle_en'] ?? m['subtitle_ar'] ?? '') as String,
        image: m['image_url'] as String?,
        discountPercent: (m['discount_percent'] as num?)?.toInt() ?? 0,
      );
}

class RestaurantSettings {
  const RestaurantSettings({
    this.isOpen = true,
    this.deliveryFee = 20,
    this.minOrder = 80,
    this.deliveryMinutes = 35,
    this.phone = '',
    this.addressAr = '',
    this.addressEn = '',
    this.hoursAr = 'يومياً ١٢ ظهراً — ٢ بعد منتصف الليل',
    this.hoursEn = 'Daily 12:00 — 02:00',
    this.location,
  });

  final bool isOpen;
  final double deliveryFee;
  final double minOrder;
  final int deliveryMinutes;
  final String phone;
  final String addressAr;
  final String addressEn;
  final String hoursAr;
  final String hoursEn;

  /// Where the kitchen is; the tracker needs it to draw the route.
  final GeoPoint? location;

  String address(bool arabic) => _pick(arabic, addressAr, addressEn);
  String hours(bool arabic) => _pick(arabic, hoursAr, hoursEn);

  factory RestaurantSettings.fromMap(Map<String, dynamic> m) => RestaurantSettings(
        isOpen: m['restaurant_open'] != false,
        deliveryFee: (m['delivery_fee'] as num?)?.toDouble() ?? 20,
        minOrder: (m['min_order'] as num?)?.toDouble() ?? 80,
        deliveryMinutes: (m['delivery_minutes'] as num?)?.toInt() ?? 35,
        phone: (m['phone'] ?? '') as String,
        addressAr: (m['address_ar'] ?? '') as String,
        addressEn: (m['address_en'] ?? '') as String,
        hoursAr: (m['hours_ar'] ?? '') as String,
        hoursEn: (m['hours_en'] ?? '') as String,
        location: GeoPoint.fromRow(m['restaurant_lat'], m['restaurant_lng']),
      );
}

class CartLine {
  CartLine({
    required this.itemId,
    required this.nameAr,
    required this.nameEn,
    required this.unitPrice,
    required this.image,
    this.quantity = 1,
  });

  final String itemId;
  final String nameAr;
  final String nameEn;
  final double unitPrice;
  final String? image;
  int quantity;

  String name(bool arabic) => _pick(arabic, nameAr, nameEn);
  double get lineTotal => unitPrice * quantity;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'item_id': itemId,
        'name_ar': nameAr,
        'name_en': nameEn,
        'unit_price': unitPrice,
        'image': image,
        'quantity': quantity,
      };

  factory CartLine.fromJson(Map<String, dynamic> m) => CartLine(
        itemId: m['item_id'].toString(),
        nameAr: (m['name_ar'] ?? '') as String,
        nameEn: (m['name_en'] ?? '') as String,
        unitPrice: (m['unit_price'] as num?)?.toDouble() ?? 0,
        image: m['image'] as String?,
        quantity: (m['quantity'] as num?)?.toInt() ?? 1,
      );
}

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  onTheWay,
  delivered,
  cancelled;

  static OrderStatus parse(String? raw) {
    switch (raw) {
      case 'confirmed':
        return OrderStatus.confirmed;
      case 'preparing':
        return OrderStatus.preparing;
      case 'on_the_way':
        return OrderStatus.onTheWay;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.pending;
    }
  }

  String get dbValue => switch (this) {
        OrderStatus.pending => 'pending',
        OrderStatus.confirmed => 'confirmed',
        OrderStatus.preparing => 'preparing',
        OrderStatus.onTheWay => 'on_the_way',
        OrderStatus.delivered => 'delivered',
        OrderStatus.cancelled => 'cancelled',
      };

  String get labelKey => switch (this) {
        OrderStatus.pending => 'status_pending',
        OrderStatus.confirmed => 'status_confirmed',
        OrderStatus.preparing => 'status_preparing',
        OrderStatus.onTheWay => 'status_on_way',
        OrderStatus.delivered => 'status_delivered',
        OrderStatus.cancelled => 'status_cancelled',
      };

  /// Steps shown in the tracker, in order.
  static const List<OrderStatus> flow = <OrderStatus>[
    OrderStatus.pending,
    OrderStatus.confirmed,
    OrderStatus.preparing,
    OrderStatus.onTheWay,
    OrderStatus.delivered,
  ];

  int get flowIndex => flow.indexOf(this);
}

class OrderItemLine {
  const OrderItemLine({
    required this.nameAr,
    required this.nameEn,
    required this.unitPrice,
    required this.quantity,
  });

  final String nameAr;
  final String nameEn;
  final double unitPrice;
  final int quantity;

  String name(bool arabic) => _pick(arabic, nameAr, nameEn);
  double get lineTotal => unitPrice * quantity;

  factory OrderItemLine.fromMap(Map<String, dynamic> m) => OrderItemLine(
        nameAr: (m['name_ar'] ?? '') as String,
        nameEn: (m['name_en'] ?? m['name_ar'] ?? '') as String,
        unitPrice: (m['unit_price'] as num?)?.toDouble() ?? 0,
        quantity: (m['quantity'] as num?)?.toInt() ?? 1,
      );
}

class Order {
  const Order({
    required this.id,
    required this.status,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.paymentMethod,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.createdAt,
    this.items = const <OrderItemLine>[],
    this.notes,
    this.destination,
    this.route,
  });

  final String id;
  final OrderStatus status;
  final String customerName;
  final String phone;
  final String address;
  final String paymentMethod;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final DateTime createdAt;
  final List<OrderItemLine> items;
  final String? notes;

  /// Geocoded delivery address, when we have one.
  final GeoPoint? destination;

  /// Real route geometry when a routing service supplied it.
  final List<GeoPoint>? route;

  int get itemCount => items.fold<int>(0, (int sum, OrderItemLine line) => sum + line.quantity);

  factory Order.fromMap(Map<String, dynamic> m) {
    final dynamic rawItems = m['items'];
    final List<OrderItemLine> lines = rawItems is List
        ? rawItems
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> e) => OrderItemLine(
                  nameAr: (e['name_ar'] ?? e['name'] ?? '') as String,
                  nameEn: (e['name_en'] ?? e['name_ar'] ?? e['name'] ?? '') as String,
                  unitPrice: (e['unit_price'] ?? e['price'] as num?)?.toDouble() ?? 0,
                  quantity: (e['quantity'] as num?)?.toInt() ?? 1,
                ))
            .toList()
        : const <OrderItemLine>[];
    return Order(
      id: m['id'].toString(),
      status: OrderStatus.parse(m['status'] as String?),
      customerName: (m['customer_name'] ?? '') as String,
      phone: (m['phone'] ?? '') as String,
      address: (m['address'] ?? '') as String,
      notes: m['notes'] as String?,
      paymentMethod: (m['payment_method'] ?? '') as String,
      subtotal: (m['subtotal'] as num?)?.toDouble() ?? 0,
      deliveryFee: (m['delivery_fee'] as num?)?.toDouble() ?? 0,
      total: (m['total'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.tryParse((m['created_at'] ?? '').toString())?.toLocal() ?? DateTime.now(),
      items: lines,
      destination: GeoPoint.fromRow(m['delivery_lat'], m['delivery_lng']),
      route: _routeFrom(m['route']),
    );
  }

  static List<GeoPoint>? _routeFrom(Object? raw) {
    if (raw is! List || raw.isEmpty) return null;
    final List<GeoPoint> points = <GeoPoint>[];
    for (final Object? entry in raw) {
      if (entry is Map) {
        final GeoPoint? p = GeoPoint.fromRow(entry['lat'], entry['lng']);
        if (p != null) points.add(p);
      } else if (entry is List && entry.length >= 2) {
        final GeoPoint? p = GeoPoint.fromRow(entry[0], entry[1]);
        if (p != null) points.add(p);
      }
    }
    return points.length >= 2 ? points : null;
  }

  Order copyWith({OrderStatus? status}) => Order(
        id: id,
        status: status ?? this.status,
        customerName: customerName,
        phone: phone,
        address: address,
        paymentMethod: paymentMethod,
        subtotal: subtotal,
        deliveryFee: deliveryFee,
        total: total,
        createdAt: createdAt,
        items: items,
        notes: notes,
        destination: destination,
        route: route,
      );
}

class Profile {
  const Profile({
    required this.id,
    this.fullName = '',
    this.phone = '',
    this.address = '',
    this.email = '',
    this.isGuest = false,
  });

  final String id;
  final String fullName;
  final String phone;
  final String address;
  final String email;
  final bool isGuest;

  String get displayName => fullName.trim().isEmpty ? (isGuest ? '' : email) : fullName.trim();

  Profile copyWith({String? fullName, String? phone, String? address, String? email}) => Profile(
        id: id,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        address: address ?? this.address,
        email: email ?? this.email,
        isGuest: isGuest,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'full_name': fullName,
        'phone': phone,
        'address': address,
        'email': email,
        'is_guest': isGuest,
      };

  factory Profile.fromJson(Map<String, dynamic> m) => Profile(
        id: m['id'].toString(),
        fullName: (m['full_name'] ?? '') as String,
        phone: (m['phone'] ?? '') as String,
        address: (m['address'] ?? '') as String,
        email: (m['email'] ?? '') as String,
        isGuest: m['is_guest'] == true,
      );
}

class OrderDraft {
  const OrderDraft({
    required this.customerName,
    required this.phone,
    required this.address,
    required this.paymentMethod,
    required this.lines,
    required this.deliveryFee,
    this.notes,
    this.destination,
    this.route,
  });

  final String customerName;
  final String phone;
  final String address;
  final String paymentMethod;
  final List<CartLine> lines;
  final double deliveryFee;
  final String? notes;

  /// Where it is going, if the address could be geocoded.
  final GeoPoint? destination;
  final List<GeoPoint>? route;

  double get subtotal => lines.fold<double>(0, (double sum, CartLine line) => sum + line.lineTotal);
  double get total => subtotal + deliveryFee;
}
