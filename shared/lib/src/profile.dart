import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:latlong2/latlong.dart';
import 'geocoding_service.dart';

class UserProfile {
  final String name, phone, role, carModel, carColor, plate, whatsapp, photo;
  final DateTime? subscriptionUntil;
  final Place? savedHome;
  final Place? savedWork;
  const UserProfile({
    this.name = '',
    this.phone = '',
    this.role = '',
    this.carModel = '',
    this.carColor = '',
    this.plate = '',
    this.whatsapp = '',
    this.photo = '',
    this.subscriptionUntil,
    this.savedHome,
    this.savedWork,
  });

  factory UserProfile.fromMap(Map<String, dynamic>? m) => UserProfile(
        name: (m?['name'] ?? '') as String,
        phone: (m?['phone'] ?? '') as String,
        role: (m?['role'] ?? '') as String,
        carModel: (m?['carModel'] ?? '') as String,
        carColor: (m?['carColor'] ?? '') as String,
        plate: (m?['plate'] ?? '') as String,
        whatsapp: (m?['whatsapp'] ?? '') as String,
        photo: (m?['photo'] ?? '') as String,
        subscriptionUntil: (m?['subscriptionUntil'] as Timestamp?)?.toDate(),
        savedHome: _place((m?['places'] as Map?)?['home']),
        savedWork: _place((m?['places'] as Map?)?['work']),
      );

  static Place? _place(dynamic v) {
    if (v is! Map) return null;
    final lat = v['lat'], lon = v['lon'];
    if (lat is! num || lon is! num) return null;
    return Place((v['n'] ?? '') as String, LatLng(lat.toDouble(), lon.toDouble()));
  }

  String get carInfo => [carModel, carColor, plate]
      .where((e) => e.trim().isNotEmpty)
      .join(' • ');

  /// هل دفع مرة وحدة على الأقل؟ (يحدد هل الدفعة الجاية تسجيل أولي لو تجديد)
  bool get everSubscribed => subscriptionUntil != null;

  bool get subscriptionActive =>
      subscriptionUntil != null && subscriptionUntil!.isAfter(DateTime.now());

  int get daysLeft => subscriptionUntil == null
      ? 0
      : (subscriptionUntil!.difference(DateTime.now()).inHours / 24).ceil();
}

class ProfileService {
  static DocumentReference<Map<String, dynamic>> get _ref => FirebaseFirestore
      .instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid);

  static Future<UserProfile> load() async =>
      UserProfile.fromMap((await _ref.get()).data());

  /// مباشر: إذا الإدارة فعّلت الاشتراك يتحدث التطبيق فوراً.
  static Stream<UserProfile> watch() =>
      _ref.snapshots().map((s) => UserProfile.fromMap(s.data()));

  static Future<void> update(Map<String, dynamic> data) => _ref.update(data);

  /// يحفظ مكان مفضل: key = home أو work
  static Future<void> savePlace(String key, Place p) => _ref.update({
        'places.$key': {'n': p.name, 'lat': p.point.latitude, 'lon': p.point.longitude},
      });
}
