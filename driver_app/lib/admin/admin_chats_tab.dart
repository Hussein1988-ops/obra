import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ride_shared/ride_shared.dart';

class AdminChatsTab extends StatefulWidget {
  const AdminChatsTab({super.key});
  @override
  State<AdminChatsTab> createState() => _AdminChatsTabState();
}

class _AdminChatsTabState extends State<AdminChatsTab> {
  late final Stream<List<ChatSummary>> _stream = ChatRepository().watchSupport();
  final _adminId = FirebaseAuth.instance.currentUser!.uid;

  String _time(DateTime? d) =>
      d == null ? '' : (isSameDay(d, DateTime.now()) ? fmtHm(d) : fmtDate(d));

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ChatSummary>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('تعذر تحميل المحادثات'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          if (list.isEmpty) {
            return const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.forum_outlined, size: 60, color: Colors.black26),
                SizedBox(height: 10),
                Text('ما توجد رسائل بعد', style: TextStyle(color: Colors.black54)),
              ]),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final c = list[i];
              final unread = c.unreadForAdmin;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE3E8EA)),
                ),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFDDE3E6),
                    child: Icon(Icons.person_rounded, color: Colors.black54),
                  ),
                  title: Text(c.userName.isEmpty ? 'مستخدم' : c.userName,
                      style: TextStyle(
                          fontWeight: unread ? FontWeight.w900 : FontWeight.w700)),
                  subtitle: Text(
                    c.lastMessage.isEmpty ? 'محادثة جديدة' : c.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_time(c.lastAt),
                          style: const TextStyle(fontSize: 11.5, color: Colors.black45)),
                      const SizedBox(height: 4),
                      if (unread)
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        chatId: c.id,
                        myId: _adminId,
                        adminView: true,
                        title: c.userName.isEmpty ? 'مستخدم' : c.userName,
                        subtitle: 'مراسلة الدعم',
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
}
