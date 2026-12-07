import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/categories.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/place.dart' show Place, googleMapsPin;
import '../services/location_service.dart';
import '../services/nearest.dart';
import '../services/places_service.dart' show PlacesApiException;
import '../theme.dart';
import '../widgets/category_icon.dart';
import 'place_screen.dart';

const _red = Color(0xFFD32F2F);

/// Everything needed in an emergency on one screen: call the emergency
/// number, send your location, and jump to the nearest hospital or open
/// pharmacy.
class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  String? _address;
  String _number = '911';
  String? _busy;

  // Nearest hospital / open pharmacy / police, looked up in the background
  // as soon as the screen opens, so a tap opens the place at once.
  static const _helpIds = ['hospital', 'pharmacy', 'police'];
  final _pending = <String, Future<Place?>>{};
  final _found = <String, Place?>{};

  Future<Place?> _lookup(Category c, LatLng here, bool arabic) {
    return _pending[c.id] ??=
        findNearest(
              AppServices.of(context).places,
              c,
              here,
              arabic: arabic,
              openOnly: c.id == 'pharmacy',
              radiusMeters: 25000,
              fast: true,
            )
            .then((p) {
              if (mounted) setState(() => _found[c.id] = p);
              return p;
            })
            .catchError((Object e) {
              _pending.remove(c.id); // try again on tap
              throw e;
            });
  }

  void _prefetch(LatLng here) {
    final ar = S.of(context).ar;
    for (final id in _helpIds) {
      _lookup(categoryById(id)!, here, ar).ignore();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final here = userLocation.value ?? (await LocationService().locate()).point;
    if (!mounted || here == null) return;
    _prefetch(here);
    final places = AppServices.of(context).places;
    final ar = S.of(context).ar;
    final (address, country) = await (
      places.addressAt(here.latitude, here.longitude, arabic: ar),
      places.countryCode(here.latitude, here.longitude),
    ).wait;
    if (!mounted) return;
    setState(() {
      _address = address;
      // Jordan (and North America) use 911; most other countries 112.
      _number = const {'jo', 'us', 'ca', 'mx'}.contains(country) || country == null ? '911' : '112';
    });
  }

  /// Google Maps link: on the receiver's phone it opens in the Google Maps
  /// app (or the browser) with a pin on this exact spot.
  String _mapLink(double lat, double lng) => googleMapsPin(lat, lng);

  String _helpMessage(S s) {
    final here = userLocation.value;
    return [
      s.sosMessage,
      if (_address != null) '📍 $_address',
      if (here != null) _mapLink(here.latitude, here.longitude),
    ].join('\n');
  }

  Future<void> _sendWhatsApp(S s) =>
      launchUrl(Uri.https('wa.me', '/', {'text': _helpMessage(s)}), mode: LaunchMode.externalApplication);

  Future<void> _shareAny(S s) {
    final box = context.findRenderObject() as RenderBox?;
    return SharePlus.instance.share(
      ShareParams(
        text: _helpMessage(s),
        sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Future<void> _nearest(Category c, {bool openOnly = false}) async {
    final here = userLocation.value;
    final s = S.of(context);
    if (here == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.needLocation)));
      return;
    }
    setState(() => _busy = c.id);
    try {
      final place = _found.containsKey(c.id) ? _found[c.id] : await _lookup(c, here, s.ar);
      if (!mounted) return;
      if (place == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.noneNearby(c.label(s.ar)))));
      } else {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => PlaceScreen(place: place)));
      }
    } on PlacesApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.friendlyError(network: e.isNetwork, keyProblem: e.isKeyProblem, rateLimited: e.isRateLimited),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final here = userLocation.value;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF7F0000), _red, Color(0xFFFF5252)]),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 20, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      icon: const BackButtonIcon(),
                      color: Colors.white,
                      onPressed: () => Navigator.pop(context),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.emergency_rounded, color: Colors.white, size: 34),
                          const SizedBox(width: 10),
                          Text(
                            s.emergency,
                            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 12),
                      child: Text(s.emergencyHint, style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Big call button.
                Material(
                  color: _red,
                  borderRadius: BorderRadius.circular(28),
                  elevation: 6,
                  shadowColor: _red.withValues(alpha: 0.5),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: () => launchUrl(Uri(scheme: 'tel', path: _number)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 26),
                      child: Column(
                        children: [
                          const Icon(Icons.phone_in_talk_rounded, color: Colors.white, size: 46),
                          const SizedBox(height: 8),
                          Text(
                            s.callEmergency(_number),
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            s.emergencyServices,
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                // Where am I?
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: softShadow(_red),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.my_location_rounded, color: _red),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.yourLocation, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                            const SizedBox(height: 2),
                            SelectableText(
                              _address ??
                                  (here == null
                                      ? s.locating
                                      : '${here.latitude.toStringAsFixed(5)}, ${here.longitude.toStringAsFixed(5)}'),
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _actionCard(
                        icon: Icons.chat_rounded,
                        color: const Color(0xFF25D366),
                        title: s.sendLocationWhatsApp,
                        onTap: here == null ? null : () => _sendWhatsApp(s),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _actionCard(
                        icon: Icons.ios_share_rounded,
                        color: const Color(0xFF1E88E5),
                        title: s.sendLocationOther,
                        onTap: here == null ? null : () => _shareAny(s),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(s.nearestHelp, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                _nearestTile(categoryById('hospital')!, s.nearestOf('hospital')),
                const SizedBox(height: 10),
                _nearestTile(categoryById('pharmacy')!, s.nearestOpenPharmacy, openOnly: true),
                const SizedBox(height: 10),
                _nearestTile(categoryById('police')!, s.nearestPolice),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard({required IconData icon, required Color color, required String title, VoidCallback? onTap}) =>
      Opacity(
        opacity: onTap == null ? 0.5 : 1,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Column(
                children: [
                  Icon(icon, color: color, size: 30),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, height: 1.3),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _nearestTile(Category c, String title, {bool openOnly = false}) {
    final busy = _busy == c.id;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: ListTile(
        onTap: busy ? null : () => _nearest(c, openOnly: openOnly),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(gradient: c.gradient, borderRadius: BorderRadius.circular(14)),
          child: Center(child: CategoryIcon(c, size: 24)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: _found.containsKey(c.id)
            ? Text(
                _found[c.id] == null
                    ? S.of(context).noneNearby(c.label(S.of(context).ar))
                    : '${_found[c.id]!.title(S.of(context).ar)} · ${S.of(context).reach(_found[c.id]!)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _found[c.id] == null ? AppColors.muted : AppColors.openGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              )
            : (_pending.containsKey(c.id)
                  ? Text(S.of(context).findingNearest, style: const TextStyle(color: AppColors.muted, fontSize: 12.5))
                  : null),
        trailing: busy
            ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
            : const Icon(Icons.navigation_rounded, color: AppColors.violet),
      ),
    );
  }
}
