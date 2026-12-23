import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'photo_picker.dart';
import 'widgets.dart';

/// يعرض شاشة الدخول إذا ما مسجل، وإلا يعرض [home].
class AuthGate extends StatelessWidget {
  final String role; // 'passenger' | 'driver'
  final String title;
  final Widget home;
  final bool allowAdmin; // يسمح لحساب الإدارة بالدخول من هذا التطبيق
  const AuthGate({
    super.key,
    required this.role,
    required this.title,
    required this.home,
    this.allowAdmin = false,
  });

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (_, s) {
          if (s.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          final user = s.data;
          if (user == null) return LoginScreen(role: role, title: title);
          return _RoleCheck(uid: user.uid, role: role, allowAdmin: allowAdmin, home: home);
        },
      );
}

/// يتأكد أن نوع الحساب يناسب هذا التطبيق. إذا لا، يعرض رسالة واضحة وزر تسجيل خروج.
class _RoleCheck extends StatefulWidget {
  final String uid, role;
  final bool allowAdmin;
  final Widget home;
  const _RoleCheck({
    required this.uid,
    required this.role,
    required this.allowAdmin,
    required this.home,
  });
  @override
  State<_RoleCheck> createState() => _RoleCheckState();
}

class _RoleCheckState extends State<_RoleCheck> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _stream =
      FirebaseFirestore.instance.collection('users').doc(widget.uid).snapshots();

  Widget _screen({required Widget top, required String message, bool logout = true}) =>
      Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: top),
                const SizedBox(height: 18),
                Text(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, height: 1.6)),
                const SizedBox(height: 22),
                if (logout)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('تسجيل الخروج'),
                  ),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, s) {
          if (s.hasError) {
            return _screen(
              top: const Icon(Icons.cloud_off_rounded, size: 60, color: Colors.black38),
              message: 'تعذر تحميل بيانات الحساب. تأكد من الإنترنت ثم أعد فتح التطبيق.',
            );
          }
          final role = s.data?.data()?['role'];
          if (role == null) {
            // الحساب لسا ينشأ (تسجيل جديد) أو يتحمل
            return _screen(
              top: const CircularProgressIndicator(),
              message: 'جاري تجهيز الحساب...',
            );
          }
          final ok = role == widget.role || (widget.allowAdmin && role == 'admin');
          if (!ok) {
            return _screen(
              top: const Icon(Icons.block_rounded, size: 64, color: Colors.red),
              message: role == 'driver'
                  ? 'هذا الحساب مسجل كسائق. استخدم تطبيق السائق.'
                  : role == 'passenger'
                      ? 'هذا الحساب مسجل كراكب. استخدم تطبيق الراكب.'
                      : 'هذا الحساب غير مسجل في هذا التطبيق.',
            );
          }
          return widget.home;
        },
      );
}

class LoginScreen extends StatefulWidget {
  final String role;
  final String title;
  const LoginScreen({super.key, required this.role, required this.title});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _car = TextEditingController();
  final _color = TextEditingController();
  final _plate = TextEditingController();
  final _whatsapp = TextEditingController();
  String? _photo;
  bool _register = false, _busy = false, _hide = true;
  String? _error;

  bool get _isDriver => widget.role == 'driver';

  String _msg(String code) => switch (code) {
        'email-already-in-use' => 'هذا الرقم مسجل مسبقاً',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          'الرقم أو كلمة المرور غير صحيحة',
        'network-request-failed' => 'تأكد من اتصال الإنترنت',
        _ => 'حدث خطأ، حاول مرة أخرى',
      };

