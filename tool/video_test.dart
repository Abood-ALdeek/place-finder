// Frames for the Place Finder walkthrough video (GitHub / LinkedIn).
// Runs the real app with live data (maps, places, routes, weather) from a
// fixed spot in Zarqa, so it needs internet and keys.json.
//
//   flutter test tool/video_test.dart     -> build/video/<section>/NNNN.png + stage art
//   python tool/make_video.py             -> store/place-finder-demo.mp4
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:place_finder/config.dart';
import 'package:place_finder/main.dart';
import 'package:place_finder/screens/emergency_screen.dart';
import 'package:place_finder/screens/favorites_screen.dart';
import 'package:place_finder/screens/fuel_screen.dart';
import 'package:place_finder/screens/prayer_screen.dart';
import 'package:place_finder/screens/weather_screen.dart';
import 'package:place_finder/settings.dart';
import 'package:place_finder/widgets/ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Zarqa, near the city centre.
const _lat = 32.0728, _lng = 36.0880;

class _FakeGeolocator extends GeolocatorPlatform with MockPlatformInterfaceMixin {
  Position get _pos => Position(
    latitude: _lat, longitude: _lng, timestamp: DateTime.now(), accuracy: 8, altitude: 600,
    altitudeAccuracy: 3, heading: 0, headingAccuracy: 1, speed: 0, speedAccuracy: 0,
  );
  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async => LocationPermission.whileInUse;
  @override
  Future<LocationPermission> requestPermission() async => LocationPermission.whileInUse;
  @override
  Future<Position?> getLastKnownPosition({bool forceLocationManager = false}) async => _pos;
  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) async => _pos;
  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) => Stream.value(_pos);
  @override
  Stream<ServiceStatus> getServiceStatusStream() => Stream.value(ServiceStatus.enabled);
}

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await loader.load();
}

/// The app's fonts and icon fonts (tests don't load them on their own).
Future<void> loadFonts() async {
  final home = Platform.environment['USERPROFILE']!;
  final cairo = [for (final w in [400, 500, 600, 700, 800, 900]) '$home/Desktop/badel-app/assets/fonts/Cairo-$w.ttf'];
  await _font('Cairo', cairo);
  await _font('Cairo_regular', cairo);
  await _font('MaterialIcons', ['$home/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf']);
  final fa = '$home/AppData/Local/Pub/Cache/hosted/pub.dev/font_awesome_flutter-11.0.0/lib/fonts';
  for (final f in Directory(fa).listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (name.contains('Solid')) await _font('packages/font_awesome_flutter/FontAwesomeSolid', [f.path]);
    if (name.contains('Regular')) await _font('packages/font_awesome_flutter/FontAwesomeRegular', [f.path]);
    if (name.contains('Brands')) await _font('packages/font_awesome_flutter/FontAwesomeBrands', [f.path]);
  }
  final emoji = File(r'C:\Windows\Fonts\seguiemj.ttf');
  if (emoji.existsSync()) await _font('Noto Color Emoji', [emoji.path]);
  final symbols = File(r'C:\Windows\Fonts\seguisym.ttf');
  if (symbols.existsSync()) await _font('Noto Sans Symbols', [symbols.path]);
}

/// Unmount so the app's timers stop before the test ends.
Future<void> finish(WidgetTester tester) async {
  debugDisableShadows = true; // flutter_test expects it back on
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 2));
}

final key = GlobalKey();
const appSize = Size(1080, 2160); // 360 x 720 at 3x
String section = '';
var frame = 0;
final captions = <Map<String, String>>[];

void start(String name, String ar, String en) {
  section = name;
  frame = 0;
  final dir = Directory('build/video/$name');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  captions.removeWhere((c) => c['name'] == name);
  captions.add({'name': name, 'ar': ar, 'en': en});
}

Future<void> savePng(WidgetTester tester, String path, {double ratio = 3}) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Records [n] frames 1/30 s apart, letting [real] ms of real time pass per
/// frame so network data and map tiles keep arriving.
Future<void> rec(WidgetTester tester, int n, {Future<void> Function(int i)? each, int real = 25}) async {
  for (var i = 0; i < n; i++) {
    if (each != null) await each(i);
    if (real > 0) await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: real)));
    await tester.pump(const Duration(milliseconds: 33));
    await savePng(tester, 'build/video/$section/${(frame++).toString().padLeft(4, '0')}.png');
  }
}

/// Real time for loading, fake time for animations.
Future<void> wait(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 200) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> scroll(WidgetTester tester, Finder f, double dy) async {
  final pos = tester
      .state<ScrollableState>(find.descendant(of: f.first, matching: find.byType(Scrollable), matchRoot: true).first)
      .position;
  pos.jumpTo((pos.pixels - dy).clamp(pos.minScrollExtent, pos.maxScrollExtent));
}

