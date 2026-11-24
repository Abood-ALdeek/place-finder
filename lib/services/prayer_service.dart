import 'package:adhan/adhan.dart';

/// One of the daily times shown in the app.
enum PrayerSlot { fajr, sunrise, dhuhr, asr, maghrib, isha }

class DayPrayers {
  const DayPrayers(this.times);
  final Map<PrayerSlot, DateTime> times;

  DateTime operator [](PrayerSlot s) => times[s]!;
}

/// Prayer times and Qibla, calculated on the phone (works offline).
///
/// Uses Fajr 18° / Isha 18° and the Shafi Asr, as the Jordanian Ministry of
/// Awqaf does; results can differ from the official timetable by a minute or
/// two.
class PrayerService {
  static CalculationParameters get _params {
    final p = CalculationMethod.other.getParameters()
      ..fajrAngle = 18
      ..ishaAngle = 18
      ..madhab = Madhab.shafi;
    return p;
  }

  static DayPrayers forDay(double lat, double lng, DateTime day) {
    final t = PrayerTimes(Coordinates(lat, lng), DateComponents.from(day), _params);
    return DayPrayers({
      PrayerSlot.fajr: t.fajr,
      PrayerSlot.sunrise: t.sunrise,
      PrayerSlot.dhuhr: t.dhuhr,
      PrayerSlot.asr: t.asr,
      PrayerSlot.maghrib: t.maghrib,
      PrayerSlot.isha: t.isha,
    });
  }

  /// The next prayer (sunrise is not a prayer) after [now], looking into
  /// tomorrow after Isha.
  static (PrayerSlot, DateTime) next(double lat, double lng, DateTime now) {
    final today = forDay(lat, lng, now);
    for (final s in const [PrayerSlot.fajr, PrayerSlot.dhuhr, PrayerSlot.asr, PrayerSlot.maghrib, PrayerSlot.isha]) {
      if (today[s].isAfter(now)) return (s, today[s]);
    }
    final tomorrow = forDay(lat, lng, now.add(const Duration(days: 1)));
    return (PrayerSlot.fajr, tomorrow[PrayerSlot.fajr]);
  }

  /// Compass bearing to the Kaaba, in degrees clockwise from north.
  static double qibla(double lat, double lng) => Qibla(Coordinates(lat, lng)).direction;
}
