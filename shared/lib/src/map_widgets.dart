import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

const baghdad = LatLng(33.3152, 44.3661);

/// المكان الوحيد الذي يحدد مزود الخريطة. لتبديل المزود غيّر الرابط هنا فقط
/// (مثلاً MapTiler أو Mapbox)، أو استبدل FlutterMap كله بـ google_maps_flutter.
TileLayer baseTiles() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.ride',
    );

Marker pin(LatLng p, IconData icon, Color color, {double size = 38}) => Marker(
      point: p,
      width: size,
      height: size,
      child: Icon(icon, color: color, size: size),
    );
