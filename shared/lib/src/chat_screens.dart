import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'chat.dart';
import 'format.dart';
import 'ride.dart';
import 'widgets.dart';

const passengerQuickReplies = ['أنا بالانتظار', 'وين وصلت؟', 'ممكن تتصل بي؟', 'شكراً'];
const driverQuickReplies = ['أنا بالطريق إليك', 'وصلت', 'ممكن موقعك بالضبط؟', 'شكراً'];

/// يفتح محادثة الرحلة بين الراكب والسائق.
Future<void> openRideChat(BuildContext context, Ride r, {required bool isDriver}) async {
  final me = FirebaseAuth.instance.currentUser!.uid;
  final id = await ChatRepository().ensureRideChat(r);
  if (!context.mounted) return;
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatScreen(
        chatId: id,
        myId: me,
        title: isDriver
            ? (r.passengerName.isEmpty ? 'الراكب' : r.passengerName)
            : (r.driverName ?? 'السائق'),
        subtitle: 'محادثة الرحلة',
        quickReplies: isDriver ? driverQuickReplies : passengerQuickReplies,
      ),
    ),
  );
}

/// يفتح محادثة المستخدم مع الإدارة.
Future<void> openSupportChat(BuildContext context, {required String userName}) async {
  final me = FirebaseAuth.instance.currentUser!.uid;
  final id = await ChatRepository().ensureSupportChat(me, userName);
  if (!context.mounted) return;
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatScreen(
        chatId: id,
        myId: me,
        title: 'الدعم الفني',
        subtitle: 'إدارة اوبرا',
      ),
    ),
  );
}

// ======================= شاشة المحادثة =======================

class ChatScreen extends StatefulWidget {
  final String chatId, title, myId;
  final String? subtitle;
  final bool adminView; // الإدارة تشوف محادثة دعم
  final List<String> quickReplies;
  const ChatScreen({
    super.key,
    required this.chatId,
    required this.title,
    required this.myId,
    this.subtitle,
    this.adminView = false,
    this.quickReplies = const [],
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _repo = ChatRepository();
  final _input = TextEditingController();
  late final Stream<ChatSummary> _chat = _repo.watchChat(widget.chatId);
  late final Stream<List<ChatMessage>> _msgs = _repo.watchMessages(widget.chatId);
  DateTime _lastMark = DateTime.fromMillisecondsSinceEpoch(0);
  ChatSummary? _last;
  Timer? _timer;
  bool _hasText = false;

  String get _seenKey => widget.adminView ? 'admin' : widget.myId;

  @override
  void initState() {
    super.initState();
    _input.addListener(() {
      final has = _input.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _maybeMarkSeen(ChatSummary c) {
    _last = c;
    final unread = widget.adminView ? c.unreadForAdmin : c.unreadFor(widget.myId);
    if (!unread) return;
    final now = DateTime.now();
    if (now.difference(_lastMark).inSeconds < 3) {
      _timer ??= Timer(const Duration(seconds: 3), () {
        _timer = null;
        if (mounted && _last != null) _maybeMarkSeen(_last!);
      });
      return;
    }
    _lastMark = now;
    _repo.markSeen(widget.chatId, _seenKey);
  }

  Future<void> _send([String? preset]) async {
    final t = (preset ?? _input.text).trim();
    if (t.isEmpty) return;
    if (preset == null) _input.clear();
    try {
      await _repo.send(widget.chatId, widget.myId, t);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تعذر إرسال الرسالة')));
      }
    }
  }

  bool _isMine(ChatMessage m, ChatSummary? c) =>
      widget.adminView ? (c != null && m.senderId != c.userId) : m.senderId == widget.myId;

  DateTime? _otherSeen(ChatSummary? c) {
    if (c == null) return null;
    if (widget.adminView) return c.seen[c.userId];
    if (c.isSupport) return c.seen['admin'];
    for (final m in c.members) {
      if (m != widget.myId) return c.seen[m];
    }
    return null;
  }

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    if (isSameDay(d, now)) return 'اليوم';
    if (isSameDay(d, now.subtract(const Duration(days: 1)))) return 'أمس';
    return fmtDate(d);
  }

  Widget _daySeparator(DateTime d) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFDDE3E6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_dayLabel(d),
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ),
        ),
      );

