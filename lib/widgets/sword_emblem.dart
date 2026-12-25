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
  final bool sheenSweep;

  const SwordEmblem({
    super.key,
    required this.rank,
    this.size = 64,
    this.animate = true,
    this.spinOnLoad = false,
    this.continuousSpin = false,
    this.diagonal = true,
    this.scale = 1.42,
    this.sheenSweep = false,
  });

  @override
  State<SwordEmblem> createState() => _SwordEmblemState();
}

class _SwordEmblemState extends State<SwordEmblem>
    with TickerProviderStateMixin {
  AnimationController? _spinCtrl;
  AnimationController? _floatCtrl;
  AnimationController? _sheenCtrl;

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
        oldWidget.animate != widget.animate ||
        oldWidget.sheenSweep != widget.sheenSweep) {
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

    if (widget.sheenSweep) {
      _sheenCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3000),
      )..repeat();
    }
  }

  void _disposeControllers() {
    _spinCtrl?.dispose();
    _spinCtrl = null;
    _floatCtrl?.dispose();
    _floatCtrl = null;
    _sheenCtrl?.dispose();
    _sheenCtrl = null;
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

    final Widget maybeSheened = _sheenCtrl == null
        ? baseImage
        : AnimatedBuilder(
            animation: _sheenCtrl!,
            builder: (_, child) {
              final p = _sheenCtrl!.value;
              final bandPos = (p * 1.65) - 0.32;
              return ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment(bandPos - 0.45, bandPos - 0.45),
                  end: Alignment(bandPos + 0.45, bandPos + 0.45),
                  colors: [
                    Colors.transparent,
                    Colors.white.withAlpha(0),
                    Colors.white.withAlpha(155),
                    Colors.white.withAlpha(0),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.32, 0.5, 0.68, 1.0],
                ).createShader(bounds),
                child: child,
              );
            },
            child: baseImage,
          );

    final scaledImage = Transform.scale(
      scale: widget.scale,
      child: maybeSheened,
    );

    // +45° clockwise tilts vertical tip-up sword so tip points upper-right
    final double tiltAngle = widget.diagonal ? (math.pi / 4) : 0.0;

    final listenables = <Listenable>[
      if (_spinCtrl != null) _spinCtrl!,
      if (_floatCtrl != null) _floatCtrl!,
    ];

    if (listenables.isEmpty) {
      return SizedBox.square(
        dimension: widget.size,
        child: Transform.rotate(
          angle: tiltAngle,
          child: scaledImage,
        ),
      );
    }

    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge(listenables),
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
