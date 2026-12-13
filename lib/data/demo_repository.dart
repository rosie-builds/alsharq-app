import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'repository.dart';

/// Replays the current value to every new listener, then forwards updates.
class _Store<T> {
  _Store(this._value);

  T _value;
  final StreamController<T> _ctrl = StreamController<T>.broadcast();

  T get value => _value;

  void set(T next) {
    _value = next;
    if (!_ctrl.isClosed) _ctrl.add(next);
  }

  Stream<T> get stream async* {
    yield _value;
    yield* _ctrl.stream;
  }

  void dispose() => _ctrl.close();
}

/// Offline demo data source.
///
/// Used whenever SUPABASE_URL / SUPABASE_ANON_KEY are not supplied at build
/// time. Everything is local: sample menu, in-memory orders, and a simulated
/// kitchen that moves each order through its statuses so the tracker can be
/// seen working.
class DemoRepository implements Repository {
  DemoRepository() {
    _seed();
  }

  static const String _profileKey = 'demo_profile_v2';

  final _Store<List<Category>> _categories = _Store<List<Category>>(<Category>[]);
  final _Store<List<MenuItem>> _items = _Store<List<MenuItem>>(<MenuItem>[]);
  final _Store<List<Offer>> _offers = _Store<List<Offer>>(<Offer>[]);
  final _Store<RestaurantSettings> _settings = _Store<RestaurantSettings>(const RestaurantSettings());
  final _Store<List<Order>> _orders = _Store<List<Order>>(<Order>[]);
  final List<Timer> _timers = <Timer>[];

  Profile? _profile;

  @override
  bool get isDemo => true;

  @override
  Stream<List<Category>> categories() => _categories.stream;

  @override
  Stream<List<MenuItem>> menuItems() => _items.stream;

  @override
  Stream<List<Offer>> offers() => _offers.stream;

  @override
  Stream<RestaurantSettings> settings() => _settings.stream;

  @override
  Stream<List<Order>> orders() => _orders.stream;

