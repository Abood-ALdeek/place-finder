import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../models/place.dart';
import '../theme.dart';
import '../utils/opening_hours.dart';
import '../widgets/motion.dart';
import '../widgets/app_map.dart';
import '../widgets/ui.dart';
import 'navigation_screen.dart';

class PlaceScreen extends StatefulWidget {
  const PlaceScreen({super.key, required this.place});

  final Place place;

  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends State<PlaceScreen> {
  final _map = MapController();

  Place get p => widget.place;

  Future<void> _open(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

  Uri get _googleMapsUri => Uri.parse('https://www.google.com/maps/search/?api=1&query=${p.lat},${p.lng}');

  /// Opens a WhatsApp chat with the place, with a polite greeting ready.
  Future<void> _whatsapp() {
    final s = S.of(context);
    return _open(Uri.https('wa.me', '/${p.whatsappNumber}', {'text': s.whatsappGreeting}));
  }

  /// Sends the place (name, address, phone, map link) to any app.
  Future<void> _share() {
    final s = S.of(context);
    final text = [
      p.title(s.ar),
      if (p.subtitle(s.ar).isNotEmpty) p.subtitle(s.ar),
      if (p.address != null) '📍 ${p.address}',
      if (p.phone != null) '📞 ${p.phone}',
      googleMapsPin(p.lat, p.lng),
      '— ${s.appTitle}',
    ].join('\n');
    // iPads show the share sheet as a popover and need to know where from.
    final box = context.findRenderObject() as RenderBox?;
    return SharePlus.instance.share(
      ShareParams(
        text: text,
        title: p.title(s.ar),
        sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Widget _circleAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color color = Colors.white,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    child: CircleAvatar(
      backgroundColor: Colors.black26,
      child: IconButton(icon: Icon(icon), color: color, tooltip: tooltip, onPressed: onTap),
    ),
  );

  /// Opens the phone's dialer with the number filled in; without a number it
  /// just says so.
  Future<void> _call() async {
    final phone = p.phone;
    if (phone != null) {
      await launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')));
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(S.of(context).noPhoneSaved)));
  }

  Uri? get _websiteUri {
    final w = p.website;
    if (w == null) return null;
    return Uri.tryParse(w.startsWith('http') ? w : 'https://$w');
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    const color = AppColors.violet;
    final point = LatLng(p.lat, p.lng);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: color,
            foregroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.black26,
                child: IconButton(
                  icon: const BackButtonIcon(),
                  color: Colors.white,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              ListenableBuilder(
                listenable: AppServices.of(context).settings,
                builder: (context, _) {
                  final fav = AppServices.of(context).settings.isFavorite(p.id);
                  return PopOnChange(
                    active: fav,
                    child: _circleAction(
                      icon: fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: fav ? const Color(0xFFFF5A79) : Colors.white,
                      tooltip: fav ? s.removeFavorite : s.addFavorite,
                      onTap: () {
                        AppServices.of(context).settings.toggleFavorite(p);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text(fav ? s.removedFromFavorites : s.addedToFavorites)));
                      },
                    ),
                  );
                },
              ),
              _circleAction(icon: Icons.share_rounded, tooltip: s.share, onTap: _share),
              const SizedBox(width: 6),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(
                    child: AppMap(
                      controller: _map,
                      center: point,
                      zoom: 16,
                      layers: [
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: point,
                              width: 56,
                              height: 56,
                              child: PlacePin(category: p.category, selected: true),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x44000000), Colors.transparent],
                          stops: [0, 0.35],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Transform.translate(
              offset: const Offset(0, -24),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: SizedBox(
                            width: 60,
                            height: 60,
                            child: CategoryArt(category: p.category, iconSize: 28),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.title(s.ar),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (p.subtitle(s.ar).isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(
                                        gradient: p.category?.gradient ?? AppColors.brandGradient,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        p.subtitle(s.ar),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  if (p.isOpen24h)
                                    const Badge24h()
                                  else if (p.openStatus != OpenStatus.unknown)
                                    StatusBadge(status: p.openStatus),
                                  Text(
                                    s.reach(p),
                                    style: const TextStyle(color: AppColors.violet, fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: GradientButton(
                        label: s.guideMe,
                        icon: Icons.navigation_rounded,
                        onPressed: () =>
                            Navigator.push(context, MaterialPageRoute(builder: (_) => NavigationScreen(place: p))),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: softShadow(),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          RoundAction(
                            icon: p.phone != null ? Icons.call_rounded : Icons.phone_disabled_rounded,
                            label: p.phone != null ? s.call : s.noNumber,
                            color: p.phone != null ? AppColors.openGreen : AppColors.muted,
                            onTap: _call,
                          ),
                          if (p.whatsappNumber != null)
                            RoundAction(
                              icon: Icons.chat_rounded,
                              label: s.whatsapp,
                              color: const Color(0xFF25D366),
                              onTap: _whatsapp,
                            ),
                          RoundAction(
                            icon: Icons.language_rounded,
                            label: s.website,
                            color: const Color(0xFF1E88E5),
                            onTap: _websiteUri == null ? null : () => _open(_websiteUri!),
                          ),
                          RoundAction(
                            icon: Icons.map_rounded,
                            label: s.googleMaps,
                            color: AppColors.orange,
                            onTap: () => _open(_googleMapsUri),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _infoCard([
                      if (p.address != null) _infoRow(Icons.location_on_rounded, s.address, p.address!),
                      if (p.phone != null)
                        InkWell(
                          onTap: _call,
                          borderRadius: BorderRadius.circular(12),
                          child: _infoRow(Icons.phone_rounded, s.phone, p.phone!, link: true),
                        ),
                      if (p.openingHours != null)
                        _infoRow(
                          Icons.schedule_rounded,
                          s.hours,
                          describeHours(p.openingHours!, arabic: s.ar).join('\n'),
                        )
                      else if (p.category?.typicalHours != null)
                        _infoRow(
                          Icons.schedule_rounded,
                          s.usualHours,
                          describeHours(p.category!.typicalHours!, arabic: s.ar).join('\n'),
                        ),
                      if (p.website != null) _infoRow(Icons.language_rounded, s.website, p.website!),
                      _infoRow(Icons.near_me_rounded, s.distanceLabel, s.distance(p.distance)),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: softShadow()),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  /// [link] rows (the phone number) are tappable, so they use plain text
  /// (selectable text would swallow the tap) and show a dial icon.
  Widget _infoRow(IconData icon, String label, String value, {bool link = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: link ? AppColors.openGreen : AppColors.violet),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              if (link)
                Text(
                  value,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.openGreen),
                )
              else
                SelectableText(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
                ),
            ],
          ),
        ),
        if (link) const Icon(Icons.phone_forwarded_rounded, color: AppColors.openGreen, size: 20),
      ],
    ),
  );
}
