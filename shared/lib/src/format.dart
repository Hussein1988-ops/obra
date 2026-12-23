String iqd(int v) =>
    '${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')} د.ع';

String _two(int n) => n.toString().padLeft(2, '0');

String fmtDateTime(DateTime d) =>
    '${d.year}/${_two(d.month)}/${_two(d.day)} - ${_two(d.hour)}:${_two(d.minute)}';

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String fmtDate(DateTime d) => '${d.year}/${_two(d.month)}/${_two(d.day)}';

String fmtHm(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// يضيف [n] شهر تقويمي (يراعي 28/29/30/31 يوم). مثال: 31 يناير + شهر = 28 أو 29 فبراير.
DateTime addMonths(DateTime d, int n) {
  final total = d.month - 1 + n;
  final y = d.year + total ~/ 12;
  final m = total % 12 + 1;
  final last = DateTime(y, m + 1, 0).day;
  final day = d.day > last ? last : d.day;
  return DateTime(y, m, day, d.hour, d.minute, d.second);
}
