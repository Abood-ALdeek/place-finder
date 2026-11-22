/// Reads the common forms of OpenStreetMap `opening_hours`, e.g.
/// "24/7", "Mo-Fr 08:00-17:00; Sa 09:00-13:00", "Su off",
/// "08:00-12:00,16:00-23:30" or "Sa-Th 09:00-02:00" (past midnight).
/// Anything fancier (months, holidays, sunrise…) returns null = unknown.
library;

const _dayCodes = ['mo', 'tu', 'we', 'th', 'fr', 'sa', 'su'];

class _Rule {
  _Rule(this.days, this.ranges);
  final Set<int> days; // 0 = Monday
  final List<(int, int)> ranges; // minutes from midnight; end may be > 1440
}

List<_Rule>? _parse(String spec) {
  final text = spec.trim().toLowerCase();
  if (text.isEmpty) return null;
  if (text == '24/7') {
    return [_Rule({0, 1, 2, 3, 4, 5, 6}, [(0, 1440)])];
  }
  final rules = <_Rule>[];
  for (final raw in text.split(';')) {
    final part = raw.trim();
    if (part.isEmpty) continue;
    final m = RegExp(r'^((?:[a-z]{2}(?:-[a-z]{2})?)(?:\s*,\s*[a-z]{2}(?:-[a-z]{2})?)*)?\s*(.*)$').firstMatch(part);
    if (m == null) return null;
    final dayPart = m.group(1);
    final timePart = m.group(2)!.trim();

    final days = <int>{};
    if (dayPart == null) {
      days.addAll([0, 1, 2, 3, 4, 5, 6]);
    } else {
      for (final token in dayPart.split(',')) {
        final ends = token.trim().split('-');
        final a = _dayCodes.indexOf(ends.first);
        final b = _dayCodes.indexOf(ends.last);
        if (a < 0 || b < 0) return null; // "ph", "jan", …
        for (var d = a;; d = (d + 1) % 7) {
          days.add(d);
          if (d == b) break;
        }
      }
    }

    final ranges = <(int, int)>[];
    if (timePart == 'off' || timePart == 'closed') {
      // closed on these days
    } else if (timePart == '24/7' || timePart == '00:00-24:00') {
      ranges.add((0, 1440));
    } else {
      for (final r in timePart.split(',')) {
        final t = RegExp(r'^(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})$').firstMatch(r.trim());
        if (t == null) return null;
        final start = int.parse(t.group(1)!) * 60 + int.parse(t.group(2)!);
        var end = int.parse(t.group(3)!) * 60 + int.parse(t.group(4)!);
        if (end <= start) end += 1440; // runs past midnight
        ranges.add((start, end));
      }
    }
    rules.add(_Rule(days, ranges));
  }
  return rules.isEmpty ? null : rules;
}

/// The opening ranges that apply on [weekday] (0 = Monday); later rules win.
List<(int, int)> _rangesFor(List<_Rule> rules, int weekday) {
  List<(int, int)> result = const [];
  for (final r in rules) {
    if (r.days.contains(weekday)) result = r.ranges;
  }
  return result;
}

/// True/false when the hours can be read; null when unknown.
bool? isOpenAt(String spec, DateTime time) {
  final rules = _parse(spec);
  if (rules == null) return null;
  final today = time.weekday - 1;
  final minute = time.hour * 60 + time.minute;
  if (_rangesFor(rules, today).any((r) => minute >= r.$1 && minute < r.$2)) return true;
  // Still open from yesterday's late-night range?
  final yesterday = (today + 6) % 7;
  return _rangesFor(rules, yesterday).any((r) => r.$2 > 1440 && minute < r.$2 - 1440);
}

const _arDays = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Hours written for people, one line per rule, e.g.
/// "الإثنين – الجمعة: 08:00–17:00". Unreadable specs are returned as is.
List<String> describeHours(String spec, {required bool arabic}) {
  final text = spec.trim();
  if (text.toLowerCase() == '24/7') return [arabic ? 'مفتوح 24 ساعة طوال الأسبوع' : 'Open 24 hours, every day'];
  if (_parse(text) == null) return [text];
  final names = arabic ? _arDays : _enDays;
  return [
    for (final raw in text.split(';'))
      if (raw.trim().isNotEmpty)
        raw.trim().replaceAllMapped(RegExp(r'\b(Mo|Tu|We|Th|Fr|Sa|Su)\b', caseSensitive: false), (m) {
          return names[_dayCodes.indexOf(m.group(1)!.toLowerCase())];
        }).replaceAllMapped(RegExp(r'^([^\d]+?)\s+(?=\d|off|closed)', caseSensitive: false), (m) {
          return '${m.group(1)!.replaceAll('-', ' – ')}: ';
        }).replaceAll(RegExp(r'\boff\b|\bclosed\b', caseSensitive: false), arabic ? 'مغلق' : 'Closed'),
  ];
}
