import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';
import 'subscription_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool embedded; // true لما يكون تبويب (بدون زر رجوع)
  const ProfileScreen({super.key, this.embedded = false});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  final _whatsapp = TextEditingController();
  final _car = TextEditingController();
  final _color = TextEditingController();
  final _plate = TextEditingController();
  String _phone = '';
  String _photo = '';
  bool _loading = true, _saving = false;

  @override
  void initState() {
    super.initState();
    ProfileService.load().then((p) {
      if (!mounted) return;
      setState(() {
        _name.text = p.name;
        _whatsapp.text = p.whatsapp;
        _car.text = p.carModel;
        _color.text = p.carColor;
        _plate.text = p.plate;
        _phone = p.phone;
        _photo = p.photo;
        _loading = false;
      });
    }).catchError((_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _whatsapp.dispose();
    _car.dispose();
    _color.dispose();
    _plate.dispose();
    super.dispose();
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _save() async {
    if (_name.text.trim().split(RegExp(r'\s+')).length < 3) {
      _toast('اكتب الاسم الثلاثي كاملاً');
      return;
    }
    if (_car.text.trim().isEmpty || _plate.text.trim().isEmpty) {
      _toast('اكتب نوع السيارة ورقم اللوحة');
      return;
    }
    setState(() => _saving = true);
    try {
      await ProfileService.update({
        'name': _name.text.trim(),
        'whatsapp': _whatsapp.text.replaceAll(RegExp(r'\D'), ''),
        'carModel': _car.text.trim(),
        'carColor': _color.text.trim(),
        'plate': _plate.text.trim(),
        'photo': _photo,
      });
      if (mounted) {
        if (widget.embedded) {
          setState(() => _saving = false);
          _toast('تم الحفظ');
        } else {
          Navigator.pop(context);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        _toast('تعذر الحفظ، حاول مرة ثانية');
      }
    }
  }

  Widget _f(TextEditingController c, String label, IconData icon,
          {TextInputType? type}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: c,
          keyboardType: type,
          decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('حسابي وسيارتي')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(20), children: [
                Center(
                  child: GestureDetector(
                    onTap: () async {
                      final p = await pickPhotoBase64(context);
                      if (p != null && mounted) setState(() => _photo = p);
                    },
                    child: Stack(children: [
                      UserAvatar(photo: _photo, radius: 50),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        child: CircleAvatar(
                          radius: 17,
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          child: const Icon(Icons.camera_alt_rounded,
                              size: 18, color: Colors.white),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 18),
                _SubscriptionCard(),
                const SizedBox(height: 18),
                _f(_name, 'الاسم الثلاثي', Icons.person_outline_rounded),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  child: Text(_phone),
                ),
                const SizedBox(height: 14),
                _f(_whatsapp, 'رقم الواتساب', Icons.chat_outlined, type: TextInputType.phone),
                const Text('بيانات السيارة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                _f(_car, 'نوع السيارة', Icons.directions_car_outlined),
                _f(_color, 'اللون', Icons.palette_outlined),
                _f(_plate, 'رقم اللوحة', Icons.pin_outlined),
                const SizedBox(height: 10),
                FilledButton(onPressed: _saving ? null : _save, child: const Text('حفظ')),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: () async {
                    if (!widget.embedded) Navigator.pop(context);
                    await FirebaseAuth.instance.signOut();
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('تسجيل الخروج'),
                ),
              ]),
      );
}


/// بطاقة حالة الاشتراك (تتحدث مباشرة) وتفتح شاشة الاشتراك.
class _SubscriptionCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StreamBuilder<UserProfile>(
        stream: ProfileService.watch(),
        builder: (context, snap) {
          final p = snap.data;
          if (p == null) return const SizedBox.shrink();
          final active = p.subscriptionActive;
          final color = active ? const Color(0xFF2E7D32) : const Color(0xFFD84315);
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
            ),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.black, 0.3)!]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                Icon(active ? Icons.verified_rounded : Icons.lock_outline_rounded,
                    color: Colors.white, size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(active ? 'اشتراكك فعّال' : 'الاشتراك غير فعّال',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(
                      active
                          ? 'ينتهي ${fmtDate(p.subscriptionUntil!)} (متبقي ${p.daysLeft} يوم)'
                          : 'اضغط للتفعيل أو التجديد',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ]),
                ),
                const Icon(Icons.chevron_left_rounded, color: Colors.white),
              ]),
            ),
          );
        },
      );
}
