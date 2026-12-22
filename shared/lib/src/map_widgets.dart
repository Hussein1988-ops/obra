import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

const baghdad = LatLng(33.3152, 44.3661);
const samawah = LatLng(31.3317, 45.2937);

enum MapStyle { light, standard, satellite }

extension MapStyleX on MapStyle {
  String get label => switch (this) {
        MapStyle.light => 'خريطة واضحة',
        MapStyle.standard => 'خريطة عادية',
        MapStyle.satellite => 'قمر صناعي',
      };

  String get url => switch (this) {
        MapStyle.light =>
          'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
        MapStyle.standard => 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        MapStyle.satellite =>
          'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
      };

  List<String> get subdomains =>
      this == MapStyle.light ? const ['a', 'b', 'c', 'd'] : const <String>[];

  MapStyle get next => MapStyle.values[(index + 1) % MapStyle.values.length];
}

/// المكان الوحيد الذي يحدد مزود الخريطة. للنشر التجاري استبدل الروابط بمزود مدفوع
/// أو بسيرفر خرائط خاص بك.
TileLayer baseTiles([MapStyle style = MapStyle.light]) => TileLayer(
      urlTemplate: style.url,
      subdomains: style.subdomains,
      userAgentPackageName: 'com.obra.ride',
      retinaMode: style == MapStyle.light,
      maxNativeZoom: 19,
    );

/// حقوق الخريطة (مطلوبة من مزودي الخرائط).
Widget mapAttribution(MapStyle style) => SimpleAttributionWidget(
      source: Text(switch (style) {
        MapStyle.light => '© OpenStreetMap, © CARTO',
        MapStyle.standard => '© OpenStreetMap contributors',
        MapStyle.satellite => 'Esri, Maxar, Earthstar Geographics',
      }),
    );

/// يمنع تدوير الخريطة بالغلط، ويخلي التكبير والتحريك طبيعيين.
final mapInteraction =
    InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate);

Marker pin(LatLng p, IconData icon, Color color, {double size = 38}) => Marker(
      point: p,
      width: size,
      height: size,
      child: Icon(icon, color: color, size: size),
    );

Widget _dot(Color c, double size, {Color? halo}) => Container(
      width: size * 2.4,
      height: size * 2.4,
      decoration: BoxDecoration(
        color: (halo ?? c).withAlpha(50),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(blurRadius: 5, color: Color(0x55000000))],
          ),
        ),
      ),
    );

/// موقعي (نقطة زرقاء)
Marker meMarker(LatLng p) => Marker(
      point: p,
      width: 52,
      height: 52,
      child: _dot(const Color(0xFF2979FF), 20),
    );

/// نقطة الانطلاق (خضراء)
Marker pickupMarker(LatLng p) => Marker(
      point: p,
      width: 52,
      height: 52,
      child: _dot(const Color(0xFF2E7D32), 18),
    );

/// الوجهة (دبوس أحمر)
Marker destMarker(LatLng p) => Marker(
      point: p,
      width: 46,
      height: 54,
      alignment: Alignment.topCenter,
      child: const Icon(
        Icons.location_on,
        color: Color(0xFFE53935),
        size: 46,
        shadows: [Shadow(blurRadius: 8, color: Colors.black38)],
      ),
    );

/// السيارة
Marker carMarker(LatLng p) => Marker(
      point: p,
      width: 50,
      height: 50,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFEF6C00),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(blurRadius: 6, color: Color(0x66000000))],
        ),
        child: const Icon(Icons.local_taxi_rounded, color: Colors.white, size: 26),
      ),
    );

/// خط المسار بحدود بيضاء حتى يبين فوق أي خريطة.
Polyline routeLine(List<LatLng> points, Color color) => Polyline(
      points: points,
      strokeWidth: 6,
      color: color,
      borderStrokeWidth: 2.5,
      borderColor: Colors.white,
    );
