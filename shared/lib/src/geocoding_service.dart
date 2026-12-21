import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class Place {
  final String name;
  final LatLng point;
  const Place(this.name, this.point);
}

/// Nominatim (OpenStreetMap). مجاني لكن بحدود استخدام (طلب واحد بالثانية تقريباً).
class GeocodingService {
  static const _h = {'User-Agent': 'ride_app/0.1 (contact: you@example.com)'};

  static String _short(String s) =>
      s.split(',').take(3).map((e) => e.trim()).join('، ');

  static Future<List<Place>> search(String q) async {
    if (q.trim().isEmpty) return [];
    final u = Uri.https('nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'limit': '6',
      'countrycodes': 'iq',
      'accept-language': 'ar',
      'q': q,
    });
    try {
      final r = await http.get(u, headers: _h);
      if (r.statusCode != 200) return [];
      return (jsonDecode(r.body) as List)
          .map((e) => Place(
                _short(e['display_name'] as String),
                LatLng(double.parse(e['lat']), double.parse(e['lon'])),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<String> reverse(LatLng p) async {
    final u = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'accept-language': 'ar',
      'lat': '${p.latitude}',
      'lon': '${p.longitude}',
    });
    try {
      final r = await http.get(u, headers: _h);
      if (r.statusCode != 200) return 'موقع على الخريطة';
      final n = (jsonDecode(r.body) as Map)['display_name'] as String?;
      return n == null ? 'موقع على الخريطة' : _short(n);
    } catch (_) {
      return 'موقع على الخريطة';
    }
  }
}
