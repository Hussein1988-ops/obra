import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';
import 'fare.dart';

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
  final String rideType;
  final int passengers;
  final String note;
  final String passengerName;
  final String? driverName;
  final String? driverPhone;
  final String? carInfo;
  final String? driverPhoto;
  final String? driverWhatsapp;
  final int? rating;
  final String? ratingComment;
  final DateTime? createdAt;
  final DateTime? scheduledAt; // حجز موعد لاحق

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
    this.rideType = 'economy',
    this.passengers = 1,
    this.note = '',
    this.passengerName = '',
    this.driverName,
    this.driverPhone,
    this.carInfo,
    this.driverPhoto,
    this.driverWhatsapp,
    this.rating,
    this.ratingComment,
    this.createdAt,
    this.scheduledAt,
  });

  bool get isActive =>
      status == RideStatus.requested ||
      status == RideStatus.accepted ||
      status == RideStatus.arrived ||
      status == RideStatus.onTrip;
  bool get isFinished => !isActive;

  /// حجز مسبق لسه بعيد (أكثر من 20 دقيقة). يصير رحلة عادية قبل الموعد بـ 20 دقيقة.
  bool get isUpcoming =>
      isActive &&
      scheduledAt != null &&
      scheduledAt!.isAfter(DateTime.now().add(const Duration(minutes: 20)));
  RideType get type => rideTypeById(rideType);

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
      rideType: (m['rideType'] ?? 'economy') as String,
      passengers: ((m['passengers'] ?? 1) as num).toInt(),
      note: (m['note'] ?? '') as String,
      passengerName: (m['passengerName'] ?? '') as String,
      driverName: m['driverName'] as String?,
      driverPhone: m['driverPhone'] as String?,
      carInfo: m['carInfo'] as String?,
      driverPhoto: m['driverPhoto'] as String?,
      driverWhatsapp: m['driverWhatsapp'] as String?,
      rating: (m['rating'] as num?)?.toInt(),
      ratingComment: m['ratingComment'] as String?,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
      scheduledAt: (m['scheduledAt'] as Timestamp?)?.toDate(),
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
        'rideType': rideType,
        'passengers': passengers,
        'note': note,
        'passengerName': passengerName,
        'createdAt': FieldValue.serverTimestamp(),
        if (scheduledAt != null) 'scheduledAt': Timestamp.fromDate(scheduledAt!),
      };
}
