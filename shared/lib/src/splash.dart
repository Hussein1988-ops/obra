import 'package:flutter/material.dart';

/// شاشة بداية متحركة، وبعدها يظهر [child].
class SplashGate extends StatefulWidget {
  final String title;
  final String subtitle;
  final Widget child;
  const SplashGate({
    super.key,
    required this.title,
    required this.child,
    this.subtitle = 'رحلتك تبدأ من هنا',
  });
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
        ..forward();
  bool _done = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2100), () {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _splash(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final logo = CurvedAnimation(parent: _c, curve: const Interval(0, 0.6, curve: Curves.elasticOut));
    final text = CurvedAnimation(parent: _c, curve: const Interval(0.45, 0.9, curve: Curves.easeOutCubic));
    return Scaffold(
      key: const ValueKey('splash'),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [cs.primary, Color.lerp(cs.primary, Colors.black, 0.45)!],
          ),
        ),
        child: Stack(alignment: Alignment.center, children: [
          Positioned(
            top: -80,
            left: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: Colors.white.withAlpha(18)),
            ),
          ),
          Positioned(
            bottom: -100,
            right: -70,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: Colors.white.withAlpha(14)),
            ),
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Column(mainAxisSize: MainAxisSize.min, children: [
              Transform.scale(
                scale: logo.value.clamp(0.0, 1.3).toDouble(),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withAlpha(60), blurRadius: 30, offset: const Offset(0, 12))
                    ],
                  ),
                  child: Icon(Icons.local_taxi_rounded, size: 64, color: cs.primary),
                ),
              ),
              const SizedBox(height: 26),
              Opacity(
                opacity: text.value.clamp(0.0, 1.0).toDouble(),
                child: Transform.translate(
                  offset: Offset(0, (1 - text.value) * 22),
                  child: Column(children: [
                    Text(widget.title,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    Text(widget.subtitle,
                        style: const TextStyle(color: Colors.white70, fontSize: 16)),
                  ]),
                ),
              ),
            ]),
          ),
          const Positioned(
            bottom: 60,
            child: SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white70),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        child: _done
            ? KeyedSubtree(key: const ValueKey('app'), child: widget.child)
            : _splash(context),
      );
}
