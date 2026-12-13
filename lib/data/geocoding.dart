import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Best-effort address → coordinates using Nominatim (OpenStreetMap).
///
/// No key required. It is one request per order and failures are silent: an
/// order must never fail because a geocoder was slow. If it returns null the
/// tracker falls back to the schematic map.
class Geocoding {
  const Geocoding._();

  static const String _userAgent = 'alsharq-app/2.0 (restaurant ordering app)';

  static Future<GeoPoint?> address(String address) async {
    final String query = address.trim();
    if (query.length < 4) return null;
    final Uri uri = Uri.https('nominatim.openstreetmap.org', '/search', <String, String>{
      'q': query,
      'format': 'jsonv2',
      'limit': '1',
      'accept-language': 'ar,en',
    });
    try {
      final http.Response response = await http
          .get(uri, headers: <String, String>{'User-Agent': _userAgent})
          .timeout(const Duration(seconds: 4));
      if (response.statusCode != 200) return null;
      final List<dynamic> results = jsonDecode(response.body) as List<dynamic>;
      if (results.isEmpty) return null;
      final Map<String, dynamic> first = results.first as Map<String, dynamic>;
      final double? lat = double.tryParse('${first['lat']}');
      final double? lon = double.tryParse('${first['lon']}');
      if (lat == null || lon == null) return null;
      return GeoPoint(lat, lon);
    } catch (_) {
      return null;
    }
  }
}
