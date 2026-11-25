import 'package:flutter/widgets.dart';

import '../models/place.dart';
import '../services/prayer_service.dart' show PrayerSlot;

/// All user-facing text, in English and Arabic.
class S {
  const S(this.ar);

  final bool ar;

  static S of(BuildContext context) =>
      S(Localizations.localeOf(context).languageCode == 'ar');

  String _t(String en, String arabic) => ar ? arabic : en;

  // Home
  String get appTitle => _t('Place Finder', 'دليل الأماكن');
  String get greeting => _t('What are you looking for?', 'عن ماذا تبحث اليوم؟');
  String get nearYou => _t('Places near your location', 'أماكن قريبة من موقعك');
  String get locating => _t('Finding your location…', 'جارٍ تحديد موقعك…');
  String get noLocation => _t('Location off · tap to retry', 'الموقع متوقف · اضغط للمحاولة');
  String get searchHint => _t('Search restaurants, pharmacies, anything…', 'ابحث عن مطعم، صيدلية، أي شيء…');
  String get popular => _t('Popular', 'الأكثر طلباً');
  String get voiceSearch => _t('Voice search', 'بحث صوتي');
  String get listening => _t('Listening… say what you need', 'أستمع إليك… قل ما تبحث عنه');
  String get voiceUnavailable =>
      _t('Voice search is not available on this phone.', 'البحث الصوتي غير متاح على هذا الهاتف.');
  String get nearestNow => _t('Nearest to you now', 'الأقرب إليك الآن');
  String get openPharmacies => _t('Open pharmacies', 'صيدليات مفتوحة');
  String get openPharmaciesHint => _t('Open now · 24 hours', 'مفتوحة الآن · 24 ساعة');
  String nearestOf(String id) => switch (id) {
        'pharmacy' => _t('Nearest pharmacy', 'أقرب صيدلية'),
        'hospital' => _t('Nearest hospital', 'أقرب مستشفى'),
        'fuel' => _t('Nearest gas station', 'أقرب محطة وقود'),
        'atm' => _t('Nearest ATM', 'أقرب صراف'),
        _ => id,
      };
  String noneNearby(String what) => _t('No $what found within 10 km', 'لا يوجد $what ضمن 10 كم');
  String get languageButton => _t('عربي', 'EN');
  String searchFor(String q) => _t('Search for “$q”', 'ابحث عن «$q»');

  // Missing key
  String get keyMissingTitle => _t('Add your Geoapify API key', 'أضف مفتاح Geoapify');
  String get keyMissingBody => _t(
      'Searching needs a free Geoapify API key. Put it in keys.json in the project folder, then rebuild the app.',
      'البحث يحتاج إلى مفتاح Geoapify مجاني. ضعه في ملف keys.json داخل مجلد المشروع ثم أعد بناء التطبيق.');

  // Welcome screens
  String get skip => _t('Skip', 'تخطي');
  String get next => _t('Next', 'التالي');
  String get getStarted => _t("Let's start", 'ابدأ الآن');
  String get onb1Title => _t('Find any place near you', 'اعثر على أي مكان بالقرب منك');
  String get onb1Body => _t(
      'Restaurants, pharmacies, hospitals, malls and 60 kinds of places, in Arabic and English.',
      'مطاعم، صيدليات، مستشفيات، مولات و60 نوعاً من الأماكن، بالعربية والإنجليزية.');
  String get onb2Title => _t('Everything in one place', 'كل التفاصيل في مكان واحد');
  String get onb2Body => _t(
      'See the distance, opening hours and phone number, and save your favorite places.',
      'اعرف المسافة وساعات العمل ورقم الهاتف، واحفظ أماكنك المفضلة.');
  String get onb3Title => _t('We take you there', 'نوصلك خطوة بخطوة');
  String get onb3Body => _t(
      'Tap "Guide me" and follow the route by car or on foot until you arrive.',
      'اضغط «خذني إليه» واتبع الطريق بالسيارة أو مشياً حتى تصل.');

  // Splash & menu
  String get tagline => _t('Everything you need, near you', 'كل ما تحتاجه، بالقرب منك');
  String get language => _t('Language', 'اللغة');
  String get defaultDistance => _t('Search distance', 'مسافة البحث');
  String get locationSettings => _t('Location settings', 'إعدادات الموقع');
  String get about => _t('About the app', 'عن التطبيق');
  String get version => _t('Version', 'الإصدار');
  String get menu => _t('Menu', 'القائمة');
  String get aboutBody => _t(
      'Find restaurants, pharmacies, hospitals, malls and 60 kinds of places around you, then let the app guide you there step by step.',
      'ابحث عن المطاعم والصيدليات والمستشفيات والمولات و60 نوعاً من الأماكن حولك، ثم دع التطبيق يرشدك إليها خطوة بخطوة.');

