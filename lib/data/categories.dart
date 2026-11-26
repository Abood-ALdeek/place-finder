import 'package:material_ui/material_ui.dart';

enum Section {
  food('Food & Drinks', 'مطاعم ومشروبات'),
  shopping('Shopping', 'تسوق'),
  health('Health', 'صحة'),
  stay('Events & Stay', 'مناسبات وإقامة'),
  money('Money', 'خدمات مالية'),
  travel('Travel & Tourism', 'سفر وسياحة'),
  fun('Sports & Fun', 'رياضة وترفيه'),
  nature('Nature', 'طبيعة'),
  education('Education', 'تعليم'),
  cars('Cars', 'سيارات'),
  services('Services', 'خدمات'),
  public('Public Places', 'أماكن عامة');

  const Section(this.en, this.ar);
  final String en;
  final String ar;
  String label(bool arabic) => arabic ? ar : en;
}

/// A kind of place the user can look for.
///
/// When [geo] is set, the app asks Geoapify for those place categories.
/// Otherwise it searches by words: [queryEn] / [queryAr] near the user.
class Category {
  const Category(
    this.id,
    this.en,
    this.ar,
    this.icon,
    this.color,
    this.section, {
    this.geo = const [],
    required this.queryEn,
    required this.queryAr,
    this.keywords = const [],
    this.extraGeo = const [],
    this.nameWords = const [],
    this.excludeWords = const [],
  });

  /// Places whose name contains one of these are not this kind of place
  /// (e.g. a "عيادة" is a clinic, not a hospital), whatever the source says.
  final List<String> excludeWords;

  /// More Geoapify categories whose results count only when their name
  /// contains one of [nameWords]. In Jordan many big supermarkets are called
  /// "... مول", so malls also look at supermarkets named like a mall.
  final List<String> extraGeo;
  final List<String> nameWords;

  /// TomTom category name for this kind of place (their names are English).
  /// Empty when TomTom has no matching category (only name searches are used).
  String get tomtomQuery => _tomtomNames[id] ?? queryEn;

  /// More words searched by name in both sources ("محمص" and "محامص").
  List<String> get extraWords => _extraWords[id] ?? const [];

  /// Wider TomTom categories whose results count only when the name holds
  /// one of [nameWords] (roasteries are filed under "food shops").
  List<String> get tomtomExtra => _tomtomExtra[id] ?? const [];

  /// Usual opening hours for this kind of place in Jordan (OpenStreetMap
  /// format), used to guess "probably open" when a place has no hours.
  /// Null when it varies too much to guess.
  String? get typicalHours => _typicalHours[id];

  final String id;
  final String en;
  final String ar;
  final IconData icon;
  final Color color;
  final Section section;
  final List<String> geo;
  final String queryEn;
  final String queryAr;
  final List<String> keywords;

  String label(bool arabic) => arabic ? ar : en;
  String query(bool arabic) => arabic ? queryAr : queryEn;

