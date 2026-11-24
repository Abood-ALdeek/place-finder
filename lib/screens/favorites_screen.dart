import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../services/location_service.dart';
import '../theme.dart';
import '../widgets/app_background.dart';
import '../widgets/ui.dart';
import 'place_screen.dart';

/// Places the user saved with the heart button, nearest first.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppServices.of(context).settings;
    return Scaffold(
      body: Column(children: [
        Container(
          decoration: const BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 18),
              child: Row(children: [
                IconButton(
                  icon: const BackButtonIcon(),
                  color: Colors.white,
                  onPressed: () => Navigator.pop(context),
                ),
                const Icon(Icons.favorite_rounded, color: Color(0xFFFF8FA3)),
                const SizedBox(width: 8),
                Text(s.favorites,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
        Expanded(
          child: AppBackground(child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) {
              final me = userLocation.value;
              final places = settings.favorites(lat: me?.latitude, lng: me?.longitude);
              if (me != null) places.sort((a, b) => a.distance.compareTo(b.distance));
              if (places.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.violet.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.favorite_border_rounded, size: 44, color: AppColors.violet),
                      ),
                      const SizedBox(height: 14),
                      Text(s.noFavorites, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(s.noFavoritesHint,
                          textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
                    ]),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                itemCount: places.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => PlaceCard(
                  place: places[i],
                  showDistance: me != null,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => PlaceScreen(place: places[i])),
                  ),
                ),
              );
            },
          )),
        ),
      ]),
    );
  }
}
