-- ============================================================================
--  مطعم الشرق — seed data (same menu the app ships with in demo mode)
--  Run after schema.sql. Safe to re-run: rows are upserted by primary key.
--  image_url can be a bundled asset path ('assets/images/…') or a public
--  Supabase Storage URL ('https://<project>.supabase.co/storage/v1/object/public/menu/…').
-- ============================================================================

insert into public.categories (id, slug, name_ar, name_en, sort) values
  ('a1000000-0000-4000-8000-000000000001', 'grill',      'مشاوي',        'Grills',     1),
  ('a1000000-0000-4000-8000-000000000002', 'mezze',      'مقبلات',       'Mezze',      2),
  ('a1000000-0000-4000-8000-000000000003', 'sandwiches', 'ساندويتشات',   'Sandwiches', 3),
  ('a1000000-0000-4000-8000-000000000004', 'mains',      'أطباق رئيسية', 'Mains',      4),
  ('a1000000-0000-4000-8000-000000000005', 'desserts',   'حلويات',       'Desserts',   5),
  ('a1000000-0000-4000-8000-000000000006', 'drinks',     'مشروبات',      'Drinks',     6)
on conflict (id) do update set
  slug = excluded.slug, name_ar = excluded.name_ar, name_en = excluded.name_en, sort = excluded.sort;

insert into public.menu_items
  (id, category_id, name_ar, name_en, description_ar, description_en, price, compare_at_price,
   image_url, is_popular, is_spicy, is_vegetarian, calories, sort)
values
  ('b1000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000001',
   'مشكل مشاوي الشرق', 'Al-Sharq Mixed Grill',
   'تشكيلة من الكباب والكفتة والشيش طاووق على الفحم، مع خضار مشوية وخبز طازج.',
   'Charcoal-grilled kebab, kofta and shish tawook with grilled vegetables and fresh bread.',
   420, 480, 'assets/images/mixed_grill.jpg', true, false, false, 1250, 1),

  ('b1000000-0000-4000-8000-000000000002', 'a1000000-0000-4000-8000-000000000001',
   'كباب أضنة', 'Adana Kebab',
   'كباب لحم مفروم بالتوابل الحارة، يُشوى على الفحم ويُقدم مع البقدونس والبصل.',
   'Hand-minced lamb kebab with hot pepper, grilled over charcoal and served with parsley and onion.',
   265, null, 'assets/images/kebab.jpg', true, true, false, 780, 2),

  ('b1000000-0000-4000-8000-000000000003', 'a1000000-0000-4000-8000-000000000001',
   'كفتة مشوية', 'Charcoal Kofta',
   'أصابع كفتة متبلة بالتوابل الشرقية مع صلصة الطحينة.',
   'Kofta fingers seasoned with eastern spices, served with tahini sauce.',
   245, null, 'assets/images/kofta.jpg', false, false, false, 690, 3),

  ('b1000000-0000-4000-8000-000000000004', 'a1000000-0000-4000-8000-000000000001',
   'شيش طاووق', 'Shish Tawook',
   'قطع دجاج متبلة باللبن والليمون والثوم، مشوية على الفحم.',
   'Chicken cubes marinated in yoghurt, lemon and garlic, grilled over charcoal.',
   240, null, 'assets/images/chicken.jpg', false, false, false, 620, 4),

  ('b1000000-0000-4000-8000-000000000005', 'a1000000-0000-4000-8000-000000000002',
   'حمص بالطحينة', 'Hummus with Tahini',
   'حمص كريمي بالطحينة وزيت الزيتون وحبات الحمص المحمصة.',
   'Creamy hummus with tahini, olive oil and toasted chickpeas.',
   75, null, 'assets/images/hummus.jpg', true, false, true, 320, 1),

  ('b1000000-0000-4000-8000-000000000006', 'a1000000-0000-4000-8000-000000000002',
   'متبل باذنجان', 'Smoky Mutabbal',
   'باذنجان مشوي على الفحم مهروس مع الطحينة والليمون.',
   'Charcoal-roasted aubergine mashed with tahini and lemon.',
   70, null, 'assets/images/mutabbal.jpg', false, false, true, 280, 2),

  ('b1000000-0000-4000-8000-000000000007', 'a1000000-0000-4000-8000-000000000002',
   'طبق مقبلات مشكل', 'Mezze Platter',
   'حمص ومتبل وبابا غنوج وزيتون ومخللات مع خبز طازج.',
   'Hummus, mutabbal, baba ghanoush, olives and pickles with fresh bread.',
   145, null, 'assets/images/mezze_platter.jpg', false, false, true, 640, 3),

  ('b1000000-0000-4000-8000-000000000008', 'a1000000-0000-4000-8000-000000000002',
   'فتوش', 'Fattoush',
   'خضار طازجة مع خبز محمص ودبس الرمان والسمّاق.',
   'Fresh vegetables with toasted bread, pomegranate molasses and sumac.',
   80, null, 'assets/images/fattoush.jpg', false, false, true, 210, 4),

  ('b1000000-0000-4000-8000-000000000009', 'a1000000-0000-4000-8000-000000000002',
   'تبولة', 'Tabbouleh',
   'بقدونس وبرغل وطماطم وليمون وزيت زيتون.',
   'Parsley, bulgur, tomato, lemon and olive oil.',
   75, null, 'assets/images/tabbouleh.jpg', false, false, true, 190, 5),

  ('b1000000-0000-4000-8000-00000000000a', 'a1000000-0000-4000-8000-000000000002',
   'فلافل', 'Falafel Plate',
   'أقراص فلافل مقرمشة مع طحينة وسلطة وخبز.',
   'Crispy falafel with tahini, salad and bread.',
   85, null, 'assets/images/falafel.jpg', false, false, true, 430, 6),

  ('b1000000-0000-4000-8000-00000000000b', 'a1000000-0000-4000-8000-000000000003',
   'شاورما لحم', 'Beef Shawarma',
   'شاورما لحم بالطحينة والمخلل داخل خبز صاج محمص.',
   'Beef shawarma with tahini and pickles in toasted saj bread.',
   125, null, 'assets/images/shawarma.jpg', true, false, false, 560, 1),

  ('b1000000-0000-4000-8000-00000000000c', 'a1000000-0000-4000-8000-000000000004',
   'مندي لحم', 'Lamb Mandi',
   'لحم ضأن مطهو ببطء على الأرز البسمتي مع البهارات والزبيب.',
   'Slow-cooked lamb over basmati rice with spices and raisins.',
   340, null, 'assets/images/mandi.jpg', false, false, false, 980, 1),

  ('b1000000-0000-4000-8000-00000000000d', 'a1000000-0000-4000-8000-000000000005',
   'كنافة بالمكسرات', 'Kunafa with Nuts',
   'كنافة طازجة بالجبن والمكسرات مع شربات خفيف.',
   'Fresh kunafa with cheese and nuts in light syrup.',
   95, null, 'assets/images/kunafa.jpg', false, false, true, 460, 1),

  ('b1000000-0000-4000-8000-00000000000e', 'a1000000-0000-4000-8000-000000000005',
   'بقلاوة', 'Baklava',
   'طبقات رقيقة بالفستق الحلبي والعسل.',
   'Thin pastry layers with pistachio and honey.',
   85, null, 'assets/images/baklava.jpg', false, false, true, 390, 2),

  ('b1000000-0000-4000-8000-00000000000f', 'a1000000-0000-4000-8000-000000000006',
   'شاي بالنعناع', 'Mint Tea',
   'شاي أسود طازج مع نعناع بلدي.',
   'Fresh black tea with garden mint.',
   25, null, 'assets/images/tea.jpg', false, false, true, 40, 1),

  ('b1000000-0000-4000-8000-000000000010', 'a1000000-0000-4000-8000-000000000006',
   'ليمون بالنعناع', 'Mint Lemonade',
   'عصير ليمون طازج مخفوق مع النعناع والثلج.',
   'Fresh lemon juice blended with mint and ice.',
   40, null, 'assets/images/lemon_mint.jpg', false, false, true, 120, 2),

  ('b1000000-0000-4000-8000-000000000011', 'a1000000-0000-4000-8000-000000000006',
   'قهوة عربية', 'Arabic Coffee',
   'قهوة عربية بالهيل تُقدم في فنجان تقليدي.',
   'Cardamom Arabic coffee served in a traditional cup.',
   30, null, 'assets/images/coffee.jpg', false, false, true, 15, 3)
