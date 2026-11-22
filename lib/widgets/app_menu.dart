import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../screens/favorites_screen.dart';
import '../services/location_service.dart';
import '../settings.dart';
import '../theme.dart';
import 'app_logo.dart';

/// Side menu: language, default distance, location settings, about.
class AppMenu extends StatelessWidget {
  const AppMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppServices.of(context).settings;
    return Drawer(
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(28)),
      ),
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(padding: EdgeInsets.zero, children: [
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadiusDirectional.only(bottomEnd: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 24, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const AppLogo(size: 64),
              const SizedBox(height: 14),
              Text(s.appTitle,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              Text(s.tagline, style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
            ]),
          ),
          const SizedBox(height: 12),
          _MenuTile(
            icon: Icons.favorite_rounded,
            title: s.favorites,
            value: '${settings.favorites().length}',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesScreen()));
            },
          ),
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
          _MenuTile(
            icon: Icons.info_rounded,
            title: s.about,
            onTap: () => _showAbout(context),
          ),
        ]),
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
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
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
          ]),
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
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const AppLogo(size: 76),
            const SizedBox(height: 12),
            Text(s.appTitle, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text('${s.version} 1.0.0', style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 14),
            Text(s.aboutBody, textAlign: TextAlign.center, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 14),
            const Text('Powered by Geoapify · © OpenStreetMap contributors',
                textDirection: TextDirection.ltr, style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ]),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.icon, required this.title, required this.onTap, this.value});

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;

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
            decoration: BoxDecoration(
              color: AppColors.violet.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.violet, size: 22),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (value != null)
              Text(value!, style: const TextStyle(color: AppColors.violet, fontWeight: FontWeight.w700)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ]),
        ),
      ),
    );
  }
}
