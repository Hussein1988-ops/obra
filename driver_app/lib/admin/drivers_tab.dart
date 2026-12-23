import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';
import 'admin_service.dart';

class DriversTab extends StatefulWidget {
  const DriversTab({super.key});
  @override
  State<DriversTab> createState() => _DriversTabState();
}

class _DriversTabState extends State<DriversTab> {
  late final Stream<List<DriverAccount>> _stream = AdminService.watchDrivers();
  final _adminId = FirebaseAuth.instance.currentUser!.uid;
  PaymentConfig _cfg = const PaymentConfig();
  String _q = '';
  int _filter = 0; // 0 الكل، 1 فعّال، 2 منتهي، 3 غير مفعّل

  @override
  void initState() {
    super.initState();
    PaymentService.config().then((c) {
      if (mounted) setState(() => _cfg = c);
    });
  }

  void _toast(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

  bool _matches(DriverAccount d) {
    final p = d.profile;
    if (_filter == 1 && !p.subscriptionActive) return false;
    if (_filter == 2 && !(p.everSubscribed && !p.subscriptionActive)) return false;
    if (_filter == 3 && p.everSubscribed) return false;
    if (_q.isEmpty) return true;
    final q = _q.toLowerCase();
    return p.name.toLowerCase().contains(q) ||
        p.phone.contains(q) ||
        p.plate.toLowerCase().contains(q);
  }

  Future<void> _activate(DriverAccount d) async {
    final until = AdminService.nextUntil(d.profile.subscriptionUntil);
    final first = !d.profile.everSubscribed;
    final amount = first ? _cfg.firstFee : _cfg.monthlyFee;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تفعيل شهر'),
        content: Text(
          'السائق: ${d.profile.name}\n'
          'المبلغ المسجل: ${iqd(amount)}${first ? ' (تسجيل أولي)' : ''}\n'
          'ينتهي الاشتراك بتاريخ: ${fmtDate(until)}',
          style: const TextStyle(height: 1.7),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('تفعيل'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final u = await AdminService.activateMonth(d, _adminId,
          amount: amount, type: first ? 'registration' : 'monthly');
      _toast('تم التفعيل حتى ${fmtDate(u)}');
    } catch (_) {
      _toast('تعذر التفعيل');
    }
  }

  Future<void> _deactivate(DriverAccount d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('إيقاف الاشتراك؟'),
        content: Text('سيتوقف ${d.profile.name} عن استقبال الطلبات فوراً.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('إيقاف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AdminService.deactivate(d.uid);
      _toast('تم إيقاف الاشتراك');
    } catch (_) {
      _toast('تعذر الإيقاف');
    }
  }

  Future<void> _message(DriverAccount d) async {
    final id = await ChatRepository().ensureSupportChat(d.uid, d.profile.name);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          chatId: id,
          myId: _adminId,
          adminView: true,
          title: d.profile.name,
          subtitle: 'مراسلة سائق',
        ),
      ),
    );
  }

  Widget _statusChip(UserProfile p) {
    final (String, Color) st = p.subscriptionActive
        ? ('فعّال حتى ${fmtDate(p.subscriptionUntil!)}', const Color(0xFF2E7D32))
        : p.everSubscribed
            ? ('منتهي منذ ${fmtDate(p.subscriptionUntil!)}', const Color(0xFFD32F2F))
            : ('غير مفعّل', const Color(0xFF616161));
    final text = st.$1;
    final color = st.$2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text,
          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5)),
    );
  }

  Widget _card(DriverAccount d) {
    final p = d.profile;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3E8EA)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          UserAvatar(photo: p.photo, radius: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name.isEmpty ? 'بدون اسم' : p.name,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text(p.phone, style: const TextStyle(color: Colors.black54)),
              if (p.carInfo.isNotEmpty)
                Text(p.carInfo,
                    style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        _statusChip(p),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
            onPressed: () => _activate(d),
            icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
            label: const Text('تفعيل شهر'),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 42), foregroundColor: Colors.red),
            onPressed: p.subscriptionActive ? () => _deactivate(d) : null,
            icon: const Icon(Icons.block_rounded, size: 20),
            label: const Text('إيقاف'),
          ),
          IconButton.filledTonal(
            onPressed: p.phone.isEmpty ? null : () => callNumber(p.phone),
            icon: const Icon(Icons.call_rounded),
          ),
          IconButton.filledTonal(
            onPressed: p.whatsapp.isEmpty ? null : () => openWhatsApp(p.whatsapp),
            icon: const Icon(Icons.chat_rounded),
          ),
          IconButton.filledTonal(
            onPressed: () => _message(d),
            icon: const Icon(Icons.forum_rounded),
          ),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<DriverAccount>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('تعذر تحميل السائقين. تأكد أن حسابك role = admin ونشرت القواعد الجديدة.',
                    textAlign: TextAlign.center),
              ),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final all = snap.data!;
          final active = all.where((d) => d.profile.subscriptionActive).length;
          final expired =
              all.where((d) => d.profile.everSubscribed && !d.profile.subscriptionActive).length;
          final list = all.where(_matches).toList();
          const labels = ['الكل', 'فعّال', 'منتهي', 'غير مفعّل'];
          return ListView(padding: const EdgeInsets.all(14), children: [
            Row(children: [
              Expanded(
                  child: StatBox(
                      label: 'إجمالي السائقين',
                      value: '${all.length}',
                      icon: Icons.groups_rounded)),
              const SizedBox(width: 10),
              Expanded(
                  child: StatBox(
                      label: 'فعّال', value: '$active', icon: Icons.verified_rounded)),
              const SizedBox(width: 10),
              Expanded(
                  child: StatBox(
                      label: 'منتهي', value: '$expired', icon: Icons.timer_off_rounded)),
            ]),
            const SizedBox(height: 14),
            TextField(
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: const InputDecoration(
                hintText: 'بحث بالاسم أو الهاتف أو رقم اللوحة',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              for (var i = 0; i < labels.length; i++)
                ChoiceChip(
                  label: Text(labels[i]),
                  selected: _filter == i,
                  onSelected: (_) => setState(() => _filter = i),
                ),
            ]),
            const SizedBox(height: 14),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                  child: Text('لا يوجد سائقون مطابقون', style: TextStyle(color: Colors.black54)),
                ),
              ),
            for (var i = 0; i < list.length; i++)
              FadeSlideIn(index: i, child: _card(list[i])),
          ]);
        },
      );
}
