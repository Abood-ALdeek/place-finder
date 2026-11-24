import 'dart:convert';

import 'package:http/http.dart' as http;

/// Weather from Open-Meteo (free, no key; accurate national weather models)
/// for the exact GPS point.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _cacheFor = Duration(minutes: 10);
  final _cache = <String, (DateTime, Weather)>{};

  Future<Weather> forecast(double lat, double lng) async {
    final key = '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';
    final hit = _cache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < _cacheFor) return hit.$2;

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$lat',
      'longitude': '$lng',
      'current': 'temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,'
          'wind_speed_10m,wind_direction_10m,is_day,precipitation,uv_index',
      'hourly': 'temperature_2m,weather_code,precipitation_probability,is_day',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,'
          'sunrise,sunset,uv_index_max',
      'timezone': 'auto',
      'forecast_days': '7',
      'wind_speed_unit': 'kmh',
    });
    final res = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('weather HTTP ${res.statusCode}');
    final w = Weather.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    _cache[key] = (DateTime.now(), w);
    return w;
  }
}

class HourWeather {
  const HourWeather(this.time, this.temp, this.code, this.rainChance, this.isDay);
  final DateTime time;
  final double temp;
  final int code;
  final int rainChance;
  final bool isDay;
}

class DayWeather {
  const DayWeather(this.date, this.code, this.min, this.max, this.rainChance, this.sunrise, this.sunset, this.uvMax);
  final DateTime date;
  final int code;
  final double min;
  final double max;
  final int rainChance;
  final DateTime? sunrise;
  final DateTime? sunset;
  final double uvMax;
}

class Weather {
  const Weather({
    required this.temp,
    required this.feelsLike,
    required this.humidity,
    required this.code,
    required this.windKmh,
    required this.windDir,
    required this.isDay,
    required this.precipitation,
    required this.uv,
    required this.hours,
    required this.days,
    required this.fetched,
  });

  final double temp;
  final double feelsLike;
  final int humidity;
  final int code;
  final double windKmh;
  final double windDir;
  final bool isDay;
  final double precipitation;
  final double uv;

  /// The next 24 hours, starting with the current hour.
  final List<HourWeather> hours;
  final List<DayWeather> days;
  final DateTime fetched;

  factory Weather.fromJson(Map<String, dynamic> j) {
    final c = j['current'] as Map<String, dynamic>;
    double d(Object? v) => (v as num?)?.toDouble() ?? 0;
    int i(Object? v) => (v as num?)?.round() ?? 0;

    final h = j['hourly'] as Map<String, dynamic>;
    final hTimes = (h['time'] as List).cast<String>().map(DateTime.parse).toList();
    final now = DateTime.now();
    final start = hTimes.indexWhere((t) => t.isAfter(now.subtract(const Duration(hours: 1))));
    final hours = <HourWeather>[
      for (var k = start < 0 ? 0 : start; k < hTimes.length && k < (start < 0 ? 0 : start) + 24; k++)
        HourWeather(
          hTimes[k],
          d((h['temperature_2m'] as List)[k]),
          i((h['weather_code'] as List)[k]),
          i((h['precipitation_probability'] as List)[k]),
          i((h['is_day'] as List)[k]) == 1,
        ),
    ];

    final dl = j['daily'] as Map<String, dynamic>;
    final dTimes = (dl['time'] as List).cast<String>();
    DateTime? t(List? l, int k) => l == null || l[k] == null ? null : DateTime.parse(l[k] as String);
    final days = <DayWeather>[
      for (var k = 0; k < dTimes.length; k++)
        DayWeather(
          DateTime.parse(dTimes[k]),
          i((dl['weather_code'] as List)[k]),
          d((dl['temperature_2m_min'] as List)[k]),
          d((dl['temperature_2m_max'] as List)[k]),
          i((dl['precipitation_probability_max'] as List)[k]),
          t(dl['sunrise'] as List?, k),
          t(dl['sunset'] as List?, k),
          d((dl['uv_index_max'] as List?)?[k]),
        ),
    ];

    return Weather(
      temp: d(c['temperature_2m']),
      feelsLike: d(c['apparent_temperature']),
      humidity: i(c['relative_humidity_2m']),
      code: i(c['weather_code']),
      windKmh: d(c['wind_speed_10m']),
      windDir: d(c['wind_direction_10m']),
      isDay: i(c['is_day']) == 1,
      precipitation: d(c['precipitation']),
      uv: d(c['uv_index']),
      hours: hours,
      days: days,
      fetched: DateTime.now(),
    );
  }
}

/// Kinds of sky, from WMO weather codes.
enum Sky { clear, partly, cloudy, fog, drizzle, rain, snow, storm }

Sky skyFor(int code) => switch (code) {
      0 => Sky.clear,
      1 || 2 => Sky.partly,
      3 => Sky.cloudy,
      45 || 48 => Sky.fog,
      51 || 53 || 55 || 56 || 57 => Sky.drizzle,
      61 || 63 || 65 || 66 || 67 || 80 || 81 || 82 => Sky.rain,
      71 || 73 || 75 || 77 || 85 || 86 => Sky.snow,
      95 || 96 || 99 => Sky.storm,
      _ => Sky.cloudy,
    };
