import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_shared/ride_shared.dart';
import 'active_ride_screen.dart';
import 'earnings_screen.dart';
import 'profile_screen.dart';
import 'stats.dart';
import 'subscription_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _radiusKm = 10.0;
  final _key = GlobalKey<ScaffoldState>();
  final _repo = RideRepository();
  final _map = MapController();
  final _uid = FirebaseAuth.instance.currentUser!.uid;
  late final Stream<List<Ride>> _myRides = _repo.watchDriverRides(_uid);

  StreamSubscription<LatLng>? _locSub;
  StreamSubscription<List<Ride>>? _reqSub;
  StreamSubscription<UserProfile>? _profSub;
  List<Ride> _requests = [];
  LatLng? _me;
  bool _online = false;
  int _prevCount = 0;
  MapStyle _style = MapStyle.light;
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    _watchProfile();
    _locateOnce();
    _resumeActive();
  }

  @override
  void dispose() {
    _locSub?.cancel();
    _reqSub?.cancel();
    _profSub?.cancel();
    super.dispose();
  }

  void _toast(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

  bool get _subscribed => _profile?.subscriptionActive ?? false;

  void _openSubscription() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const SubscriptionScreen()));

  /// مباشر: إذا الإدارة فعّلت الاشتراك يتحدث التطبيق فوراً، وإذا انتهى يوقف الاستقبال.
  void _watchProfile() {
    _profSub = ProfileService.watch().listen((p) {
      if (!mounted) return;
      setState(() => _profile = p);
      if (_online && !p.subscriptionActive) {
        _goOffline();
        _toast('انتهى اشتراكك، جدّده لاستقبال الطلبات');
      }
    }, onError: (_) {});
  }

  Future<void> _locateOnce() async {
    final p = await currentLatLng();
    if (!mounted || p == null) return;
    setState(() => _me = p);
    _map.move(p, 15);
  }

  /// إذا عندك رحلة جارية ترجعك لها.
  Future<void> _resumeActive() async {
    try {
      final rides = await _myRides.first;
      final active = rides
          .where((r) =>
              r.status == RideStatus.accepted ||
              r.status == RideStatus.arrived ||
              r.status == RideStatus.onTrip)
          .toList();
      if (active.isNotEmpty && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ActiveRideScreen(rideId: active.first.id)),
        );
      }
    } catch (_) {}
  }

  Future<void> _goOnline() async {
    if (!_subscribed) {
      _toast('فعّل اشتراكك أولاً لاستقبال الطلبات');
      _openSubscription();
      return;
    }
    final p = await currentLatLng();
    if (p == null) {
      _toast('فعّل خدمة الموقع وامنح التطبيق الصلاحية');
      return;
    }
    setState(() {
      _me = p;
      _online = true;
    });
    _map.move(p, 15);
    _locSub = locationStream().listen((l) {
      if (mounted) setState(() => _me = l);
    });
    _reqSub = _repo.watchRequests().listen((list) {
      if (!mounted) return;
      setState(() => _requests = list);
      if (list.length > _prevCount) HapticFeedback.heavyImpact();
      _prevCount = list.length;
    });
  }

  Future<void> _goOffline() async {
    await _locSub?.cancel();
    await _reqSub?.cancel();
    _locSub = null;
    _reqSub = null;
    if (!mounted) return;
    setState(() {
      _online = false;
      _requests = [];
      _prevCount = 0;
    });
  }

  Future<void> _accept(Ride r) async {
    final p = _profile ?? await ProfileService.load();
    if (!p.subscriptionActive) {
      _toast('اشتراكك غير فعّال');
      return;
    }
    final ok = await _repo.accept(
      r.id,
      _uid,
      name: p.name,
      phone: p.phone,
      carInfo: p.carInfo,
      photo: p.photo,
      whatsapp: p.whatsapp,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => ActiveRideScreen(rideId: r.id)));
    } else {
      _toast('سبقك سائق آخر على هذا الطلب');
    }
  }

  List<(Ride, double)> get _nearby {
    if (_me == null) return [];
    const d = Distance();
    final l = _requests
        .map((r) => (r, d.distance(_me!, r.pickup) / 1000))
        .where((e) => e.$2 <= _radiusKm)
        .toList();
    l.sort((a, b) => a.$2.compareTo(b.$2));
    return l;
  }

  // ---------------- واجهة ----------------

  Widget _requestCard(Ride r, double km) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE3E8EA)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            InfoChip(icon: r.type.icon, text: r.type.name),
            const SizedBox(width: 8),
            InfoChip(icon: Icons.people_alt_outlined, text: '${r.passengers}'),
            const Spacer(),
            Text(iqd(r.fare),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 12),
          RouteSummary(from: r.pickupName, to: r.dropoffName),
          const SizedBox(height: 10),
          Text(
            'يبعد عنك ${km.toStringAsFixed(1)} كم • الرحلة ${r.distanceKm.toStringAsFixed(1)} كم',
            style: const TextStyle(color: Colors.black54, fontSize: 12.5),
          ),
          if (r.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [
                const Icon(Icons.edit_note_rounded, size: 18, color: Colors.black45),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(r.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13)),
                ),
              ]),
            ),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => _accept(r), child: const Text('قبول الطلب')),
        ]),
      );

  Widget _subscriptionBanner() {
    final p = _profile;
    if (p == null) return const SizedBox.shrink();
    if (!p.subscriptionActive) {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3E0),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.lock_outline_rounded, color: Color(0xFFEF6C00)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                p.everSubscribed
                    ? 'انتهى اشتراكك. جدّده حتى تستقبل الطلبات.'
                    : 'فعّل اشتراكك حتى تبدأ باستقبال طلبات الزبائن.',
                style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _openSubscription,
            child: Text(p.everSubscribed ? 'تجديد الاشتراك' : 'تفعيل الاشتراك'),
          ),
        ]),
      );
    }
    if (p.daysLeft <= 3) {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3E0),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          const Icon(Icons.schedule_rounded, color: Color(0xFFEF6C00)),
          const SizedBox(width: 10),
          Expanded(
            child: Text('ينتهي اشتراكك خلال ${p.daysLeft} يوم',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          TextButton(onPressed: _openSubscription, child: const Text('تجديد')),
        ]),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _offlineSheet() => SheetCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _subscriptionBanner(),
          StreamBuilder<List<Ride>>(
            stream: _myRides,
            builder: (context, snap) {
              final rides = snap.data ?? const <Ride>[];
              final now = DateTime.now();
              final today = statsFor(rides, (d) => isSameDay(d, now));
              return Row(children: [
                Expanded(
                  child: StatBox(
                      label: 'رحلات اليوم',
                      value: '${today.trips}',
                      icon: Icons.directions_car_rounded),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatBox(
                      label: 'أرباح اليوم',
                      value: iqd(today.total),
                      icon: Icons.payments_rounded),
                ),
              ]);
            },
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _subscribed ? _goOnline : null,
            icon: const Icon(Icons.power_settings_new_rounded),
            label: const Text('ابدأ العمل'),
          ),
        ]),
      );

  Widget _onlineSheet() {
    final list = _nearby;
    return SheetCard(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Text('الطلبات القريبة (${list.length})',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const Spacer(),
            TextButton.icon(
              onPressed: _goOffline,
              icon: const Icon(Icons.stop_circle_outlined, color: Colors.red),
              label: const Text('إيقاف', style: TextStyle(color: Colors.red)),
            ),
          ]),
          const SizedBox(height: 6),
          Flexible(
            child: list.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.hourglass_empty_rounded, size: 44, color: Colors.black26),
                      SizedBox(height: 10),
                      Text('بانتظار طلبات جديدة...',
                          style: TextStyle(color: Colors.black54)),
                    ]),
                  )
                : ListView(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    children: [for (final e in list) _requestCard(e.$1, e.$2)],
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _drawer(ColorScheme cs) => Drawer(
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 60, 20, 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [cs.primary, Color.lerp(cs.primary, Colors.black, 0.35)!],
              ),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              UserAvatar(photo: _profile?.photo, radius: 32),
              const SizedBox(height: 12),
              Text(_profile?.name ?? '',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              Text(_profile?.carInfo ?? '',
                  style: const TextStyle(color: Colors.white70)),
            ]),
          ),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: const Text('الأرباح والرحلات'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const EarningsScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: const Text('الاشتراك'),
            subtitle: Text(_subscribed
                ? 'فعّال حتى ${fmtDate(_profile!.subscriptionUntil!)}'
                : 'غير مفعّل'),
            onTap: () {
              Navigator.pop(context);
              _openSubscription();
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_outline_rounded),
            title: const Text('حسابي وسيارتي'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
            },
          ),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
            onTap: () async {
              await _goOffline();
              await FirebaseAuth.instance.signOut();
            },
          ),
          const SizedBox(height: 12),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      key: _key,
      drawer: _drawer(cs),
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: _me ?? samawah,
            initialZoom: 14,
            minZoom: 5,
            maxZoom: 19,
            interactionOptions: mapInteraction,
          ),
          children: [
            baseTiles(_style),
            MarkerLayer(markers: [
              if (_me != null) carMarker(_me!),
              if (_online)
                for (final e in _nearby) pickupMarker(e.$1.pickup),
            ]),
            mapAttribution(_style),
          ],
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              MapButton(
                  icon: Icons.menu_rounded, onTap: () => _key.currentState?.openDrawer()),
              const SizedBox(width: 10),
              Expanded(
                child: StatusPill(
                  text: _online ? 'متصل - بانتظار الطلبات' : 'غير متصل',
                  color: _online ? const Color(0xFF2E7D32) : Colors.grey,
                  icon: _online ? Icons.circle : Icons.circle_outlined,
                ),
              ),
            ]),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(children: [
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    ChatButton(
                        myId: _uid, myName: _profile?.name ?? '', isDriver: true),
                    const SizedBox(height: 10),
                    MapButton(
                      icon: Icons.layers_outlined,
                      onTap: () {
                        setState(() => _style = _style.next);
                        _toast(_style.label);
                      },
                    ),
                    const SizedBox(height: 10),
                    MapButton(icon: Icons.my_location_rounded, onTap: _locateOnce),
                  ]),
                ]),
              ),
              _online ? _onlineSheet() : _offlineSheet(),
            ],
          ),
        ),
      ]),
    );
  }
}
