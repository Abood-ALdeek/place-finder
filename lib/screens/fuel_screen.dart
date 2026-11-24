import 'package:material_ui/material_ui.dart';

import '../data/categories.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../services/fuel_service.dart';
import '../services/location_service.dart';
import '../theme.dart';
import '../widgets/app_background.dart';
import '../widgets/ui.dart' show AppearIn;
import 'results_screen.dart';

/// Official fuel prices for the country the user is in right now, with the
/// change since the last price list and a fill-up cost calculator.
class FuelScreen extends StatefulWidget {
  const FuelScreen({super.key});

  @override
  State<FuelScreen> createState() => _FuelScreenState();
}

class _FuelScreenState extends State<FuelScreen> {
  CountryFuel? _fuel;
  bool _loading = true;
  String? _error;
  int _pick = 0;
  double _liters = 20;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = S.of(context);
    final services = AppServices.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    final here = userLocation.value ?? (await LocationService().locate()).point;
    // Without a location, fall back to the phone's region (then Jordan).
    String? code;
    if (here != null) code = await services.places.countryCode(here.latitude, here.longitude);
    code ??= WidgetsBinding.instance.platformDispatcher.locale.countryCode;
    code ??= 'JO';
    try {
      final fuel = await services.fuel.forCountry(code);
      if (!mounted) return;
      setState(() {
        _fuel = fuel;
        _loading = false;
        _error = fuel == null ? s.fuelNoCountry : null;
        // Start the calculator on the most common grade.
        _pick = 0;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = s.fuelFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final f = _fuel;
    return Scaffold(
      body: AppBackground(
        child: RefreshIndicator(
          color: AppColors.violet,
          onRefresh: _load,
          child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
            SliverToBoxAdapter(child: _Header(fuel: f)),
            if (_loading && f == null)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator(color: AppColors.violet)),
              )
            else if (_error != null || f == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.local_gas_station_rounded, size: 64, color: AppColors.violet.withValues(alpha: 0.4)),
                    const SizedBox(height: 12),
                    Text(_error ?? s.fuelFailed,
                        textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _load, child: Text(s.retry)),
                  ]),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                sliver: SliverList.list(children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4, bottom: 10),
                    child: Text(s.officialPrices,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppColors.ink)),
                  ),
                  for (var i = 0; i < f.prices.length; i++)
                    AppearIn(
                      index: i,
                      child: _PriceCard(
                        price: f.prices[i],
                        country: f.code,
                        currency: f.currency,
                        selected: i == _pick,
                        onTap: () => setState(() => _pick = i),
                      ),
                    ),
                  const SizedBox(height: 6),
                  AppearIn(
                    index: f.prices.length,
                    child: _Calculator(
                      price: f.prices[_pick.clamp(0, f.prices.length - 1)],
                      country: f.code,
                      currency: f.currency,
                      liters: _liters,
                      onLiters: (v) => setState(() => _liters = v),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ResultsScreen(category: categoryById('fuel'))),
                    ),
                    icon: const Icon(Icons.near_me_rounded),
                    label: Text(s.nearestFuelStation, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    [
                      if (f.updated != null) s.fuelUpdated(f.updated!.toLocal()),
                      s.fuelNote,
                      FuelService.attribution,
                    ].join('\n'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.6),
                  ),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Badge colour and short label for each grade ("90", "95", "D"…).
(Color, String) fuelBadge(FuelType t, String country) => switch (t) {
      FuelType.gasolineRegular => (const Color(0xFF2E7D32), country == 'JO' ? '90' : 'R'),
      FuelType.gasoline => (const Color(0xFF2E7D32), country == 'JO' ? '90' : 'G'),
      FuelType.gasolinePremium || FuelType.premium => (const Color(0xFFC62828), country == 'JO' ? '95' : 'P'),
      FuelType.gasolineSuper => (const Color(0xFFD4A24C), country == 'JO' ? '98' : 'S'),
      FuelType.diesel || FuelType.dieselRegular => (const Color(0xFF37474F), 'D'),
      FuelType.dieselPremium => (const Color(0xFF263238), 'D+'),
      FuelType.kerosene => (const Color(0xFF1565C0), 'K'),
      FuelType.lpg || FuelType.cng => (const Color(0xFF00838F), 'GAS'),
      FuelType.e85 => (const Color(0xFF558B2F), 'E85'),
    };

String _money(double v) {
  // Up to three decimals, without trailing zeros (1.080 → 1.08, 0.9 → 0.90).
  var t = v.toStringAsFixed(v < 100 ? 3 : 2);
  while (t.contains('.') && t.endsWith('0') && t.split('.').last.length > 2) {
    t = t.substring(0, t.length - 1);
  }
  return t;
}

class _Header extends StatelessWidget {
  const _Header({required this.fuel});
  final CountryFuel? fuel;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final f = fuel;
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const BackButton(color: Colors.white),
              Text(s.fuelPrices, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: Row(children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                  ),
                  child: f == null
                      ? const Icon(Icons.local_gas_station_rounded, color: Colors.white, size: 34)
                      : Text(f.flag, style: const TextStyle(fontSize: 34)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      f == null ? s.fuelPrices : s.countryName(f.code, f.name),
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                    ),
                    if (f != null)
                      Text(
                        '${s.currency(f.currency)} · ${s.perUnit(f.prices.first.unit)}',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w600),
                      ),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({
    required this.price,
    required this.country,
    required this.currency,
    required this.selected,
    required this.onTap,
  });

