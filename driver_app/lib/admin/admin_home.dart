import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';
import 'admin_chats_tab.dart';
import 'admin_service.dart';
import 'drivers_tab.dart';
import 'payments_tab.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});
  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _tab = 0;
  late final Stream<List<PaymentRequest>> _pay = AdminService.watchPayments();
  late final Stream<List<ChatSummary>> _support = ChatRepository().watchSupport();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('لوحة إدارة اوبرا'),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
          ],
        ),
        body: IndexedStack(
          index: _tab,
          children: const [DriversTab(), PaymentsTab(), AdminChatsTab()],
        ),
        bottomNavigationBar: StreamBuilder<List<PaymentRequest>>(
          stream: _pay,
          builder: (context, ps) {
            final pending = (ps.data ?? const <PaymentRequest>[]).where((p) => p.pending).length;
            return StreamBuilder<List<ChatSummary>>(
              stream: _support,
              builder: (context, cs) {
                final unread =
                    (cs.data ?? const <ChatSummary>[]).where((c) => c.unreadForAdmin).length;
                return NavigationBar(
                  selectedIndex: _tab,
                  onDestinationSelected: (i) => setState(() => _tab = i),
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.groups_outlined),
                      selectedIcon: Icon(Icons.groups_rounded),
                      label: 'السائقون',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: pending > 0,
                        label: Text('$pending'),
                        child: const Icon(Icons.payments_outlined),
                      ),
                      selectedIcon: const Icon(Icons.payments_rounded),
                      label: 'الدفعات',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: unread > 0,
                        label: Text('$unread'),
                        child: const Icon(Icons.forum_outlined),
                      ),
                      selectedIcon: const Icon(Icons.forum_rounded),
                      label: 'المحادثات',
                    ),
                  ],
                );
              },
            );
          },
        ),
      );
}
