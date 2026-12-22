String iqd(int v) =>
    '${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')} د.ع';

String _two(int n) => n.toString().padLeft(2, '0');

String fmtDateTime(DateTime d) =>
    '${d.year}/${_two(d.month)}/${_two(d.day)} - ${_two(d.hour)}:${_two(d.minute)}';

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String fmtDate(DateTime d) => '${d.year}/${_two(d.month)}/${_two(d.day)}';
