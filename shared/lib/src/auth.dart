import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// يعرض شاشة الدخول إذا ما مسجل، وإلا يعرض [home].
class AuthGate extends StatelessWidget {
  final String role; // 'passenger' | 'driver'
  final String title;
  final Widget home;
  const AuthGate({
    super.key,
    required this.role,
    required this.title,
    required this.home,
  });

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (_, s) {
          if (s.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          return s.data == null ? LoginScreen(role: role, title: title) : home;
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
  bool _register = false, _busy = false;
  String? _error;

  String _msg(String code) => switch (code) {
        'email-already-in-use' => 'هذا الرقم مسجل مسبقاً',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          'الرقم أو كلمة المرور غير صحيحة',
        _ => 'حدث خطأ، حاول مرة أخرى',
      };

  Future<void> _submit() async {
    final phone = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (phone.length < 8 ||
        _pass.text.length < 6 ||
        (_register && _name.text.trim().isEmpty)) {
      setState(() => _error = 'تأكد من الاسم ورقم الهاتف وكلمة المرور (6 أحرف على الأقل)');
      return;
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
        });
      } else {
        final c = await auth.signInWithEmailAndPassword(
            email: email, password: _pass.text);
        final d = await FirebaseFirestore.instance
            .collection('users')
            .doc(c.user!.uid)
            .get();
        if (d.data()?['role'] != widget.role) {
          await auth.signOut();
          if (mounted) setState(() => _error = 'هذا الحساب غير مسجل في هذا التطبيق');
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = _msg(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(widget.title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 24),
                  if (_register) ...[
                    TextField(
                        controller: _name,
                        decoration: const InputDecoration(
                            labelText: 'الاسم', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                          labelText: 'رقم الهاتف', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _pass,
                      obscureText: true,
                      decoration: const InputDecoration(
                          labelText: 'كلمة المرور', border: OutlineInputBorder())),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(_register ? 'إنشاء حساب' : 'تسجيل الدخول'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _register = !_register),
                    child: Text(_register ? 'عندي حساب' : 'حساب جديد'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
