import 'dart:convert';

import 'package:http/http.dart' as http;

/// National fuel prices for 175 countries from OpenVan.camp (free, CC BY 4.0;
/// Jordan's figures come from the Ministry of Energy / pricing committee).
class FuelService {
  FuelService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _cacheFor = Duration(hours: 6);
  (DateTime, Map<String, CountryFuel>)? _cache;

  static const attribution = 'Data: OpenVan.camp (CC BY 4.0)';

  Future<Map<String, CountryFuel>> all() async {
    final c = _cache;
    if (c != null && DateTime.now().difference(c.$1) < _cacheFor) return c.$2;
    final res = await _client.get(Uri.https('openvan.camp', '/api/fuel/prices')).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw Exception('fuel HTTP ${res.statusCode}');
    final data = parse(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    _cache = (DateTime.now(), data);
    return data;
  }

  Future<CountryFuel?> forCountry(String code) async => (await all())[code.toUpperCase()];

  static Map<String, CountryFuel> parse(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? const {};
    final out = <String, CountryFuel>{};
    for (final e in data.entries) {
      final m = e.value as Map<String, dynamic>;
      if (m['is_excluded'] == true) continue;
      final prices = (m['prices'] as Map<String, dynamic>? ?? const {});
      final changes = (m['price_changes'] as Map<String, dynamic>? ?? const {});
      final units = (m['units'] as Map<String, dynamic>? ?? const {});
      final rows = <FuelPrice>[];
      final seen = <double>{};
      for (final type in FuelType.values) {
        final v = (prices[type.key] as num?)?.toDouble();
        if (v == null) continue;
        // "premium" usually repeats "gasoline_super"; show it once.
        if (type == FuelType.premium && seen.contains(v)) continue;
        seen.add(v);
        rows.add(FuelPrice(
          type,
          v,
          (changes[type.key] as num?)?.toDouble(),
          (units[type.unitKey] as String?) ?? (m['unit'] as String? ?? 'liter'),
        ));
      }
      if (rows.isEmpty) continue;
      out[e.key] = CountryFuel(
        code: e.key,
        name: m['country_name'] as String? ?? e.key,
        currency: m['local_currency'] as String? ?? m['currency'] as String? ?? '',
        prices: rows,
        updated: DateTime.tryParse(m['fetched_at'] as String? ?? ''),
      );
    }
    return out;
  }
}

enum FuelType {
  gasolineRegular('gasoline_regular', 'gasoline'),
  gasoline('gasoline', 'gasoline'),
  gasolinePremium('gasoline_premium', 'gasoline_premium'),
  gasolineSuper('gasoline_super', 'gasoline_super'),
  premium('premium', 'premium'),
  dieselRegular('diesel_regular', 'diesel'),
  diesel('diesel', 'diesel'),
  dieselPremium('diesel_premium', 'diesel'),
  kerosene('kerosene', 'kerosene'),
  lpg('lpg', 'lpg'),
  cng('cng', 'cng'),
  e85('e85', 'e85');

  const FuelType(this.key, this.unitKey);
  final String key;
  final String unitKey;

  bool get isDiesel => this == diesel || this == dieselRegular || this == dieselPremium;
  bool get isGas => this == lpg || this == cng;
}

class FuelPrice {
  const FuelPrice(this.type, this.price, this.change, this.unit);
  final FuelType type;
  final double price;

  /// Change since the previous price, in the same currency (null if unknown).
  final double? change;
  final String unit;
}

class CountryFuel {
  const CountryFuel({
    required this.code,
    required this.name,
    required this.currency,
    required this.prices,
    required this.updated,
  });

  final String code;
  final String name;
  final String currency;
  final List<FuelPrice> prices;
  final DateTime? updated;

  /// Flag emoji from the two-letter code ("JO" → 🇯🇴).
  String get flag => String.fromCharCodes(code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65));
}