  /// Two-tone gradient used for the category's tile and header.
  LinearGradient get gradient {
    final hsl = HSLColor.fromColor(color);
    final light = hsl
        .withLightness((hsl.lightness + 0.14).clamp(0.0, 0.85))
        .withHue((hsl.hue + 18) % 360)
        .toColor();
    return LinearGradient(
      colors: [light, color],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  /// [normalized] must already be passed through [normalizeText].
  bool matchesText(String normalized) =>
      normalizeText(en).contains(normalized) ||
      normalizeText(ar).contains(normalized) ||
      keywords.any((k) => normalizeText(k).contains(normalized));
}

/// Lower-cases and folds Arabic letter variants so "مستشفى" and "مستشفي",
/// or "أثاث" and "اثاث", match each other.
String normalizeText(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[ً-ْـ]'), '') // harakat and tatweel
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .trim();

List<Category> searchCategories(String query) {
  final q = normalizeText(query);
  if (q.isEmpty) return categories;
  return categories.where((c) => c.matchesText(q)).toList();
}

/// The category whose English or Arabic name is exactly [query], if any.
Category? exactCategory(String query) {
  final q = normalizeText(query);
  for (final c in categories) {
    if (normalizeText(c.en) == q || normalizeText(c.ar) == q) return c;
  }
  return null;
}

/// The category a single word names, e.g. "صيدلية", "pharmacy", "مول",
/// "بنزين" (matches a category name or one of its keywords exactly).
Category? categoryForWord(String word) {
  final w = normalizeText(word);
  if (w.isEmpty) return null;
  for (final c in categories) {
    if (normalizeText(c.queryAr) == w || normalizeText(c.queryEn) == w) return c;
    if (c.keywords.any((k) => normalizeText(k) == w)) return c;
  }
  return null;
}

/// Drops the filler of spoken requests: "وين أقرب صيدلية" → "صيدلية",
/// "where is the nearest pharmacy" → "pharmacy".
String cleanVoiceQuery(String text) {
  const fillers = [
    'وين', 'وينه', 'وينها', 'اقرب', 'أقرب', 'بدي', 'دلني', 'على', 'ابحث', 'عن', 'في', 'هون', 'قريب', 'قريبه',
    'where', 'is', 'the', 'nearest', 'closest', 'find', 'me', 'a', 'an', 'near', 'search', 'for',
  ];
  final kept = text
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => !fillers.map(normalizeText).contains(normalizeText(w).replaceAll('?', '').replaceAll('؟', '')))
      .join(' ')
      .replaceAll(RegExp('[?؟]'), '')
      .trim();
  return kept.isEmpty ? text.trim() : kept;
}

Category? categoryById(String id) {
  for (final c in categories) {
    if (c.id == id) return c;
  }
  return null;
}

/// Best category for a place returned by Geoapify, from its category list.
Category? categoryForGeo(List<String> placeCategories) {
  for (final c in categories) {
    if (c.geo.any(placeCategories.contains)) return c;
  }
  return null;
}

/// Usual hours in Jordan. The weekend is Friday (and Saturday for banks,
/// government and schools); "Su-Th" is the working week.
const _typicalHours = {
  'restaurant': 'Mo-Su 10:00-24:00',
  'cafe': 'Mo-Su 08:00-01:00',
  'roastery': 'Mo-Su 09:00-23:00',
  'spices': 'Mo-Su 09:00-22:00',
  'carpet': 'Sa-Th 10:00-21:00',
  'mobile': 'Mo-Su 10:00-23:00',
  'shoes': 'Mo-Su 10:00-22:00',
  'toys': 'Mo-Su 10:00-22:00',
  'nursery': 'Mo-Su 08:00-19:00',
  'car_parts': 'Sa-Th 08:30-19:00',
  'tires': 'Sa-Th 08:00-21:00',
  'car_rental': 'Mo-Su 09:00-21:00',
  'beauty_salon': 'Sa-Th 10:00-21:00',
  'tailor': 'Sa-Th 09:00-21:00',
  'photo_studio': 'Sa-Th 10:00-22:00',
  'water': 'Mo-Su 08:00-22:00',
  'kindergarten': 'Su-Th 07:30-14:00',
  'bakery': 'Mo-Su 06:00-23:00',
  'sweets': 'Mo-Su 09:00-24:00',
  'icecream': 'Mo-Su 11:00-01:00',
  'butcher': 'Mo-Su 08:00-21:00',
  'greengrocer': 'Mo-Su 07:00-22:00',
  'supermarket': 'Mo-Su 07:00-24:00',
  'mall': 'Mo-Su 10:00-23:00',
  'clothes': 'Mo-Su 10:00-22:00',
  'jewelry': 'Sa-Th 10:00-21:00',
  'cosmetics': 'Mo-Su 10:00-22:00',
  'electronics': 'Mo-Su 10:00-22:00',
  'smoke': 'Mo-Su 09:00-01:00',
  'books': 'Sa-Th 09:00-21:00',
  'florist': 'Mo-Su 09:00-22:00',
  'furniture': 'Sa-Th 10:00-21:00',
  'hardware': 'Sa-Th 08:00-20:00',
  'optician': 'Sa-Th 10:00-21:00',
  'pets': 'Mo-Su 10:00-21:00',
  'pharmacy': 'Mo-Su 08:00-23:00',
  'hospital': '24/7',
  'clinic': 'Sa-Th 09:00-21:00',
  'dentist': 'Sa-Th 10:00-20:00',
  'lab': 'Sa-Th 07:00-20:00',
  'hotel': '24/7',
  'bank': 'Su-Th 08:30-15:00',
  'atm': '24/7',
  'exchange': 'Sa-Th 09:00-20:00',
  'flights': 'Sa-Th 09:00-18:00',
  'tourist_office': 'Su-Th 08:00-16:00',
  'attractions': 'Mo-Su 09:00-18:00',
  'bus': 'Mo-Su 06:00-22:00',
  'gym': 'Mo-Su 06:00-24:00',
  'cinema': 'Mo-Su 12:00-24:00',
  'kids': 'Mo-Su 10:00-23:00',
  'park': '24/7',
  'river': '24/7',
  'sea': '24/7',
  'school': 'Su-Th 07:00-14:00',
  'university': 'Su-Th 08:00-17:00',
  'library': 'Su-Th 09:00-17:00',
  'ev_charging': '24/7',
  'fuel': '24/7',
  'car_repair': 'Sa-Th 08:00-18:00',
  'car_dealer': 'Sa-Th 09:00-20:00',
  'car_wash': 'Mo-Su 08:00-22:00',
  'parking': '24/7',
  'barber': 'Mo-Su 10:00-23:00',
  'laundry': 'Sa-Th 08:00-21:00',
  'factory': 'Su-Th 08:00-16:00',
  'post': 'Su-Th 08:00-15:00',
  'police': '24/7',
  'fire': '24/7',
  'government': 'Su-Th 08:00-15:00',
  'embassy': 'Su-Th 09:00-15:00',
  'mosque': '24/7',
  'church': 'Mo-Su 08:00-20:00',
  'toilets': '24/7',
};

/// TomTom POI category names where they differ from [Category.queryEn].
const _tomtomNames = {
  'carpet': '',
  'mobile': 'mobile phone shop',
  'shoes': '',
  'toys': 'gifts',
  'nursery': '',
  'spices': '',
  'car_parts': 'car accessories',
  'tires': 'tyre service',
  'car_rental': '',
  'beauty_salon': 'beauty salon',
  'tailor': 'tailor',
  'photo_studio': 'photography',
  'water': '',
  'kindergarten': 'kindergarten',
  'mall': 'shopping center',
  'supermarket': 'supermarkets & hypermarkets',
  'roastery': '',
  'smoke': 'tobacco',
  'banquet': 'banquet rooms',
  'hotel': 'hotel',
  'flights': 'travel agent',
  'tourist_office': 'tourist information office',
  'attractions': 'tourist attraction',
  'stadium': 'stadium',
  'gym': 'fitness club & center',
  'kids': 'amusement park',
  'fuel': 'petrol station',
  'ev_charging': 'electric vehicle station',
  'car_repair': 'repair facility',
  'car_dealer': 'car dealer',
  'barber': 'hairdresser',
  'government': 'government office',
  'toilets': 'public toilet',
  'lab': 'medical laboratory',
  'hospital': 'hospital',
  'clinic': 'doctor',
  'exchange': 'currency exchange',
  'greengrocer': 'fruit & vegetables',
  'sweets': 'pastry & sweets',
  'pets': 'pet shop',
  'post': 'post office',
};

/// Extra name searches per category (both sources). TomTom matches whole
/// words, so "محمصة" misses the many shops called "محمص …".
const _extraWords = {
  'roastery': ['محامص', 'roastery'],
  'carpet': ['موكيت', 'سجاد وموكيت', 'carpet'],
  'mobile': ['موبايلات', 'mobile'],
  'shoes': ['أحذية', 'shoes'],
  'toys': ['هدايا', 'ألعاب'],
  'nursery': ['مشاتل'],
  'spices': ['عطار', 'بهارات'],
  'car_parts': ['قطع غيار'],
  'tires': ['بنشر', 'إطارات'],
  'car_rental': ['تاجير سيارات', 'rent a car'],
  'beauty_salon': ['صالون سيدات', 'مركز تجميل'],
  'tailor': ['مخيطة', 'خياطة'],
  'photo_studio': ['ستوديو', 'studio'],
  'water': ['مياه', 'مياه شرب'],
  'kindergarten': ['روضة', 'حضانة'],
};

/// Wider TomTom categories, kept only when the name fits the category.
const _tomtomExtra = {
  'roastery': ['food shops'],
  'toys': ['toys & games'],
  'spices': ['food shops'],
};

/// App category for a TomTom result, from its classification codes
/// (e.g. "pharmacy", "restaurant", "shopping_center").
Category? categoryForTomTom(List<String> codes) {
  const map = {
    'pharmacy': 'pharmacy', 'hospital_polyclinic': 'hospital', 'hospital': 'hospital',
    'doctor': 'clinic', 'dentist': 'dentist', 'restaurant': 'restaurant', 'cafe_pub': 'cafe',
    'shopping_center': 'mall', 'market': 'supermarket', 'shop': 'supermarket', 'hotel_motel': 'hotel',
    'bank': 'bank', 'atm': 'atm', 'petrol_station': 'fuel', 'electric_vehicle_station': 'ev_charging', 'place_of_worship': 'mosque',
    'school': 'school', 'college_university': 'university', 'police_station': 'police',
    'parking_garage': 'parking', 'open_parking_area': 'parking', 'cinema': 'cinema',
    'park_recreation_area': 'park', 'beach': 'sea', 'stadium': 'stadium', 'post_office': 'post',
    'government_office': 'government', 'embassy': 'embassy', 'airport': 'flights',
    'car_dealer': 'car_dealer', 'repair_facility': 'car_repair', 'fire_station_brigade': 'fire',
    'fitness_club_center': 'gym', 'library': 'library', 'public_toilet': 'toilets',
  };
  for (final code in codes) {
    final id = map[code];
    if (id != null) return categoryById(id);
  }
  return null;
}

List<Category> categoriesIn(Section s) =>
    categories.where((c) => c.section == s).toList();

/// Big cards at the top of the home screen.
const popularCategoryIds = [
  'restaurant', 'cafe', 'pharmacy', 'hospital', 'supermarket', 'banquet',
  'hotel', 'mall',
];

const categories = <Category>[
  // Food & drinks
  Category('restaurant', 'Restaurants', 'مطاعم', Icons.restaurant_rounded, Color(0xFFF4511E), Section.food,
      geo: ['catering.restaurant', 'catering.fast_food'], queryEn: 'restaurant', queryAr: 'مطعم',
      keywords: ['food', 'eat', 'اكل', 'وجبات', 'مطعم']),
  Category('cafe', 'Cafés', 'مقاهي', Icons.local_cafe_rounded, Color(0xFF8D6E63), Section.food,
      geo: ['catering.cafe'], queryEn: 'cafe', queryAr: 'مقهى',
      keywords: ['coffee', 'قهوة', 'كافيه', 'مقهى']),
  Category('roastery', 'Roasteries', 'محامص', Icons.coffee_maker_rounded, Color(0xFF6D4C41), Section.food,
      geo: ['commercial.food_and_drink.nuts', 'commercial.food_and_drink.coffee_and_tea', 'commercial.food_and_drink.spices'],
      queryEn: 'roastery', queryAr: 'محمص',
      keywords: ['nuts', 'roaster', 'roastery', 'مكسرات', 'محمصة', 'محمص', 'محامص', 'بن', 'قهوة سادة'],
      extraGeo: ['commercial.food_and_drink', 'commercial.supermarket'],
      nameWords: ['محمص', 'محامص', 'مكسرات', 'roast', 'nuts', 'قهوه', 'coffee']),
  Category('spices', 'Spices & Herbs', 'عطارة وبهارات', Icons.eco_rounded, Color(0xFFBF360C), Section.food,
      geo: ['commercial.food_and_drink.spices'], queryEn: 'spices', queryAr: 'عطارة',
      keywords: ['spices', 'herbs', 'عطارة', 'عطار', 'بهارات', 'أعشاب', 'اعشاب'],
      extraGeo: ['commercial.food_and_drink'],
      nameWords: ['عطار', 'بهارات', 'spice', 'اعشاب', 'أعشاب']),
  Category('bakery', 'Bakeries', 'مخابز', Icons.bakery_dining_rounded, Color(0xFFFFA000), Section.food,
      geo: ['commercial.food_and_drink.bakery'], queryEn: 'bakery', queryAr: 'مخبز',
      keywords: ['bread', 'خبز', 'فرن', 'معجنات']),
  Category('sweets', 'Sweets', 'حلويات', Icons.cake_rounded, Color(0xFFEC407A), Section.food,
      geo: ['commercial.food_and_drink.confectionery', 'commercial.food_and_drink.chocolate'], queryEn: 'sweets shop', queryAr: 'حلويات',
      keywords: ['dessert', 'chocolate', 'كنافة', 'شوكولاتة']),
  Category('icecream', 'Ice Cream', 'آيس كريم', Icons.icecream_rounded, Color(0xFF26C6DA), Section.food,
      geo: ['catering.ice_cream'], queryEn: 'ice cream', queryAr: 'آيس كريم',
      keywords: ['gelato', 'بوظة', 'جيلاتي']),
  Category('butcher', 'Butcher Shops', 'ملاحم وجزارة', Icons.kebab_dining_rounded, Color(0xFFC62828), Section.food,
      geo: ['commercial.food_and_drink.butcher'], queryEn: 'butcher shop', queryAr: 'ملحمة',
      keywords: ['meat', 'لحوم', 'لحمة', 'جزار']),
  Category('greengrocer', 'Fruits & Vegetables', 'خضار وفواكه', Icons.eco_rounded, Color(0xFF43A047), Section.food,
      geo: ['commercial.food_and_drink.fruit_and_vegetable'],
      queryEn: 'fruit and vegetable shop', queryAr: 'خضار وفواكه',
      keywords: ['vegetables', 'fruit', 'خضرة', 'فاكهة']),

  // Shopping
  Category('supermarket', 'Supermarkets', 'سوبرماركت', Icons.shopping_cart_rounded, Color(0xFF00897B), Section.shopping,
      geo: ['commercial.supermarket', 'commercial.convenience'], queryEn: 'supermarket', queryAr: 'سوبرماركت',
      keywords: ['grocery', 'market', 'بقالة', 'ماركت', 'تموينات']),
  Category('mall', 'Malls', 'مولات', Icons.local_mall_rounded, Color(0xFF7E57C2), Section.shopping,
      geo: ['commercial.shopping_mall', 'commercial.department_store'], queryEn: 'shopping mall', queryAr: 'مول',
      keywords: ['shopping', 'center', 'مول', 'تسوق', 'مركز تجاري'],
      extraGeo: ['commercial.supermarket', 'building.commercial', 'commercial.marketplace'],
      nameWords: ['مول', 'mall', 'مجمع', 'سيتي سنتر', 'city center', 'plaza', 'بلازا']),
  Category('clothes', 'Clothing', 'ملابس', Icons.checkroom_rounded, Color(0xFFAB47BC), Section.shopping,
      geo: ['commercial.clothing'], queryEn: 'clothing store', queryAr: 'محل ملابس',
      keywords: ['fashion', 'أزياء', 'بوتيك']),
  Category('jewelry', 'Jewelry', 'مجوهرات', Icons.diamond_rounded, Color(0xFFFFB300), Section.shopping,
      geo: ['commercial.jewelry'], queryEn: 'jewelry store', queryAr: 'مجوهرات',
      keywords: ['gold', 'ذهب', 'صاغة']),
  Category('cosmetics', 'Cosmetics & Perfume', 'تجميل وعطور', Icons.face_retouching_natural_rounded, Color(0xFFD81B60), Section.shopping,
      geo: ['commercial.health_and_beauty.cosmetics'],
      queryEn: 'cosmetics and perfume store', queryAr: 'مستحضرات تجميل وعطور',
      keywords: ['makeup', 'perfume', 'beauty', 'مكياج', 'عطر', 'تجميل']),
  Category('electronics', 'Electronics', 'إلكترونيات', Icons.devices_rounded, Color(0xFF1E88E5), Section.shopping,
      geo: ['commercial.elektronics'], queryEn: 'electronics store', queryAr: 'محل إلكترونيات',
      keywords: ['computer', 'laptop', 'كمبيوتر', 'لابتوب', 'أجهزة كهربائية']),
  Category('smoke', 'Smoke Shops', 'محلات دخان', Icons.smoking_rooms_rounded, Color(0xFF546E7A), Section.shopping,
      geo: ['commercial.smoking'],
      queryEn: 'tobacco shop', queryAr: 'محل دخان',
      keywords: ['tobacco', 'vape', 'cigarettes', 'سجائر', 'تبغ', 'فيب', 'معسل']),
  Category('books', 'Bookstores', 'مكتبات', Icons.menu_book_rounded, Color(0xFF5C6BC0), Section.shopping,
      geo: ['commercial.books', 'commercial.stationery'], queryEn: 'bookstore', queryAr: 'مكتبة',
      keywords: ['stationery', 'قرطاسية', 'كتب']),
  Category('florist', 'Florists', 'ورود', Icons.local_florist_rounded, Color(0xFFE91E63), Section.shopping,
      geo: ['commercial.florist'], queryEn: 'florist', queryAr: 'محل ورود',
      keywords: ['flowers', 'زهور', 'ورد']),
  Category('furniture', 'Furniture', 'أثاث', Icons.chair_rounded, Color(0xFF8D6E63), Section.shopping,
      geo: ['commercial.furniture_and_interior'], queryEn: 'furniture store', queryAr: 'معرض أثاث',
      keywords: ['home', 'مفروشات', 'موبيليا']),
  Category('hardware', 'Hardware', 'مواد بناء وعدد', Icons.handyman_rounded, Color(0xFF6D4C41), Section.shopping,
      geo: ['commercial.houseware_and_hardware'], queryEn: 'hardware store', queryAr: 'محل عدد وأدوات',
      keywords: ['tools', 'paint', 'دهانات', 'عدد', 'أدوات']),
  Category('optician', 'Opticians', 'نظارات', Icons.visibility_rounded, Color(0xFF039BE5), Section.shopping,
      geo: ['commercial.health_and_beauty.optician'],
      queryEn: 'optician', queryAr: 'محل نظارات',
      keywords: ['glasses', 'بصريات', 'عدسات']),
  Category('pets', 'Pets & Vets', 'حيوانات أليفة', Icons.pets_rounded, Color(0xFFFF7043), Section.shopping,
      geo: ['pet.shop', 'pet.veterinary'], queryEn: 'pet store', queryAr: 'محل حيوانات أليفة',
      keywords: ['vet', 'animals', 'بيطري', 'قطط']),
  Category('carpet', 'Carpets & Rugs', 'سجاد وموكيت', Icons.texture_rounded, Color(0xFFAD1457), Section.shopping,
      geo: [], queryEn: 'carpet', queryAr: 'سجاد',
      keywords: ['carpet', 'carpets', 'rug', 'rugs', 'سجاد', 'سجادة', 'موكيت', 'بسط', 'فرشات'],
      extraGeo: ['commercial.furniture_and_interior', 'commercial.houseware_and_hardware', 'commercial.gift_and_souvenir', 'commercial.discount_store'],
      nameWords: ['سجاد', 'موكيت', 'carpet', 'rug', 'بسط']),
  Category('mobile', 'Mobile Phones', 'خلويات وموبايلات', Icons.smartphone_rounded, Color(0xFF3949AB), Section.shopping,
      geo: [], queryEn: 'mobile phone shop', queryAr: 'خلويات',
      keywords: ['phone', 'mobile', 'cell', 'iphone', 'samsung', 'جوال', 'موبايل', 'خلوي', 'خلويات', 'هواتف', 'تلفون'],
      extraGeo: ['commercial.elektronics'],
      nameWords: ['خلوي', 'خلويات', 'موبايل', 'mobile', 'هواتف', 'phone'],
      excludeWords: ['مديرية', 'وزارة', 'هيئة']),
  Category('shoes', 'Shoes', 'أحذية', Icons.directions_walk_rounded, Color(0xFF6A1B9A), Section.shopping,
      geo: ['commercial.clothing.shoes'], queryEn: 'shoe store', queryAr: 'احذية',
      keywords: ['shoes', 'sneakers', 'أحذية', 'احذية', 'حذاء', 'بوط', 'شوز']),
  Category('toys', 'Toys & Gifts', 'ألعاب وهدايا', Icons.toys_rounded, Color(0xFFF06292), Section.shopping,
      geo: ['commercial.toy_and_game', 'commercial.gift_and_souvenir'], queryEn: 'toy store', queryAr: 'العاب اطفال',
      keywords: ['toys', 'gifts', 'games', 'ألعاب', 'العاب', 'هدايا', 'هدية']),
  Category('nursery', 'Plant Nurseries', 'مشاتل', Icons.grass_rounded, Color(0xFF558B2F), Section.shopping,
      geo: ['commercial.garden'], queryEn: 'plant nursery', queryAr: 'مشتل',
      keywords: ['plants', 'garden', 'nursery', 'مشتل', 'مشاتل', 'نباتات', 'أشجار', 'زراعة']),

  // Health
  Category('pharmacy', 'Pharmacies', 'صيدليات', Icons.medication_rounded, Color(0xFF00C853), Section.health,
      geo: ['healthcare.pharmacy', 'commercial.health_and_beauty.pharmacy'], queryEn: 'pharmacy', queryAr: 'صيدلية',
      keywords: ['drugstore', 'medicine', 'دواء', 'صيدلية'],
      extraGeo: ['commercial.health_and_beauty', 'healthcare'],
      nameWords: ['صيدلية', 'صيدليه', 'pharmacy', 'pharma']),
  Category('hospital', 'Hospitals', 'مستشفيات', Icons.local_hospital_rounded, Color(0xFFE53935), Section.health,
      geo: ['healthcare.hospital'], queryEn: 'hospital', queryAr: 'مستشفى',
      keywords: ['hospital', 'emergency', 'طوارئ', 'مستشفى', 'مستشفي', 'اسعاف'],
      extraGeo: ['healthcare', 'building.healthcare'],
      nameWords: ['مستشفى', 'مستشفي', 'hospital'],
      excludeWords: [
        'عياده', 'عيادات', 'clinic', 'مختبر', 'مختبرات', 'laboratory', 'مجمع طبي', 'مركز طبي',
        'مركز صحي', 'medical center', 'اسنان', 'dental', 'صيدليه', 'pharmacy', 'بيطري',
      ]),
  Category('clinic', 'Clinics & Medical Centers', 'عيادات ومراكز طبية', Icons.medical_information_rounded, Color(0xFFEF6C00), Section.health,
      geo: ['healthcare.clinic_or_praxis'], queryEn: 'clinic', queryAr: 'عيادة',
      keywords: ['clinic', 'doctor', 'medical center', 'طبيب', 'دكتور', 'عيادة', 'عيادات', 'مركز طبي', 'مجمع طبي', 'مركز صحي'],
      extraGeo: ['healthcare', 'building.healthcare'],
      nameWords: ['عياده', 'عيادات', 'clinic', 'مركز طبي', 'مجمع طبي', 'مركز صحي', 'medical center', 'دكتور', 'د.'],
      excludeWords: [
        'مستشفى', 'مستشفي', 'hospital', 'صيدليه', 'pharmacy', 'بيطري', 'مختبر', 'مختبرات', 'laboratory',
      ]),
  Category('dentist', 'Dentists', 'أطباء أسنان', Icons.medical_services_rounded, Color(0xFF29B6F6), Section.health,
      geo: ['healthcare.dentist'], queryEn: 'dentist', queryAr: 'طبيب أسنان',
      keywords: ['teeth', 'dental', 'أسنان']),
  Category('lab', 'Medical Labs', 'مختبرات', Icons.science_rounded, Color(0xFF8E24AA), Section.health,
      geo: [], queryEn: 'medical laboratory', queryAr: 'مختبر تحاليل طبية',
      keywords: ['laboratory', 'tests', 'تحاليل', 'مختبر']),

  // Events & stay
  Category('banquet', 'Wedding Halls', 'قاعات أفراح', Icons.celebration_rounded, Color(0xFFC2185B), Section.stay,
      geo: [], queryEn: 'wedding hall', queryAr: 'قاعة أفراح',
      keywords: ['wedding', 'events', 'banquet', 'hall', 'عرس', 'فرح', 'قاعة', 'حفلات', 'مناسبات']),
  Category('hotel', 'Hotels', 'فنادق', Icons.hotel_rounded, Color(0xFF3949AB), Section.stay,
      geo: ['accommodation'], queryEn: 'hotel', queryAr: 'فندق',
      keywords: ['stay', 'motel', 'سكن', 'شقق فندقية', 'فندق', 'نزل']),

  // Money
  Category('bank', 'Banks', 'بنوك', Icons.account_balance_rounded, Color(0xFF2E7D32), Section.money,
      geo: ['service.financial.bank'], queryEn: 'bank', queryAr: 'بنك',
      keywords: ['بنك', 'مصرف']),
  Category('atm', 'ATMs', 'صرافات آلية', Icons.local_atm_rounded, Color(0xFF388E3C), Section.money,
      geo: ['service.financial.atm'], queryEn: 'ATM', queryAr: 'صراف آلي',
      keywords: ['cash', 'صراف', 'كاش']),
  Category('exchange', 'Currency Exchange', 'صرافة', Icons.currency_exchange_rounded, Color(0xFF00796B), Section.money,
      geo: ['service.financial.bureau_de_change'],
      queryEn: 'currency exchange', queryAr: 'صرافة عملات',
      keywords: ['money', 'عملة', 'صرافة']),

  // Travel
  Category('flights', 'Flights & Travel', 'طيران وسفر', Icons.flight_takeoff_rounded, Color(0xFF0288D1), Section.travel,
      geo: ['service.travel_agency', 'office.travel_agent', 'airport'], queryEn: 'travel agency flights', queryAr: 'مكتب حجز طيران',
      keywords: ['airport', 'tickets', 'book flight', 'مطار', 'تذاكر', 'سفر', 'طيران']),
  Category('tourist_office', 'Tourist Offices', 'مكاتب سياحية', Icons.info_rounded, Color(0xFF00ACC1), Section.travel,
      geo: ['tourism.information.office'],
      queryEn: 'tourist office', queryAr: 'مكتب سياحي',
      keywords: ['tourism', 'tour', 'سياحة', 'سياحي']),
  Category('attractions', 'Attractions', 'معالم سياحية', Icons.museum_rounded, Color(0xFFFF6F00), Section.travel,
      geo: ['tourism.attraction', 'tourism.sights', 'entertainment.museum'], queryEn: 'tourist attraction', queryAr: 'معالم سياحية',
      keywords: ['museum', 'sightseeing', 'متحف', 'آثار', 'معلم']),
  Category('bus', 'Bus Stations', 'محطات باص', Icons.directions_bus_rounded, Color(0xFFF9A825), Section.travel,
      geo: ['public_transport.bus'], queryEn: 'bus station', queryAr: 'محطة باصات',
      keywords: ['transport', 'مواصلات', 'حافلات']),

  // Sports & fun
  Category('stadium', 'Stadiums', 'ملاعب', Icons.stadium_rounded, Color(0xFF43A047), Section.fun,
      geo: ['sport.stadium', 'sport.sports_centre'], queryEn: 'stadium', queryAr: 'ملعب',
      keywords: ['football', 'sports', 'كرة قدم', 'رياضة', 'ستاد']),
  Category('gym', 'Gyms', 'نوادي رياضية', Icons.fitness_center_rounded, Color(0xFFFF5722), Section.fun,
      geo: ['sport.fitness'], queryEn: 'gym', queryAr: 'نادي رياضي',
      keywords: ['fitness', 'جيم', 'نادي', 'لياقة']),
  Category('cinema', 'Cinemas', 'سينما', Icons.theaters_rounded, Color(0xFF6A1B9A), Section.fun,
      geo: ['entertainment.cinema'], queryEn: 'cinema', queryAr: 'سينما',
      keywords: ['movies', 'theater', 'أفلام', 'مسرح']),
  Category('kids', 'Kids & Fun', 'ألعاب أطفال', Icons.attractions_rounded, Color(0xFFFFCA28), Section.fun,
      geo: ['leisure.playground', 'entertainment.theme_park'], queryEn: 'kids play area', queryAr: 'ألعاب أطفال',
      keywords: ['children', 'theme park', 'ملاهي', 'أطفال']),

  // Nature
  Category('park', 'Parks', 'حدائق', Icons.park_rounded, Color(0xFF2E7D32), Section.nature,
      geo: ['leisure.park'], queryEn: 'park', queryAr: 'حديقة',
      keywords: ['garden', 'حديقة', 'منتزه', 'متنزه']),
  Category('river', 'Rivers', 'أنهار', Icons.water_rounded, Color(0xFF1E88E5), Section.nature,
      geo: [],
      queryEn: 'river', queryAr: 'نهر',
      keywords: ['نهر', 'water']),
  Category('sea', 'Sea & Beaches', 'بحر وشواطئ', Icons.beach_access_rounded, Color(0xFF00B8D4), Section.nature,
      geo: ['beach'], queryEn: 'beach', queryAr: 'شاطئ',
      keywords: ['beach', 'شاطئ', 'بحر', 'شط']),

  // Education
  Category('kindergarten', 'Kindergartens', 'رياض أطفال وحضانات', Icons.child_care_rounded, Color(0xFFFFA726), Section.education,
      geo: ['childcare'], queryEn: 'kindergarten', queryAr: 'روضة اطفال',
      keywords: ['kindergarten', 'nursery school', 'daycare', 'preschool', 'روضة', 'حضانة', 'رياض أطفال', 'تمهيدي']),
  Category('school', 'Schools', 'مدارس', Icons.backpack_rounded, Color(0xFF3F51B5), Section.education,
      geo: ['education.school', 'childcare.kindergarten'], queryEn: 'school', queryAr: 'مدرسة',
      keywords: ['kindergarten', 'روضة', 'مدرسة']),
  Category('university', 'Universities', 'جامعات', Icons.school_rounded, Color(0xFF283593), Section.education,
      geo: ['education.university', 'education.college'], queryEn: 'university', queryAr: 'جامعة',
      keywords: ['college', 'جامعة', 'كلية', 'معهد']),
  Category('library', 'Libraries', 'مكتبات عامة', Icons.local_library_rounded, Color(0xFF5E35B1), Section.education,
      geo: ['education.library'], queryEn: 'library', queryAr: 'مكتبة عامة',
      keywords: ['مكتبة عامة']),

  // Cars
  Category('ev_charging', 'EV Charging', 'شواحن سيارات كهربائية', Icons.ev_station_rounded, Color(0xFF00BFA5), Section.cars,
      geo: ['service.vehicle.charging_station'], queryEn: 'EV charging station', queryAr: 'شاحن سيارات كهربائية',
      keywords: ['ev', 'electric', 'charger', 'charging', 'tesla', 'شاحن', 'شحن', 'شواحن', 'كهربائية', 'كهربائيه', 'سيارة كهربائية']),
  Category('fuel', 'Gas Stations', 'محطات وقود', Icons.local_gas_station_rounded, Color(0xFFE65100), Section.cars,
      geo: ['service.vehicle.fuel'], queryEn: 'gas station', queryAr: 'محطة وقود',
      keywords: ['petrol', 'gas', 'بنزين', 'محطة']),
  Category('car_repair', 'Car Repair', 'صيانة سيارات', Icons.car_repair_rounded, Color(0xFF455A64), Section.cars,
      geo: ['service.vehicle.repair'], queryEn: 'car repair', queryAr: 'صيانة سيارات',
      keywords: ['mechanic', 'garage', 'ميكانيك', 'كراج']),
  Category('car_dealer', 'Car Dealers', 'معارض سيارات', Icons.directions_car_rounded, Color(0xFF37474F), Section.cars,
      geo: ['commercial.vehicle'], queryEn: 'car dealer', queryAr: 'معرض سيارات',
      keywords: ['cars', 'سيارات', 'معرض']),
  Category('car_wash', 'Car Wash', 'غسيل سيارات', Icons.local_car_wash_rounded, Color(0xFF0097A7), Section.cars,
      geo: ['service.vehicle.car_wash'], queryEn: 'car wash', queryAr: 'مغسلة سيارات',
      keywords: ['غسيل سيارات']),
  Category('car_parts', 'Car Parts', 'قطع سيارات', Icons.settings_suggest_rounded, Color(0xFF5D4037), Section.cars,
      geo: [], queryEn: 'car parts', queryAr: 'قطع سيارات',
      keywords: ['parts', 'spare parts', 'قطع', 'قطع غيار', 'لوازم سيارات'],
      extraGeo: ['commercial.vehicle', 'service.vehicle'],
      nameWords: ['قطع', 'لوازم', 'parts', 'spare']),
  Category('tires', 'Tires', 'إطارات وبنشر', Icons.tire_repair_rounded, Color(0xFF424242), Section.cars,
      geo: [], queryEn: 'tyre shop', queryAr: 'اطارات',
      keywords: ['tires', 'tyres', 'wheels', 'إطارات', 'اطارات', 'بنشر', 'كوشوك', 'جنطات'],
      extraGeo: ['service.vehicle', 'commercial.vehicle'],
      nameWords: ['اطارات', 'إطارات', 'بنشر', 'كوشوك', 'tyre', 'tire', 'جنطات']),
  Category('car_rental', 'Car Rental', 'تأجير سيارات', Icons.car_rental_rounded, Color(0xFF00695C), Section.cars,
      geo: ['rental.car'], queryEn: 'rent a car', queryAr: 'تأجير سيارات',
      keywords: ['rental', 'rent a car', 'تأجير', 'تاجير', 'سيارات أجرة سياحية']),
  Category('parking', 'Parking', 'مواقف', Icons.local_parking_rounded, Color(0xFF1565C0), Section.cars,
      geo: ['parking'], queryEn: 'parking', queryAr: 'موقف سيارات',
      keywords: ['موقف', 'باركينج']),

  // Services
  Category('barber', 'Barbers & Salons', 'حلاقة وصالونات', Icons.content_cut_rounded, Color(0xFF6D4C41), Section.services,
      geo: ['service.beauty.hairdresser'], queryEn: 'barber shop', queryAr: 'حلاق',
      keywords: ['haircut', 'salon', 'حلاق', 'صالون', 'كوافير']),
  Category('laundry', 'Laundry', 'مغاسل ملابس', Icons.local_laundry_service_rounded, Color(0xFF00838F), Section.services,
      geo: ['service.cleaning.laundry', 'service.cleaning.dry_cleaning'], queryEn: 'laundry', queryAr: 'مغسلة ملابس',
      keywords: ['dry cleaning', 'دراي كلين', 'كوي']),
  Category('beauty_salon', 'Ladies Salons', 'صالونات نسائية', Icons.spa_rounded, Color(0xFFEC407A), Section.services,
      geo: ['service.beauty.spa', 'commercial.health_and_beauty'], queryEn: 'beauty salon', queryAr: 'صالون نسائي',
      keywords: ['beauty salon', 'ladies salon', 'spa', 'nails', 'صالون نسائي', 'صالون سيدات', 'كوافيرة', 'تجميل', 'عرائس'],
      extraGeo: ['service.beauty.hairdresser', 'service.beauty'],
      nameWords: ['سيدات', 'نسائي', 'ladies', 'women', 'beauty', 'تجميل', 'spa', 'nail', 'عرائس', 'عروس'],
      excludeWords: ['طبية', 'تجهيزات', 'صيدلية']),
  Category('tailor', 'Tailors', 'خياطين', Icons.straighten_rounded, Color(0xFF7B1FA2), Section.services,
      geo: [], queryEn: 'tailor', queryAr: 'خياط',
      keywords: ['tailor', 'sewing', 'خياط', 'خياطة', 'مخيطة', 'تفصيل']),
  Category('photo_studio', 'Photo Studios', 'استوديوهات تصوير', Icons.photo_camera_rounded, Color(0xFF455A64), Section.services,
      geo: ['commercial.hobby.photo'], queryEn: 'photo studio', queryAr: 'استوديو تصوير',
      keywords: ['photo', 'studio', 'photographer', 'تصوير', 'استوديو', 'ستوديو', 'صور']),
  Category('water', 'Water Stations', 'محطات تحلية مياه', Icons.water_drop_rounded, Color(0xFF0288D1), Section.services,
      geo: [], queryEn: 'drinking water station', queryAr: 'تحلية مياه',
      keywords: ['water', 'drinking water', 'مياه', 'مي', 'تحلية', 'مياه شرب', 'جالونات'],
      extraGeo: ['commercial.food_and_drink.drinks'],
      nameWords: ['مياه', 'مياة', 'تحلية', 'water'],
      excludeWords: ['خزان', 'مديرية', 'مضخة', 'بئر']),
  Category('factory', 'Factories', 'مصانع', Icons.factory_rounded, Color(0xFF607D8B), Section.services,
      geo: ['production.factory', 'building.industrial'],
      queryEn: 'factory', queryAr: 'مصنع',
      keywords: ['industry', 'works', 'مصنع', 'صناعة']),
  Category('post', 'Post Offices', 'بريد', Icons.local_post_office_rounded, Color(0xFFEF6C00), Section.services,
      geo: ['service.post.office'], queryEn: 'post office', queryAr: 'مكتب بريد',
      keywords: ['mail', 'بريد']),

  // Public places
  Category('police', 'Police', 'شرطة', Icons.local_police_rounded, Color(0xFF1565C0), Section.public,
      geo: ['service.police'], queryEn: 'police station', queryAr: 'مركز شرطة',
      keywords: ['شرطة', 'أمن', 'مخفر']),
  Category('fire', 'Civil Defense', 'الدفاع المدني', Icons.fire_truck_rounded, Color(0xFFD32F2F), Section.public,
      geo: ['service.fire_station'], queryEn: 'fire station', queryAr: 'الدفاع المدني',
      keywords: ['firefighters', 'إطفاء']),
  Category('government', 'Government', 'دوائر حكومية', Icons.location_city_rounded, Color(0xFF455A64), Section.public,
      geo: ['office.government'], queryEn: 'government office', queryAr: 'دائرة حكومية',
      keywords: ['municipality', 'court', 'بلدية', 'محكمة', 'حكومة', 'وزارة']),
  Category('embassy', 'Embassies', 'سفارات', Icons.flag_rounded, Color(0xFF5D4037), Section.public,
      geo: ['office.diplomatic'], queryEn: 'embassy', queryAr: 'سفارة',
      keywords: ['consulate', 'قنصلية']),
  Category('mosque', 'Mosques', 'مساجد', Icons.mosque_rounded, Color(0xFF00897B), Section.public,
      geo: ['religion.place_of_worship.islam'], queryEn: 'mosque', queryAr: 'مسجد',
      keywords: ['prayer', 'masjid', 'جامع', 'صلاة']),
  Category('church', 'Churches', 'كنائس', Icons.church_rounded, Color(0xFF6A1B9A), Section.public,
      geo: ['religion.place_of_worship.christianity'], queryEn: 'church', queryAr: 'كنيسة',
      keywords: ['كنيسة']),
  Category('toilets', 'Restrooms', 'دورات مياه', Icons.wc_rounded, Color(0xFF0277BD), Section.public,
      geo: ['amenity.toilet'], queryEn: 'public restroom', queryAr: 'دورات مياه عامة',
      keywords: ['wc', 'toilet', 'حمامات']),
];
