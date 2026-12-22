import 'package:ride_shared/ride_shared.dart';

class Stats {
  final int trips;
  final int total;
  const Stats(this.trips, this.total);
}

/// رحلات مكتملة تحقق الشرط [test] على تاريخ إنشائها.
Stats statsFor(Iterable<Ride> rides, bool Function(DateTime) test) {
  var trips = 0, total = 0;
  for (final r in rides) {
    if (r.status != RideStatus.completed) continue;
    final d = r.createdAt ?? DateTime.now();
    if (!test(d)) continue;
    trips++;
    total += r.fare;
  }
  return Stats(trips, total);
}

double? averageRating(Iterable<Ride> rides) {
  final rated = rides.where((r) => r.rating != null).toList();
  if (rated.isEmpty) return null;
  return rated.fold<int>(0, (s, r) => s + r.rating!) / rated.length;
}
