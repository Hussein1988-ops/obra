import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';
import 'admin_service.dart';

class PaymentsTab extends StatefulWidget {
  const PaymentsTab({super.key});
  @override
  State<PaymentsTab> createState() => _PaymentsTabState();
}

class _PaymentsTabState extends State<PaymentsTab> {
  late final Stream<List<PaymentRequest>> _stream = AdminService.watchPayments();
  final _adminId = FirebaseAuth.instance.currentUser!.uid;

  void _toast(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

  Future<void> _approve(PaymentRequest p) async {
    try {
      final until = await AdminService.approvePayment(p, _adminId);
      _toast('تم القبول وتفعيل ${p.driverName} حتى ${fmtDate(until)}');
    } catch (_) {
      _toast('تعذر القبول');
    }
  }

  Future<void> _reject(PaymentRequest p) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('رفض الدفعة'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'سبب الرفض (يظهر للسائق)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('رفض', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    final note = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true) return;
    try {
      await AdminService.rejectPayment(p, _adminId, note);
      _toast('تم رفض الدفعة');
    } catch (_) {
      _toast('تعذر الرفض');
    }
  }

  (String, Color) _label(PaymentRequest r) => switch (r.status) {
        'approved' => ('مقبول', const Color(0xFF2E7D32)),
        'rejected' => ('مرفوض', Colors.red),
        _ => ('قيد المراجعة', const Color(0xFFEF6C00)),
      };

  Widget _card(PaymentRequest r) {
    final st = _label(r);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: r.pending ? const Color(0xFFEF6C00).withAlpha(120) : const Color(0xFFE3E8EA)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(r.driverName.isEmpty ? 'سائق' : r.driverName,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          Text(iqd(r.amount), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
        const SizedBox(height: 4),
        Text('${r.phone} • ${r.type == 'registration' ? 'تسجيل أولي' : 'تجديد شهري'}',
            style: const TextStyle(color: Colors.black54, fontSize: 13)),
        const SizedBox(height: 6),
        Text('الطريقة: ${r.method}', style: const TextStyle(fontSize: 13.5)),
        SelectableText('رقم العملية: ${r.reference}', style: const TextStyle(fontSize: 13.5)),
        const SizedBox(height: 6),
        Row(children: [
          Text(r.createdAt == null ? '' : fmtDateTime(r.createdAt!),
              style: const TextStyle(color: Colors.black45, fontSize: 12)),
          const Spacer(),
          Text(st.$1, style: TextStyle(color: st.$2, fontWeight: FontWeight.w700)),
        ]),
        if (r.note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('ملاحظة: ${r.note}', style: const TextStyle(fontSize: 12.5)),
          ),
        if (r.pending) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => _approve(r),
                child: const Text('قبول وتفعيل شهر'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44), foregroundColor: Colors.red),
              onPressed: () => _reject(r),
              child: const Text('رفض'),
            ),
          ]),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<PaymentRequest>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('تعذر تحميل الدفعات'));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final all = snap.data!;
          final now = DateTime.now();
          final approved = all.where((p) => p.status == 'approved');
          final total = approved.fold<int>(0, (s, p) => s + p.amount);
          final month = approved
              .where((p) =>
                  p.createdAt != null &&
                  p.createdAt!.year == now.year &&
                  p.createdAt!.month == now.month)
              .fold<int>(0, (s, p) => s + p.amount);
          final pending = all.where((p) => p.pending).toList();
          final done = all.where((p) => !p.pending).take(60).toList();
          return ListView(padding: const EdgeInsets.all(14), children: [
            Row(children: [
              Expanded(
                  child: StatBox(
                      label: 'أرباح هذا الشهر', value: iqd(month), icon: Icons.trending_up_rounded)),
              const SizedBox(width: 10),
              Expanded(
                  child: StatBox(
                      label: 'الإجمالي',
                      value: iqd(total),
                      icon: Icons.account_balance_wallet_rounded)),
            ]),
            const SizedBox(height: 16),
            Text('بانتظار المراجعة (${pending.length})',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (pending.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('لا توجد دفعات معلّقة', style: TextStyle(color: Colors.black54)),
                ),
              ),
            for (final p in pending) _card(p),
            if (done.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('السجل',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              for (final p in done) _card(p),
            ],
          ]);
        },
      );
}
