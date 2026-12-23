import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';
import 'tracking_screen.dart';

/// حجوزاتي: الرحلات المحجوزة لوقت لاحق.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});
  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final _repo = RideRepository();
  late final Stream<List<Ride>> _stream =
      _repo.watchPassengerRides(FirebaseAuth.instance.currentUser!.uid);
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _cancel(Ride r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('إلغاء الحجز؟'),
        content: const Text('هل تريد إلغاء هذا الحجز؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لا')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('نعم، إلغاء', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) await _repo.setStatus(r.id, RideStatus.cancelled);
  }

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 800),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.event_available_rounded,
                    size: 56, color: Theme.of(context).colorScheme.primary),
              ),
            ),
            const SizedBox(height: 18),
            const Text('ما عندك حجوزات قادمة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text(
              'من الرئيسية اختر وجهتك ثم اضغط "حجز موعد" لتحجز سيارة لوقت لاحق.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, height: 1.6),
            ),
          ]),
        ),
      );

  Widget _card(Ride r, int i) {
    final cs = Theme.of(context).colorScheme;
    final confirmed = r.status != RideStatus.requested;
    final color = confirmed ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00);
    final when = r.scheduledAt!;
    return FadeSlideIn(
      index: i,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TrackingScreen(rideId: r.id)),
        ),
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(children: [
                Icon(Icons.event_rounded, color: cs.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(fmtDateTime(when),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
                Text(untilText(when),
                    style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                RouteSummary(from: r.pickupName, to: r.dropoffName),
                const SizedBox(height: 14),
                Row(children: [
                  InfoChip(icon: r.type.icon, text: r.type.name),
                  const SizedBox(width: 8),
                  InfoChip(icon: Icons.people_alt_outlined, text: '${r.passengers}'),
                  const Spacer(),
                  Text(iqd(r.fare),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: color.withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      confirmed
                          ? 'مؤكد${r.driverName == null ? '' : ' مع ${r.driverName}'}'
                          : 'بانتظار سائق',
                      style: TextStyle(
                          color: color, fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _cancel(r),
                    child: const Text('إلغاء', style: TextStyle(color: Colors.red)),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('حجوزاتي')),
        body: StreamBuilder<List<Ride>>(
          stream: _stream,
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final list = snap.data!
                .where((r) => r.scheduledAt != null && r.isActive)
                .toList()
              ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
            if (list.isEmpty) return _empty();
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              itemBuilder: (_, i) => _card(list[i], i),
            );
          },
        ),
      );
}
