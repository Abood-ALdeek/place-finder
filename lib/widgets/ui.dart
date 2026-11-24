import 'package:material_ui/material_ui.dart';

import '../data/categories.dart';
import '../l10n/strings.dart';
import '../models/place.dart';
import '../theme.dart';
import 'category_icon.dart';
import 'motion.dart';

/// Square gradient icon + label, used in the category grid.
class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.category, required this.onTap});

  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return PressScale(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            IconBadge(category: category, size: 62),
            const SizedBox(height: 8),
            Text(
              category.label(s.ar),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}

/// A category icon as a framed tile: colour gradient, white inner border, a
/// thin outer ring in the category colour, and a soft light reflection on top.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.category, this.size = 62, this.lively = true});

  final Category? category;
  final double size;

  /// Moves now and then (pop, wiggle, heartbeat…) with a light sweep.
  final bool lively;

  @override
  Widget build(BuildContext context) {
    final color = category?.color ?? AppColors.violet;
    final hsl = HSLColor.fromColor(color);
    final light = hsl.withLightness((hsl.lightness + 0.28).clamp(0.0, 0.92)).toColor();
    final dark = hsl.withLightness((hsl.lightness - 0.18).clamp(0.08, 1.0)).toColor();
    final radius = size * 0.32;
    // Ring (colour gradient) → white gap → glossy tile.
    return Container(
      width: size + 8,
      height: size + 8,
      padding: const EdgeInsets.all(2.2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius + 4),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, color, dark],
          stops: const [0, 0.55, 1],
        ),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.30), blurRadius: 10, offset: const Offset(0, 5)),
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 2, offset: const Offset(0, 1)),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(2.4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(radius + 1.8)),
        child: Container(
          decoration: BoxDecoration(
            gradient: category?.gradient ?? AppColors.brandGradient,
            borderRadius: BorderRadius.circular(radius - 0.6),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius - 0.6),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Gloss on the top half and a soft shade along the bottom.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.32),
                        Colors.white.withValues(alpha: 0.0),
                        Colors.black.withValues(alpha: 0.0),
                        Colors.black.withValues(alpha: 0.12),
                      ],
                      stops: const [0, 0.48, 0.7, 1],
                    ),
                  ),
                ),
                // Thin inner highlight rim.
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius - 0.6),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1),
                  ),
                ),
                if (lively)
                  LivelyIcon(
                    seed: category?.id ?? 'x',
                    move: moveFor(category?.id),
                    shineRadius: radius,
                    child: Center(child: CategoryIcon(category, size: size * 0.46, animated: true)),
                  )
                else
                  Center(child: CategoryIcon(category, size: size * 0.46)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Large gradient card in the "Popular" row.
class PopularCard extends StatelessWidget {
  const PopularCard({super.key, required this.category, required this.onTap});

  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return PressScale(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 132,
          decoration: BoxDecoration(
            gradient: category.gradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: softShadow(category.color),
          ),
          child: Stack(
            children: [
              PositionedDirectional(end: -14, bottom: -14, child: CategoryIcon(category, size: 86, faded: true)),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.5),
                      ),
                      child: CategoryIcon(category, size: 24),
                    ),
                    const Spacer(),
                    Text(
                      category.label(s.ar),
                      maxLines: 2,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades and slides a list item in, a little later for each [index], so a
/// list of results arrives one card after another.
class AppearIn extends StatelessWidget {
  const AppearIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delay = (index.clamp(0, 8) * 0.07);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (delay * 1000).round()),
      curve: Interval(delay / (0.38 + delay), 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 24 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// Blue "24 hours" pill for places that never close.
class Badge24h extends StatelessWidget {
  const Badge24h({super.key});

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF1565C0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule_rounded, size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            S.of(context).open24h,
            style: const TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Open / probably open / probably closed / closed pill. Guesses (no real
/// hours) use a lighter, outlined style so they read as estimates.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final OpenStatus status;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final (label, color, guess) = switch (status) {
      OpenStatus.open => (s.open, AppColors.openGreen, false),
      OpenStatus.closed => (s.closed, AppColors.closedRed, false),
      OpenStatus.likelyOpen => (s.likelyOpen, AppColors.openGreen, true),
      OpenStatus.likelyClosed => (s.likelyClosed, AppColors.muted, true),
      OpenStatus.unknown => ('', AppColors.muted, true),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: guess ? Colors.transparent : color.withValues(alpha: 0.12),
        border: guess ? Border.all(color: color.withValues(alpha: 0.5)) : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontWeight: guess ? FontWeight.w600 : FontWeight.w700, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Green "Open" / red "Closed" pill.
class OpenBadge extends StatelessWidget {
  const OpenBadge({super.key, required this.open});

  final bool open;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final color = open ? AppColors.openGreen : AppColors.closedRed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            open ? s.open : s.closed,
            style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Colourful category picture: gradient, big faded icon and a crisp icon.
class CategoryArt extends StatelessWidget {
  const CategoryArt({super.key, required this.category, this.iconSize = 34});

  final Category? category;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: category?.gradient ?? AppColors.brandGradient),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.hardEdge,
        children: [
          PositionedDirectional(
            end: -iconSize * 0.5,
            bottom: -iconSize * 0.5,
            child: CategoryIcon(category, size: iconSize * 2.6, faded: true),
          ),
          Center(child: CategoryIcon(category, size: iconSize * 1.15)),
        ],
      ),
    );
  }
}

/// Map pin with the category colour and icon.
class PlacePin extends StatelessWidget {
  const PlacePin({super.key, required this.category, this.selected = false, this.onTap});

  final Category? category;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: category?.gradient ?? AppColors.brandGradient,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: selected ? 3.5 : 2.5),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: Center(child: CategoryIcon(category, size: selected ? 28 : 21)),
      ),
    );
  }
}

