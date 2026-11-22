import 'package:flutter_test/flutter_test.dart';
import 'package:place_finder/utils/opening_hours.dart';

// 2026-11-23 is a Monday.
DateTime at(int day, int h, [int m = 0]) => DateTime(2026, 11, 22 + day, h, m);

void main() {
  test('24/7 is always open', () {
    expect(isOpenAt('24/7', at(1, 3)), isTrue);
  });

  test('weekday ranges and closed days', () {
    const spec = 'Mo-Fr 08:00-17:00; Sa 09:00-13:00; Su off';
    expect(isOpenAt(spec, at(1, 9)), isTrue); // Monday 09:00
    expect(isOpenAt(spec, at(1, 18)), isFalse); // Monday 18:00
    expect(isOpenAt(spec, at(6, 10)), isTrue); // Saturday 10:00
    expect(isOpenAt(spec, at(6, 14)), isFalse);
    expect(isOpenAt(spec, at(7, 10)), isFalse); // Sunday
  });

  test('split shifts', () {
    const spec = '08:00-12:00,16:00-23:30';
    expect(isOpenAt(spec, at(3, 10)), isTrue);
    expect(isOpenAt(spec, at(3, 14)), isFalse);
    expect(isOpenAt(spec, at(3, 23)), isTrue);
  });

  test('open past midnight counts for the next morning', () {
    const spec = 'Sa-Th 09:00-02:00; Fr 14:00-02:00';
    expect(isOpenAt(spec, at(1, 1)), isTrue); // Monday 01:00, from Sunday night
    expect(isOpenAt(spec, at(5, 10)), isFalse); // Friday 10:00
    expect(isOpenAt(spec, at(6, 1)), isTrue); // Saturday 01:00, from Friday night
  });

  test('later rules override earlier ones', () {
    expect(isOpenAt('Mo-Su 08:00-22:00; Fr off', at(5, 12)), isFalse);
    expect(isOpenAt('Mo-Su 08:00-22:00; Fr off', at(4, 12)), isTrue);
  });

  test('unknown formats give no answer instead of a wrong one', () {
    expect(isOpenAt('Jan-Mar Mo 08:00-12:00', at(1, 9)), isNull);
    expect(isOpenAt('sunrise-sunset', at(1, 9)), isNull);
    expect(isOpenAt('', at(1, 9)), isNull);
  });

  test('hours are written in Arabic for people', () {
    expect(describeHours('Mo-Fr 08:00-17:00; Sa off', arabic: true),
        ['الإثنين – الجمعة: 08:00-17:00', 'السبت: مغلق']);
    expect(describeHours('24/7', arabic: true), ['مفتوح 24 ساعة طوال الأسبوع']);
  });
}