  // Location help
  String get locationOffTitle => _t('Location is turned off', 'خدمة الموقع متوقفة');
  String get locationOffBody => _t(
      'Turn on Location so we can find the places nearest to you.',
      'فعّل خدمة الموقع حتى نجد لك أقرب الأماكن إليك.');
  String get locationBlockedTitle => _t('Location permission is blocked', 'إذن الموقع محظور');
  String get locationBlockedBody => _t(
      'Open the app settings, tap Permissions › Location and choose "Allow while using the app".',
      'افتح إعدادات التطبيق، ثم الأذونات › الموقع واختر «السماح أثناء استخدام التطبيق».');
  String get locationDeniedTitle => _t('Allow location access', 'اسمح بالوصول إلى الموقع');
  String get locationDeniedBody => _t(
      'We use your location only to show places near you.',
      'نستخدم موقعك فقط لعرض الأماكن القريبة منك.');
  String get locationWeakTitle => _t("Couldn't find your location", 'تعذّر تحديد موقعك');
  String get locationWeakBody => _t(
      'Move near a window or outdoors and try again.',
      'اقترب من نافذة أو اخرج إلى مكان مفتوح ثم حاول مجدداً.');
  String get openLocationSettings => _t('Turn on location', 'تشغيل الموقع');
  String get openAppSettings => _t('Open settings', 'فتح الإعدادات');
  String get allowLocation => _t('Allow', 'السماح');
  String get notNow => _t('Not now', 'ليس الآن');

  // Results
  String get listView => _t('List', 'قائمة');
  String get mapView => _t('Map', 'خريطة');
  String get noResults => _t('Nothing found nearby', 'لا توجد نتائج قريبة');
  String get openNowFilter => _t('Open now', 'مفتوح الآن');
  String get hasPhoneFilter => _t('Has phone', 'فيه رقم هاتف');
  String get sortNearest => _t('Nearest', 'الأقرب');
  String get sortName => _t('A–Z', 'أ - ي');
  String get noFilterMatch => _t('No places match these filters', 'لا توجد أماكن تطابق هذه الفلاتر');
  String get clearFilters => _t('Clear filters', 'إزالة الفلاتر');
  String noExactMatch(String q) => _t(
      'No place named “$q” was found. These are similar places:',
      'لم نجد مكاناً باسم «$q». هذه أماكن مشابهة:');
  String get noResultsHint => _t('Try a larger distance', 'جرّب مسافة أكبر');
  String get loadFailed => _t('Could not load places', 'تعذّر تحميل الأماكن');
  String get retry => _t('Try again', 'إعادة المحاولة');

  /// A message people can act on, instead of the technical error.
  String friendlyError({required bool network, required bool keyProblem, required bool rateLimited}) {
    if (network) return _t('Check your internet connection and try again.', 'تحقق من اتصالك بالإنترنت ثم حاول مجدداً.');
    if (keyProblem) return _t('The search service key is not working. Please update the app.', 'مفتاح خدمة البحث لا يعمل. يرجى تحديث التطبيق.');
    if (rateLimited) return _t('Too many searches right now. Please wait a minute.', 'عدد كبير من عمليات البحث الآن. انتظر دقيقة ثم حاول.');
    return _t('Something went wrong. Please try again.', 'حدث خطأ ما. حاول مرة أخرى.');
  }
  String get needLocation => _t('Turn on location to search near you', 'فعّل الموقع للبحث بالقرب منك');
  String get enableLocation => _t('Turn on location', 'تفعيل الموقع');
  String resultsCount(int n) {
    if (!ar) return n == 1 ? '1 place' : '$n places';
    if (n == 0) return 'لا توجد أماكن';
    if (n == 1) return 'مكان واحد';
    if (n == 2) return 'مكانان';
    if (n <= 10) return '$n أماكن';
    return '$n مكاناً';
  }

  // Place
  String get open => _t('Open', 'مفتوح');
  String get closed => _t('Closed', 'مغلق');
  String get guideMe => _t('Guide me', 'خذني إليه');
  String get call => _t('Call', 'اتصال');
  String get noNumber => _t('No number', 'لا يوجد رقم');
  String get share => _t('Share', 'مشاركة');
  String get whatsapp => _t('WhatsApp', 'واتساب');

