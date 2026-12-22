import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserProfile {
  final String name, phone, role, carModel, carColor, plate, whatsapp, photo;
  final DateTime? subscriptionUntil;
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
      );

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
}
