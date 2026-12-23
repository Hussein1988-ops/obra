import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// إعدادات الاشتراك. تتغير من Firebase (config/payment) بدون تحديث التطبيق.
class PaymentConfig {
  static const defaultInstructions =
      'للدفع تواصل مع إدارة اوبرا للحصول على أرقام الحسابات المعتمدة، ثم اكتب رقم عملية التحويل بالأسفل.';
  final int firstFee; // التسجيل الأولي (يشمل الشهر الأول)
  final int monthlyFee; // الاشتراك الشهري
  final String instructions;
  const PaymentConfig({
    this.firstFee = 50000,
    this.monthlyFee = 15000,
    this.instructions = defaultInstructions,
  });
}

class PaymentRequest {
  final String id, status, method, reference, type, note;
  final String driverId, driverName, phone;
  final int amount;
  final DateTime? createdAt;
  const PaymentRequest({
    required this.id,
    required this.status,
    required this.method,
    required this.reference,
    required this.type,
    required this.note,
    required this.amount,
    this.driverId = '',
    this.driverName = '',
    this.phone = '',
    this.createdAt,
  });

  bool get pending => status == 'pending';

  factory PaymentRequest.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return PaymentRequest(
      id: d.id,
      status: (m['status'] ?? 'pending') as String,
      method: (m['method'] ?? '') as String,
      reference: (m['reference'] ?? '') as String,
      type: (m['type'] ?? '') as String,
      note: (m['note'] ?? '') as String,
      amount: ((m['amount'] ?? 0) as num).toInt(),
      driverId: (m['driverId'] ?? '') as String,
      driverName: (m['driverName'] ?? '') as String,
      phone: (m['phone'] ?? '') as String,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

class PaymentService {
  static final _db = FirebaseFirestore.instance;
  static String get _uid => FirebaseAuth.instance.currentUser!.uid;

  static Future<PaymentConfig> config() async {
    try {
      final m = (await _db.collection('config').doc('payment').get()).data();
      if (m == null) return const PaymentConfig();
      return PaymentConfig(
        firstFee: (m['firstFee'] as num?)?.toInt() ?? 50000,
        monthlyFee: (m['monthlyFee'] as num?)?.toInt() ?? 15000,
        instructions:
            (m['instructions'] as String?) ?? PaymentConfig.defaultInstructions,
      );
    } catch (_) {
      return const PaymentConfig();
    }
  }

  /// السائق يرسل طلب دفع للمراجعة. الإدارة تقبله وتفعّل الاشتراك من لوحة Firebase.
  static Future<void> submit({
    required int amount,
    required String type, // registration | monthly
    required String method,
    required String reference,
    required String driverName,
    required String phone,
  }) =>
      _db.collection('payments').add({
        'driverId': _uid,
        'driverName': driverName,
        'phone': phone,
        'amount': amount,
        'type': type,
        'method': method,
        'reference': reference,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

  static Stream<List<PaymentRequest>> watchMine() => _db
      .collection('payments')
      .where('driverId', isEqualTo: _uid)
      .snapshots()
      .map((s) {
        final now = DateTime.now();
        final l = s.docs.map(PaymentRequest.fromDoc).toList();
        l.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
        return l;
      });
}