  Future<void> _submit() async {
    final phone = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (phone.length < 8 || _pass.text.length < 6) {
      setState(() => _error = 'اكتب رقم هاتف صحيح وكلمة مرور (6 أحرف على الأقل)');
      return;
    }
    if (_register && _name.text.trim().isEmpty) {
      setState(() => _error = 'اكتب اسمك');
      return;
    }
    if (_register && _isDriver) {
      if (_name.text.trim().split(RegExp(r'\s+')).length < 3) {
        setState(() => _error = 'اكتب الاسم الثلاثي كاملاً');
        return;
      }
      if (_photo == null) {
        setState(() => _error = 'ضيف صورتك الشخصية');
        return;
      }
      if (_whatsapp.text.replaceAll(RegExp(r'\D'), '').length < 8) {
        setState(() => _error = 'اكتب رقم الواتساب');
        return;
      }
      if (_car.text.trim().isEmpty || _plate.text.trim().isEmpty) {
        setState(() => _error = 'اكتب نوع السيارة ورقم اللوحة');
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = FirebaseAuth.instance;
    final email = '$phone@ride.app';
    try {
      if (_register) {
        final c = await auth.createUserWithEmailAndPassword(
            email: email, password: _pass.text);
        await FirebaseFirestore.instance.collection('users').doc(c.user!.uid).set({
          'role': widget.role,
          'name': _name.text.trim(),
          'phone': phone,
          if (_isDriver) ...{
            'whatsapp': _whatsapp.text.replaceAll(RegExp(r'\D'), ''),
            'photo': _photo!,
            'carModel': _car.text.trim(),
            'carColor': _color.text.trim(),
            'plate': _plate.text.trim(),
          },
        });
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: _pass.text);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = _msg(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, IconData icon,
          {TextInputType? type, bool password = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: type,
          obscureText: password && _hide,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            suffixIcon: password
                ? IconButton(
                    icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _hide = !_hide),
                  )
                : null,
          ),
        ),
      );

  Widget _photoPicker() => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(children: [
          GestureDetector(
            onTap: () async {
              final p = await pickPhotoBase64(context);
              if (p != null && mounted) setState(() => _photo = p);
            },
            child: Stack(children: [
              UserAvatar(photo: _photo, radius: 48),
              Positioned(
                bottom: 0,
                left: 0,
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: const Icon(Icons.camera_alt_rounded, size: 17, color: Colors.white),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          const Text('الصورة الشخصية (مطلوبة)',
              style: TextStyle(color: Colors.black54, fontSize: 13)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 90, 24, 40),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [cs.primary, Color.lerp(cs.primary, Colors.black, 0.35)!],
              ),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
            ),
            child: Column(children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(Icons.local_taxi_rounded, size: 46, color: cs.primary),
                ),
              ),
              const SizedBox(height: 16),
              Text(widget.title,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                _isDriver ? 'اكسب مع كل رحلة' : 'رحلتك تبدأ من هنا',
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
            ]),
          ),
          FadeSlideIn(
            child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(_register ? 'إنشاء حساب جديد' : 'تسجيل الدخول',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              if (_register && _isDriver) _photoPicker(),
              if (_register)
                _field(_name, _isDriver ? 'الاسم الثلاثي' : 'الاسم', Icons.person_outline),
              _field(_phone, 'رقم الهاتف', Icons.phone_outlined, type: TextInputType.phone),
              if (_register && _isDriver)
                _field(_whatsapp, 'رقم الواتساب', Icons.chat_outlined, type: TextInputType.phone),
              _field(_pass, 'كلمة المرور', Icons.lock_outline, password: true),
              if (_register && _isDriver) ...[
                _field(_car, 'نوع السيارة (مثال: تويوتا كورولا)', Icons.directions_car_outlined),
                _field(_color, 'لون السيارة', Icons.palette_outlined),
                _field(_plate, 'رقم اللوحة', Icons.pin_outlined),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(_register ? 'إنشاء حساب' : 'دخول'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => setState(() {
                  _register = !_register;
                  _error = null;
                }),
                child: Text(_register ? 'عندي حساب، تسجيل الدخول' : 'ما عندي حساب، إنشاء حساب جديد'),
              ),
            ]),
          ),
          ),
        ]),
      ),
    );
  }
}
