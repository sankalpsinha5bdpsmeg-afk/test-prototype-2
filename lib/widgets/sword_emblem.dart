import 'package:flutter/material.dart';
import 'package:riodart/services/sword_engine.dart';

/// Displays the copyrighted Riodart sword PNG artwork untouched.
/// The CI build strips the solid light-grey backdrop into transparent alpha.
class SwordEmblem extends StatelessWidget {
  final SwordRank rank;
  final double size;
  final bool animate;

  const SwordEmblem({
    super.key,
    required this.rank,
    this.size = 64,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      rank.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) => SizedBox(
        width: size,
        height: size,
        child: Icon(
          Icons.shield_outlined,
          size: size * 0.55,
          color: rank.accent,
        ),
      ),
    );

    if (!animate) return img;
    return _SubtleFloat(child: img);
  }
}

class _SubtleFloat extends StatefulWidget {
  final Widget child;

  const _SubtleFloat({required this.child});

  @override
  State<_SubtleFloat> createState() => _SubtleFloatState();
}

class _SubtleFloatState extends State<_SubtleFloat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final dy = -2.2 + 4.4 * Curves.easeInOutSine.transform(_ctrl.value);
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: widget.child,
    );
  }
}