on conflict (id) do update set
  category_id = excluded.category_id, name_ar = excluded.name_ar, name_en = excluded.name_en,
  description_ar = excluded.description_ar, description_en = excluded.description_en,
  price = excluded.price, compare_at_price = excluded.compare_at_price,
  image_url = excluded.image_url, is_popular = excluded.is_popular, is_spicy = excluded.is_spicy,
  is_vegetarian = excluded.is_vegetarian, calories = excluded.calories, sort = excluded.sort;

insert into public.offers (id, title_ar, title_en, subtitle_ar, subtitle_en, image_url, discount_percent, sort) values
  ('c1000000-0000-4000-8000-000000000001',
   'خصم 20% على مشكل المشاوي', '20% off the Mixed Grill',
   'طوال الأسبوع، للطلب داخل المطعم أو التوصيل', 'All week, dine in or delivery',
   'assets/images/mixed_grill.jpg', 20, 1),
  ('c1000000-0000-4000-8000-000000000002',
   'منيو العائلة لأربعة أفراد', 'Family menu for four',
   'مشاوي ومقبلات ومشروبات بسعر واحد', 'Grills, mezze and drinks in one price',
   'assets/images/hero.jpg', 15, 2)
on conflict (id) do update set
  title_ar = excluded.title_ar, title_en = excluded.title_en,
  subtitle_ar = excluded.subtitle_ar, subtitle_en = excluded.subtitle_en,
  image_url = excluded.image_url, discount_percent = excluded.discount_percent, sort = excluded.sort;

insert into public.settings
  (id, restaurant_open, delivery_fee, min_order, delivery_minutes, phone,
   address_ar, address_en, hours_ar, hours_en, restaurant_lat, restaurant_lng)
values
  ('main', true, 20, 80, 35, '+20 100 000 0000',
   'شارع الجمهورية، المحلة الكبرى', 'Gomhoria Street, Mahalla',
   'يومياً ١٢ ظهراً — ٢ بعد منتصف الليل', 'Daily 12:00 — 02:00',
   30.9706, 31.1669)
on conflict (id) do update set
  restaurant_open = excluded.restaurant_open, delivery_fee = excluded.delivery_fee,
  min_order = excluded.min_order, delivery_minutes = excluded.delivery_minutes,
  phone = excluded.phone, address_ar = excluded.address_ar, address_en = excluded.address_en,
  hours_ar = excluded.hours_ar, hours_en = excluded.hours_en,
  restaurant_lat = excluded.restaurant_lat, restaurant_lng = excluded.restaurant_lng;
