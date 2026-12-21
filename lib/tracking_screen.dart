import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_shared/ride_shared.dart';

class TrackingScreen extends StatefulWidget {
  final String rideId;
  const TrackingScreen({super.key, required this.rideId});
  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final _repo = RideRepository();
  List<LatLng> _line = [];
  bool _routeLoaded = false;

  @override
  Widget build(BuildContext context) => StreamBuilder<Ride>(
        stream: _repo.watch(widget.rideId),
        builder: (context, snap) {
          final r = snap.data;
          if (r == null) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (!_routeLoaded) {
            _routeLoaded = true;
            RoutingService.route(r.pickup, r.dropoff).then((x) {
              if (mounted && x != null) setState(() => _line = x.points);
            });
          }
          final finished =
              r.status == RideStatus.completed || r.status == RideStatus.cancelled;
          final cancellable =
              r.status == RideStatus.requested || r.status == RideStatus.accepted;
          return Scaffold(
            appBar: AppBar(title: Text(r.status.label)),
            body: Column(children: [
              Expanded(
                child: FlutterMap(
                  options: MapOptions(initialCenter: r.pickup, initialZoom: 14),
                  children: [
                    baseTiles(),
                    if (_line.isNotEmpty)
                      PolylineLayer(polylines: [
                        Polyline(points: _line, strokeWidth: 5, color: Colors.teal)
                      ]),
                    MarkerLayer(markers: [
                      pin(r.pickup, Icons.my_location, Colors.blue),
                      pin(r.dropoff, Icons.location_on, Colors.red),
                      if (r.driverLocation != null)
                        pin(r.driverLocation!, Icons.local_taxi, Colors.orange, size: 44),
                    ]),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('من: ${r.pickupName}', maxLines: 1),
                    Text('إلى: ${r.dropoffName}', maxLines: 1),
                    const SizedBox(height: 4),
                    Text('الأجرة: ${iqd(r.fare)} (نقداً)',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    if (cancellable)
                      OutlinedButton(
                        onPressed: () =>
                            _repo.setStatus(r.id, RideStatus.cancelled),
                        child: const Text('إلغاء الطلب'),
                      ),
                    if (finished)
                      FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('رجوع'),
                      ),
                  ],
                ),
              ),
            ]),
          );
        },
      );
}
