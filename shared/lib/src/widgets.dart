import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// زر دائري أبيض فوق الخريطة
class MapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const MapButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => TapScale(
        child: Material(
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

/// مربع إحصائية صغير. إذا أعطيته [number] يعدّ الرقم بحركة.
class StatBox extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final int? number;
  final String Function(int)? format;
  const StatBox({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.number,
    this.format,
  });

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 18, fontWeight: FontWeight.w800);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F3F4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 8),
        if (number != null)
          CountUpText(number!, format: format, style: style)
        else
          Text(value, style: style),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ]),
    );
  }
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


/// يظهر العنصر بحركة (تلاشي + انزلاق). [index] يعمل تأخير تدريجي بالقوائم.
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int index;
  final double dy;
  const FadeSlideIn({super.key, required this.child, this.index = 0, this.dy = 18});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 380 + math.min(index, 8) * 70),
        curve: Curves.easeOutCubic,
        builder: (_, v, c) => Opacity(
          opacity: v.clamp(0.0, 1.0).toDouble(),
          child: Transform.translate(offset: Offset(0, (1 - v) * dy), child: c),
        ),
        child: child,
      );
}

/// تصغير خفيف عند اللمس (حركة فقط، ما يتدخل بالضغطات).
class TapScale extends StatefulWidget {
  final Widget child;
  const TapScale({super.key, required this.child});
  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// نقطة نابضة بدوائر تتوسع (تُستخدم أثناء البحث عن سائق).
class PulseDot extends StatefulWidget {
  final Color color;
  final double size;
  const PulseDot({super.key, required this.color, this.size = 120});
  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(alignment: Alignment.center, children: [
            for (final phase in const [0.0, 0.5])
              Builder(builder: (_) {
                final v = (_c.value + phase) % 1.0;
                final d = widget.size * (0.25 + v * 0.75);
                return Container(
                  width: d,
                  height: d,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withAlpha(((1 - v) * 90).round()),
                  ),
                );
              }),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
            ),
          ]),
        ),
      );
}

/// علامة صح كبيرة تظهر بحركة نطّ.
class AnimatedCheck extends StatelessWidget {
  final double size;
  final Color color;
  const AnimatedCheck({super.key, this.size = 84, this.color = const Color(0xFF2E7D32)});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.elasticOut,
        builder: (_, v, __) => Transform.scale(
          scale: v,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: color.withAlpha(90), blurRadius: 22, spreadRadius: 2)],
            ),
            child: Icon(Icons.check_rounded, color: Colors.white, size: size * 0.6),
          ),
        ),
      );
}

/// رقم يعدّ من الصفر للقيمة بحركة.
class CountUpText extends StatelessWidget {
  final int value;
  final String Function(int)? format;
  final TextStyle? style;
  const CountUpText(this.value, {super.key, this.format, this.style});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) =>
            Text(format != null ? format!(v.round()) : '${v.round()}', style: style),
      );
}

/// أعمدة آخر 7 أيام (للأرباح) بحركة نمو.
class WeekBars extends StatelessWidget {
  final List<int> values; // 7 قيم، الأقدم أولاً
  final List<String> labels;
  const WeekBars({super.key, required this.values, required this.labels});

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<int>(0, (a, b) => a > b ? a : b);
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                      begin: 0, end: maxV == 0 ? 6.0 : 6.0 + (values[i] / maxV) * 100),
                  duration: Duration(milliseconds: 600 + i * 90),
                  curve: Curves.easeOutBack,
                  builder: (_, h, __) => Container(
                    width: 22,
                    height: h < 0 ? 0 : h,
                    decoration: BoxDecoration(
                      color: i == values.length - 1 ? color : color.withAlpha(110),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(labels[i], style: const TextStyle(fontSize: 11, color: Colors.black54)),
              ]),
            ),
        ],
      ),
    );
  }
}
