import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/location_service.dart';
import '../theme.dart';
import 'ui.dart';

/// Bottom sheet explaining why location is needed, with a button that opens
/// the right settings page (Location for "off", app settings for "blocked").
/// Returns true when the user tapped the main button.
Future<bool> showLocationPrompt(BuildContext context, LocationError error) async {
  final s = S.of(context);
  final service = LocationService();
  final (title, body, button) = switch (error) {
    LocationError.serviceDisabled => (s.locationOffTitle, s.locationOffBody, s.openLocationSettings),
    LocationError.deniedForever => (s.locationBlockedTitle, s.locationBlockedBody, s.openAppSettings),
    LocationError.denied => (s.locationDeniedTitle, s.locationDeniedBody, s.allowLocation),
    LocationError.unavailable => (s.locationWeakTitle, s.locationWeakBody, s.retry),
  };
  final ok = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(gradient: AppColors.brandGradient, shape: BoxShape.circle),
            child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 44),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.4)),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: GradientButton(
              label: button,
              icon: error == LocationError.unavailable ? Icons.refresh_rounded : Icons.settings_rounded,
              onPressed: () => Navigator.pop(context, true),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.notNow, style: const TextStyle(color: AppColors.muted)),
          ),
        ]),
      ),
    ),
  );
  if (ok != true) return false;
  // "Denied" can still be asked again in-app; the others need a settings page.
  if (error == LocationError.serviceDisabled || error == LocationError.deniedForever) {
    await service.openFor(error);
  }
  return true;
}
