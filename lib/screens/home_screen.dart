import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../data/categories.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../services/location_service.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import '../widgets/app_background.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_menu.dart';
import '../widgets/category_icon.dart';
import '../widgets/location_prompt.dart';
import '../widgets/ui.dart';
import '../services/nearest.dart';
import '../services/places_service.dart' show PlacesApiException;
import '../services/prayer_service.dart';
import 'emergency_screen.dart';
import 'prayer_screen.dart';
import 'place_screen.dart';
import 'results_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _location = LocationService();
  bool _locating = true;
  bool _promptedOnce = false;
  Timer? _clock;
  LocationError? _locationError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchFocus.addListener(() => setState(() {}));
    // Keeps the "next prayer in …" card current.
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    // The splash screen usually found the position already; don't ask twice.
    if (userLocation.value != null) {
      _locating = false;
    } else {
      _locate(promptIfMissing: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Coming back from the settings page: try again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _locationError != null && !_locating) _locate();
  }

  Future<void> _locate({bool promptIfMissing = false}) async {
    setState(() => _locating = true);
    final r = await _location.locate();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _locationError = r.error;
    });
    final error = r.error;
    if (error != null && promptIfMissing && !_promptedOnce) {
      _promptedOnce = true;
      _askForLocation(error);
    }
  }

  Future<void> _askForLocation(LocationError error) async {
    final again = await showLocationPrompt(context, error);
    if (again && mounted && error != LocationError.serviceDisabled && error != LocationError.deniedForever) {
      _locate();
    }
  }

  void _openCategory(Category c) {
    _searchFocus.unfocus();
    Navigator.push(context, MaterialPageRoute(builder: (_) => ResultsScreen(category: c)));
  }

  void _openQuery(String text) {
    final q = text.trim();
    if (q.isEmpty) return;
    AppServices.of(context).settings.addRecentSearch(q);
    final exact = exactCategory(q) ?? categoryForWord(q);
    if (exact != null) return _openCategory(exact);
    _searchFocus.unfocus();
    Navigator.push(context, MaterialPageRoute(builder: (_) => ResultsScreen(query: q)));
  }

  @override
  Widget build(BuildContext context) {
    // The very first frame can have zero width; grids can't lay out then.
    if (MediaQuery.sizeOf(context).width == 0) return const SizedBox.shrink();
    final s = S.of(context);
    final hasKey = AppServices.of(context).config.hasKey;
    final typed = _search.text.trim();
    final suggesting = typed.isNotEmpty;
    final popular = popularCategoryIds.map(categoryById).whereType<Category>().toList();

    return Scaffold(
      drawer: const AppMenu(),
      body: AppBackground(
        child: GestureDetector(
          onTap: () => _searchFocus.unfocus(),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _header(s)),
              if (!hasKey) SliverToBoxAdapter(child: _keyMissingCard(s)),
              if (suggesting)
                ..._suggestions(s, typed)
              else if (_searchFocus.hasFocus && AppServices.of(context).settings.recentSearches.isNotEmpty)
                ..._recent(s)
              else ...[
                _sectionTitle(s.nearestNow),
                SliverToBoxAdapter(child: _nearestRow(s)),
                SliverToBoxAdapter(child: _quickCards(s)),
                _sectionTitle(s.popular),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 150,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      itemCount: popular.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => PopularCard(category: popular[i], onTap: () => _openCategory(popular[i])),
                    ),
                  ),
                ),
                for (final section in Section.values) ...[
                  _sectionTitle(section.label(s.ar)),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    sliver: SliverGrid.builder(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 96,
                        mainAxisExtent: 118,
                        crossAxisSpacing: 4,
                        mainAxisSpacing: 4,
                      ),
                      itemCount: categoriesIn(section).length,
                      itemBuilder: (_, i) {
                        final c = categoriesIn(section)[i];
                        return CategoryTile(category: c, onTap: () => _openCategory(c));
                      },
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(S s) {
    final locationText = _locating
        ? s.locating
        : _locationError != null
        ? s.noLocation
        : s.nearYou;
    Widget roundButton({
      required IconData icon,
      required String tooltip,
      required VoidCallback onTap,
      Color color = const Color(0x33FFFFFF),
      bool glow = false,
    }) => Tooltip(
      message: tooltip,
      child: Material(
        color: color,
        shape: const CircleBorder(side: BorderSide(color: Color(0x55FFFFFF), width: 1.2)),
        elevation: glow ? 4 : 0,
        shadowColor: color,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(dimension: 42, child: Icon(icon, color: Colors.white, size: 22)),
        ),
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: Stack(
        children: [
          // Soft light shapes for depth.
          PositionedDirectional(
            end: -60,
            top: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.07)),
            ),
          ),
          PositionedDirectional(
            start: -50,
            bottom: 40,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.05)),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Menu on one side; emergency and language on the other.
                  Row(
                    children: [
                      Builder(
                        builder: (context) => roundButton(
                          icon: Icons.menu_rounded,
                          tooltip: s.menu,
                          onTap: () => Scaffold.of(context).openDrawer(),
                        ),
                      ),
                      const Spacer(),
                      PulseRings(
                        color: const Color(0xFFFF8A80),
                        child: roundButton(
                          icon: Icons.emergency_rounded,
                          tooltip: s.emergency,
                          color: const Color(0xFFE53935),
                          glow: true,
                          onTap: () =>
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const EmergencyScreen())),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Material(
                        color: const Color(0x33FFFFFF),
                        shape: const StadiumBorder(side: BorderSide(color: Color(0x55FFFFFF), width: 1.2)),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: AppServices.of(context).settings.toggleLanguage,
                          child: SizedBox(
                            height: 42,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.translate_rounded, color: Colors.white, size: 18),
                                  const SizedBox(width: 6),
                                  Text(
                                    s.languageButton,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Logo and name.
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
                        ),
                        child: const AppLogo(size: 46),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.appTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              s.tagline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    s.greeting,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _locationError != null ? () => _askForLocation(_locationError!) : null,
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_rounded, color: Colors.white, size: 18),
                        const SizedBox(width: 4),
                        Text(locationText, style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 20, offset: Offset(0, 8))],
                    ),
                    child: TextField(
                      controller: _search,
                      focusNode: _searchFocus,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: _openQuery,
                      decoration: InputDecoration(
                        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.violet),
                        suffixIcon: _search.text.isNotEmpty && !_listening
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => setState(_search.clear),
                              )
                            : IconButton(
                                tooltip: s.voiceSearch,
                                onPressed: _voiceSearch,
                                icon: AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: _listening ? const Color(0xFFE53935) : Colors.transparent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                                    color: _listening ? Colors.white : AppColors.violet,
                                  ),
                                ),
                              ),
                        hintText: _listening ? s.listening : s.searchHint,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink),
      ),
    ),
  );

  List<Widget> _suggestions(S s, String typed) {
    final matches = searchCategories(typed).take(8).toList();
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        sliver: SliverList.list(
          children: [
            _suggestionTile(
              icon: const Icon(Icons.search_rounded, color: Colors.white, size: 22),
              gradient: AppColors.brandGradient,
              title: s.searchFor(typed),
              onTap: () => _openQuery(typed),
            ),
            for (final c in matches)
              _suggestionTile(
                icon: CategoryIcon(c, size: 24),
                gradient: c.gradient,
                title: c.label(s.ar),
                onTap: () => _openCategory(c),
              ),
          ],
        ),
      ),
    ];
  }

  String? _findingNearest;

  final _speech = SpeechToText();
  bool _listening = false;

  /// Voice search: listens in the app language, shows the words as they
  /// come, then searches ("وين أقرب صيدلية" opens Pharmacies).
  Future<void> _voiceSearch() async {
    final s = S.of(context);
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final ok = await _speech.initialize(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') && mounted) setState(() => _listening = false);
      },
      onError: (_) {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.voiceUnavailable)));
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (r) {
        if (!mounted) return;
        setState(() => _search.text = r.recognizedWords);
        if (r.finalResult && r.recognizedWords.trim().isNotEmpty) {
          setState(() => _listening = false);
          _openQuery(cleanVoiceQuery(r.recognizedWords));
        }
      },
      listenOptions: SpeechListenOptions(
        localeId: s.ar ? 'ar_JO' : 'en_US',
        listenFor: const Duration(seconds: 12),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
      ),
    );
  }

  /// Finds the nearest place of [c] (preferring one that is open now) and
  /// opens it straight away.
  Future<void> _openNearest(Category c) async {
    if (_findingNearest != null) return;
    final here = userLocation.value;
    if (here == null) {
      _askForLocation(_locationError ?? LocationError.unavailable);
      return;
    }
    final s = S.of(context);
    final services = AppServices.of(context);
    setState(() => _findingNearest = c.id);
    try {
      final best = await findNearest(services.places, c, here, arabic: s.ar);
      if (!mounted) return;
      if (best == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.noneNearby(c.label(s.ar)))));
        return;
      }
      await Navigator.push(context, MaterialPageRoute(builder: (_) => PlaceScreen(place: best)));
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
      if (mounted) setState(() => _findingNearest = null);
    }
  }

  Widget _nearestRow(S s) {
    const ids = ['pharmacy', 'hospital', 'fuel', 'atm'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: softShadow(),
        ),
        // Top-aligned with a fixed two-line label area, so every circle sits
        // on the same line even when a label wraps.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final id in ids)
              Expanded(
                child: Builder(
                  builder: (context) {
                    final c = categoryById(id)!;
                    final busy = _findingNearest == id;
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _openNearest(c),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: c.color.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                                border: Border.all(color: c.color.withValues(alpha: 0.45), width: 2),
                              ),
                              child: Center(
                                child: busy
                                    ? SizedBox.square(
                                        dimension: 22,
                                        child: CircularProgressIndicator(strokeWidth: 2.5, color: c.color),
                                      )
                                    : CategoryIcon(c, size: 24, color: c.color),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 30,
                              child: Text(
                                s.nearestOf(c.id),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                  height: 1.25,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Next prayer (with time left) and "pharmacies open now".
  Widget _quickCards(S s) {
    final here = userLocation.value;
    String prayerText = s.prayerTimes;
    if (here != null) {
      final (slot, time) = PrayerService.next(here.latitude, here.longitude, DateTime.now());
      prayerText = s.nextPrayerShort(s.prayerName(slot), time.difference(DateTime.now()));
    }
    Widget card({
      required List<Color> colors,
      required Widget icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) => Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 118,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.2),
            boxShadow: softShadow(colors.last),
          ),
          // Icon on top, full-width text below: nothing gets cut off.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.2),
                    ),
                    child: icon,
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white.withValues(alpha: 0.8)),
                ],
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          card(
            colors: const [Color(0xFF004D40), Color(0xFF00897B)],
            icon: const Icon(Icons.mosque_rounded, color: Colors.white, size: 22),
            title: s.prayerTimes,
            subtitle: prayerText,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrayerScreen())),
          ),
          const SizedBox(width: 12),
          card(
            colors: const [Color(0xFF00A152), Color(0xFF00C853)],
            icon: CategoryIcon(categoryById('pharmacy'), size: 22),
            title: s.openPharmacies,
            subtitle: s.openPharmaciesHint,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ResultsScreen(category: categoryById('pharmacy'), openNowOnly: true)),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _recent(S s) {
    final settings = AppServices.of(context).settings;
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 12, 4),
          child: Row(
            children: [
              const Icon(Icons.history_rounded, color: AppColors.muted, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.recentSearches,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
                ),
              ),
              TextButton(onPressed: () => setState(settings.clearRecentSearches), child: Text(s.clear)),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        sliver: SliverToBoxAdapter(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final q in settings.recentSearches)
                ActionChip(
                  avatar: const Icon(Icons.north_west_rounded, size: 16, color: AppColors.violet),
                  label: Text(q),
                  backgroundColor: Colors.white,
                  onPressed: () {
                    _search.text = q;
                    _openQuery(q);
                  },
                ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _suggestionTile({
    required Widget icon,
    required Gradient gradient,
    required String title,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Center(child: icon),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    ),
  );

  Widget _keyMissingCard(S s) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.key_rounded, color: AppColors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.keyMissingTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(s.keyMissingBody, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
