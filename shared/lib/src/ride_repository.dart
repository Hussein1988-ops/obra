import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';
import 'ride.dart';

class RideRepository {
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _rides => _db.collection('rides');

  /// ينشئ الرحلة، ورقم هاتف الراكب يتخزن بمكان خاص ما يشوفه إلا السائق اللي يقبل الطلب.
  Future<String> create(Ride r, {required String phone}) async {
    final ref = _rides.doc();
    final batch = _db.batch();
    batch.set(ref, r.toMap());
    batch.set(ref.collection('contact').doc('info'), {'passengerPhone': phone});
    await batch.commit();
    return ref.id;
  }

  Future<String?> passengerPhone(String rideId) async {
    final d = await _rides.doc(rideId).collection('contact').doc('info').get();
    return d.data()?['passengerPhone'] as String?;
  }

  Stream<Ride> watch(String id) =>
      _rides.doc(id).snapshots().where((s) => s.exists).map(Ride.fromDoc);

  Stream<List<Ride>> watchRequests() => _rides
      .where('status', isEqualTo: 'requested')
      .snapshots()
      .map((s) => s.docs.map(Ride.fromDoc).toList());

  Stream<List<Ride>> watchPassengerRides(String uid) =>
      _rides.where('passengerId', isEqualTo: uid).snapshots().map(_sorted);

  Stream<List<Ride>> watchDriverRides(String uid) =>
      _rides.where('driverId', isEqualTo: uid).snapshots().map(_sorted);

  static List<Ride> _sorted(QuerySnapshot<Map<String, dynamic>> s) {
    final now = DateTime.now();
    final l = s.docs.map(Ride.fromDoc).toList();
    l.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
    return l;
  }

  /// قبول الطلب داخل transaction حتى ما يقبله سائقين اثنين بنفس الوقت.
  Future<bool> accept(
    String id,
    String driverId, {
    required String name,
    required String phone,
    required String carInfo,
    String photo = '',
    String whatsapp = '',
  }) =>
      _db.runTransaction((tx) async {
        final ref = _rides.doc(id);
        final snap = await tx.get(ref);
        if (!snap.exists || snap.data()!['status'] != 'requested') return false;
        tx.update(ref, {
          'status': 'accepted',
          'driverId': driverId,
          'driverName': name,
          'driverPhone': phone,
          'carInfo': carInfo,
          'driverPhoto': photo,
          'driverWhatsapp': whatsapp,
        });
        return true;
      });

  Future<void> setStatus(String id, RideStatus s) =>
      _rides.doc(id).update({'status': s.name});

  Future<void> updateDriverLocation(String id, LatLng p) =>
      _rides.doc(id).update({'driverLocation': toGeo(p)});

  Future<void> rate(String id, int rating, String comment) =>
      _rides.doc(id).update({'rating': rating, 'ratingComment': comment});
}
