import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  void _toast(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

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

  Future<void> _share(Ride r) async {
    final t = 'رحلتي مع اوبرا\n'
        'السائق: ${r.driverName ?? ''}\n'
        'السيارة: ${r.carInfo ?? ''}\n'
        'من: ${r.pickupName}\n'
        'إلى: ${r.dropoffName}';
    await Clipboard.setData(ClipboardData(text: t));
    _toast('تم نسخ تفاصيل الرحلة، الصقها بواتساب لمشاركتها');
  }

  String _label(Ride r) {
    if (r.isUpcoming) {
      return r.status == RideStatus.requested ? 'حجز مسبق • بانتظار سائق' : 'تم تأكيد حجزك';
    }
    return r.status.label;
  }

  (Color, IconData, bool) _statusStyle(RideStatus s) => switch (s) {
        RideStatus.requested => (const Color(0xFFEF6C00), Icons.search_rounded, true),
        RideStatus.accepted => (const Color(0xFF1E88E5), Icons.local_taxi_rounded, false),
        RideStatus.arrived => (const Color(0xFF2E7D32), Icons.place_rounded, false),
        RideStatus.onTrip => (const Color(0xFF00897B), Icons.navigation_rounded, false),
        RideStatus.completed => (const Color(0xFF2E7D32), Icons.check_circle_rounded, false),
        RideStatus.cancelled => (Colors.red, Icons.cancel_rounded, false),
      };

  Widget _driverCard(Ride r) => FadeSlideIn(
        key: const ValueKey('driver'),
        child: Container(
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
        ),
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
      if (r.status == RideStatus.completed)
        const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Column(children: [
            AnimatedCheck(),
            SizedBox(height: 10),
            Text('وصلت بالسلامة',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          ]),
        ),
      if (hasDriver) _driverCard(r),
      if (r.scheduledAt != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              Icon(Icons.event_rounded, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(fmtDateTime(r.scheduledAt!),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              if (r.isUpcoming)
                Text(untilText(r.scheduledAt!),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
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
      if (hasDriver && r.isActive)
        TextButton.icon(
          onPressed: () => _share(r),
          icon: const Icon(Icons.ios_share_rounded),
          label: const Text('مشاركة تفاصيل الرحلة'),
        ),
      if (r.status == RideStatus.requested || r.status == RideStatus.accepted)
        OutlinedButton(
          onPressed: () => _confirmCancel(r),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
          child: Text(r.scheduledAt != null ? 'إلغاء الحجز' : 'إلغاء الرحلة'),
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
            canPop: r.isFinished || r.isUpcoming,
            child: Scaffold(
              body: Stack(children: [
                FlutterMap(
                  options: MapOptions(
                    initialCameraFit: CameraFit.coordinates(
                      coordinates: [r.pickup, r.dropoff],
                      padding: const EdgeInsets.fromLTRB(60, 130, 60, 360),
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
                      if (r.status == RideStatus.requested && !r.isUpcoming)
                        Marker(
                          point: r.pickup,
                          width: 140,
                          height: 140,
                          child: PulseDot(color: cs.primary, size: 140),
                        )
                      else
                        pickupMarker(r.pickup),
                      destMarker(r.dropoff),
                      if (r.driverLocation != null && r.isActive && !r.isUpcoming)
                        carMarker(r.driverLocation!),
                    ]),
                    mapAttribution(MapStyle.light),
                  ],
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      if (r.isUpcoming || r.isFinished)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 10),
                          child: MapButton(
                            icon: Icons.arrow_forward_rounded,
                            onTap: () => Navigator.pop(context),
                          ),
                        ),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: StatusPill(
                            key: ValueKey(r.status.name + r.isUpcoming.toString()),
                            text: _label(r),
                            color: st.$1,
                            icon: st.$2,
                            busy: st.$3 && !r.isUpcoming,
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SheetCard(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.66),
                      child: SingleChildScrollView(
                        child: AnimatedSize(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: _panel(r),
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          );
        },
      );
}
