import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:ride_shared/ride_shared.dart';
import 'admin/admin_home.dart';
import 'firebase_options.dart';
import 'driver_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const DriverApp());
}

class DriverApp extends StatelessWidget {
  const DriverApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'اوبرا سائق',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(const Color(0xFFEF6C00)),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const SplashGate(
          title: 'اوبرا سائق',
          subtitle: 'اكسب مع كل رحلة',
          child: AuthGate(
            role: 'driver',
            title: 'اوبرا سائق',
            allowAdmin: true,
            home: RoleRouter(),
          ),
        ),
      );
}

/// حساب الإدارة (role = admin) يفتح لوحة الإدارة، والباقي يفتح تطبيق السائق.
class RoleRouter extends StatefulWidget {
  const RoleRouter({super.key});
  @override
  State<RoleRouter> createState() => _RoleRouterState();
}

class _RoleRouterState extends State<RoleRouter> {
  late final Stream<UserProfile> _stream = ProfileService.watch();

  @override
  Widget build(BuildContext context) => StreamBuilder<UserProfile>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return snap.data!.role == 'admin' ? const AdminHome() : const DriverShell();
        },
      );
}
