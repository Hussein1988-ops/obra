import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';
import 'tracking_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final Stream<List<Ride>> _stream =
      RideRepository().watchPassengerRides(FirebaseAuth.instance.currentUser!.uid);

  (String, Color) _status(Ride r) => switch (r.status) {
        RideStatus.completed => ('مكتملة', const Color(0xFF2E7D32)),
        RideStatus.cancelled => ('ملغاة', Colors.red),
        _ => ('جارية', const Color(0xFFEF6C00)),
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('رحلاتي')),
        body: StreamBuilder<List<Ride>>(
          stream: _stream,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rides = snap.data!.where((r) => !r.isUpcoming).toList();
            if (rides.isEmpty) {
              return const Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.history_rounded, size: 64, color: Colors.black26),
                  SizedBox(height: 12),
                  Text('ما عندك رحلات بعد', style: TextStyle(color: Colors.black54)),
                ]),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: rides.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final r = rides[i];
                final st = _status(r);
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: r.isActive
                      ? () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => TrackingScreen(rideId: r.id)),
                          )
                      : null,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE3E8EA)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(
                          r.createdAt == null ? '' : fmtDateTime(r.createdAt!),
                          style: const TextStyle(color: Colors.black54, fontSize: 12.5),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: st.$2.withAlpha(30),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(st.$1,
                              style: TextStyle(
                                  color: st.$2, fontWeight: FontWeight.w700, fontSize: 12.5)),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      RouteSummary(from: r.pickupName, to: r.dropoffName),
                      const SizedBox(height: 12),
                      Row(children: [
                        InfoChip(icon: r.type.icon, text: r.type.name),
                        if (r.scheduledAt != null) ...[
                          const SizedBox(width: 8),
                          const InfoChip(icon: Icons.event_rounded, text: 'حجز'),
                        ],
                        if (r.rating != null) ...[
                          const SizedBox(width: 8),
                          InfoChip(icon: Icons.star_rounded, text: '${r.rating}'),
                        ],
                        const Spacer(),
                        Text(iqd(r.fare),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      ]),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      );
}
