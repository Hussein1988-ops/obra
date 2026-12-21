import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';
import 'ride.dart';

class RideRepository {
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _rides => _db.collection('rides');

  Future<String> create(Ride r) async => (await _rides.add(r.toMap())).id;

  Stream<Ride> watch(String id) =>
      _rides.doc(id).snapshots().where((s) => s.exists).map(Ride.fromDoc);

  Stream<List<Ride>> watchRequests() => _rides
      .where('status', isEqualTo: 'requested')
      .snapshots()
      .map((s) => s.docs.map(Ride.fromDoc).toList());

  /// قبول الطلب داخل transaction حتى ما يقبله سائقين اثنين بنفس الوقت.
  Future<bool> accept(String id, String driverId) =>
      _db.runTransaction((tx) async {
        final ref = _rides.doc(id);
        final snap = await tx.get(ref);
        if (!snap.exists || snap.data()!['status'] != 'requested') return false;
        tx.update(ref, {'status': 'accepted', 'driverId': driverId});
        return true;
      });

  Future<void> setStatus(String id, RideStatus s) =>
      _rides.doc(id).update({'status': s.name});

  Future<void> updateDriverLocation(String id, LatLng p) =>
      _rides.doc(id).update({'driverLocation': toGeo(p)});
}
