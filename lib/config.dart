import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Settings read from keys.json (bundled as an asset, never committed).
class AppConfig {
  const AppConfig({required this.geoapifyKey, this.tomtomKey = ''});

  final String geoapifyKey;

  /// Optional: adds TomTom's business listings (more places, phone numbers).
  final String tomtomKey;

  bool get hasKey => geoapifyKey.trim().isNotEmpty;

  static Future<AppConfig> load() async {
    try {
      final raw = await rootBundle.loadString('keys.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return AppConfig(
        geoapifyKey: (json['GEOAPIFY_API_KEY'] as String? ?? '').trim(),
        tomtomKey: (json['TOMTOM_API_KEY'] as String? ?? '').trim(),
      );
    } catch (_) {
      return const AppConfig(geoapifyKey: '');
    }
  }
}