Future<Widget> buildApp(WidgetTester tester, {bool onboarding = false}) async {
  // Real soft shadows (flutter_test draws hard black outlines instead).
  debugDisableShadows = false;
  // Compass: the phone turns slowly, so the Qibla needle swings and settles.
  Timer? spin;
  tester.binding.defaultBinaryMessenger.setMockStreamHandler(
    const EventChannel('hemanthraj/flutter_compass'),
    MockStreamHandler.inline(
      onListen: (_, sink) {
        var step = 0;
        spin = Timer.periodic(const Duration(milliseconds: 66), (_) {
          step++;
          final heading = (160 + 110 * math.exp(-step / 45) * math.cos(step / 9)) % 360;
          sink.success(<double>[heading, heading, 10]);
        });
      },
      onCancel: (_) => spin?.cancel(),
    ),
  );
  tester.view.physicalSize = appSize;
  tester.view.devicePixelRatio = 3;
  HttpOverrides.global = null; // real network
  // Plugins the test runner doesn't have: a temp folder for caches.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => Directory.systemTemp.path,
  );
  GeolocatorPlatform.instance = _FakeGeolocator();
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'seen_onboarding': !onboarding, 'language': 'ar'});
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs, initialLanguage: 'ar');
  final keys = jsonDecode(File('keys.json').readAsStringSync()) as Map<String, dynamic>;
  final config = AppConfig(
    geoapifyKey: keys['GEOAPIFY_API_KEY'] as String,
    tomtomKey: (keys['TOMTOM_API_KEY'] as String?) ?? '',
  );
  return RepaintBoundary(key: key, child: PlaceFinderApp(config: config, settings: settings));
}