  final FuelPrice price;
  final String country;
  final String currency;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final (color, badge) = fuelBadge(price.type, country);
    final change = price.change;
    final up = change != null && change > 0.0005;
    final down = change != null && change < -0.0005;
    final changeColor = up ? AppColors.closedRed : (down ? AppColors.openGreen : AppColors.muted);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: selected ? color : color.withValues(alpha: 0.18), width: selected ? 2 : 1),
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 5))],
            ),
            child: Row(children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, Color.lerp(color, Colors.black, 0.25)!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: Text(
                  badge,
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: badge.length > 2 ? 13 : 20),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.fuelName(price.type.key, country),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.ink)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: changeColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(
                        up ? Icons.arrow_upward_rounded : (down ? Icons.arrow_downward_rounded : Icons.remove_rounded),
                        size: 14,
                        color: changeColor,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        up || down ? _money(change.abs()) : s.unchanged,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: changeColor),
                      ),
                    ]),
                  ),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(
                  _money(price.price),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: color == const Color(0xFFD4A24C) ? const Color(0xFFA87A1E) : color),
                ),
                Text('${s.currency(currency)} / ${s.perUnit(price.unit).split(' ').last}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Calculator extends StatelessWidget {
  const _Calculator({
    required this.price,
    required this.country,
    required this.currency,
    required this.liters,
    required this.onLiters,
  });

  final FuelPrice price;
  final String country;
  final String currency;
  final double liters;
  final ValueChanged<double> onLiters;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final (color, _) = fuelBadge(price.type, country);
    final total = price.price * liters;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.violet.withValues(alpha: 0.1)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.calculate_rounded, color: AppColors.violet),
          const SizedBox(width: 8),
          Expanded(
            child: Text('${s.fullTank} · ${s.fuelName(price.type.key, country)}',
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
          ),
        ]),
        Slider(
          value: liters,
          min: 5,
          max: 80,
          divisions: 15,
          activeColor: color,
          label: '${liters.round()}',
          onChanged: onLiters,
        ),
        Row(children: [
          Text('${liters.round()} ${s.liters}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted)),
          const Spacer(),
          Text(
            '${total.toStringAsFixed(2)} ${s.currency(currency)}',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: color == const Color(0xFFD4A24C) ? const Color(0xFFA87A1E) : color),
          ),
        ]),
      ]),
    );
  }
}
