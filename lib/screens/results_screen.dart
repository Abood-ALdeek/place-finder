import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../data/categories.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/place.dart';
import '../services/location_service.dart';
import '../services/places_service.dart';
import '../theme.dart';
import '../widgets/app_background.dart';
import '../widgets/app_map.dart';
import '../widgets/category_icon.dart';
import '../widgets/ui.dart';
import 'place_screen.dart';

const _radiusOptionsKm = [1, 3, 5, 10, 25];

/// Places for a [category] or a free-text [query], as a list or on a map.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, this.category, this.query, this.openNowOnly = false})
      : assert(category != null || query != null);

  final Category? category;
  final String? query;

  /// Start with the "open now" filter on (e.g. "pharmacies open now").
  final bool openNowOnly;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> with WidgetsBindingObserver {
  final _location = LocationService();
  final _pages = PageController(viewportFraction: 0.88);
  final _map = MapController();
  bool _mapReady = false;

  late int _radiusKm = AppServices.of(context).settings.radiusKm;
  bool _showMap = false;
  bool _loading = true;
  bool _noLocation = false;
  LocationError? _locationError;
  String? _error;
  List<Place> _all = const [];
  late bool _openOnly = widget.openNowOnly;
  bool _phoneOnly = false;
  bool _sortByName = false;

  /// Results after the filters and sort the user picked.
  List<Place> get _places {
    var list = _all;
    // Open now = open by its own hours, or probably open (usual hours for
    // its kind) when it has none; closed places are hidden.
    if (_openOnly) list = list.where((p) => p.openStatus.maybeOpen).toList();
    if (_phoneOnly) list = list.where((p) => p.phone != null).toList();
    if (_sortByName) {
      final ar = S.of(context).ar;
      list = [...list]..sort((a, b) => a.title(ar).compareTo(b.title(ar)));
    } else if (_exact) {
      // Nearest = reached first by road (straight-line estimate until known).
      list = [...list]..sort((a, b) => a.reachSeconds.compareTo(b.reachSeconds));
    }
    return list;
  }

  bool get _filtering => _openOnly || _phoneOnly;
  bool _exact = true;
  int _selected = 0;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    super.dispose();
  }

  /// Back from the Location settings page: search again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _noLocation && !_loading) _search();
  }

  Future<void> _search() async {
    final services = AppServices.of(context);
    final arabic = S.of(context).ar;
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
      _noLocation = false;
    });

    var here = userLocation.value;
    if (here == null) {
      final r = await _location.locate();
      here = r.point;
      _locationError = r.error;
    }
    if (!mounted || id != _requestId) return;
    if (here == null) {
      setState(() {
        _loading = false;
        _noLocation = true;
      });
      return;
    }

    try {
      final category = widget.category;
      var exact = true;
      final List<Place> places;
      if (category != null) {
        places = await services.places.searchCategory(category,
            lat: here.latitude, lng: here.longitude, radiusMeters: _radiusKm * 1000, arabic: arabic);
      } else {
        final r = await services.places.searchText(widget.query!,
            lat: here.latitude, lng: here.longitude, radiusMeters: _radiusKm * 1000, arabic: arabic);
        places = r.places;
        exact = r.exact;
      }
      if (!mounted || id != _requestId) return;
      setState(() {
        _all = places;
        _exact = exact;
        _loading = false;
        _selected = 0;
      });
      _fitMap();
      // Then sort by real driving time (who is reached first), quietly.
      final timed = await services.places.withRoadTimes(places, lat: here.latitude, lng: here.longitude);
      if (!mounted || id != _requestId) return;
      setState(() => _all = timed);
    } on PlacesApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _loading = false;
        _error = S.of(context).friendlyError(
            network: e.isNetwork, keyProblem: e.isKeyProblem, rateLimited: e.isRateLimited);
      });
    }
  }

  void _openPlace(Place p) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => PlaceScreen(place: p)));

  void _fitMap() {
    if (!_mapReady) return;
    final pts = [for (final p in _places) LatLng(p.lat, p.lng), ?userLocation.value];
    final fit = fitPoints(pts, const EdgeInsets.fromLTRB(50, 50, 50, 170));
    if (fit != null) {
      _map.fitCamera(fit);
    } else if (pts.length == 1) {
      _map.move(pts.first, 16);
    }
  }

  void _focusPlace(int i) {
    if (i >= _places.length) return;
    setState(() => _selected = i);
    if (_mapReady) _map.move(LatLng(_places[i].lat, _places[i].lng), 16);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: Column(children: [
        _header(s),
        Expanded(child: _showMap ? _mapBody(s) : AppBackground(child: _listBody(s))),
      ]),
    );
  }

  Widget _header(S s) {
    final c = widget.category;
    final title = c?.label(s.ar) ?? '«${widget.query}»';
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 14),
          child: Column(children: [
            Row(children: [
              IconButton(
                icon: const BackButtonIcon(),
                color: Colors.white,
                onPressed: () => Navigator.pop(context),
              ),
              if (c != null) ...[
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(gradient: c.gradient, borderRadius: BorderRadius.circular(12)),
                  child: CategoryIcon(c, size: 22),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                  if (!_loading && _error == null && !_noLocation)
                    Text(s.resultsCount(_places.length),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                ]),
              ),
              _viewToggle(s),
              const SizedBox(width: 8),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4, end: 8),
                    child: Center(
                      child: Icon(Icons.radar_rounded, color: Colors.white.withValues(alpha: 0.9), size: 20),
                    ),
                  ),
                  for (final km in _radiusOptionsKm)
                    _pill(
                      label: s.km(km),
                      selected: km == _radiusKm,
                      onTap: () {
                        if (km == _radiusKm) return;
                        setState(() => _radiusKm = km);
                        _search();
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Filters and sorting.
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4, end: 8),
                    child: Center(
                      child: Icon(Icons.tune_rounded, color: Colors.white.withValues(alpha: 0.9), size: 20),
                    ),
                  ),
                  _pill(
                    label: s.sortNearest,
                    selected: !_sortByName,
                    onTap: () => setState(() => _sortByName = false),
                  ),
                  _pill(
                    label: s.sortName,
                    selected: _sortByName,
                    onTap: () => setState(() => _sortByName = true),
                  ),
                  _pill(
                    label: '🟢 ${s.openNowFilter}',
                    selected: _openOnly,
                    onTap: () => setState(() => _openOnly = !_openOnly),
                  ),
                  _pill(
                    label: '📞 ${s.hasPhoneFilter}',
                    selected: _phoneOnly,
                    onTap: () => setState(() => _phoneOnly = !_phoneOnly),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _viewToggle(S s) {
    Widget seg(bool map, IconData icon) {
      final on = _showMap == map;
      return GestureDetector(
        onTap: () => setState(() {
          _showMap = map;
          if (!map) _mapReady = false;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: on ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, size: 20, color: on ? AppColors.violet : Colors.white),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Tooltip(message: s.listView, child: seg(false, Icons.view_agenda_rounded)),
        Tooltip(message: s.mapView, child: seg(true, Icons.map_rounded)),
      ]),
    );
  }

  Widget _pill({required String label, required bool selected, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(label,
              style: TextStyle(
                color: selected ? AppColors.violet : Colors.white,
                fontWeight: FontWeight.w700,
              )),
        ),
      ),
    );
  }

  Widget _message({required IconData icon, required String title, String? body, Widget? action}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.violet.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 40, color: AppColors.violet),
          ),
          const SizedBox(height: 14),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(body, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
          ],
          if (action != null) ...[const SizedBox(height: 18), action],
        ]),
      ),
    );
  }

  Widget? _stateMessage(S s) {
    if (_noLocation) {
      final error = _locationError ?? LocationError.unavailable;
      final needsSettings = error == LocationError.deniedForever || error == LocationError.serviceDisabled;
      return _message(
        icon: Icons.location_off_rounded,
        title: error == LocationError.serviceDisabled ? s.locationOffTitle : s.needLocation,
        body: error == LocationError.serviceDisabled ? s.locationOffBody : null,
        action: GradientButton(
          label: needsSettings ? s.openLocationSettings : s.retry,
          icon: needsSettings ? Icons.settings_rounded : Icons.my_location_rounded,
          onPressed: () async {
            // Settings pages are reopened; we retry when the user returns.
            if (needsSettings) {
              await _location.openFor(error);
            } else {
              _search();
            }
          },
        ),
      );
    }
    if (_error != null) {
      return _message(
        icon: Icons.cloud_off_rounded,
        title: s.loadFailed,
        body: _error,
        action: GradientButton(label: s.retry, icon: Icons.refresh_rounded, onPressed: _search),
      );
    }
    if (!_loading && _places.isEmpty) {
      if (_filtering && _all.isNotEmpty) {
        return _message(
          icon: Icons.filter_alt_off_rounded,
          title: s.noFilterMatch,
          action: GradientButton(
            label: s.clearFilters,
            icon: Icons.close_rounded,
            onPressed: () => setState(() {
              _openOnly = false;
              _phoneOnly = false;
            }),
          ),
        );
      }
      return _message(icon: Icons.search_off_rounded, title: s.noResults, body: s.noResultsHint);
    }
    return null;
  }

  Widget _similarBanner(S s) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.orange.withValues(alpha: 0.4)),
        ),
        child: Row(children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.orange),
          const SizedBox(width: 10),
          Expanded(child: Text(s.noExactMatch(widget.query ?? ''), style: const TextStyle(height: 1.4))),
        ]),
      );

  Widget _listBody(S s) {
    if (_loading) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const ShimmerCard(),
      );
    }
    final msg = _stateMessage(s);
    if (msg != null) return msg;
    final showSimilar = !_exact;
    final items = [
      if (showSimilar) _similarBanner(s),
      for (final (i, p) in _places.indexed)
        AppearIn(index: i, child: PlaceCard(place: p, onTap: () => _openPlace(p))),
    ];
    return RefreshIndicator(
      onRefresh: _search,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => items[i],
      ),
    );
  }

  Widget _mapBody(S s) {
    final me = userLocation.value;
    final msg = _loading ? null : _stateMessage(s);
    return Stack(children: [
      AppMap(
        controller: _map,
        center: me ?? const LatLng(30.0444, 31.2357),
        onReady: () {
          _mapReady = true;
          _fitMap();
        },
        layers: [
          MarkerLayer(markers: [
            for (var i = _places.length - 1; i >= 0; i--)
              Marker(
                point: LatLng(_places[i].lat, _places[i].lng),
                width: i == _selected ? 48 : 36,
                height: i == _selected ? 48 : 36,
                child: PlacePin(
                  category: _places[i].category,
                  selected: i == _selected,
                  onTap: () {
                    _pages.animateToPage(i, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                    setState(() => _selected = i);
                  },
                ),
              ),
            if (me != null) Marker(point: me, width: 24, height: 24, child: const MyLocationDot()),
          ]),
        ],
      ),
      if (_loading) const Positioned(top: 16, left: 0, right: 0, child: Center(child: CircularProgressIndicator())),
      if (me != null)
        PositionedDirectional(
          end: 16,
          top: 16,
          child: FloatingActionButton.small(
            heroTag: 'me',
            tooltip: s.myLocation,
            backgroundColor: Colors.white,
            foregroundColor: AppColors.violet,
            onPressed: () {
              if (_mapReady) _map.move(me, 16);
            },
            child: const Icon(Icons.my_location_rounded),
          ),
        ),
      if (msg != null) Positioned.fill(child: ColoredBox(color: AppColors.background, child: msg)),
      if (!_loading && _places.isNotEmpty)
        Positioned(
          left: 0,
          right: 0,
          bottom: 24,
          height: 124,
          child: PageView.builder(
            controller: _pages,
            itemCount: _places.length,
            onPageChanged: _focusPlace,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: PlaceCard(place: _places[i], compact: true, onTap: () => _openPlace(_places[i])),
            ),
          ),
        ),
    ]);
  }
}

/// Pulsing blue dot for the user's position.
class MyLocationDot extends StatelessWidget {
  const MyLocationDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E88E5),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x661E88E5), blurRadius: 10, spreadRadius: 6)],
      ),
    );
  }
}