  Widget _bubble(ChatMessage m, bool mine, bool seen, ColorScheme cs) {
    final fg = mine ? Colors.white : Colors.black87;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: m.text));
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم نسخ الرسالة'), duration: Duration(seconds: 1)));
        },
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(
            color: mine ? cs.primary : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 4),
              bottomRight: Radius.circular(mine ? 4 : 18),
            ),
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(m.text, style: TextStyle(color: fg, fontSize: 15.5, height: 1.4)),
            const SizedBox(height: 3),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(m.createdAt == null ? '' : fmtHm(m.createdAt!),
                  style: TextStyle(color: fg.withAlpha(170), fontSize: 11)),
              if (mine) ...[
                const SizedBox(width: 4),
                Icon(
                  m.createdAt == null
                      ? Icons.schedule_rounded
                      : (seen ? Icons.done_all_rounded : Icons.done_rounded),
                  size: 15,
                  color: seen ? const Color(0xFF80D8FF) : Colors.white70,
                ),
              ],
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _messages(ChatSummary? chat, ColorScheme cs) => StreamBuilder<List<ChatMessage>>(
        stream: _msgs,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final msgs = snap.data!;
          if (msgs.isEmpty) {
            return const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.forum_outlined, size: 60, color: Colors.black26),
                SizedBox(height: 10),
                Text('ابدأ المحادثة', style: TextStyle(color: Colors.black54)),
              ]),
            );
          }
          final seenAt = _otherSeen(chat);
          final n = msgs.length;
          return ListView.builder(
            reverse: true,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            itemCount: n,
            itemBuilder: (_, i) {
              final m = msgs[n - 1 - i];
              final older = n - 2 - i >= 0 ? msgs[n - 2 - i] : null;
              final mine = _isMine(m, chat);
              final isSeen = seenAt != null &&
                  m.createdAt != null &&
                  !seenAt.isBefore(m.createdAt!);
              final newDay = m.createdAt != null &&
                  (older?.createdAt == null || !isSameDay(older!.createdAt!, m.createdAt!));
              return Column(
                key: ValueKey(m.id),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (newDay) _daySeparator(m.createdAt!),
                  FadeSlideIn(dy: 10, child: _bubble(m, mine, isSeen, cs)),
                ],
              );
            },
          );
        },
      );

  Widget _quick() => widget.quickReplies.isEmpty
      ? const SizedBox.shrink()
      : SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: widget.quickReplies.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ActionChip(
              label: Text(widget.quickReplies[i]),
              backgroundColor: Colors.white,
              onPressed: () => _send(widget.quickReplies[i]),
            ),
          ),
        );

  Widget _inputBar(ColorScheme cs) => Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: SafeArea(
          top: false,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 4,
                maxLength: 1000,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: 'اكتب رسالة...',
                  counterText: '',
                  fillColor: const Color(0xFFF0F3F4),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: _hasText ? cs.primary : const Color(0xFFCFD8DC),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _hasText ? () => _send() : null,
                child: const SizedBox(
                  width: 46,
                  height: 46,
                  child: Icon(Icons.send_rounded, color: Colors.white),
                ),
              ),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFFEFF2F3),
      appBar: AppBar(
        titleSpacing: 0,
        centerTitle: false,
        title: Row(children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: cs.primaryContainer,
            child: Icon(
              widget.subtitle == 'إدارة اوبرا' ? Icons.support_agent_rounded : Icons.person_rounded,
              color: cs.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
              if (widget.subtitle != null)
                Text(widget.subtitle!,
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
        ]),
      ),
      body: StreamBuilder<ChatSummary>(
        stream: _chat,
        builder: (context, snap) {
          final chat = snap.data;
          if (chat != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _maybeMarkSeen(chat);
            });
          }
          return Column(children: [
            Expanded(child: _messages(chat, cs)),
            _quick(),
            _inputBar(cs),
          ]);
        },
      ),
    );
  }
}

