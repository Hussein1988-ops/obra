import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_shared/ride_shared.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'tracking_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _key = GlobalKey<ScaffoldState>();
  final _map = MapController();
  final _search = TextEditingController();
  final _note = TextEditingController();
  final _repo = RideRepository();
  final _fare = const FareCalculator();
  final _uid = FirebaseAuth.instance.currentUser!.uid;

  LatLng? _me;
  Place? _dest;
  RouteInfo? _route;
  List<Place> _results = [];
  UserProfile? _profile;
  MapStyle _style = MapStyle.light;
  int _typeIndex = 0;
  int _passengers = 1;
  bool _routing = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    PlacesRepository.instance.ensureInit();
    _loadProfile();
    _locate();
    _resumeActive();
  }

  @override
  void dispose() {
    _search.dispose();
    _note.dispose();
    super.dispose();
  }

  void _toast(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

  Future<void> _loadProfile() async {
    try {
      final p = await ProfileService.load();
      if (mounted) setState(() => _profile = p);
    } catch (_) {}
  }

  /// إذا عندك رحلة جارية (مثلاً سكرت التطبيق) ترجعك لها.
  Future<void> _resumeActive() async {
    try {
      final rides = await _repo.watchPassengerRides(_uid).first;
      final active = rides.where((r) => r.isActive).toList();
      if (active.isNotEmpty && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TrackingScreen(rideId: active.first.id)),
        );
      }
    } catch (_) {}
  }

  Future<void> _locate() async {
    final p = await currentLatLng();
    if (!mounted) return;
    if (p == null) {
      _toast('فعّل خدمة الموقع وامنح التطبيق الصلاحية');
      return;
    }
    setState(() => _me = p);
    _map.move(p, 15.5);
  }

  void _cycleStyle() {
    setState(() => _style = _style.next);
    _toast(_style.label);
  }

  Future<void> _find() async {
    final q = _search.text;
    final local = await PlacesRepository.instance.search(q);
    if (mounted) setState(() => _results = local);
    final online = await GeocodingService.search(q);
    if (!mounted) return;
    setState(() => _results = [
          ...local,
          ...online.where((o) => !local.any((l) => l.name == o.name)),
        ].take(8).toList());
  }

  Future<void> _pick(Place pl) async {
    FocusScope.of(context).unfocus();
    setState(() => _results = []);
    await _setDest(pl.point, pl.name);
  }

  void _clearTrip() => setState(() {
        _dest = null;
        _route = null;
        _routing = false;
        _search.clear();
        _note.clear();
        _passengers = 1;
      });

  Future<void> _setDest(LatLng p, [String? name]) async {
    if (_me == null) {
      _toast('ننتظر تحديد موقعك أولاً');
      return;
    }
    setState(() {
      _routing = true;
      _dest = Place(name ?? 'الوجهة المحددة', p);
      _route = null;
    });
    final n = name ?? await GeocodingService.reverse(p);
    final r = await RoutingService.route(_me!, p);
    if (!mounted) return;
    setState(() {
      _dest = Place(n, p);
      _route = r;
      _routing = false;
    });
    if (r == null) {
      _toast('تعذر حساب المسار، تأكد من الإنترنت');
    } else {
      _map.fitCamera(CameraFit.coordinates(
        coordinates: r.points,
        padding: const EdgeInsets.fromLTRB(50, 150, 50, 380),
      ));
    }
  }

  int _priceFor(RideType t) =>
      _fare.calc(_route!.distanceKm, multiplier: t.multiplier);

  Future<void> _request() async {
    final r = _route, d = _dest;
    if (r == null || d == null || _me == null) return;
    setState(() => _busy = true);
    try {
      final profile = _profile ?? await ProfileService.load();
      final type = rideTypes[_typeIndex];
      final pickupName = await GeocodingService.reverse(_me!);
      final id = await _repo.create(
        Ride(
          id: '',
          passengerId: _uid,
          pickup: _me!,
          dropoff: d.point,
          pickupName: pickupName,
          dropoffName: d.name,
          distanceKm: r.distanceKm,
          fare: _priceFor(type),
          status: RideStatus.requested,
          rideType: type.id,
          passengers: _passengers,
          note: _note.text.trim(),
          passengerName: profile.name,
        ),
        phone: profile.phone,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      _clearTrip();
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => TrackingScreen(rideId: id)));
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        _toast('تعذر إرسال الطلب، تأكد من الإنترنت وحاول مرة ثانية');
      }
    }
  }

  // ---------------- واجهة ----------------

  Widget _searchBox() => Material(
        elevation: 5,
        shadowColor: Colors.black45,
        borderRadius: BorderRadius.circular(16),
        child: TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _find(),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'إلى أين تريد الذهاب؟',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() {
                      _search.clear();
                      _results = [];
                    }),
                  ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      );

  Widget _resultsList() => Container(
        margin: const EdgeInsets.only(top: 8),
        constraints: const BoxConstraints(maxHeight: 280),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12)],
        ),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            for (final r in _results)
              ListTile(
                dense: true,
                leading: const Icon(Icons.place_outlined),
                title: Text(r.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () => _pick(r),
              ),
          ],
        ),
      );

  Widget _welcomeSheet() => SheetCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            _profile == null || _profile!.name.isEmpty
                ? 'أهلاً بك'
                : 'أهلاً ${_profile!.name}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'اكتب اسم المكان بالأعلى أو اضغط على الخريطة لتحديد وجهتك.',
            style: TextStyle(color: Colors.black54, height: 1.5),
          ),
        ]),
      );

  Widget _typeSelector(ColorScheme cs) => SizedBox(
        height: 104,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: rideTypes.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final t = rideTypes[i];
            final sel = i == _typeIndex;
            return GestureDetector(
              onTap: () => setState(() {
                _typeIndex = i;
                if (_passengers > t.seats) _passengers = t.seats;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 124,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: sel ? cs.primaryContainer : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: sel ? cs.primary : const Color(0xFFE3E8EA),
                    width: sel ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: [
                      Icon(t.icon, size: 22, color: sel ? cs.primary : Colors.black54),
                      const SizedBox(width: 6),
                      Text(t.name,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ]),
                    Text(t.desc,
                        style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                    Text(iqd(_priceFor(t)),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  ],
                ),
              ),
            );
          },
        ),
      );

  Widget _passengersRow(RideType type) => Row(children: [
        const Icon(Icons.people_alt_outlined, color: Colors.black54),
        const SizedBox(width: 8),
        const Text('عدد الركاب', style: TextStyle(fontWeight: FontWeight.w600)),
        const Spacer(),
        IconButton.outlined(
          onPressed: _passengers > 1 ? () => setState(() => _passengers--) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 36,
          child: Text('$_passengers',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        IconButton.outlined(
          onPressed:
              _passengers < type.seats ? () => setState(() => _passengers++) : null,
          icon: const Icon(Icons.add),
        ),
      ]);

  Widget _tripSheet(ColorScheme cs) {
    final r = _route;
    final type = rideTypes[_typeIndex];
    return SheetCard(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.58),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            RouteSummary(from: 'موقعي الحالي', to: _dest!.name),
            if (_routing)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (r == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(children: [
                  const Text('تعذر حساب المسار', style: TextStyle(color: Colors.red)),
                  TextButton(
                    onPressed: () => _setDest(_dest!.point, _dest!.name),
                    child: const Text('إعادة المحاولة'),
                  ),
                ]),
              )
            else ...[
              const SizedBox(height: 12),
              Row(children: [
                InfoChip(
                    icon: Icons.route_rounded,
                    text: '${r.distanceKm.toStringAsFixed(1)} كم'),
                const SizedBox(width: 8),
                InfoChip(
                    icon: Icons.schedule_rounded,
                    text: '${r.durationMin.round()} دقيقة'),
              ]),
              const SizedBox(height: 14),
              _typeSelector(cs),
              const SizedBox(height: 12),
              _passengersRow(type),
              const SizedBox(height: 10),
              TextField(
                controller: _note,
                decoration: const InputDecoration(
                  hintText: 'ملاحظة للسائق (اختياري)، مثل: عند البوابة الزرقاء',
                  prefixIcon: Icon(Icons.edit_note_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F3F4),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(children: [
                  Icon(Icons.payments_outlined, color: Colors.black54),
                  SizedBox(width: 10),
                  Text('الدفع: نقداً للسائق', style: TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _busy ? null : _request,
                child: _busy
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text('اطلب ${type.name} • ${iqd(_priceFor(type))}'),
              ),
            ],
            TextButton(onPressed: _clearTrip, child: const Text('إلغاء الوجهة')),
          ]),
        ),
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
              const CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white,
                child: Icon(Icons.person_rounded, size: 34, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Text(_profile?.name ?? '',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              Text(_profile?.phone ?? '',
                  style: const TextStyle(color: Colors.white70)),
            ]),
          ),
          ListTile(
            leading: const Icon(Icons.history_rounded),
            title: const Text('رحلاتي'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const HistoryScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_outline_rounded),
            title: const Text('حسابي'),
            onTap: () async {
              Navigator.pop(context);
              await Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
              _loadProfile();
            },
          ),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
            onTap: () => FirebaseAuth.instance.signOut(),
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
            onTap: (_, p) => _setDest(p),
          ),
          children: [
            baseTiles(_style),
            if (_route != null)
              PolylineLayer(polylines: [routeLine(_route!.points, cs.primary)]),
            MarkerLayer(markers: [
              if (_me != null) meMarker(_me!),
              if (_dest != null) destMarker(_dest!.point),
            ]),
            mapAttribution(_style),
          ],
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Row(children: [
                MapButton(
                    icon: Icons.menu_rounded,
                    onTap: () => _key.currentState?.openDrawer()),
                const SizedBox(width: 10),
                Expanded(child: _searchBox()),
              ]),
              if (_results.isNotEmpty) _resultsList(),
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
                        myId: _uid, myName: _profile?.name ?? '', isDriver: false),
                    const SizedBox(height: 10),
                    MapButton(icon: Icons.layers_outlined, onTap: _cycleStyle),
                    const SizedBox(height: 10),
                    MapButton(icon: Icons.my_location_rounded, onTap: _locate),
                  ]),
                ]),
              ),
              _dest != null ? _tripSheet(cs) : _welcomeSheet(),
            ],
          ),
        ),
      ]),
    );
  }
}
