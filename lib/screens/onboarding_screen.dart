import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../theme.dart';
import 'home_screen.dart';

/// Three welcome pages shown on first launch.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;

  void _finish() {
    AppServices.of(context).settings.markOnboardingSeen();
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, _, _) => const HomeScreen(),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = AppServices.of(context).settings;
    final pages = [
      _Page(
        colors: const [Color(0xFF800020), Color(0xFFC2185B)],
        icons: const [Icons.restaurant_rounded, Icons.local_mall_rounded, Icons.local_hospital_rounded, Icons.hotel_rounded],
        center: Icons.travel_explore_rounded,
        title: s.onb1Title,
        body: s.onb1Body,
      ),
      _Page(
        colors: const [Color(0xFF00897B), Color(0xFF00C853)],
        icons: const [Icons.near_me_rounded, Icons.schedule_rounded, Icons.call_rounded, Icons.favorite_rounded],
        center: Icons.location_on_rounded,
        title: s.onb2Title,
        body: s.onb2Body,
      ),
      _Page(
        colors: const [Color(0xFF3949AB), Color(0xFF7E57C2)],
        icons: const [Icons.turn_left_rounded, Icons.directions_walk_rounded, Icons.directions_car_rounded, Icons.flag_rounded],
        center: Icons.navigation_rounded,
        title: s.onb3Title,
        body: s.onb3Body,
      ),
    ];
    final last = _page == pages.length - 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(children: [
              TextButton.icon(
                onPressed: () => setState(settings.toggleLanguage),
                icon: const Icon(Icons.translate_rounded, size: 18),
                label: Text(s.languageButton),
              ),
              const Spacer(),
              if (!last) TextButton(onPressed: _finish, child: Text(s.skip)),
            ]),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _page = i),
              children: pages,
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < pages.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == _page ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _page ? AppColors.violet : AppColors.violet.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.actionGradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: softShadow(AppColors.pink),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: last
                        ? _finish
                        : () => _pages.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut),
                    child: Center(
                      child: Text(last ? s.getStarted : s.next,
                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.colors, required this.icons, required this.center, required this.title, required this.body});

  final List<Color> colors;
  final List<IconData> icons;
  final IconData center;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        SizedBox(
          width: 280,
          height: 280,
          child: Stack(alignment: Alignment.center, children: [
            Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(shape: BoxShape.circle, color: colors.first.withValues(alpha: 0.07)),
            ),
            Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(shape: BoxShape.circle, color: colors.first.withValues(alpha: 0.10)),
            ),
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 10))],
              ),
              child: Icon(center, color: Colors.white, size: 54),
            ),
            for (var i = 0; i < icons.length; i++)
              Align(
                alignment: const [Alignment(-0.85, -0.6), Alignment(0.85, -0.7), Alignment(-0.8, 0.75), Alignment(0.85, 0.65)][i],
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: softShadow(colors.first),
                  ),
                  child: Icon(icons[i], color: colors[i % 2], size: 24),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 36),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.25)),
        const SizedBox(height: 12),
        Text(body,
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.muted, height: 1.5)),
      ]),
    );
  }
}
