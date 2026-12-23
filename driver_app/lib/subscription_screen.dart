import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  static const _methods = ['ماستر كارد', 'زين كاش', 'كي كارد', 'تحويل مصرفي', 'نقداً للمكتب'];
  final _ref = TextEditingController();
  late final Stream<List<PaymentRequest>> _payments = PaymentService.watchMine();
  PaymentConfig _cfg = const PaymentConfig();
  UserProfile? _profile;
  StreamSubscription<UserProfile>? _sub;
  String _method = _methods.first;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    PaymentService.config().then((c) {
      if (mounted) setState(() => _cfg = c);
    });
    _sub = ProfileService.watch().listen((p) {
      if (mounted) setState(() => _profile = p);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ref.dispose();
    super.dispose();
  }

  void _toast(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

  Future<void> _submit(int amount, String type) async {
    final p = _profile;
    if (p == null) return;
    if (_ref.text.trim().length < 3) {
      _toast('اكتب رقم عملية التحويل أو رقم الوصل');
      return;
    }
    setState(() => _busy = true);
    try {
      await PaymentService.submit(
        amount: amount,
        type: type,
        method: _method,
        reference: _ref.text.trim(),
        driverName: p.name,
        phone: p.phone,
      );
      _ref.clear();
      _toast('تم إرسال طلبك، بانتظار تأكيد الإدارة');
    } catch (_) {
      _toast('تعذر الإرسال، تأكد من الإنترنت');
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _statusCard(UserProfile p) {
    final active = p.subscriptionActive;
    final color = active ? const Color(0xFF2E7D32) : const Color(0xFFD84315);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.black, 0.3)!]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(children: [
        Icon(active ? Icons.verified_rounded : Icons.lock_outline_rounded,
            color: Colors.white, size: 40),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              active
                  ? 'اشتراكك فعّال'
                  : (p.everSubscribed ? 'انتهى اشتراكك' : 'الاشتراك غير مفعّل'),
              style: const TextStyle(
                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              active
                  ? 'ينتهي بتاريخ ${fmtDate(p.subscriptionUntil!)} (متبقي ${p.daysLeft} يوم)'
                  : 'فعّل الاشتراك حتى تصلك طلبات الزبائن',
              style: const TextStyle(color: Colors.white70),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _card(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE3E8EA)),
        ),
        child: child,
      );

  (String, Color) _statusLabel(PaymentRequest r) => switch (r.status) {
        'approved' => ('مقبول', const Color(0xFF2E7D32)),
        'rejected' => ('مرفوض', Colors.red),
        _ => ('قيد المراجعة', const Color(0xFFEF6C00)),
      };

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return Scaffold(
      appBar: AppBar(title: const Text('الاشتراك')),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<PaymentRequest>>(
              stream: _payments,
              builder: (context, snap) {
                final list = snap.data ?? const <PaymentRequest>[];
                final hasPending = list.any((r) => r.pending);
                final first = !p.everSubscribed;
                final amount = first ? _cfg.firstFee : _cfg.monthlyFee;
                final type = first ? 'registration' : 'monthly';
                return ListView(padding: const EdgeInsets.all(16), children: [
                  _statusCard(p),
                  const SizedBox(height: 14),
                  _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(first ? 'رسوم التسجيل الأولية' : 'اشتراك شهر واحد (30 يوم)',
                        style: const TextStyle(color: Colors.black54)),
                    const SizedBox(height: 4),
                    Text(iqd(amount),
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                    if (first)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'تشمل الشهر الأول. التجديد بعدها ${iqd(_cfg.monthlyFee)} شهرياً.',
                          style: const TextStyle(color: Colors.black54, fontSize: 13),
                        ),
                      ),
                  ])),
                  const SizedBox(height: 14),
                  _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Row(children: [
                      Icon(Icons.info_outline_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('طريقة الدفع',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ]),
                    const SizedBox(height: 10),
                    SelectableText(_cfg.instructions, style: const TextStyle(height: 1.6)),
                  ])),
                  const SizedBox(height: 14),
                  if (hasPending)
                    _card(const Row(children: [
                      Icon(Icons.hourglass_top_rounded, color: Color(0xFFEF6C00)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text('طلب الدفع قيد المراجعة. راح يتفعّل اشتراكك بعد تأكيد الإدارة.',
                            style: TextStyle(fontWeight: FontWeight.w600, height: 1.5)),
                      ),
                    ]))
                  else
                    _card(Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('بعد الدفع، أرسل التفاصيل للمراجعة',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 12),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final m in _methods)
                            ChoiceChip(
                              label: Text(m),
                              selected: _method == m,
                              onSelected: (_) => setState(() => _method = m),
                            ),
                        ]),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _ref,
                          decoration: const InputDecoration(
                            labelText: 'رقم عملية التحويل / رقم الوصل',
                            prefixIcon: Icon(Icons.receipt_long_outlined),
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: _busy ? null : () => _submit(amount, type),
                          child: Text('إرسال دفعة ${iqd(amount)}'),
                        ),
                      ],
                    )),
                  if (list.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text('سجل الدفعات',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    for (final r in list.take(8))
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE3E8EA)),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Text(iqd(r.amount),
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                            const SizedBox(width: 8),
                            Text(r.method,
                                style: const TextStyle(color: Colors.black54, fontSize: 13)),
                            const Spacer(),
                            Text(_statusLabel(r).$1,
                                style: TextStyle(
                                    color: _statusLabel(r).$2, fontWeight: FontWeight.w700)),
                          ]),
                          const SizedBox(height: 4),
                          Text(r.createdAt == null ? '' : fmtDateTime(r.createdAt!),
                              style: const TextStyle(color: Colors.black45, fontSize: 12)),
                          if (r.note.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text('ملاحظة الإدارة: ${r.note}',
                                  style: const TextStyle(fontSize: 13)),
                            ),
                        ]),
                      ),
                  ],
                ]);
              },
            ),
    );
  }
}
