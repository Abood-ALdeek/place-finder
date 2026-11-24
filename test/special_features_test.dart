import 'package:flutter_test/flutter_test.dart';
import 'package:place_finder/data/categories.dart';
import 'package:place_finder/models/place.dart';
import 'package:place_finder/services/nearest.dart';
import 'package:place_finder/services/prayer_service.dart';

Place p(String id, double distance, {String? hours}) =>
    Place(id: id, lat: 32, lng: 36, distance: distance, nameAr: id, openingHours: hours);

void main() {
  group('WhatsApp', () {
    test('Jordan mobiles in every common format', () {
      expect(whatsappDigits('+962 79 123 4567'), '962791234567');
      expect(whatsappDigits('00962781234567'), '962781234567');
      expect(whatsappDigits('0771234567'), '962771234567');
      expect(whatsappDigits('+962 7 8570 8099'), '962785708099');
    });

    test('landlines and junk get no WhatsApp button', () {
      expect(whatsappDigits('+962 5 393 6271'), isNull); // Zarqa landline
      expect(whatsappDigits('06 5555555'), isNull);
      expect(whatsappDigits(null), isNull);
      expect(whatsappDigits('call us'), isNull);
    });

    test('other Arab mobiles', () {
      expect(whatsappDigits('+966 50 123 4567'), '966501234567');
      expect(whatsappDigits('+20 100 123 4567'), '201001234567');
    });
  });

  test('shared locations are Google Maps links with the exact spot', () {
    expect(googleMapsPin(32.0728, 36.088),
        'https://www.google.com/maps/search/?api=1&query=32.072800,36.088000');
  });

  group('voice and word search', () {
    test('spoken requests are reduced to what is wanted', () {
      expect(cleanVoiceQuery('وين أقرب صيدلية؟'), 'صيدلية');
      expect(cleanVoiceQuery('where is the nearest pharmacy'), 'pharmacy');
      expect(cleanVoiceQuery('مطعم مندي'), 'مطعم مندي');
    });

    test('a single word opens its category', () {
      expect(categoryForWord('صيدلية')?.id, 'pharmacy');
      expect(categoryForWord('pharmacy')?.id, 'pharmacy');
      expect(categoryForWord('بنزين')?.id, 'fuel');
      expect(categoryForWord('مستشفى')?.id, 'hospital');
      expect(categoryForWord('سامح مول'), isNull); // a name, not a category
      expect(categoryForWord('شاحن')?.id, 'ev_charging');
      expect(categoryForWord('tesla')?.id, 'ev_charging');
      expect(categoryForTomTom(['electric_vehicle_station'])?.id, 'ev_charging');
    });
  });

  group('prayer and Qibla', () {
    test('Amman prayer times are in the right order and sensible', () {
      final day = PrayerService.forDay(31.95, 35.93, DateTime(2026, 11, 24));
      final order = PrayerSlot.values.map((s) => day[s]).toList();
      for (var i = 1; i < order.length; i++) {
        expect(order[i].isAfter(order[i - 1]), isTrue);
      }
      // Late November in Amman: Dhuhr ≈ 09:23 UTC (12:23 Jordan time, UTC+3
      // all year), Maghrib ≈ 14:33 UTC. Checked in UTC so any PC passes.
      expect(day[PrayerSlot.dhuhr].toUtc().hour, 9);
      expect(day[PrayerSlot.maghrib].toUtc().hour, 14);
    });

    test('after Isha the next prayer is tomorrow\'s Fajr', () {
      final (slot, time) = PrayerService.next(31.95, 35.93, DateTime(2026, 11, 24, 23, 30));
      expect(slot, PrayerSlot.fajr);
      expect(time.day, 25);
    });

    test('Qibla from Amman points south-south-east (about 158°)', () {
      expect(PrayerService.qibla(31.95, 35.93), closeTo(158, 3));
    });
  });

  group('nearest place', () {
    test('an open place a little further wins over a closed nearer one', () {
      final best = pickNearest([p('closed', 200, hours: 'Mo-Su 00:00-00:01'), p('open', 900, hours: '24/7')]);
      expect(best?.id, 'open');
    });

    test('hospitals and clinics are separate', () {
      final hospital = categoryById('hospital')!;
      final clinic = categoryById('clinic')!;
      expect(hospital.excludeWords, contains('عياده'));
      expect(clinic.excludeWords, contains('مستشفى'));
      expect(categoryForWord('عيادة')?.id, 'clinic');
      expect(categoryForWord('مستشفى')?.id, 'hospital');
      expect(categoryForTomTom(['doctor'])?.id, 'clinic');
    });

    test('a far open place does not beat a much nearer one', () {
      final best = pickNearest([p('near', 200), p('open far', 5000, hours: '24/7')]);
      expect(best?.id, 'near');
    });

    test('open-only picks an open place when there is one', () {
      final best = pickNearest([p('near', 200), p('open far', 5000, hours: '24/7')], openOnly: true);
      expect(best?.id, 'open far');
    });

    test('road time decides who is nearest, not the straight line', () {
      // A is closer as the crow flies but 9 minutes by road; B is 4 minutes.
      final a = p('A', 1000).withRoad(4500, 540);
      final b = p('B', 1600).withRoad(2000, 240);
      expect(pickNearest([a, b], preferOpen: false)?.id, 'B');
    });

    test('without road data the straight line still works', () {
      expect(pickNearest([p('far', 3000), p('near', 400)], preferOpen: false)?.id, 'near');
    });

    test('open-now guesses from usual hours when a place has none', () {
      Place of(String cat, {String? hours}) =>
          Place(id: cat, lat: 32, lng: 36, distance: 0, category: categoryById(cat), openingHours: hours);
      final tuesdayNoon = DateTime(2026, 11, 24, 12); // Tuesday
      final fridayNoon = DateTime(2026, 11, 27, 12); // Friday
      final threeAm = DateTime(2026, 11, 24, 3);
      expect(of('bank').statusAt(tuesdayNoon), OpenStatus.likelyOpen);
      expect(of('bank').statusAt(fridayNoon), OpenStatus.likelyClosed); // weekend
      expect(of('pharmacy').statusAt(threeAm), OpenStatus.likelyClosed);
      expect(of('hospital').statusAt(threeAm), OpenStatus.likelyOpen);
      expect(of('fuel').statusAt(threeAm), OpenStatus.likelyOpen);
      // Real hours always win over the guess.
      expect(of('pharmacy', hours: '24/7').statusAt(threeAm), OpenStatus.open);
      expect(of('bank', hours: 'Su-Th 08:30-15:00').statusAt(fridayNoon), OpenStatus.closed);
      // Kinds with no usual hours stay unknown.
      expect(of('banquet').statusAt(tuesdayNoon), OpenStatus.unknown);
    });

    test('24-hour places are recognised', () {
      expect(p('a', 1, hours: '24/7').isOpen24h, isTrue);
      expect(p('b', 1, hours: 'Mo-Su 00:00-24:00').isOpen24h, isTrue);
      expect(p('c', 1, hours: 'Mo-Fr 08:00-17:00').isOpen24h, isFalse);
    });
  });
}
