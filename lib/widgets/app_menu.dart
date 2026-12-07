import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../screens/emergency_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/fuel_screen.dart';
import '../screens/weather_screen.dart';
import '../services/location_service.dart';
import '../settings.dart';
import '../theme.dart';
import 'app_logo.dart';
import 'sos_button.dart';

/// Side menu: language, default distance, location settings, about.
class AppMenu extends StatelessWidget {
  const AppMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppServices.of(context).settings;
    return Drawer(
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(28))),
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: AppColors.brandGradient,
                borderRadius: BorderRadiusDirectional.only(bottomEnd: Radius.circular(28)),
              ),
              padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 24, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppLogo(size: 64),
                  const SizedBox(height: 14),
                  Text(
                    s.appTitle,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  Text(s.tagline, style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const _SosTile(),
            const SizedBox(height: 6),
            _MenuTile(
              icon: Icons.favorite_rounded,
              title: s.favorites,
              value: '${settings.favorites().length}',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesScreen()));
              },
            ),
            const _WeatherTile(),
            const _FuelTile(),
            _MenuTile(
              icon: Icons.translate_rounded,
              title: s.language,
              value: settings.arabic ? 'العربية' : 'English',
              onTap: () => _pickLanguage(context, settings),
            ),
            _MenuTile(
              icon: Icons.radar_rounded,
              title: s.defaultDistance,
              value: s.km(settings.radiusKm),
              onTap: () => _pickRadius(context, settings),
            ),
            _MenuTile(
              icon: Icons.location_on_rounded,
              title: s.locationSettings,
              onTap: () => LocationService().openLocationSettings(),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8), child: Divider()),
            _MenuTile(icon: Icons.info_rounded, title: s.about, onTap: () => _showAbout(context)),
          ],
        ),
      ),
    );
  }

  static Future<void> _pickLanguage(BuildContext context, AppSettings settings) {
    final s = S.of(context);
    return _choiceSheet(
      context,
      title: s.language,
      options: const [('ar', 'العربية', 'Arabic'), ('en', 'English', 'الإنجليزية')],
      selected: settings.arabic ? 'ar' : 'en',
      onSelect: settings.setLanguage,
    );
  }

  static Future<void> _pickRadius(BuildContext context, AppSettings settings) {
    final s = S.of(context);
    return _choiceSheet(
      context,
      title: s.defaultDistance,
      options: [for (final km in AppSettings.radiusOptions) ('$km', s.km(km), null)],
      selected: '${settings.radiusKm}',
      onSelect: (v) => settings.setRadius(int.parse(v)),
    );
  }

  static Future<void> _choiceSheet(
    BuildContext context, {
    required String title,
    required List<(String, String, String?)> options,
    required String selected,
    required void Function(String) onSelect,
  }) {
    return showModalBottomSheet(
      context: context,
      showDragHandle: true,
      // Let the sheet grow past half the screen so every option fits, and
      // scroll on very small phones.
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
         child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              for (final (value, label, hint) in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: value == selected ? AppColors.violet.withValues(alpha: 0.08) : AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    child: ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: hint == null ? null : Text(hint),
                      trailing: value == selected
                          ? const Icon(Icons.check_circle_rounded, color: AppColors.violet)
                          : const Icon(Icons.circle_outlined, color: AppColors.muted),
                      onTap: () {
                        onSelect(value);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
            ],
          ),
         ),
        ),
      ),
    );
  }

  static Future<void> _showAbout(BuildContext context) {
    final s = S.of(context);
    return showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(size: 76),
              const SizedBox(height: 12),
              Text(s.appTitle, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text('${s.version} 1.0.0', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 14),
              Text(s.aboutBody, textAlign: TextAlign.center, style: const TextStyle(height: 1.5)),
              const SizedBox(height: 14),
              const Text(
                'Powered by Geoapify · © OpenStreetMap contributors',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.iconColor = AppColors.violet,
  });

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: ListTile(
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (value != null)
                Text(
                  value!,
                  style: const TextStyle(color: AppColors.violet, fontWeight: FontWeight.w700),
                ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Weather entry showing the temperature right now ("24° ☀").
class _WeatherTile extends StatefulWidget {
  const _WeatherTile();

  @override
  State<_WeatherTile> createState() => _WeatherTileState();
}

class _WeatherTileState extends State<_WeatherTile> {
  String? _value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final here = userLocation.value;
      if (here == null || !mounted) return;
      try {
        final w = await AppServices.of(context).weather.forecast(here.latitude, here.longitude);
        if (mounted) setState(() => _value = '${w.temp.round()}°');
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    return _MenuTile(
      icon: Icons.wb_sunny_rounded,
      iconColor: const Color(0xFFF57C00),
      title: S.of(context).weather,
      value: _value,
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (_) => const WeatherScreen()));
      },
    );
  }
}

/// Fuel entry showing the everyday gasoline price ("1.08 دينار").
class _FuelTile extends StatefulWidget {
  const _FuelTile();

  @override
  State<_FuelTile> createState() => _FuelTileState();
}

class _FuelTileState extends State<_FuelTile> {
  String? _value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final here = userLocation.value;
      if (here == null || !mounted) return;
      final services = AppServices.of(context);
      final s = S.of(context);
      try {
        final code = await services.places.countryCode(here.latitude, here.longitude);
        if (code == null) return;
        final f = await services.fuel.forCountry(code);
        if (f == null || !mounted) return;
        setState(() => _value = '${f.prices.first.price.toStringAsFixed(2)} ${s.currency(f.currency)}');
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    return _MenuTile(
      icon: Icons.local_gas_station_rounded,
      iconColor: const Color(0xFF2E7D32),
      title: S.of(context).fuelPrices,
      value: _value,
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (_) => const FuelScreen()));
      },
    );
  }
}

/// Emergency entry: a bold red card with the SOS octagon, at the top of the
/// menu so it is always one swipe away.
class _SosTile extends StatelessWidget {
  const _SosTile();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    void open() {
      Navigator.pop(context);
      Navigator.push(context, MaterialPageRoute(builder: (_) => const EmergencyScreen()));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFFB71C1C), Color(0xFFE53935), Color(0xFFFF5A5F)]),
          ),
          child: InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  SosButton(onTap: open, tooltip: s.emergency, size: 44),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.emergency,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                        ),
                        Text(
                          s.emergencyMenuHint,
                          maxLines: 2,
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
