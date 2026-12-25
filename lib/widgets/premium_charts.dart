import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/models/study_models.dart';

class WeeklyGoalRings extends StatelessWidget {
  final List<DayStudyStats> days;
  final int selectedIndex;
  final int goalHours;
  final ValueChanged<int> onSelect;

  const WeeklyGoalRings({
    super.key,
    required this.days,
    required this.selectedIndex,
    required this.goalHours,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final track = isDark
        ? Colors.white.withAlpha(34)
        : Colors.black.withAlpha(24);
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(days.length, (i) {
        final d = days[i];
        final isSelected = i == selectedIndex;
        final double rawRatio = goalHours <= 0
            ? 0.0
            : (d.focusHours / goalHours).clamp(0.0, 1.0).toDouble();
        // Ensure even a short 1–2 min focus block draws a visible progress arc
        final double visualRatio =
            (d.focusHours > 0 && rawRatio < 0.04) ? 0.04 : rawRatio;

        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(i);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? accent.withAlpha(isDark ? 36 : 26)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    d.dayLetter,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? accent : muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: CustomPaint(
                      painter: _MiniRingPainter(
                        progress: visualRatio,
                        trackColor: track,
                        activeColor: rawRatio >= 1.0 ? AppColors.gold : accent,
                      ),
                      child: Center(
                        child: Text(
                          '${d.dayNumber}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? accent : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _MiniRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color activeColor;

  const _MiniRingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 2.3;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0.0, 1.0).toDouble(),
        false,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniRingPainter old) =>
      old.progress != progress ||
      old.activeColor != activeColor ||
      old.trackColor != trackColor;
}

class FocusVsScreenChart extends StatefulWidget {
  final List<PerformancePoint> points;
  final String Function(double hours) formatHours;

  const FocusVsScreenChart({
    super.key,
    required this.points,
    required this.formatHours,
  });

  @override
  State<FocusVsScreenChart> createState() => _FocusVsScreenChartState();
}

class _FocusVsScreenChartState extends State<FocusVsScreenChart> {
  int? _hoverIndex;

  void _updateHover(Offset localPos, double width) {
    if (widget.points.length < 2) return;
    final double ratio = (localPos.dx / width).clamp(0.0, 1.0).toDouble();
    final idx = (ratio * (widget.points.length - 1)).round();
    if (_hoverIndex != idx) setState(() => _hoverIndex = idx);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final grid = isDark ? AppColors.darkDivider : AppColors.lightDivider;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final selected = (_hoverIndex != null &&
            _hoverIndex! >= 0 &&
            _hoverIndex! < widget.points.length)
        ? widget.points[_hoverIndex!]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _LegendDot(color: accent, label: 'Focus'),
            const SizedBox(width: 12),
            const _LegendDot(color: AppColors.coral, label: 'Screen (non-focus)'),
            const Spacer(),
            if (selected != null)
              Text(
                'Day ${selected.label}: ${widget.formatHours(selected.focusHours)} / ${widget.formatHours(selected.screenHours)}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              )
            else
              Text(
                'Drag to inspect',
                style: TextStyle(fontSize: 10.5, color: muted),
              ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) =>
                  _updateHover(d.localPosition, constraints.maxWidth),
              onHorizontalDragUpdate: (d) =>
                  _updateHover(d.localPosition, constraints.maxWidth),
              onHorizontalDragEnd: (_) => setState(() => _hoverIndex = null),
              child: SizedBox(
                height: 148,
                width: constraints.maxWidth,
                child: CustomPaint(
                  painter: _DualBezierPainter(
                    points: widget.points,
                    focusColor: accent,
                    screenColor: AppColors.coral,
                    gridColor: grid,
                    labelColor: muted,
                    hoverIndex: _hoverIndex,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _DualBezierPainter extends CustomPainter {
  final List<PerformancePoint> points;
  final Color focusColor;
  final Color screenColor;
  final Color gridColor;
  final Color labelColor;
  final int? hoverIndex;

  const _DualBezierPainter({
    required this.points,
    required this.focusColor,
    required this.screenColor,
    required this.gridColor,
    required this.labelColor,
    required this.hoverIndex,
  });

  Path _smoothPath(List<Offset> pts) {
    final p = Path();
    if (pts.isEmpty) return p;
    p.moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final cx = (p0.dx + p1.dx) / 2;
      p.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    const topPad = 8.0;
    const bottomPad = 20.0;
    final chartH = size.height - topPad - bottomPad;

    double maxVal = 1.0;
    for (final pt in points) {
      maxVal = math.max(maxVal, math.max(pt.focusHours, pt.screenHours));
    }
    maxVal = (maxVal * 1.18).clamp(1.0, 24.0).toDouble();

    final gridPaint = Paint()
      ..color = gridColor.withAlpha(110)
      ..strokeWidth = 0.8;
    for (int i = 0; i <= 3; i++) {
      final y = topPad + (chartH * i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final dxStep = size.width / (points.length - 1);
    final focusPts = <Offset>[];
    final screenPts = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = dxStep * i;
      focusPts.add(
        Offset(x, topPad + chartH * (1.0 - (points[i].focusHours / maxVal))),
      );
      screenPts.add(
        Offset(x, topPad + chartH * (1.0 - (points[i].screenHours / maxVal))),
      );
    }

    final screenLine = _smoothPath(screenPts);
    final screenFill = Path.from(screenLine)
      ..lineTo(size.width, topPad + chartH)
      ..lineTo(0, topPad + chartH)
      ..close();
    canvas.drawPath(
      screenFill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [screenColor.withAlpha(55), screenColor.withAlpha(4)],
        ).createShader(Rect.fromLTWH(0, topPad, size.width, chartH)),
    );
    canvas.drawPath(
      screenLine,
      Paint()
        ..color = screenColor.withAlpha(200)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    final focusLine = _smoothPath(focusPts);
    final focusFill = Path.from(focusLine)
      ..lineTo(size.width, topPad + chartH)
      ..lineTo(0, topPad + chartH)
      ..close();
    canvas.drawPath(
      focusFill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [focusColor.withAlpha(90), focusColor.withAlpha(6)],
        ).createShader(Rect.fromLTWH(0, topPad, size.width, chartH)),
    );
    canvas.drawPath(
      focusLine,
      Paint()
        ..color = focusColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    for (int i = 0; i < points.length; i += 3) {
      final tp = TextPainter(
        text: TextSpan(
          text: points[i].label,
          style: TextStyle(
            fontSize: 9.5,
            color: labelColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final double maxLabelX = math.max(0.0, size.width - tp.width);
      final double labelX =
          (dxStep * i - tp.width / 2).clamp(0.0, maxLabelX).toDouble();
      tp.paint(canvas, Offset(labelX, size.height - 14));
    }

    if (hoverIndex != null && hoverIndex! >= 0 && hoverIndex! < points.length) {
      final hi = hoverIndex!;
      final x = dxStep * hi;
      canvas.drawLine(
        Offset(x, topPad),
        Offset(x, topPad + chartH),
        Paint()
          ..color = focusColor.withAlpha(120)
          ..strokeWidth = 1.0,
      );
      canvas.drawCircle(screenPts[hi], 4.2, Paint()..color = screenColor);
      canvas.drawCircle(focusPts[hi], 5.0, Paint()..color = focusColor);
    }
  }

  @override
  bool shouldRepaint(covariant _DualBezierPainter old) =>
      old.hoverIndex != hoverIndex || old.points != points;
}
