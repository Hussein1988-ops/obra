import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_shared/ride_shared.dart';
import 'active_ride_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _radiusKm = 10.0;
  final _repo = RideRepository();
  final _map = MapController();
  StreamSubscription<LatLng>? _sub;
  LatLng? _me;
  bool _online = false;

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _toggle(bool v) async {
    if (v) {
      final p = await currentLatLng();
      if (p == null) {
        _toast('فعّل خدمة الموقع وامنح التطبيق الصلاحية');
        return;
      }
      _me = p;
      _map.move(p, 14);
      _sub = locationStream().listen((l) => setState(() => _me = l));
    } else {
      await _sub?.cancel();
      _sub = null;
    }
    setState(() => _online = v);
  }

  Future<void> _accept(Ride r) async {
    final ok = await _repo.accept(r.id, FirebaseAuth.instance.currentUser!.uid);
    if (!mounted) return;
    if (ok) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => ActiveRideScreen(rideId: r.id)));
    } else {
      _toast('سبقك سائق آخر على هذا الطلب');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Widget _requests() {
    if (!_online || _me == null) {
      return const Center(child: Text('أنت غير متصل. فعّل الاتصال لاستقبال الطلبات'));
    }
    return StreamBuilder<List<Ride>>(
      stream: _repo.watchRequests(),
      builder: (context, snap) {
        const d = Distance();
        final list = (snap.data ?? [])
            .map((r) => (r, d.distance(_me!, r.pickup) / 1000))
            .where((e) => e.$2 <= _radiusKm)
            .toList()
          ..sort((a, b) => a.$2.compareTo(b.$2));
        if (list.isEmpty) {
          return const Center(child: Text('لا توجد طلبات قريبة حالياً'));
        }
        return ListView(
          children: [
            for (final (r, km) in list)
              Card(
                child: ListTile(
                  title: Text('من: ${r.pickupName}', maxLines: 1),
                  subtitle: Text(
                      'إلى: ${r.dropoffName}\nيبعد ${km.toStringAsFixed(1)} كم • الرحلة ${r.distanceKm.toStringAsFixed(1)} كم • ${iqd(r.fare)}'),
                  isThreeLine: true,
                  trailing: FilledButton(
                      onPressed: () => _accept(r), child: const Text('قبول')),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('اوبرا سائق'),
          actions: [
            Switch(value: _online, onChanged: _toggle),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
          ],
        ),
        body: Column(children: [
          Expanded(
            flex: 3,
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(initialCenter: _me ?? baghdad, initialZoom: 13),
              children: [
                baseTiles(),
                MarkerLayer(markers: [
                  if (_me != null) pin(_me!, Icons.local_taxi, Colors.orange, size: 44),
                ]),
              ],
            ),
          ),
          Expanded(flex: 3, child: _requests()),
        ]),
      );
}