  @override
  Future<Profile?> restoreSession() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_profileKey);
    if (raw == null) return null;
    try {
      _profile = Profile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return _profile;
    } catch (_) {
      return null;
    }
  }

  Future<Profile> _persist(Profile profile) async {
    _profile = profile;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    return profile;
  }

  @override
  Future<Profile> signIn({required String email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!email.contains('@') || email.trim().length < 5) {
      throw AppException('invalid_email', code: 'invalid_email');
    }
    if (password.length < 6) {
      throw AppException('weak_password', code: 'weak_password');
    }
    final String name = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
    return _persist(Profile(
      id: 'demo-${email.trim().toLowerCase()}',
      fullName: _titleCase(name),
      email: email.trim(),
      phone: _profile?.phone ?? '',
      address: _profile?.address ?? '',
    ));
  }

  @override
  Future<Profile> signUp({
    required String email,
    required String password,
    required String fullName,
    String phone = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!email.contains('@')) {
      throw AppException('invalid_email', code: 'invalid_email');
    }
    if (password.length < 6) {
      throw AppException('weak_password', code: 'weak_password');
    }
    return _persist(Profile(
      id: 'demo-${email.trim().toLowerCase()}',
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
    ));
  }

  @override
  Future<Profile> signInAsGuest() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _persist(Profile(id: 'guest', fullName: '', isGuest: true));
  }

  @override
  Future<void> signOut() async {
    _profile = null;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
  }

  @override
  Future<void> updateProfile(Profile profile) async {
    await _persist(profile);
  }

  @override
  Future<String> uploadMenuImage({required String fileName, required List<int> bytes}) async {
    // Demo mode has no storage backend; return the bundled sample image so the
    // admin flow still works end to end while testing.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return 'assets/images/mixed_grill.jpg';
  }

  @override
  Future<void> placeOrder(OrderDraft draft) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final DateTime now = DateTime.now();
    final Order order = Order(
      id: 'demo-${now.microsecondsSinceEpoch}',
      status: OrderStatus.pending,
      customerName: draft.customerName,
      phone: draft.phone,
      address: draft.address,
      notes: draft.notes,
      paymentMethod: draft.paymentMethod,
      subtotal: draft.subtotal,
      deliveryFee: draft.deliveryFee,
      total: draft.total,
      createdAt: now,
      destination: draft.destination ?? _demoDestination,
      route: draft.route,
      items: draft.lines
          .map((CartLine line) => OrderItemLine(
                nameAr: line.nameAr,
                nameEn: line.nameEn,
                unitPrice: line.unitPrice,
                quantity: line.quantity,
              ))
          .toList(),
    );
    _orders.set(<Order>[order, ..._orders.value]);
    _simulateKitchen(order.id);
  }

  /// Demo only: moves the order forward so the status tracker is visible.
  void _simulateKitchen(String orderId) {
    const List<(Duration, OrderStatus)> steps = <(Duration, OrderStatus)>[
      (Duration(seconds: 12), OrderStatus.confirmed),
      (Duration(seconds: 28), OrderStatus.preparing),
      (Duration(seconds: 70), OrderStatus.onTheWay),
      (Duration(seconds: 140), OrderStatus.delivered),
    ];
    for (final (Duration delay, OrderStatus status) in steps) {
      _timers.add(Timer(delay, () {
        final List<Order> next = _orders.value
            .map((Order o) => o.id == orderId ? o.copyWith(status: status) : o)
            .toList();
        _orders.set(next);
      }));
    }
  }

  @override
  void dispose() {
    for (final Timer t in _timers) {
      t.cancel();
    }
    _categories.dispose();
    _items.dispose();
    _offers.dispose();
    _settings.dispose();
    _orders.dispose();
  }

  String _titleCase(String input) => input
      .split(' ')
      .where((String w) => w.isNotEmpty)
      .map((String w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');

  // ---------------------------------------------------------------- sample data

  static const String _img = 'assets/images/';

  /// Demo geography: El Mahalla El Kubra, a few blocks between the grill and
  /// the customer. Replaced by real coordinates in Supabase mode.
  static const GeoPoint _restaurant = GeoPoint(30.9706, 31.1669);
  static const GeoPoint _demoDestination = GeoPoint(30.9778, 31.1742);

  void _seed() {
    _categories.set(const <Category>[
      Category(id: 'grill', slug: 'grill', nameAr: 'مشاوي', nameEn: 'Grills', sort: 1),
      Category(id: 'mezze', slug: 'mezze', nameAr: 'مقبلات', nameEn: 'Mezze', sort: 2),
      Category(id: 'sandwiches', slug: 'sandwiches', nameAr: 'ساندويتشات', nameEn: 'Sandwiches', sort: 3),
      Category(id: 'mains', slug: 'mains', nameAr: 'أطباق رئيسية', nameEn: 'Mains', sort: 4),
      Category(id: 'desserts', slug: 'desserts', nameAr: 'حلويات', nameEn: 'Desserts', sort: 5),
      Category(id: 'drinks', slug: 'drinks', nameAr: 'مشروبات', nameEn: 'Drinks', sort: 6),
    ]);

    _items.set(const <MenuItem>[
      MenuItem(
        id: 'mixed-grill',
        categoryId: 'grill',
        nameAr: 'مشكل مشاوي الشرق',
        nameEn: 'Al-Sharq Mixed Grill',
        descriptionAr: 'تشكيلة من الكباب والكفتة والشيش طاووق على الفحم، مع خضار مشوية وخبز طازج.',
        descriptionEn: 'Charcoal-grilled kebab, kofta and shish tawook with grilled vegetables and fresh bread.',
        price: 420,
        compareAtPrice: 480,
        image: '${_img}mixed_grill.jpg',
        isPopular: true,
        calories: 1250,
        sort: 1,
      ),
      MenuItem(
        id: 'adana',
        categoryId: 'grill',
        nameAr: 'كباب أضنة',
        nameEn: 'Adana Kebab',
        descriptionAr: 'كباب لحم مفروم بالتوابل الحارة، يُشوى على الفحم ويُقدم مع البقدونس والبصل.',
        descriptionEn: 'Hand-minced lamb kebab with hot pepper, grilled over charcoal and served with parsley and onion.',
        price: 265,
        image: '${_img}kebab.jpg',
        isSpicy: true,
        isPopular: true,
        calories: 780,
        sort: 2,
      ),
      MenuItem(
        id: 'kofta',
        categoryId: 'grill',
        nameAr: 'كفتة مشوية',
        nameEn: 'Charcoal Kofta',
        descriptionAr: 'أصابع كفتة متبلة بالتوابل الشرقية مع صلصة الطحينة.',
        descriptionEn: 'Kofta fingers seasoned with eastern spices, served with tahini sauce.',
        price: 245,
        image: '${_img}kofta.jpg',
        calories: 690,
        sort: 3,
      ),
      MenuItem(
        id: 'tawook',
        categoryId: 'grill',
        nameAr: 'شيش طاووق',
        nameEn: 'Shish Tawook',
        descriptionAr: 'قطع دجاج متبلة باللبن والليمون والثوم، مشوية على الفحم.',
        descriptionEn: 'Chicken cubes marinated in yoghurt, lemon and garlic, grilled over charcoal.',
        price: 240,
        image: '${_img}chicken.jpg',
        calories: 620,
        sort: 4,
      ),
      MenuItem(
        id: 'hummus',
        categoryId: 'mezze',
        nameAr: 'حمص بالطحينة',
        nameEn: 'Hummus with Tahini',
        descriptionAr: 'حمص كريمي بالطحينة وزيت الزيتون وحبات الحمص المحمصة.',
        descriptionEn: 'Creamy hummus with tahini, olive oil and toasted chickpeas.',
        price: 75,
        image: '${_img}hummus.jpg',
        isVegetarian: true,
        isPopular: true,
        calories: 320,
        sort: 1,
      ),
      MenuItem(
        id: 'mutabbal',
        categoryId: 'mezze',
        nameAr: 'متبل باذنجان',
        nameEn: 'Smoky Mutabbal',
        descriptionAr: 'باذنجان مشوي على الفحم مهروس مع الطحينة والليمون.',
        descriptionEn: 'Charcoal-roasted aubergine mashed with tahini and lemon.',
        price: 70,
        image: '${_img}mutabbal.jpg',
        isVegetarian: true,
        calories: 280,
        sort: 2,
      ),
      MenuItem(
        id: 'mezze-platter',
        categoryId: 'mezze',
        nameAr: 'طبق مقبلات مشكل',
        nameEn: 'Mezze Platter',
        descriptionAr: 'حمص ومتبل وبابا غنوج وزيتون ومخللات مع خبز طازج.',
        descriptionEn: 'Hummus, mutabbal, baba ghanoush, olives and pickles with fresh bread.',
        price: 145,
        image: '${_img}mezze_platter.jpg',
        isVegetarian: true,
        calories: 640,
        sort: 3,
      ),
      MenuItem(
        id: 'fattoush',
        categoryId: 'mezze',
        nameAr: 'فتوش',
        nameEn: 'Fattoush',
        descriptionAr: 'خضار طازجة مع خبز محمص ودبس الرمان والسمّاق.',
        descriptionEn: 'Fresh vegetables with toasted bread, pomegranate molasses and sumac.',
        price: 80,
        image: '${_img}fattoush.jpg',
        isVegetarian: true,
        calories: 210,
        sort: 4,
      ),
      MenuItem(
        id: 'tabbouleh',
        categoryId: 'mezze',
        nameAr: 'تبولة',
        nameEn: 'Tabbouleh',
        descriptionAr: 'بقدونس وبرغل وطماطم وليمون وزيت زيتون.',
        descriptionEn: 'Parsley, bulgur, tomato, lemon and olive oil.',
        price: 75,
        image: '${_img}tabbouleh.jpg',
        isVegetarian: true,
        calories: 190,
        sort: 5,
      ),
      MenuItem(
        id: 'falafel',
        categoryId: 'mezze',
        nameAr: 'فلافل',
        nameEn: 'Falafel Plate',
        descriptionAr: 'أقراص فلافل مقرمشة مع طحينة وسلطة وخبز.',
        descriptionEn: 'Crispy falafel with tahini, salad and bread.',
        price: 85,
        image: '${_img}falafel.jpg',
        isVegetarian: true,
        calories: 430,
        sort: 6,
      ),
      MenuItem(
        id: 'shawarma',
        categoryId: 'sandwiches',
        nameAr: 'شاورما لحم',
        nameEn: 'Beef Shawarma',
        descriptionAr: 'شاورما لحم بالطحينة والمخلل داخل خبز صاج محمص.',
        descriptionEn: 'Beef shawarma with tahini and pickles in toasted saj bread.',
        price: 125,
        image: '${_img}shawarma.jpg',
        isPopular: true,
        calories: 560,
        sort: 1,
      ),
      MenuItem(
        id: 'mandi',
        categoryId: 'mains',
        nameAr: 'مندي لحم',
        nameEn: 'Lamb Mandi',
        descriptionAr: 'لحم ضأن مطهو ببطء على الأرز البسمتي مع البهارات والزبيب.',
        descriptionEn: 'Slow-cooked lamb over basmati rice with spices and raisins.',
        price: 340,
        image: '${_img}mandi.jpg',
        calories: 980,
        sort: 1,
      ),
      MenuItem(
        id: 'kunafa',
        categoryId: 'desserts',
        nameAr: 'كنافة بالمكسرات',
        nameEn: 'Kunafa with Nuts',
        descriptionAr: 'كنافة طازجة بالجبن والمكسرات مع شربات خفيف.',
        descriptionEn: 'Fresh kunafa with cheese and nuts in light syrup.',
        price: 95,
        image: '${_img}kunafa.jpg',
        isVegetarian: true,
        calories: 460,
        sort: 1,
      ),
      MenuItem(
        id: 'baklava',
        categoryId: 'desserts',
        nameAr: 'بقلاوة',
        nameEn: 'Baklava',
        descriptionAr: 'طبقات رقيقة بالفستق الحلبي والعسل.',
        descriptionEn: 'Thin pastry layers with pistachio and honey.',
        price: 85,
        image: '${_img}baklava.jpg',
        isVegetarian: true,
        calories: 390,
        sort: 2,
      ),
      MenuItem(
        id: 'tea',
        categoryId: 'drinks',
        nameAr: 'شاي بالنعناع',
        nameEn: 'Mint Tea',
        descriptionAr: 'شاي أسود طازج مع نعناع بلدي.',
        descriptionEn: 'Fresh black tea with garden mint.',
        price: 25,
        image: '${_img}tea.jpg',
        isVegetarian: true,
        calories: 40,
        sort: 1,
      ),
      MenuItem(
        id: 'lemon-mint',
        categoryId: 'drinks',
        nameAr: 'ليمون بالنعناع',
        nameEn: 'Mint Lemonade',
        descriptionAr: 'عصير ليمون طازج مخفوق مع النعناع والثلج.',
        descriptionEn: 'Fresh lemon juice blended with mint and ice.',
        price: 40,
        image: '${_img}lemon_mint.jpg',
        isVegetarian: true,
        calories: 120,
        sort: 2,
      ),
      MenuItem(
        id: 'arabic-coffee',
        categoryId: 'drinks',
        nameAr: 'قهوة عربية',
        nameEn: 'Arabic Coffee',
        descriptionAr: 'قهوة عربية بالهيل تُقدم في فنجان تقليدي.',
        descriptionEn: 'Cardamom Arabic coffee served in a traditional cup.',
        price: 30,
        image: '${_img}coffee.jpg',
        isVegetarian: true,
        calories: 15,
        sort: 3,
      ),
    ]);

    _offers.set(const <Offer>[
      Offer(
        id: 'offer-grill',
        titleAr: 'خصم 20% على مشكل المشاوي',
        titleEn: '20% off the Mixed Grill',
        subtitleAr: 'طوال الأسبوع، للطلب داخل المطعم أو التوصيل',
        subtitleEn: 'All week, dine in or delivery',
        image: '${_img}mixed_grill.jpg',
        discountPercent: 20,
      ),
      Offer(
        id: 'offer-family',
        titleAr: 'منيو العائلة لأربعة أفراد',
        titleEn: 'Family menu for four',
        subtitleAr: 'مشاوي ومقبلات ومشروبات بسعر واحد',
        subtitleEn: 'Grills, mezze and drinks in one price',
        image: '${_img}hero.jpg',
        discountPercent: 15,
      ),
    ]);

    _settings.set(const RestaurantSettings(
      isOpen: true,
      deliveryFee: 20,
      minOrder: 80,
      deliveryMinutes: 35,
      phone: '+20 100 000 0000',
      addressAr: 'شارع الجمهورية، المحلة الكبرى',
      addressEn: 'Gomhoria Street, Mahalla',
      location: _restaurant,
    ));
  }
}
