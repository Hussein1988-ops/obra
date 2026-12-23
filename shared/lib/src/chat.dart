import 'package:cloud_firestore/cloud_firestore.dart';
import 'ride.dart';

DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : null;

class ChatMessage {
  final String id, senderId, text;
  final DateTime? createdAt;
  const ChatMessage(this.id, this.senderId, this.text, this.createdAt);
}

class ChatSummary {
  final String id, kind, lastMessage, lastSender, userId, userName;
  final List<String> members;
  final Map<String, String> names;
  final DateTime? lastAt;
  final Map<String, DateTime> seen;

  const ChatSummary({
    required this.id,
    required this.kind,
    required this.lastMessage,
    required this.lastSender,
    required this.userId,
    required this.userName,
    required this.members,
    required this.names,
    required this.lastAt,
    required this.seen,
  });

  bool get isSupport => kind == 'support';

  factory ChatSummary.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    final seen = <String, DateTime>{};
    (m['seen'] as Map?)?.forEach((k, v) {
      final t = _ts(v);
      if (t != null) seen[k as String] = t;
    });
    final names = <String, String>{};
    (m['names'] as Map?)?.forEach((k, v) => names[k as String] = (v ?? '') as String);
    return ChatSummary(
      id: d.id,
      kind: (m['kind'] ?? 'ride') as String,
      lastMessage: (m['lastMessage'] ?? '') as String,
      lastSender: (m['lastSender'] ?? '') as String,
      userId: (m['userId'] ?? '') as String,
      userName: (m['userName'] ?? '') as String,
      members: List<String>.from(m['members'] ?? const []),
      names: names,
      lastAt: _ts(m['lastAt']),
      seen: seen,
    );
  }

  /// رسالة جديدة غير مقروءة لهذا المستخدم؟
  bool unreadFor(String uid) {
    final at = lastAt;
    if (at == null || lastSender.isEmpty || lastSender == uid) return false;
    final s = seen[uid];
    return s == null || s.isBefore(at);
  }

  /// رسالة جديدة من المستخدم لم تقرأها الإدارة؟
  bool get unreadForAdmin {
    final at = lastAt;
    if (!isSupport || at == null || lastSender != userId) return false;
    final s = seen['admin'];
    return s == null || s.isBefore(at);
  }

  String otherName(String uid) {
    for (final m in members) {
      if (m != uid) {
        final n = names[m];
        return (n == null || n.isEmpty) ? 'مستخدم' : n;
      }
    }
    return 'مستخدم';
  }
}

class ChatRepository {
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _chats => _db.collection('chats');

  static String supportChatId(String uid) => 'support_$uid';

  Future<void> _ensure(String id, Map<String, dynamic> data) async {
    try {
      await _chats.doc(id).set(data, SetOptions(merge: true));
    } catch (_) {}
  }

  /// محادثة بين الراكب والسائق لرحلة معينة (بعد قبول الطلب).
  Future<String> ensureRideChat(Ride r) async {
    final id = 'ride_${r.id}';
    await _ensure(id, {
      'kind': 'ride',
      'rideId': r.id,
      'members': [r.passengerId, r.driverId],
      'names': {
        r.passengerId: r.passengerName.isEmpty ? 'الراكب' : r.passengerName,
        r.driverId!: r.driverName ?? 'السائق',
      },
    });
    return id;
  }

  /// محادثة بين مستخدم (راكب أو سائق) والإدارة.
  Future<String> ensureSupportChat(String userId, String userName) async {
    final id = supportChatId(userId);
    await _ensure(id, {
      'kind': 'support',
      'userId': userId,
      'userName': userName,
      'members': [userId],
    });
    return id;
  }

  Stream<List<ChatSummary>> watchMine(String uid) => _chats
      .where('members', arrayContains: uid)
      .snapshots()
      .map(_sorted);

  Stream<List<ChatSummary>> watchSupport() =>
      _chats.where('kind', isEqualTo: 'support').snapshots().map(_sorted);

  static List<ChatSummary> _sorted(QuerySnapshot<Map<String, dynamic>> s) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    final l = s.docs.map(ChatSummary.fromDoc).toList();
    l.sort((a, b) => (b.lastAt ?? epoch).compareTo(a.lastAt ?? epoch));
    return l;
  }

  Stream<ChatSummary> watchChat(String id) =>
      _chats.doc(id).snapshots().where((s) => s.exists).map(ChatSummary.fromDoc);

  Stream<List<ChatMessage>> watchMessages(String id) => _chats
      .doc(id)
      .collection('messages')
      .orderBy('createdAt')
      .limitToLast(300)
      .snapshots()
      .map((s) => s.docs
          .map((d) => ChatMessage(
                d.id,
                (d.data()['senderId'] ?? '') as String,
                (d.data()['text'] ?? '') as String,
                _ts(d.data()['createdAt']),
              ))
          .toList());

  Future<void> send(String chatId, String uid, String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    final ref = _chats.doc(chatId);
    final batch = _db.batch();
    batch.set(ref.collection('messages').doc(), {
      'senderId': uid,
      'text': t,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(ref, {
      'lastMessage': t.length > 80 ? t.substring(0, 80) : t,
      'lastSender': uid,
      'lastAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> markSeen(String chatId, String key) async {
    try {
      await _chats.doc(chatId).update({'seen.$key': FieldValue.serverTimestamp()});
    } catch (_) {}
  }
}