  // Prayer
  String get prayerTimes => _t('Prayer times', 'مواقيت الصلاة');
  String prayerName(PrayerSlot s) => switch (s) {
        PrayerSlot.fajr => _t('Fajr', 'الفجر'),
        PrayerSlot.sunrise => _t('Sunrise', 'الشروق'),
        PrayerSlot.dhuhr => _t('Dhuhr', 'الظهر'),
        PrayerSlot.asr => _t('Asr', 'العصر'),
        PrayerSlot.maghrib => _t('Maghrib', 'المغرب'),
        PrayerSlot.isha => _t('Isha', 'العشاء'),
      };
  String nextPrayerIs(String name) => _t('Time left until $name', 'المتبقي على صلاة $name');
  String atTime(String t) => _t('at $t', 'الساعة $t');
  String nextPrayerShort(String name, Duration left) {
    final h = left.inHours, m = left.inMinutes % 60;
    final when = h > 0 ? _t('${h}h ${m}m', '$h س $m د') : _t('$m min', '$m دقيقة');
    return _t('$name in $when', '$name بعد $when');
  }
  String get qiblaDirection => _t('Qibla direction', 'اتجاه القبلة');
  String get facingQibla => _t('You are facing the Qibla ✓', 'أنت باتجاه القبلة ✓');
  String get turnToQibla =>
      _t('Turn until the gold arrow points up', 'استدر حتى يشير السهم الذهبي إلى الأعلى');
  /// "Turn 12° right" (+) / "Turn 12° left" (−).
  String turnBy(double degrees) {
    final d = degrees.abs().round();
    return degrees > 0 ? _t('Turn $d° to the right ↻', 'استدر $d° إلى اليمين ↻') : _t('Turn $d° to the left ↺', 'استدر $d° إلى اليسار ↺');
  }
  String get calibrateCompass => _t(
      'Compass not accurate: move your phone in a figure-8 a few times.',
      'البوصلة غير دقيقة: حرّك هاتفك على شكل رقم 8 عدة مرات.');
  String get noCompass => _t('This phone has no compass. Use the angle shown.', 'لا توجد بوصلة في هذا الهاتف. استخدم الزاوية الظاهرة.');
  String get nearestMosques => _t('Nearest mosques', 'أقرب المساجد');

