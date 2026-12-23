import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';
import 'active_ride_screen.dart';
import 'subscription_screen.dart';

/// الحجوزات المسبقة: حجوزاتي المقبولة، وحجوزات متاحة للقبول.
class ScheduledScreen extends StatefulWidget {
  const ScheduledScreen({super.key});
  @override
  State<ScheduledScreen> createState() => _ScheduledScreenState();
}

class _ScheduledScreenState extends State<ScheduledScreen> {
  final _repo = RideRepository();
  final _uid = FirebaseAuth.instance.currentUser!.uid;
  late final Stream<List<Ride>> _mine = _repo.watchDriverRides(_uid);
  late final Stream<UserProfile> _profileStream = ProfileService.watch();
  Stream<List<Ride>>? _open;
  UserProfile? _profile;
  StreamSubscription<UserProfile>? _sub;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _sub = _profileStream.listen((p) {
      if (!mounted) return;
      setState(() {
        _profile = p;
        // الحجوزات المتاحة ما تنقرأ إلا بعد تفعيل الاشتراك (القواعد تمنعها قبل)
        if (p.subscriptionActive) _open ??= _repo.watchRequests();
      });
    }, onError: (_) {});
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  void _toast(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

  Future<void> _accept(Ride r) async {
    final p = _profile;
    if (p == null || !p.subscriptionActive) {
      _toast('فعّل اشتراكك أولاً لقبول الحجوزات');
      return;
    }
    final ok = await _repo.accept(
      r.id,
      _uid,
      name: p.name,
      phone: p.phone,
      carInfo: p.carInfo,
      photo: p.photo,
      whatsapp: p.whatsapp,
    );
    _toast(ok ? 'تم قبول الحجز' : 'سبقك سائق آخر على هذا الحجز');
  }

  Widget _card(Ride r, int i, {required bool mine}) {
    final cs = Theme.of(context).colorScheme;
    final when = r.scheduledAt!;
    final ready = !r.isUpcoming; // قرب الموعد
    return FadeSlideIn(
      index: i,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE3E8EA)),
          boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(children: [
              Icon(Icons.event_rounded, color: cs.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(fmtDateTime(when),
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
              ),
              Text(untilText(when),
                  style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                InfoChip(icon: r.type.icon, text: r.type.name),
                const SizedBox(width: 8),
                InfoChip(icon: Icons.people_alt_outlined, text: '${r.passengers}'),
                const Spacer(),
                Text(iqd(r.fare),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 12),
              RouteSummary(from: r.pickupName, to: r.dropoffName),
              if (r.note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('ملاحظة: ${r.note}', style: const TextStyle(fontSize: 13)),
                ),
              const SizedBox(height: 12),
              if (!mine)
                FilledButton(onPressed: () => _accept(r), child: const Text('قبول الحجز'))
              else if (ready)
                FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ActiveRideScreen(rideId: r.id)),
                  ),
                  child: const Text('ابدأ الرحلة'),
                )
              else
                const Text('يفتح زر البدء قبل الموعد بـ 20 دقيقة',
                    style: TextStyle(color: Colors.black54, fontSize: 13)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _section(String title, int count) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Text('$title ($count)',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الحجوزات المسبقة')),
        body: StreamBuilder<List<Ride>>(
          stream: _mine,
          builder: (context, mineSnap) {
            final mine = (mineSnap.data ?? const <Ride>[])
                .where((r) =>
                    r.scheduledAt != null &&
                    r.isActive &&
                    (r.status == RideStatus.accepted || r.status == RideStatus.arrived))
                .toList()
              ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
            return StreamBuilder<List<Ride>>(
              stream: _open,
              builder: (context, openSnap) {
                final open = (openSnap.data ?? const <Ride>[])
                    .where((r) => r.scheduledAt != null && r.isUpcoming)
                    .toList()
                  ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
                final active = _profile?.subscriptionActive ?? false;
                return ListView(padding: const EdgeInsets.all(16), children: [
                  if (_profile != null && !active)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Row(children: [
                          Icon(Icons.lock_outline_rounded, color: Color(0xFFEF6C00)),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text('فعّل اشتراكك لتشوف الحجوزات وتقبلها.',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
                          ),
                          child: const Text('تفعيل الاشتراك'),
                        ),
                      ]),
                    ),
                  _section('حجوزاتي المقبولة', mine.length),
                  if (mine.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 20),
                      child: Text('ما عندك حجوزات مقبولة بعد.',
                          style: TextStyle(color: Colors.black54)),
                    ),
                  for (var i = 0; i < mine.length; i++) _card(mine[i], i, mine: true),
                  const SizedBox(height: 6),
                  _section('حجوزات متاحة', open.length),
                  if (open.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text('لا توجد حجوزات متاحة حالياً.',
                            style: TextStyle(color: Colors.black54)),
                      ),
                    ),
                  for (var i = 0; i < open.length; i++) _card(open[i], i, mine: false),
                ]);
              },
            );
          },
        ),
      );
}
