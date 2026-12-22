import 'dart:convert';
import 'package:flutter/material.dart';

/// زر دائري أبيض فوق الخريطة
class MapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const MapButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        elevation: 4,
        shadowColor: Colors.black45,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, color: Colors.black87),
          ),
        ),
      );
}

/// بطاقة سفلية بحواف دائرية فوق الخريطة
class SheetCard extends StatelessWidget {
  final Widget child;
  const SheetCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, -6))
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5DADD),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      );
}

/// من ... إلى ... بنقاط وخط
class RouteSummary extends StatelessWidget {
  final String from, to;
  const RouteSummary({super.key, required this.from, required this.to});

  Widget _row(String text) => SizedBox(
        height: 22,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Column(children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                    color: Color(0xFF2E7D32), shape: BoxShape.circle),
              ),
              Container(width: 2, height: 20, color: const Color(0xFFCFD8DC)),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                    color: const Color(0xFFE53935),
                    borderRadius: BorderRadius.circular(3)),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(children: [
              _row(from),
              const SizedBox(height: 10),
              _row(to),
            ]),
          ),
        ],
      );
}

class InfoChip extends StatelessWidget {
  final IconData? icon;
  final String text;
  const InfoChip({super.key, this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F3F4),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: Colors.black54),
            const SizedBox(width: 5),
          ],
          Text(text,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        ]),
      );
}

class StarRating extends StatelessWidget {
  final int value;
  final ValueChanged<int>? onChanged;
  final double size;
  const StarRating({super.key, required this.value, this.onChanged, this.size = 36});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            GestureDetector(
              onTap: onChanged == null ? null : () => onChanged!(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Icon(
                  i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: const Color(0xFFFFB300),
                  size: size,
                ),
              ),
            ),
        ],
      );
}

/// شريط الحالة العلوي
class StatusPill extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;
  final bool busy;
  const StatusPill({
    super.key,
    required this.text,
    required this.color,
    required this.icon,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        elevation: 4,
        shadowColor: Colors.black45,
        borderRadius: BorderRadius.circular(30),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            busy
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: color),
                  )
                : Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Flexible(
              child: Text(text,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ]),
        ),
      );
}

/// مربع إحصائية صغير
class StatBox extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const StatBox({super.key, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F3F4),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
      );
}

/// صورة شخصية من نص base64، أو أيقونة إذا ما فيه صورة.
class UserAvatar extends StatelessWidget {
  final String? photo;
  final double radius;
  const UserAvatar({super.key, this.photo, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    ImageProvider? img;
    if (photo != null && photo!.isNotEmpty) {
      try {
        img = MemoryImage(base64Decode(photo!));
      } catch (_) {}
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFDDE3E6),
      backgroundImage: img,
      child: img == null
          ? Icon(Icons.person_rounded, color: Colors.black54, size: radius * 1.1)
          : null,
    );
  }
}
