import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_shared/ride_shared.dart';

class ActiveRideScreen extends StatefulWidget {
  final String rideId;
  const ActiveRideScreen({super.key, required this.rideId});
  @override
  State<ActiveRideScreen> createState() => _ActiveRideScreenState();
}

class _ActiveRideScreenState extends State<ActiveRideScreen> {
  final _repo = RideRepository();
  StreamSubscription<LatLng>? _sub;
  LatLng? _me;
  RideStatus? _routeFor;
  List<LatLng> _line = [];

  @override
  void initState() {
    super.initState();
    currentLatLng().then((p) {
      if (mounted && p != null) setState(() => _me = p);
    });
    _sub = locationStream(distanceFilter: 15).listen((p) {
      if (mounted) setState(() => _me = p);
      _repo.updateDriverLocation(widget.rideId, p);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _maybeRoute(Ride r) {
    if (_routeFor == r.status) return;
    final LatLng? a;
    final LatLng b;
    if (r.status == RideStatus.accepted) {
      a = _me;
      b = r.pickup;
    } else {
      a = r.pickup;
      b = r.dropoff;
    }
    if (a == null) return;
    _routeFor = r.status;
    RoutingService.route(a, b).then((x) {
      if (mounted && x != null) setState(() => _line = x.points);
    });
  }

  (String, RideStatus)? _next(RideStatus s) => switch (s) {
        RideStatus.accepted => ('وصلت للراكب', RideStatus.arrived),
        RideStatus.arrived => ('بدء الرحلة', RideStatus.onTrip),
        RideStatus.onTrip => ('إنهاء الرحلة واستلام الأجرة', RideStatus.completed),
        _ => null,
      };

  @override
  Widget build(BuildContext context) => StreamBuilder<Ride>(
        stream: _repo.watch(widget.rideId),
        builder: (context, snap) {
          final r = snap.data;
          if (r == null) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          _maybeRoute(r);
          final next = _next(r.status);
          final finished =
              r.status == RideStatus.completed || r.status == RideStatus.cancelled;
          return Scaffold(
            appBar: AppBar(
              title: Text(finished ? r.status.label : 'رحلة جارية'),
              automaticallyImplyLeading: finished,
            ),
            body: Column(children: [
              Expanded(
                child: FlutterMap(
                  options: MapOptions(initialCenter: r.pickup, initialZoom: 14),
                  children: [
                    baseTiles(),
                    if (_line.isNotEmpty)
                      PolylineLayer(polylines: [
                        Polyline(points: _line, strokeWidth: 5, color: Colors.deepOrange)
                      ]),
                    MarkerLayer(markers: [
                      pin(r.pickup, Icons.person_pin_circle, Colors.blue),
                      pin(r.dropoff, Icons.location_on, Colors.red),
                      if (_me != null) pin(_me!, Icons.local_taxi, Colors.orange, size: 44),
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
                    if (next != null)
                      FilledButton(
                        onPressed: () => _repo.setStatus(r.id, next.$2),
                        child: Text(next.$1),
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
