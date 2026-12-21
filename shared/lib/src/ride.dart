import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

enum RideStatus { requested, accepted, arrived, onTrip, completed, cancelled }

extension RideStatusLabel on RideStatus {
  String get label => switch (this) {
        RideStatus.requested => 'جاري البحث عن سائق...',
        RideStatus.accepted => 'السائق في الطريق إليك',
        RideStatus.arrived => 'السائق وصل',
        RideStatus.onTrip => 'الرحلة جارية',
        RideStatus.completed => 'انتهت الرحلة',
        RideStatus.cancelled => 'أُلغيت الرحلة',
      };
}

LatLng fromGeo(GeoPoint g) => LatLng(g.latitude, g.longitude);
GeoPoint toGeo(LatLng l) => GeoPoint(l.latitude, l.longitude);

class Ride {
  final String id;
  final String passengerId;
  final String? driverId;
  final LatLng pickup;
  final LatLng dropoff;
  final String pickupName;
  final String dropoffName;
  final double distanceKm;
  final int fare;
  final RideStatus status;
  final LatLng? driverLocation;

  const Ride({
    required this.id,
    required this.passengerId,
    this.driverId,
    required this.pickup,
    required this.dropoff,
    required this.pickupName,
    required this.dropoffName,
    required this.distanceKm,
    required this.fare,
    required this.status,
    this.driverLocation,
  });

  factory Ride.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return Ride(
      id: d.id,
      passengerId: m['passengerId'] as String,
      driverId: m['driverId'] as String?,
      pickup: fromGeo(m['pickup'] as GeoPoint),
      dropoff: fromGeo(m['dropoff'] as GeoPoint),
      pickupName: (m['pickupName'] ?? '') as String,
      dropoffName: (m['dropoffName'] ?? '') as String,
      distanceKm: (m['distanceKm'] as num).toDouble(),
      fare: (m['fare'] as num).toInt(),
      status: RideStatus.values.byName(m['status'] as String),
      driverLocation: m['driverLocation'] == null
          ? null
          : fromGeo(m['driverLocation'] as GeoPoint),
    );
  }

  Map<String, dynamic> toMap() => {
        'passengerId': passengerId,
        'driverId': driverId,
        'pickup': toGeo(pickup),
        'dropoff': toGeo(dropoff),
        'pickupName': pickupName,
        'dropoffName': dropoffName,
        'distanceKm': distanceKm,
        'fare': fare,
        'status': status.name,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
