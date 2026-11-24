import 'package:flutter_test/flutter_test.dart';
import 'package:place_finder/l10n/strings.dart';
import 'package:place_finder/services/fuel_service.dart';
import 'package:place_finder/services/places_service.dart';
import 'package:place_finder/services/weather_service.dart';

void main() {
  group('fuel', () {
    final json = {
      'data': {
        'JO': {
          'country_name': 'Jordan',
          'currency': 'JOD',
          'local_currency': 'JOD',
          'unit': 'liter',
          'units': {'gasoline': 'liter'},
          'prices': {
            'gasoline_regular': null,
            'gasoline': 1.08,
            'gasoline_premium': 1.375,
            'gasoline_super': 1.46,
            'diesel': 0.9,
            'kerosene': 0.55,
            'premium': 1.46,
          },
          'price_changes': {'gasoline': 0.03, 'gasoline_premium': 0.015, 'diesel': 0},
          'fetched_at': '2026-11-21T18:42:18+03:00',
          'is_excluded': false,
        },
        'XX': {'is_excluded': true, 'prices': {'gasoline': 1.0}},
      },
    };

    test('parses a country and drops the repeated "premium" row', () {
      final all = FuelService.parse(json);
      expect(all.keys, ['JO']);
      final jo = all['JO']!;
      expect(jo.prices.map((p) => p.type), [
        FuelType.gasoline,
        FuelType.gasolinePremium,
        FuelType.gasolineSuper,
        FuelType.diesel,
        FuelType.kerosene,
      ]);
      expect(jo.prices.first.price, 1.08);
      expect(jo.prices.first.change, 0.03);
      expect(jo.currency, 'JOD');
      expect(jo.flag, '🇯🇴');
      expect(jo.updated, isNotNull);
    });

    test('Jordan grades are named by octane', () {
      const s = S(true);
      expect(s.fuelName('gasoline', 'JO'), 'بنزين أوكتان 90');
      expect(s.fuelName('gasoline_premium', 'JO'), 'بنزين أوكتان 95');
      expect(s.fuelName('gasoline_super', 'JO'), 'بنزين أوكتان 98');
      expect(s.fuelName('kerosene', 'JO'), 'كاز');
      expect(s.currency('JOD'), 'دينار');
      expect(const S(false).fuelName('gasoline', 'DE'), 'Gasoline');
    });
  });

  group('weather', () {
    final now = DateTime.now();
    String hour(int h) {
      final t = DateTime(now.year, now.month, now.day, now.hour).add(Duration(hours: h));
      return t.toIso8601String().substring(0, 16);
    }

    final json = {
      'current': {
        'temperature_2m': 17.6,
        'apparent_temperature': 15.2,
        'relative_humidity_2m': 48,
        'weather_code': 2,
        'wind_speed_10m': 14.4,
        'wind_direction_10m': 290,
        'is_day': 1,
        'precipitation': 0,
        'uv_index': 3.1,
      },
      'hourly': {
        'time': [for (var h = -3; h < 30; h++) hour(h)],
        'temperature_2m': [for (var h = -3; h < 30; h++) 10 + h * 0.5],
        'weather_code': [for (var h = -3; h < 30; h++) 0],
        'precipitation_probability': [for (var h = -3; h < 30; h++) 5],
        'is_day': [for (var h = -3; h < 30; h++) 1],
      },
      'daily': {
        'time': ['2026-11-24', '2026-11-25'],
        'weather_code': [2, 61],
        'temperature_2m_max': [19.0, 15.5],
        'temperature_2m_min': [9.0, 8.1],
        'precipitation_probability_max': [5, 70],
        'sunrise': ['2026-11-24T06:21', '2026-11-25T06:22'],
        'sunset': ['2026-11-24T16:32', '2026-11-25T16:32'],
        'uv_index_max': [3.9, 2.0],
      },
    };

    test('parses current, the next 24 hours from now, and days', () {
      final w = Weather.fromJson(json);
      expect(w.temp, 17.6);
      expect(w.humidity, 48);
      expect(w.hours.length, 24);
      expect(w.hours.first.time.hour, now.hour);
      expect(w.days.length, 2);
      expect(w.days[1].rainChance, 70);
      expect(w.days.first.sunset!.hour, 16);
    });

    test('weather words and sky kinds', () {
      const s = S(true);
      expect(s.weatherText(0), 'صافٍ');
      expect(s.weatherText(63), 'مطر');
      expect(s.windFrom(290), 'غربية');
      expect(skyFor(95), Sky.storm);
      expect(skyFor(81), Sky.rain);
      expect(s.weatherTip(code: 0, temp: 38, uv: 5, wind: 5), contains('حر'));
    });
  });

  group('city name', () {
    test('nearest city plus the neighbourhood, never a far governorate', () {
      expect(
        placeLabel(const [
          PopulatedPlace('المفرق', 'city', 30),
          PopulatedPlace('الزرقاء', 'city', 0.7),
          PopulatedPlace('حي رمزي', 'neighbourhood', 0.7),
          PopulatedPlace('قصر شبيب', 'unpopulated_locality', 0.1),
        ]),
        'الزرقاء · حي رمزي',
      );
    });

    test('a town or village when no city is near', () {
      expect(placeLabel(const [PopulatedPlace('الضليل', 'town', 1.2), PopulatedPlace('المفرق', 'city', 25)]), 'الضليل');
      expect(placeLabel(const [PopulatedPlace('السخنة', 'village', 0.4)]), 'السخنة');
      expect(placeLabel(const []), isNull);
    });
  });
}
