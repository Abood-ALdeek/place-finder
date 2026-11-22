import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/place.dart';

/// User choices and saved data (language, distance, favorites, recent
/// searches), kept on the phone.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs, {required String initialLanguage})
      : _language = initialLanguage,
        _radiusKm = _prefs.getInt(_radiusKey) ?? 3,
        _recent = _prefs.getStringList(_recentKey) ?? [],
        _favorites = _loadFavorites(_prefs);

  static const _langKey = 'language';
  static const _radiusKey = 'radius_km';
  static const _recentKey = 'recent_searches';
  static const _favoritesKey = 'favorites';
  static const _onboardingKey = 'seen_onboarding';
  static const radiusOptions = [1, 3, 5, 10, 25];
  static const maxRecent = 8;

  final SharedPreferences _prefs;
  String _language;
  int _radiusKm;
  final List<String> _recent;
  final List<Map<String, dynamic>> _favorites;

  Locale get locale => Locale(_language);
  bool get arabic => _language == 'ar';
  int get radiusKm => _radiusKm;
  List<String> get recentSearches => List.unmodifiable(_recent);

  /// Welcome screens are shown only on the very first launch.
  bool get seenOnboarding => _prefs.getBool(_onboardingKey) ?? false;
  void markOnboardingSeen() => _prefs.setBool(_onboardingKey, true);

  void setLanguage(String code) {
    if (code == _language) return;
    _language = code;
    _prefs.setString(_langKey, code);
    notifyListeners();
  }

  void toggleLanguage() => setLanguage(arabic ? 'en' : 'ar');

  void setRadius(int km) {
    if (km == _radiusKm) return;
    _radiusKm = km;
    _prefs.setInt(_radiusKey, km);
    notifyListeners();
  }

  // Recent searches -------------------------------------------------------

  void addRecentSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    _recent
      ..removeWhere((r) => r == q)
      ..insert(0, q);
    if (_recent.length > maxRecent) _recent.removeRange(maxRecent, _recent.length);
    _prefs.setStringList(_recentKey, _recent);
    notifyListeners();
  }

  void clearRecentSearches() {
    _recent.clear();
    _prefs.remove(_recentKey);
    notifyListeners();
  }

  // Favorites ---------------------------------------------------------------

  static List<Map<String, dynamic>> _loadFavorites(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_favoritesKey);
      if (raw == null) return [];
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  bool isFavorite(String id) => _favorites.any((f) => f['id'] == id);

  /// Saved places, newest first, with distances from ([lat], [lng]).
  List<Place> favorites({double? lat, double? lng}) => [
        for (final f in _favorites) Place.fromJson(f, fromLat: lat, fromLng: lng),
      ];

  void toggleFavorite(Place p) {
    if (isFavorite(p.id)) {
      _favorites.removeWhere((f) => f['id'] == p.id);
    } else {
      _favorites.insert(0, p.toJson());
    }
    _prefs.setString(_favoritesKey, jsonEncode(_favorites));
    notifyListeners();
  }

  static String? savedLanguage(SharedPreferences prefs) => prefs.getString(_langKey);
}
