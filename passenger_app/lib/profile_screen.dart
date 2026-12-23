import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';

class ProfileScreen extends StatefulWidget {
  final bool embedded; // true لما يكون تبويب (بدون زر رجوع)
  const ProfileScreen({super.key, this.embedded = false});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  String _phone = '';
  bool _loading = true, _saving = false;

  @override
  void initState() {
    super.initState();
    ProfileService.load().then((p) {
      if (!mounted) return;
      setState(() {
        _name.text = p.name;
        _phone = p.phone;
        _loading = false;
      });
    }).catchError((_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await ProfileService.update({'name': _name.text.trim()});
      if (mounted) {
        if (widget.embedded) {
          setState(() => _saving = false);
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم الحفظ'), behavior: SnackBarBehavior.floating));
        } else {
          Navigator.pop(context);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تعذر الحفظ، حاول مرة ثانية')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('حسابي')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(20), children: [
                const Center(
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: Color(0xFFE0F2F1),
                    child: Icon(Icons.person_rounded, size: 50, color: Color(0xFF00897B)),
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'الاسم',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  child: Text(_phone),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('حفظ'),
                ),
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