// ======================= قائمة المحادثات =======================

class ChatListScreen extends StatefulWidget {
  final String myName;
  final bool isDriver;
  const ChatListScreen({super.key, required this.myName, required this.isDriver});
  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _uid = FirebaseAuth.instance.currentUser!.uid;
  late final Stream<List<ChatSummary>> _stream = ChatRepository().watchMine(_uid);

  Widget _unreadDot() => Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          shape: BoxShape.circle,
        ),
      );

  String _time(DateTime? d) =>
      d == null ? '' : (isSameDay(d, DateTime.now()) ? fmtHm(d) : fmtDate(d));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المحادثات')),
        body: StreamBuilder<List<ChatSummary>>(
          stream: _stream,
          builder: (context, snap) {
            final all = snap.data ?? const <ChatSummary>[];
            final supportId = ChatRepository.supportChatId(_uid);
            final support = all.where((c) => c.id == supportId).firstOrNull;
            final rides = all.where((c) => c.kind == 'ride').toList();
            final cs = Theme.of(context).colorScheme;
            return ListView(padding: const EdgeInsets.all(12), children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cs.primary.withAlpha(90)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: cs.primaryContainer,
                    child: Icon(Icons.support_agent_rounded, color: cs.primary),
                  ),
                  title: const Text('الدعم الفني (الإدارة)',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                    (support == null || support.lastMessage.isEmpty)
                        ? 'تواصل مع إدارة اوبرا'
                        : support.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: (support?.unreadFor(_uid) ?? false) ? _unreadDot() : null,
                  onTap: () => openSupportChat(context, userName: widget.myName),
                ),
              ),
              const SizedBox(height: 14),
              if (rides.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(
                    child: Text('محادثات الرحلات تظهر هنا بعد قبول السائق للطلب',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54, height: 1.6)),
                  ),
                ),
              for (final c in rides)
                Container(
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
                    title: Text(c.otherName(_uid),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      c.lastMessage.isEmpty ? 'ابدأ المحادثة' : c.lastMessage,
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
                        if (c.unreadFor(_uid)) _unreadDot(),
                      ],
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          chatId: c.id,
                          myId: _uid,
                          title: c.otherName(_uid),
                          subtitle: 'محادثة رحلة',
                          quickReplies: widget.isDriver
                              ? driverQuickReplies
                              : passengerQuickReplies,
                        ),
                      ),
                    ),
                  ),
                ),
            ]);
          },
        ),
      );
}

/// زر المحادثات مع عدّاد الرسائل غير المقروءة (للخريطة).
class ChatButton extends StatefulWidget {
  final String myId, myName;
  final bool isDriver;
  const ChatButton({
    super.key,
    required this.myId,
    required this.myName,
    required this.isDriver,
  });
  @override
  State<ChatButton> createState() => _ChatButtonState();
}

class _ChatButtonState extends State<ChatButton> {
  late final Stream<List<ChatSummary>> _stream = ChatRepository().watchMine(widget.myId);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ChatSummary>>(
        stream: _stream,
        builder: (context, snap) {
          final n = (snap.data ?? const <ChatSummary>[])
              .where((c) => c.unreadFor(widget.myId))
              .length;
          return Material(
            color: Colors.white,
            elevation: 4,
            shadowColor: Colors.black45,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatListScreen(
                    myName: widget.myName,
                    isDriver: widget.isDriver,
                  ),
                ),
              ),
              child: SizedBox(
                width: 46,
                height: 46,
                child: Center(
                  child: Badge(
                    isLabelVisible: n > 0,
                    label: Text('$n'),
                    child: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.black87),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
