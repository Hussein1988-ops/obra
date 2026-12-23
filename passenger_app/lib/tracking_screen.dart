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
  late final Stream<Ride> _stream = _repo.watch(widget.rideId);
  final _comment = TextEditingController();
  List<LatLng> _line = [];
  bool _routeLoaded = false;
  int _stars = 5;
  bool _sent = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _loadRoute(Ride r) {
    if (_routeLoaded) return;
    _routeLoaded = true;
    RoutingService.route(r.pickup, r.dropoff).then((x) {
      if (mounted && x != null) setState(() => _line = x.points);
    });
  }

  Future<void> _confirmCancel(Ride r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('إلغاء الرحلة؟'),
        content: const Text('هل أنت متأكد من إلغاء الطلب؟'),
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

  (Color, IconData, bool) _statusStyle(RideStatus s) => switch (s) {
        RideStatus.requested => (const Color(0xFFEF6C00), Icons.search_rounded, true),
        RideStatus.accepted => (const Color(0xFF1E88E5), Icons.local_taxi_rounded, false),
        RideStatus.arrived => (const Color(0xFF2E7D32), Icons.place_rounded, false),
        RideStatus.onTrip => (const Color(0xFF00897B), Icons.navigation_rounded, false),
        RideStatus.completed => (const Color(0xFF2E7D32), Icons.check_circle_rounded, false),
        RideStatus.cancelled => (Colors.red, Icons.cancel_rounded, false),
      };

  Widget _driverCard(Ride r) => Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F3F4),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          UserAvatar(photo: r.driverPhoto, radius: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.driverName ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              if ((r.carInfo ?? '').isNotEmpty)
                Text(r.carInfo!,
                    style: const TextStyle(color: Colors.black54, fontSize: 13)),
            ]),
          ),
          if (r.driverId != null && r.isActive)
            IconButton.filledTonal(
              onPressed: () => openRideChat(context, r, isDriver: false),
              icon: const Icon(Icons.forum_rounded),
            ),
          if ((r.driverWhatsapp ?? '').isNotEmpty && r.isActive)
            IconButton.filledTonal(
              onPressed: () => openWhatsApp(r.driverWhatsapp!),
              icon: const Icon(Icons.chat_rounded),
            ),
          if (r.driverPhone != null && r.isActive)
            IconButton.filled(
              onPressed: () => callNumber(r.driverPhone!),
              icon: const Icon(Icons.call_rounded),
            ),
        ]),
      );

  Widget _ratingBox(Ride r) {
    if (r.rating != null || _sent) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Center(
          child: Text('شكراً لتقييمك',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع')),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Center(
        child: Text('كيف كانت رحلتك؟',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      const SizedBox(height: 10),
      Center(child: StarRating(value: _stars, onChanged: (v) => setState(() => _stars = v))),
      const SizedBox(height: 10),
      TextField(
        controller: _comment,
        decoration: const InputDecoration(hintText: 'تعليق (اختياري)'),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () async {
          setState(() => _sent = true);
          try {
            await _repo.rate(r.id, _stars, _comment.text.trim());
          } catch (_) {}
        },
        child: const Text('إرسال التقييم'),
      ),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('تخطي')),
    ]);
  }

  Widget _panel(Ride r) {
    final hasDriver = r.driverName != null && r.status != RideStatus.cancelled;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (hasDriver) _driverCard(r),
      RouteSummary(from: r.pickupName, to: r.dropoffName),
      const SizedBox(height: 12),
      Row(children: [
        InfoChip(icon: r.type.icon, text: r.type.name),
        const SizedBox(width: 8),
        InfoChip(icon: Icons.people_alt_outlined, text: '${r.passengers}'),
        const Spacer(),
        Text(iqd(r.fare),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      ]),
      const Padding(
        padding: EdgeInsets.only(top: 4),
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text('الدفع نقداً', style: TextStyle(color: Colors.black54, fontSize: 12)),
        ),
      ),
      const SizedBox(height: 12),
      if (r.status == RideStatus.requested || r.status == RideStatus.accepted)
        OutlinedButton(
          onPressed: () => _confirmCancel(r),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
          child: const Text('إلغاء الرحلة'),
        ),
      if (r.status == RideStatus.completed) _ratingBox(r),
      if (r.status == RideStatus.cancelled)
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
          _loadRoute(r);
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
                      padding: const EdgeInsets.fromLTRB(60, 130, 60, 340),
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
                      if (r.driverLocation != null && r.isActive)
                        carMarker(r.driverLocation!),
                    ]),
                    mapAttribution(MapStyle.light),
                  ],
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: StatusPill(
                        text: r.status.label,
                        color: st.$1,
                        icon: st.$2,
                        busy: st.$3,
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SheetCard(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.62),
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
