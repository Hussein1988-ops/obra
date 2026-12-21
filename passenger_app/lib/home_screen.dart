import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_shared/ride_shared.dart';
import 'tracking_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _map = MapController();
  final _search = TextEditingController();
  final _repo = RideRepository();
  final _fare = const FareCalculator();
  LatLng? _me;
  Place? _dest;
  RouteInfo? _route;
  int? _price;
  List<Place> _results = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _locate() async {
    final p = await currentLatLng();
    if (!mounted) return;
    if (p == null) {
      _toast('فعّل خدمة الموقع وامنح التطبيق الصلاحية');
      return;
    }
    setState(() => _me = p);
    _map.move(p, 15);
  }

  Future<void> _find() async {
    final r = await GeocodingService.search(_search.text);
    if (mounted) setState(() => _results = r);
  }

  Future<void> _pick(Place pl) async {
    FocusScope.of(context).unfocus();
    setState(() => _results = []);
    await _setDest(pl.point, pl.name);
  }

  Future<void> _setDest(LatLng p, [String? name]) async {
    if (_me == null) {
      _toast('ننتظر تحديد موقعك أولاً');
      return;
    }
    setState(() {
      _busy = true;
      _dest = Place(name ?? 'الوجهة المحددة', p);
      _route = null;
    });
    final n = name ?? await GeocodingService.reverse(p);
    final r = await RoutingService.route(_me!, p);
    if (!mounted) return;
    setState(() {
      _dest = Place(n, p);
      _route = r;
      _price = r == null ? null : _fare.calc(r.distanceKm);
      _busy = false;
    });
    if (r == null) {
      _toast('تعذر حساب المسار');
    } else {
      _map.fitCamera(CameraFit.coordinates(
        coordinates: r.points,
        padding: const EdgeInsets.fromLTRB(40, 120, 40, 280),
      ));
    }
  }

  Future<void> _request() async {
    final r = _route, d = _dest;
    if (r == null || d == null || _me == null || _price == null) return;
    setState(() => _busy = true);
    final pickupName = await GeocodingService.reverse(_me!);
    final id = await _repo.create(Ride(
      id: '',
      passengerId: FirebaseAuth.instance.currentUser!.uid,
      pickup: _me!,
      dropoff: d.point,
      pickupName: pickupName,
      dropoffName: d.name,
      distanceKm: r.distanceKm,
      fare: _price!,
      status: RideStatus.requested,
    ));
    if (!mounted) return;
    setState(() {
      _busy = false;
      _dest = null;
      _route = null;
      _price = null;
    });
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => TrackingScreen(rideId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final hasTrip = _dest != null;
    return Scaffold(
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: _me ?? baghdad,
            initialZoom: 13,
            onTap: (_, p) => _setDest(p),
          ),
          children: [
            baseTiles(),
            if (_route != null)
              PolylineLayer(polylines: [
                Polyline(points: _route!.points, strokeWidth: 5, color: Colors.teal)
              ]),
            MarkerLayer(markers: [
              if (_me != null) pin(_me!, Icons.my_location, Colors.blue),
              if (_dest != null) pin(_dest!.point, Icons.location_on, Colors.red),
            ]),
          ],
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Material(
                elevation: 3,
                borderRadius: BorderRadius.circular(12),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _find(),
                  decoration: InputDecoration(
                    hintText: 'إلى أين تريد الذهاب؟',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.logout),
                      onPressed: () => FirebaseAuth.instance.signOut(),
                    ),
                    border: InputBorder.none,
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              if (_results.isNotEmpty)
                Material(
                  elevation: 3,
                  child: Column(
                    children: [
                      for (final r in _results)
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.place_outlined),
                          title: Text(r.name, maxLines: 2),
                          onTap: () => _pick(r),
                        ),
                    ],
                  ),
                ),
            ]),
          ),
        ),
        Positioned(
          right: 12,
          bottom: hasTrip ? 240 : 24,
          child: FloatingActionButton.small(
              onPressed: _locate, child: const Icon(Icons.gps_fixed)),
        ),
        if (hasTrip)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Card(
              margin: const EdgeInsets.all(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_dest!.name,
                        maxLines: 2, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (_route != null)
                      Text(
                          '${_route!.distanceKm.toStringAsFixed(1)} كم • ${_route!.durationMin.round()} دقيقة • ${iqd(_price!)}'),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: (_busy || _route == null) ? null : _request,
                          child: _busy
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('اطلب سيارة (الدفع نقداً)'),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() {
                          _dest = null;
                          _route = null;
                          _price = null;
                        }),
                        icon: const Icon(Icons.close),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