void main() {
  setUpAll(loadFonts);

  Future<void> home(WidgetTester tester) async {
    await tester.pumpWidget(await buildApp(tester));
    await wait(tester, 7000); // splash, then home with nearby data
  }

  NavigatorState nav(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first);

  /// The biggest vertical scrollable on screen (the page itself).
  Finder page(WidgetTester tester) {
    final all = find.byWidgetPredicate((w) => w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical);
    Element? best;
    var area = 0.0;
    for (final e in all.evaluate()) {
      final size = e.size ?? Size.zero;
      if (size.width * size.height >= area) {
        area = size.width * size.height;
        best = e;
      }
    }
    return find.byElementPredicate((e) => e == best);
  }

  Future<void> openPharmacies(WidgetTester tester) async {
    await home(tester);
    await tester.tap(find.text('صيدليات مفتوحة'));
    await wait(tester, 6000);
  }

  testWidgets('02 onboarding', (tester) async {
    start('02_onboarding', 'ترحيب بثلاث خطوات', 'A quick three-step welcome');
    await tester.pumpWidget(await buildApp(tester, onboarding: true));
    await wait(tester, 4500); // past the splash
    await rec(tester, 45);
    for (var p = 0; p < 2; p++) {
      await tester.tap(find.text('التالي'));
      await rec(tester, 50);
    }
    await finish(tester);
  });

  testWidgets('04 nearest', (tester) async {
    start('04_nearest', 'أقرب صيدلية مفتوحة بضغطة وحدة', 'One tap: the nearest open pharmacy');
    await home(tester);
    await rec(tester, 20);
    await tester.tap(find.text('أقرب صيدلية'));
    await rec(tester, 100, real: 60);
    await finish(tester);
  });

  testWidgets('05 search', (tester) async {
    start('05_search', 'ابحث عن أي شي بالعربي أو بالصوت', 'Search anything, by text or voice');
    await home(tester);
    final box = find.byType(TextField).first;
    await tester.tap(box);
    await rec(tester, 15);
    const q = 'مطعم';
    for (var c = 1; c <= q.length; c++) {
      await tester.enterText(box, q.substring(0, c));
      await rec(tester, 2);
    }
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await rec(tester, 100, real: 60);
    await finish(tester);
  });

  testWidgets('06 results', (tester) async {
    start('06_results', 'المسافة، مفتوح الآن، والترتيب', 'Distance, open now and sorting');
    await openPharmacies(tester);
    await rec(tester, 25);
    await tester.tap(find.text('5 كم').first);
    await rec(tester, 60, real: 60);
    final open = find.textContaining('مفتوح الآن');
    if (open.evaluate().isNotEmpty) await tester.tap(open.last);
    await rec(tester, 40, real: 40);
    final list = page(tester);
    await rec(tester, 26, each: (i) async => scroll(tester, list, -26), real: 30);
    await rec(tester, 15, real: 30);
    await finish(tester);
  });

  testWidgets('07 map', (tester) async {
    start('07_map', 'كل النتائج على الخريطة', 'All results on the map');
    await openPharmacies(tester);
    await tester.tap(find.byIcon(Icons.map_rounded).first);
    await rec(tester, 20, real: 40);
    await wait(tester, 30000); // tiles are slow to arrive in a test
    await rec(tester, 90, real: 40);
    await finish(tester);
  });

  testWidgets('08 place', (tester) async {
    start('08_place', 'مفتوح؟ اتصال، واتساب، مشاركة، مفضلة', 'Open? Call, WhatsApp, share, save');
    await openPharmacies(tester);
    await tester.tap(find.byType(PlaceCard).first);
    await rec(tester, 60, real: 60);
    final heart = find.byIcon(Icons.favorite_border_rounded);
    if (heart.evaluate().isNotEmpty) await tester.tap(heart.first);
    await rec(tester, 25, real: 30);
    final body = page(tester);
    await rec(tester, 30, each: (i) async => scroll(tester, body, -22), real: 30);
    await rec(tester, 25, real: 30);
    await finish(tester);
  });

  testWidgets('10 favorites', (tester) async {
    start('10_favorites', 'أماكنك المفضلة محفوظة', 'Your favourite places, saved');
    await openPharmacies(tester);
    await tester.tap(find.byType(PlaceCard).first);
    await wait(tester, 2500);
    final heart = find.byIcon(Icons.favorite_border_rounded);
    if (heart.evaluate().isNotEmpty) await tester.tap(heart.first);
    await wait(tester, 800);
    nav(tester).push(MaterialPageRoute<void>(builder: (_) => const FavoritesScreen()));
    await rec(tester, 70, real: 40);
    await finish(tester);
  });

  testWidgets('11 menu', (tester) async {
    start('11_menu', 'القائمة: اللغة، المسافة، وأكثر', 'Menu: language, distance and more');
    await home(tester);
    await tester.tap(find.byIcon(Icons.menu_rounded).first);
    await rec(tester, 55, real: 30);
    final dist = find.text('مسافة البحث');
    if (dist.evaluate().isNotEmpty) {
      await tester.tap(dist.first);
      await rec(tester, 45, real: 30);
    }
    await finish(tester);
  });

  testWidgets('16 english', (tester) async {
    start('16_english', 'بالعربي والإنجليزي', 'Arabic and English');
    await home(tester);
    await rec(tester, 15);
    await tester.tap(find.text('EN').first);
    await rec(tester, 40, real: 40);
    final list = page(tester);
    await rec(tester, 30, each: (i) async => scroll(tester, list, -24), real: 30);
    await rec(tester, 15, real: 30);
    await finish(tester);
  });

  testWidgets('09 route', (tester) async {
    start('09_route', 'الطريق داخل التطبيق', 'Turn-by-turn route in the app');
    await openPharmacies(tester);
    await tester.tap(find.byType(PlaceCard).first);
    await wait(tester, 3000);
    final go = find.byIcon(Icons.navigation_rounded);
    await tester.ensureVisible(go.first);
    await tester.tap(go.first);
    await wait(tester, 30000); // route and tiles load (slow in a test)
    await rec(tester, 110, real: 40);
    await finish(tester);
  });

  testWidgets('12 weather', (tester) async {
    start('12_weather', 'الطقس المباشر لموقعك', 'Live weather for your spot');
    await home(tester);
    nav(tester).push(MaterialPageRoute<void>(builder: (_) => const WeatherScreen()));
    await rec(tester, 100, real: 50);
    final body = page(tester);
    await rec(tester, 30, each: (i) async => scroll(tester, body, -24), real: 30);
    await rec(tester, 15, real: 30);
    await finish(tester);
  });

  testWidgets('13 fuel', (tester) async {
    start('13_fuel', 'أسعار الوقود وحاسبة التعبئة', 'Fuel prices and a fill-up calculator');
    await home(tester);
    nav(tester).push(MaterialPageRoute<void>(builder: (_) => const FuelScreen()));
    await rec(tester, 80, real: 50);
    final body = page(tester);
    await rec(tester, 28, each: (i) async => scroll(tester, body, -26), real: 30);
    await rec(tester, 20, real: 30);
    await finish(tester);
  });

  testWidgets('14 prayer', (tester) async {
    start('14_prayer', 'مواقيت الصلاة واتجاه القبلة', 'Prayer times and Qibla compass');
    await home(tester);
    nav(tester).push(MaterialPageRoute<void>(builder: (_) => const PrayerScreen()));
    await rec(tester, 70, real: 40);
    final body = page(tester);
    await rec(tester, 26, each: (i) async => scroll(tester, body, -26), real: 30);
    await rec(tester, 15, real: 30);
    await finish(tester);
  });

  testWidgets('15 sos', (tester) async {
    start('15_sos', 'الطوارئ: رقم الإسعاف وموقعك بواتساب', 'SOS: emergency number, share location');
    await home(tester);
    nav(tester).push(MaterialPageRoute<void>(builder: (_) => const EmergencyScreen()));
    await rec(tester, 90, real: 60);
    final body = page(tester);
    await rec(tester, 24, each: (i) async => scroll(tester, body, -24), real: 30);
    await rec(tester, 20, real: 30);
    await finish(tester);
  });
}