  /// 12-hour clock: "4:05 م" / "4:05 PM".
  String clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    final pm = t.hour >= 12;
    return _t('$h:$m ${pm ? 'PM' : 'AM'}', '$h:$m ${pm ? 'م' : 'ص'}');
  }

  // Emergency
  String get emergency => _t('Emergency', 'الطوارئ');
  String get emergencyMenuHint =>
      _t('Call for help, send your location, nearest hospital', 'اتصل للمساعدة، أرسل موقعك، أقرب مستشفى');
  String get emergencyHint => _t('Stay calm. Help is one tap away.', 'حافظ على هدوئك، المساعدة على بُعد ضغطة.');
  String callEmergency(String n) => _t('Call $n', 'اتصل بـ $n');
  String get emergencyServices =>
      _t('Ambulance · Police · Civil defense', 'إسعاف · شرطة · دفاع مدني');
  String get yourLocation => _t('Your location now', 'موقعك الآن');
  String get sendLocationWhatsApp => _t('Send my location on WhatsApp', 'أرسل موقعي عبر واتساب');
  String get sendLocationOther => _t('Send my location (SMS…)', 'أرسل موقعي (رسالة…)');
  String get sosMessage => _t('🚨 I need help. This is my location:', '🚨 أحتاج مساعدة. هذا موقعي:');
  String get nearestHelp => _t('Nearest help', 'أقرب مساعدة');
  String get findingNearest => _t('Finding the nearest…', 'جارٍ إيجاد الأقرب…');
  String get nearestOpenPharmacy => _t('Nearest pharmacy open now', 'أقرب صيدلية مفتوحة الآن');
  String get nearestPolice => _t('Nearest police station', 'أقرب مركز شرطة');
  String get sos => _t('SOS', 'طوارئ');
  String get whatsappGreeting => _t('Hello, I found you on Place Finder.', 'مرحباً، وجدتكم عبر تطبيق دليل الأماكن.');
  String get open24h => _t('24 hours', '24 ساعة');
  String get likelyOpen => _t('Probably open', 'غالباً مفتوح');
  String get likelyClosed => _t('Probably closed', 'غالباً مغلق');
  String get usualHours => _t('Usual hours (estimate)', 'ساعات العمل المعتادة (تقديرية)');
  String get favorites => _t('Favorites', 'المفضلة');
  String get addFavorite => _t('Add to favorites', 'أضف إلى المفضلة');
  String get removeFavorite => _t('Remove from favorites', 'إزالة من المفضلة');
  String get addedToFavorites => _t('Saved to favorites ❤️', 'تمت الإضافة إلى المفضلة ❤️');
  String get removedFromFavorites => _t('Removed from favorites', 'تمت الإزالة من المفضلة');
  String get noFavorites => _t('No favorites yet', 'لا توجد أماكن مفضلة بعد');
  String get noFavoritesHint =>
      _t('Tap the heart on any place to save it here.', 'اضغط على القلب في أي مكان لحفظه هنا.');
  String get recentSearches => _t('Recent searches', 'عمليات البحث الأخيرة');
  String get clear => _t('Clear', 'مسح');
  String get myLocation => _t('My location', 'موقعي');
  String get rerouting => _t('Finding a new route…', 'جارٍ إيجاد طريق جديد…');
  String get noPhoneSaved => _t('No phone number is saved for this place.', 'لا يوجد رقم هاتف محفوظ لهذا المكان.');
  String get website => _t('Website', 'الموقع');
  String get googleMaps => _t('Google Maps', 'خرائط جوجل');
  String get address => _t('Address', 'العنوان');
  String get phone => _t('Phone', 'الهاتف');
  String get hours => _t('Opening hours', 'ساعات العمل');
  String get distanceLabel => _t('Distance', 'المسافة');
  String reviews(int n) => _t('$n reviews', '$n تقييم');

  // Navigation
  String get drive => _t('Drive', 'سيارة');
  String get walk => _t('Walk', 'مشي');
  String get start => _t('Start', 'ابدأ');
  String get stop => _t('Stop', 'إيقاف');
  String get voiceInGoogleMaps => _t('Voice in Google Maps', 'صوت في خرائط جوجل');
  String get routeFailed => _t('Could not get a route', 'تعذّر إيجاد طريق');
  String get arrived => _t('You have arrived 🎉', 'لقد وصلت 🎉');
  String get headTo => _t('Head to the destination', 'توجّه نحو الوجهة');
  String get calculating => _t('Finding the best route…', 'جارٍ إيجاد أفضل طريق…');

  // ---- Weather ----
  String get weather => _t('Weather', 'الطقس');
  String get feelsLike => _t('Feels like', 'الإحساس الفعلي');
  String get humidity => _t('Humidity', 'الرطوبة');
  String get wind => _t('Wind', 'الرياح');
  String get uvIndex => _t('UV index', 'الأشعة فوق البنفسجية');
  String get rainChance => _t('Rain chance', 'احتمال المطر');
  String get sunrise => _t('Sunrise', 'الشروق');
  String get sunset => _t('Sunset', 'الغروب');
  String get next24h => _t('Next 24 hours', 'الـ 24 ساعة القادمة');
  String get next7days => _t('Next 7 days', 'الأيام السبعة القادمة');
  String get now => _t('Now', 'الآن');
  String get today => _t('Today', 'اليوم');
  String get tomorrow => _t('Tomorrow', 'غداً');
  String get weatherFailed => _t('Could not load the weather. Check the internet.', 'تعذّر تحميل الطقس. تأكد من الإنترنت.');
  String get weatherSource => _t('Live forecast for your exact location · Open-Meteo',
      'توقعات مباشرة لموقعك بالضبط · Open-Meteo');
  String updatedAt(DateTime t) => _t('Updated ${clock(t)}', 'آخر تحديث ${clock(t)}');
  String get tapSkyHint => _t('Tap any weather icon for details', 'اضغط على أيقونة الطقس لمعرفة التفاصيل');
  String get gpsFixing => _t('GPS…', 'تحديد دقيق…');
  String gpsAccuracy(double m) => m.isInfinite ? _t('GPS', 'GPS') : _t('GPS ±${m.round()} m', 'دقة ±${m.round()} م');
  String kmh(double v) => _t('${v.round()} km/h', '${v.round()} كم/س');
  String mm(double v) => _t('${v.toStringAsFixed(1)} mm', '${v.toStringAsFixed(1)} ملم');

  String hourLabel(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return ar ? '$h ${t.hour < 12 ? 'ص' : 'م'}' : '$h ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  String weekday(DateTime d) => ar
      ? const ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'][d.weekday - 1]
      : const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][d.weekday - 1];

  String windFrom(double deg) {
    const en = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    const arabic = ['شمالية', 'شمالية شرقية', 'شرقية', 'جنوبية شرقية', 'جنوبية', 'جنوبية غربية', 'غربية', 'شمالية غربية'];
    final i = ((deg % 360) / 45).round() % 8;
    return ar ? arabic[i] : en[i];
  }

  String uvLevel(double uv) => uv < 3
      ? _t('Low', 'منخفض')
      : uv < 6
          ? _t('Moderate', 'متوسط')
          : uv < 8
              ? _t('High', 'مرتفع')
              : uv < 11
                  ? _t('Very high', 'مرتفع جداً')
                  : _t('Extreme', 'شديد');

  /// Words for a WMO weather code.
  String weatherText(int code) => switch (code) {
        0 => _t('Clear sky', 'صافٍ'),
        1 => _t('Mostly clear', 'صافٍ غالباً'),
        2 => _t('Partly cloudy', 'غائم جزئياً'),
        3 => _t('Cloudy', 'غائم'),
        45 || 48 => _t('Fog', 'ضباب'),
        51 => _t('Light drizzle', 'رذاذ خفيف'),
        53 || 55 => _t('Drizzle', 'رذاذ'),
        56 || 57 => _t('Freezing drizzle', 'رذاذ متجمّد'),
        61 => _t('Light rain', 'مطر خفيف'),
        63 => _t('Rain', 'مطر'),
        65 => _t('Heavy rain', 'مطر غزير'),
        66 || 67 => _t('Freezing rain', 'مطر متجمّد'),
        71 => _t('Light snow', 'ثلج خفيف'),
        73 => _t('Snow', 'ثلج'),
        75 => _t('Heavy snow', 'ثلج كثيف'),
        77 => _t('Snow grains', 'حبيبات ثلج'),
        80 => _t('Light showers', 'زخات خفيفة'),
        81 => _t('Showers', 'زخات مطر'),
        82 => _t('Heavy showers', 'زخات غزيرة'),
        85 || 86 => _t('Snow showers', 'زخات ثلج'),
        95 => _t('Thunderstorm', 'عاصفة رعدية'),
        96 || 99 => _t('Thunderstorm with hail', 'عاصفة رعدية مع برد'),
        _ => _t('Cloudy', 'غائم'),
      };

  /// A short tip for the current weather.
  String? weatherTip({required int code, required double temp, required double uv, required double wind}) {
    if (code >= 95) return _t('Thunderstorm: stay indoors if you can.', 'عاصفة رعدية: ابقَ في مكان مغلق إن أمكن.');
    if (code == 45 || code == 48) return _t('Fog: drive slowly and use low beams.', 'ضباب: قُد ببطء واستخدم الأضواء المنخفضة.');
    if (code >= 51 && code <= 82) return _t('Wet roads: keep your distance while driving.', 'طرق مبتلّة: حافظ على مسافة أمان أثناء القيادة.');
    if (temp >= 35) return _t('Very hot: drink water and avoid the midday sun.', 'حر شديد: اشرب الماء وتجنّب شمس الظهيرة.');
    if (temp <= 3) return _t('Very cold: frost is possible, dress warmly.', 'برد شديد: احتمال صقيع، البس ملابس دافئة.');
    if (wind >= 40) return _t('Strong wind: watch out for dust.', 'رياح قوية: انتبه من الغبار.');
    if (uv >= 8) return _t('Strong sun: use sunscreen.', 'أشعة شمس قوية: استخدم واقي الشمس.');
    return null;
  }

  // ---- Fuel ----
  String get fuelPrices => _t('Fuel prices', 'أسعار المحروقات');
  String get fuelFailed => _t('Could not load fuel prices. Check the internet.', 'تعذّر تحميل أسعار المحروقات. تأكد من الإنترنت.');
  String get fuelNoCountry => _t('No fuel prices are available for your country yet.', 'لا تتوفر أسعار محروقات لبلدك حالياً.');
  String get officialPrices => _t('Official prices this month', 'الأسعار الرسمية لهذا الشهر');
  String get fuelNote => _t('Changes are compared with the previous price list.', 'التغيّر مقارنةً بالتسعيرة السابقة.');
  String get unchanged => _t('No change', 'بدون تغيير');
  String get perLiter => _t('per liter', 'لكل لتر');
  String get perKg => _t('per kg', 'لكل كغ');
  String get perGallon => _t('per gallon', 'لكل غالون');
  String get fullTank => _t('Fill-up cost', 'تكلفة التعبئة');
  String get liters => _t('liters', 'لتر');
  String get nearestFuelStation => _t('Nearest gas station', 'أقرب محطة وقود');
  String fuelUpdated(DateTime d) =>
      _t('Updated ${d.day}/${d.month}/${d.year}', 'آخر تحديث ${d.day}/${d.month}/${d.year}');

  String perUnit(String unit) => switch (unit) {
        'kg' => perKg,
        'gallon' => perGallon,
        _ => perLiter,
      };

  /// Local names for currencies of nearby countries; others stay as codes.
  String currency(String code) => ar
      ? const {
            'JOD': 'دينار',
            'SAR': 'ريال',
            'AED': 'درهم',
            'KWD': 'دينار',
            'QAR': 'ريال',
            'BHD': 'دينار',
            'OMR': 'ريال',
            'EGP': 'جنيه',
            'IQD': 'دينار',
            'SYP': 'ليرة',
            'LBP': 'ليرة',
            'ILS': 'شيكل',
            'TRY': 'ليرة',
            'MAD': 'درهم',
            'TND': 'دينار',
            'DZD': 'دينار',
            'LYD': 'دينار',
            'USD': 'دولار',
            'EUR': 'يورو',
            'GBP': 'جنيه إسترليني',
          }[code] ??
          code
      : code;

  String countryName(String code, String english) => ar
      ? const {
            'JO': 'الأردن', 'SA': 'السعودية', 'AE': 'الإمارات', 'KW': 'الكويت', 'QA': 'قطر',
            'BH': 'البحرين', 'OM': 'عُمان', 'EG': 'مصر', 'IQ': 'العراق', 'SY': 'سوريا',
            'LB': 'لبنان', 'PS': 'فلسطين', 'TR': 'تركيا', 'MA': 'المغرب', 'TN': 'تونس',
            'DZ': 'الجزائر', 'LY': 'ليبيا', 'YE': 'اليمن', 'SD': 'السودان', 'US': 'الولايات المتحدة',
            'GB': 'بريطانيا', 'DE': 'ألمانيا', 'FR': 'فرنسا',
          }[code] ??
          english
      : english;

  /// Country-aware fuel names: Jordan sells by octane (90 / 95 / 98).
  String fuelName(String type, String country) {
    final jo = country == 'JO';
    return switch (type) {
      'gasoline_regular' => _t('Regular gasoline', 'بنزين عادي'),
      'gasoline' => jo ? _t('Gasoline 90', 'بنزين أوكتان 90') : _t('Gasoline', 'بنزين'),
      'gasoline_premium' => jo ? _t('Gasoline 95', 'بنزين أوكتان 95') : _t('Premium gasoline', 'بنزين ممتاز'),
      'gasoline_super' => jo ? _t('Gasoline 98', 'بنزين أوكتان 98') : _t('Super gasoline', 'بنزين سوبر'),
      'premium' => _t('Premium', 'بنزين ممتاز'),
      'diesel_regular' || 'diesel' => _t('Diesel', 'ديزل (سولار)'),
      'diesel_premium' => _t('Premium diesel', 'ديزل ممتاز'),
      'kerosene' => _t('Kerosene', 'كاز'),
      'lpg' => _t('Auto gas (LPG)', 'غاز سيارات'),
      'cng' => _t('Natural gas (CNG)', 'غاز طبيعي مضغوط'),
      'e85' => _t('Ethanol E85', 'إيثانول E85'),
      _ => type,
    };
  }

  String km(int n) => _t('$n km', '$n كم');

  String distance(double meters) {
    if (meters < 1000) return _t('${meters.round()} m', '${meters.round()} م');
    final km = meters / 1000;
    final text = km < 10 ? km.toStringAsFixed(1) : km.round().toString();
    return _t('$text km', '$text كم');
  }

  /// "6 min · 4.1 km" by road when known, else the straight-line distance.
  String reach(Place p) {
    final m = p.roadMeters, sec = p.roadSeconds;
    if (m == null || sec == null) return distance(p.distance);
    final mins = (sec / 60).ceil().clamp(1, 9999);
    return _t('$mins min · ${distance(m.toDouble())}', '$mins د · ${distance(m.toDouble())}');
  }

  String duration(Duration d) {
    final m = (d.inSeconds / 60).ceil();
    if (m < 60) return _t('$m min', '$m دقيقة');
    final h = m ~/ 60, rest = m % 60;
    return _t('$h h $rest min', '$h س $rest د');
  }
}
