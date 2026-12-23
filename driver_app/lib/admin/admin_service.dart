import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ride_shared/ride_shared.dart';

class DriverAccount {
  final String uid;
  final UserProfile profile;
  const DriverAccount(this.uid, this.profile);
}

class AdminService {
  static final _db = FirebaseFirestore.instance;

  static Stream<List<DriverAccount>> watchDrivers() => _db
      .collection('users')
      .where('role', isEqualTo: 'driver')
      .snapshots()
      .map((s) {
        final l = s.docs.map((d) => DriverAccount(d.id, UserProfile.fromMap(d.data()))).toList();
        l.sort((a, b) => a.profile.name.compareTo(b.profile.name));
        return l;
      });

  static Stream<List<PaymentRequest>> watchPayments() =>
      _db.collection('payments').snapshots().map((s) {
        final now = DateTime.now();
        final l = s.docs.map(PaymentRequest.fromDoc).toList();
        l.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
        return l;
      });

  /// التاريخ الجديد عند تفعيل شهر: من نهاية الاشتراك الحالي (إذا فعّال) أو من اليوم،
  /// بالأشهر التقويمية (28/29/30/31 يوم حسب الشهر).
  static DateTime nextUntil(DateTime? current) {
    final now = DateTime.now();
    final base = (current != null && current.isAfter(now)) ? current : now;
    return addMonths(base, 1);
  }

  /// قبول دفعة سائق وتفعيل شهر له، بعملية واحدة.
  static Future<DateTime> approvePayment(PaymentRequest p, String adminId) =>
      _db.runTransaction<DateTime>((tx) async {
        final uRef = _db.collection('users').doc(p.driverId);
        final pRef = _db.collection('payments').doc(p.id);
        final u = await tx.get(uRef);
        final current = (u.data()?['subscriptionUntil'] as Timestamp?)?.toDate();
        final until = nextUntil(current);
        tx.update(uRef, {'subscriptionUntil': Timestamp.fromDate(until)});
        tx.update(pRef, {
          'status': 'approved',
          'reviewedBy': adminId,
          'reviewedAt': FieldValue.serverTimestamp(),
        });
        return until;
      });

  static Future<void> rejectPayment(PaymentRequest p, String adminId, String note) =>
      _db.collection('payments').doc(p.id).update({
        'status': 'rejected',
        'note': note,
        'reviewedBy': adminId,
        'reviewedAt': FieldValue.serverTimestamp(),
      });

  /// تفعيل شهر يدوي (مثلاً دفع نقداً)، ويسجّل دفعة بالسجل للأرباح.
  static Future<DateTime> activateMonth(
    DriverAccount d,
    String adminId, {
    required int amount,
    required String type,
  }) =>
      _db.runTransaction<DateTime>((tx) async {
        final uRef = _db.collection('users').doc(d.uid);
        final u = await tx.get(uRef);
        final current = (u.data()?['subscriptionUntil'] as Timestamp?)?.toDate();
        final until = nextUntil(current);
        tx.update(uRef, {'subscriptionUntil': Timestamp.fromDate(until)});
        tx.set(_db.collection('payments').doc(), {
          'driverId': d.uid,
          'driverName': d.profile.name,
          'phone': d.profile.phone,
          'amount': amount,
          'type': type,
          'method': 'تفعيل من الإدارة',
          'reference': 'يدوي',
          'status': 'approved',
          'createdAt': FieldValue.serverTimestamp(),
          'reviewedBy': adminId,
          'reviewedAt': FieldValue.serverTimestamp(),
        });
        return until;
      });

  /// إيقاف الاشتراك فوراً (يبقى سجل أنه دفع سابقاً).
  static Future<void> deactivate(String driverId) =>
      _db.collection('users').doc(driverId).update({
        'subscriptionUntil': Timestamp.fromDate(DateTime.now()),
      });
}