/// Result card: category picture, name, type, distance, address.
class PlaceCard extends StatelessWidget {
  const PlaceCard({
    super.key,
    required this.place,
    required this.onTap,
    this.compact = false,
    this.showDistance = true,
  });

  /// False when the distance is unknown (e.g. a favorite without GPS).
  final bool showDistance;

  final Place place;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final photo = compact ? 84.0 : 104.0;
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: softShadow()),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: photo,
                    height: photo,
                    child: CategoryArt(category: place.category, iconSize: compact ? 28 : 34),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        place.title(s.ar),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
                      ),
                      if (place.hasName && place.subtitle(s.ar).isNotEmpty)
                        Text(
                          place.subtitle(s.ar),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: place.category?.color ?? AppColors.muted,
                          ),
                        ),
                      if (!compact && place.address != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          place.address!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (showDistance)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.violet.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    place.roadSeconds != null ? Icons.directions_car_rounded : Icons.near_me_rounded,
                                    size: 13,
                                    color: AppColors.violet,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    s.reach(place),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.violet,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (place.phone != null) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.call_rounded, size: 15, color: AppColors.openGreen),
                          ],
                          if (place.isOpen24h) ...[
                            const SizedBox(width: 6),
                            const Badge24h(),
                          ] else if (place.openStatus != OpenStatus.unknown) ...[
                            const SizedBox(width: 6),
                            Flexible(child: StatusBadge(status: place.openStatus)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: AppColors.muted.withValues(alpha: 0.6)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pulsing grey placeholder shown while results load.
class ShimmerCard extends StatefulWidget {
  const ShimmerCard({super.key});

  @override
  State<ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<ShimmerCard> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(color: const Color(0xFFE9E5F5), borderRadius: BorderRadius.circular(8)),
    );
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_ctrl),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: Row(
          children: [
            bar(104, 104),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(160, 16),
                  const SizedBox(height: 10),
                  bar(100, 12),
                  const SizedBox(height: 10),
                  bar(120, 12),
                  const SizedBox(height: 10),
                  bar(80, 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Big pill button with the brand gradient.
class GradientButton extends StatelessWidget {
  const GradientButton({super.key, required this.label, required this.icon, required this.onPressed});

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.actionGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: softShadow(AppColors.pink),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round white action with icon and caption (Call, Website…).
class RoundAction extends StatelessWidget {
  const RoundAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.violet,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(18)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
