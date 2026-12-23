import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';
import 'stats.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});
  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  late final Stream<List<Ride>> _stream =
      RideRepository().watchDriverRides(FirebaseAuth.instance.currentUser!.uid);

  Widget _statCard(String title, Stats s, IconData icon) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE3E8EA)),
        ),
        child: Row(children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(icon, color: Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 2),
              Text(iqd(s.total),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ]),
          ),
          Text('${s.trips} رحلة',
              style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black54)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الأرباح والرحلات')),
        body: StreamBuilder<List<Ride>>(
          stream: _stream,
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final rides = snap.data!;
            final now = DateTime.now();
            final today = statsFor(rides, (d) => isSameDay(d, now));
            final week = statsFor(rides, (d) => now.difference(d).inDays < 7);
            final all = statsFor(rides, (_) => true);
            final avg = averageRating(rides);
            final done = rides.where((r) => r.status == RideStatus.completed).toList();
            return ListView(padding: const EdgeInsets.all(16), children: [
              _statCard('اليوم', today, Icons.today_rounded),
              const SizedBox(height: 10),
              _statCard('آخر 7 أيام', week, Icons.date_range_rounded),
              const SizedBox(height: 10),
              _statCard('الإجمالي', all, Icons.account_balance_wallet_rounded),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE3E8EA)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('أرباح آخر 7 أيام',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  WeekBars(
                    values: [
                      for (var i = 6; i >= 0; i--)
                        statsFor(rides, (d) => isSameDay(d, now.subtract(Duration(days: i)))).total
                    ],
                    labels: [
                      for (var i = 6; i >= 0; i--)
                        const ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح']
                            [now.subtract(Duration(days: i)).weekday - 1]
                    ],
                  ),
                ]),
              ),
              if (avg != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE3E8EA)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 30),
                    const SizedBox(width: 10),
                    const Text('تقييمك', style: TextStyle(color: Colors.black54)),
                    const Spacer(),
                    Text(avg.toStringAsFixed(1),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ],
              const SizedBox(height: 20),
              const Text('آخر الرحلات',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (done.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text('ما عندك رحلات مكتملة بعد',
                        style: TextStyle(color: Colors.black54)),
                  ),
                ),
              for (final r in done.take(30))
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
                      Text(r.createdAt == null ? '' : fmtDateTime(r.createdAt!),
                          style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
                      const Spacer(),
                      if (r.rating != null) ...[
                        const Icon(Icons.star_rounded, size: 18, color: Color(0xFFFFB300)),
                        Text(' ${r.rating}'),
                        const SizedBox(width: 10),
                      ],
                      Text(iqd(r.fare),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ]),
                    const SizedBox(height: 10),
                    RouteSummary(from: r.pickupName, to: r.dropoffName),
                  ]),
                ),
            ]);
          },
        ),
      );
}
