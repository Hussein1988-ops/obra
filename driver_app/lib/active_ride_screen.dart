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
  late final Stream<Ride> _stream = _repo.watch(widget.rideId);
  StreamSubscription<LatLng>? _sub;
  LatLng? _me;
  RideStatus? _routeFor;
  List<LatLng> _line = [];
  String? _phone;

  @override
  void initState() {
    super.initState();
    currentLatLng().then((p) {
      if (mounted && p != null) setState(() => _me = p);
    });
    _sub = locationStream(distanceFilter: 15).listen((p) {
      if (mounted) setState(() => _me = p);
      _repo.updateDriverLocation(widget.rideId, p).catchError((_) {});
    });
    _repo.passengerPhone(widget.rideId).then((v) {
      if (mounted) setState(() => _phone = v);
    }).catchError((_) {});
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

  (Color, IconData) _statusStyle(RideStatus s) => switch (s) {
        RideStatus.accepted => (const Color(0xFF1E88E5), Icons.directions_rounded),
        RideStatus.arrived => (const Color(0xFF2E7D32), Icons.place_rounded),
        RideStatus.onTrip => (const Color(0xFF00897B), Icons.navigation_rounded),
        RideStatus.completed => (const Color(0xFF2E7D32), Icons.check_circle_rounded),
        _ => (Colors.red, Icons.cancel_rounded),
      };

  String _title(Ride r) => switch (r.status) {
        RideStatus.accepted => 'توجّه لنقطة الراكب',
        RideStatus.arrived => 'بانتظار الراكب',
        RideStatus.onTrip => 'الرحلة جارية',
        RideStatus.completed => 'انتهت الرحلة',
        RideStatus.cancelled => 'ألغى الراكب الرحلة',
        _ => '',
      };

  Widget _passengerCard(Ride r) => Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F3F4),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: Colors.white,
            child: Icon(Icons.person_rounded, color: Colors.black54, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.passengerName.isEmpty ? 'الراكب' : r.passengerName,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text('${r.passengers} ${r.passengers == 1 ? 'راكب' : 'ركاب'} • ${r.type.name}',
                  style: const TextStyle(color: Colors.black54, fontSize: 13)),
            ]),
          ),
          if (r.isActive)
            IconButton.filledTonal(
              onPressed: () => openRideChat(context, r, isDriver: true),
              icon: const Icon(Icons.forum_rounded),
            ),
          if (_phone != null && r.isActive)
            IconButton.filled(
              onPressed: () => callNumber(_phone!),
              icon: const Icon(Icons.call_rounded),
            ),
        ]),
      );

  Widget _panel(Ride r) {
    final next = _next(r.status);
    final target = r.status == RideStatus.accepted ? r.pickup : r.dropoff;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _passengerCard(r),
      RouteSummary(from: r.pickupName, to: r.dropoffName),
      if (r.note.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(children: [
            const Icon(Icons.edit_note_rounded, size: 20, color: Colors.black45),
            const SizedBox(width: 6),
            Expanded(child: Text(r.note, style: const TextStyle(fontSize: 13.5))),
          ]),
        ),
      const SizedBox(height: 12),
      Row(children: [
        const Text('الأجرة (نقداً)', style: TextStyle(color: Colors.black54)),
        const Spacer(),
        Text(iqd(r.fare),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 14),
      if (r.isActive && r.status != RideStatus.arrived)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OutlinedButton.icon(
            onPressed: () => openNavigation(target),
            icon: const Icon(Icons.navigation_outlined),
            label: Text(r.status == RideStatus.accepted
                ? 'ملاحة إلى الراكب'
                : 'ملاحة إلى الوجهة'),
          ),
        ),
      if (next != null)
        FilledButton(
          onPressed: () => _repo.setStatus(r.id, next.$2),
          child: Text(next.$1),
        ),
      if (r.isFinished)
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع')),
    ]);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Ride>(
        stream: _stream,
        builder: (context, snap) {
          final r = snap.data;
          if (r == null) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          _maybeRoute(r);
          final cs = Theme.of(context).colorScheme;
          final st = _statusStyle(r.status);
          return PopScope(
            canPop: r.isFinished,
            child: Scaffold(
              body: Stack(children: [
                FlutterMap(
                  options: MapOptions(
                    initialCameraFit: CameraFit.coordinates(
                      coordinates: [r.pickup, r.dropoff],
                      padding: const EdgeInsets.fromLTRB(60, 130, 60, 380),
                    ),
                    minZoom: 5,
                    maxZoom: 19,
                    interactionOptions: mapInteraction,
                  ),
                  children: [
                    baseTiles(MapStyle.light),
                    if (_line.isNotEmpty)
                      PolylineLayer(polylines: [routeLine(_line, cs.primary)]),
                    MarkerLayer(markers: [
                      pickupMarker(r.pickup),
                      destMarker(r.dropoff),
                      if (_me != null && r.isActive) carMarker(_me!),
                    ]),
                    mapAttribution(MapStyle.light),
                  ],
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: StatusPill(text: _title(r), color: st.$1, icon: st.$2),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SheetCard(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.64),
                      child: SingleChildScrollView(child: _panel(r)),
                    ),
                  ),
                ),
              ]),
            ),
          );
        },
      );
}
