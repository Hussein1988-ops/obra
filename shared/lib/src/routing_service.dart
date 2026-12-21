import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RouteInfo {
  final List<LatLng> points;
  final double distanceKm;
  final double durationMin;
  const RouteInfo(this.points, this.distanceKm, this.durationMin);
}

/// يستخدم OSRM العام للتجربة فقط. للإنتاج شغّل سيرفر OSRM خاص بك أو استخدم Google Directions.
class RoutingService {
  static Future<RouteInfo?> route(LatLng a, LatLng b) async {
    final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/${a.longitude},${a.latitude};${b.longitude},${b.latitude}?overview=full&geometries=geojson');
    try {
      final r = await http.get(url, headers: {'User-Agent': 'ride_app/0.1'});
      if (r.statusCode != 200) return null;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      if (j['code'] != 'Ok') return null;
      final rt = (j['routes'] as List).first as Map<String, dynamic>;
      final pts = ((rt['geometry'] as Map)['coordinates'] as List)
          .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList();
      return RouteInfo(
        pts,
        (rt['distance'] as num) / 1000,
        (rt['duration'] as num) / 60,
      );
    } catch (_) {
      return null;
    }
  }
}
