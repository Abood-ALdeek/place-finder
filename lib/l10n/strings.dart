import 'package:flutter/widgets.dart';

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
  String get nearestNow => _t('Nearest to you now', 'الأقرب إليك الآن');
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

  String km(int n) => _t('$n km', '$n كم');

  String distance(double meters) {
    if (meters < 1000) return _t('${meters.round()} m', '${meters.round()} م');
    final km = meters / 1000;
    final text = km < 10 ? km.toStringAsFixed(1) : km.round().toString();
    return _t('$text km', '$text كم');
  }

  String duration(Duration d) {
    final m = (d.inSeconds / 60).ceil();
    if (m < 60) return _t('$m min', '$m دقيقة');
    final h = m ~/ 60, rest = m % 60;
    return _t('$h h $rest min', '$h س $rest د');
  }
}
