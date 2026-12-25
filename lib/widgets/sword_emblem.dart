import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/services/sword_engine.dart';

/// Displays the copyrighted Riodart sword PNG artwork untouched, tilted
/// diagonally (+45° clockwise so the tip points upper-right) and enlarged
/// to fill its square slot cleanly.
/// Optional Y-axis spins rotate the sword around its own diagonal blade axis.
class SwordEmblem extends StatefulWidget {
  final SwordRank rank;
  final double size;
  final bool animate;
  final bool spinOnLoad;
  final bool continuousSpin;
  final bool diagonal;
  final double scale;

  const SwordEmblem({
    super.key,
    required this.rank,
    this.size = 64,
    this.animate = true,
    this.spinOnLoad = false,
    this.continuousSpin = false,
    this.diagonal = true,
    this.scale = 1.42,
  });

  @override
  State<SwordEmblem> createState() => _SwordEmblemState();
}

class _SwordEmblemState extends State<SwordEmblem>
    with TickerProviderStateMixin {
  AnimationController? _spinCtrl;
  AnimationController? _floatCtrl;

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant SwordEmblem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.continuousSpin != widget.continuousSpin ||
        oldWidget.spinOnLoad != widget.spinOnLoad ||
        oldWidget.animate != widget.animate) {
      _disposeControllers();
      _syncControllers();
    }
  }

  void _syncControllers() {
    if (widget.continuousSpin) {
      _spinCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 4200),
      )..repeat();
    } else if (widget.spinOnLoad) {
      _spinCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1650),
      )..forward();
    }

    if (widget.animate && !widget.continuousSpin) {
      _floatCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3400),
      )..repeat(reverse: true);
    }
  }

  void _disposeControllers() {
    _spinCtrl?.dispose();
    _spinCtrl = null;
    _floatCtrl?.dispose();
    _floatCtrl = null;
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseImage = Image.asset(
      widget.rank.assetPath,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: Icon(
          Icons.shield_outlined,
          size: widget.size * 0.55,
          color: widget.rank.accent,
        ),
      ),
    );

    final scaledImage = Transform.scale(
      scale: widget.scale,
      child: baseImage,
    );

    // +45° clockwise tilts vertical tip-up sword so tip points upper-right
    final double tiltAngle = widget.diagonal ? (math.pi / 4) : 0.0;

    if (_spinCtrl == null && _floatCtrl == null) {
      return SizedBox.square(
        dimension: widget.size,
        child: Transform.rotate(
          angle: tiltAngle,
          child: scaledImage,
        ),
      );
    }

    final merged = Listenable.merge([
      if (_spinCtrl != null) _spinCtrl!,
      if (_floatCtrl != null) _floatCtrl!,
    ]);

    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: merged,
        builder: (_, child) {
          double angleY = 0.0;
          if (_spinCtrl != null) {
            if (widget.continuousSpin) {
              angleY = _spinCtrl!.value * math.pi * 2;
            } else {
              angleY = Curves.easeOutCubic.transform(_spinCtrl!.value) *
                  math.pi *
                  2;
            }
          }
          final dy = _floatCtrl != null
              ? (-2.2 + 4.4 * Curves.easeInOutSine.transform(_floatCtrl!.value))
              : 0.0;

          return Transform.translate(
            offset: Offset(0, dy),
            child: Transform.rotate(
              angle: tiltAngle,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0014)
                  ..rotateY(angleY),
                child: child,
              ),
            ),
          );
        },
        child: scaledImage,
      ),
    );
  }
}
