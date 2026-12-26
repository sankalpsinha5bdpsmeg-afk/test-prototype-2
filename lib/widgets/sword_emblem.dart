import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/services/sword_engine.dart';

/// Displays the Riodart sword PNG artwork with true 3D extruded depth
/// (multi-layer Z-depth metallic core + dynamic shading + painter's sorting)
/// tilted diagonally (+45° clockwise so the tip points upper-right).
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

  Widget _buildBaseImage() {
    return Image.asset(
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
  }

  /// Renders a 3D extruded stack of the sword along the Z-axis so it has
  /// solid metallic thickness instead of looking paper-thin at 90°.
  Widget _build3DExtrudedSword({
    required double angleY,
    required Widget faceChild,
    required Widget coreChild,
  }) {
    final cosA = math.cos(angleY);
    final bool frontVisible = cosA >= 0;
    // Scale extrusion depth proportionally to emblem size
    final double totalDepth = (widget.size * 0.085).clamp(4.0, 14.0);
    const int coreSlices = 5;

    // Painter's algorithm: draw farthest Z-slices first so the nearer face is on top
    final List<double> zOffsets = [];
    final double half = totalDepth / 2.0;
    for (int i = 0; i <= coreSlices + 1; i++) {
      final t = i / (coreSlices + 1);
      final z = -half + (t * totalDepth);
      zOffsets.add(z);
    }
    if (!frontVisible) {
      zOffsets.sort((a, b) => b.compareTo(a));
    }

    // Subtle directional lighting based on face angle
    final double shadeAlpha = ((1.0 - cosA.abs()) * 95).clamp(0.0, 95.0);

    return Stack(
      alignment: Alignment.center,
      children: zOffsets.map((z) {
        final bool isOuterFace = (z - half).abs() < 0.01 || (z + half).abs() < 0.01;
        final Matrix4 m = Matrix4.identity()
          ..setEntry(3, 2, 0.0018)
          ..rotateY(angleY)
          ..translate(0.0, 0.0, z);

        Widget layer = isOuterFace ? faceChild : coreChild;
        if (isOuterFace && shadeAlpha > 2) {
          layer = ColorFiltered(
            colorFilter: ColorFilter.mode(
              Colors.black.withAlpha(shadeAlpha.round()),
              BlendMode.srcATop,
            ),
            child: layer,
          );
        }

        return Transform(
          alignment: Alignment.center,
          transform: m,
          child: layer,
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseImage = _buildBaseImage();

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

    final scaledFace = Transform.scale(
      scale: widget.scale,
      child: maybeSheened,
    );

    // Metallic bevel core for the 3D thickness between front & back faces
    final Color edgeMetal = Color.lerp(
      const Color(0xFF2B3540),
      widget.rank.accent,
      0.42,
    )!;
    final scaledCore = Transform.scale(
      scale: widget.scale,
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(edgeMetal, BlendMode.srcATop),
        child: baseImage,
      ),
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
          child: scaledFace,
        ),
      );
    }

    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge(listenables),
        builder: (_, __) {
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
              child: _spinCtrl != null
                  ? _build3DExtrudedSword(
                      angleY: angleY,
                      faceChild: scaledFace,
                      coreChild: scaledCore,
                    )
                  : scaledFace,
            ),
          );
        },
      ),
    );
  }
}
