import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'screens/splash_screen.dart';
import 'services/fuel_service.dart';
import 'services/places_service.dart';
import 'services/routes_service.dart';
import 'services/tomtom_service.dart';
import 'services/weather_service.dart';
import 'settings.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (prefs, config) = await (SharedPreferences.getInstance(), AppConfig.load()).wait;
  final deviceLang = PlatformDispatcher.instance.locale.languageCode;
  final settings = AppSettings(
    prefs,
    initialLanguage: AppSettings.savedLanguage(prefs) ?? (deviceLang == 'ar' ? 'ar' : 'en'),
  );
  runApp(PlaceFinderApp(config: config, settings: settings));
}

/// Services and settings shared by all screens.
class AppServices extends InheritedWidget {
  const AppServices({
    super.key,
    required this.config,
    required this.places,
    required this.routes,
    required this.settings,
    required this.weather,
    required this.fuel,
    required super.child,
  });

  final AppConfig config;
  final PlacesService places;
  final RoutesService routes;
  final AppSettings settings;
  final WeatherService weather;
  final FuelService fuel;

  static AppServices of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppServices>()!;

  @override
  bool updateShouldNotify(AppServices old) => false;
}

class PlaceFinderApp extends StatefulWidget {
  const PlaceFinderApp({super.key, required this.config, required this.settings});

  final AppConfig config;
  final AppSettings settings;

  @override
  State<PlaceFinderApp> createState() => _PlaceFinderAppState();
}

class _PlaceFinderAppState extends State<PlaceFinderApp> {
  late final _places = PlacesService(
    widget.config.geoapifyKey,
    tomtom: TomTomService(widget.config.tomtomKey),
  );
  late final _routes = RoutesService(widget.config.geoapifyKey);
  final _weather = WeatherService();
  final _fuel = FuelService();

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return AppServices(
      config: widget.config,
      places: _places,
      routes: _routes,
      settings: settings,
      weather: _weather,
      fuel: _fuel,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: settings.arabic ? 'دليل الأماكن' : 'Place Finder',
          locale: settings.locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          // Arabic switches the whole app to right-to-left.
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildTheme(),
          home: const SplashScreen(),
        ),
      ),
    );
  }
}
