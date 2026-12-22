import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/app_state.dart';

class WeeklyOverviewSection extends StatefulWidget {
  const WeeklyOverviewSection({super.key});

  @override
  State<WeeklyOverviewSection> createState() => _WeeklyOverviewSectionState();
}

class _WeeklyOverviewSectionState extends State<WeeklyOverviewSection> {
  int _selectedSegment = 0; // 0: Daily Stats, 1: Improvement Graph, 2: Leaderboard

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final activeBg = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final activeText = isDark ? AppColors.darkBg : Colors.white;
    final mutedText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final days = state.weeklyStats;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? AppColors.darkMint.withAlpha(25)
              : AppColors.lightNavy.withAlpha(20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Upper 7-Day Strip (Real Calendar Dates)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(days.length, (index) {
              final day = days[index];
              final isSelected = index == state.selectedDayIndex;
              return Expanded(
                child: GestureDetector(
                  onTap: () => state.selectDay(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? activeBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${day.dayNumber}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? activeText : mutedText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          day.dayLetter,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? activeText
                                : (isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightNavy),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 14),

          // Segmented Navigation Tabs
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkBg.withAlpha(180)
                  : AppColors.lightCard,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _SegmentTab(
                  label: 'Daily Stats',
                  selected: _selectedSegment == 0,
                  onTap: () => setState(() => _selectedSegment = 0),
                ),
                _SegmentTab(
                  label: 'Graph',
                  selected: _selectedSegment == 1,
                  onTap: () => setState(() => _selectedSegment = 1),
                ),
                _SegmentTab(
                  label: 'Leaderboard',
                  selected: _selectedSegment == 2,
                  onTap: () => setState(() => _selectedSegment = 2),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            switchInCurve: Curves.easeOutCubic,
            child: _selectedSegment == 0
                ? const _DailyStatsView(key: ValueKey('daily'))
                : _selectedSegment == 1
                    ? const _ImprovementGraphView(key: ValueKey('graph'))
                    : const _LeaderboardPreviewView(key: ValueKey('lb')),
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? AppColors.darkCard : AppColors.lightSurface)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? (isDark ? AppColors.darkMint : AppColors.lightTeal)
                  : (isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyStatsView extends StatelessWidget {
  const _DailyStatsView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final day = state.selectedDay;
    final showExtra = state.settings.showExtraInfo;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.lightNavy;
    final mutedText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Focused: ${state.selectedDayFocusFormatted} • '
                '${day.completedSessions} sessions',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
            ),
            IconButton(
              tooltip: showExtra ? 'Hide extra info' : 'Show extra info',
              onPressed: state.toggleExtraInfo,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                showExtra
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                size: 20,
                color: isDark ? AppColors.darkMint : AppColors.lightTeal,
              ),
            ),
          ],
        ),
        if (showExtra) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                'Screen time: ',
                style: TextStyle(fontSize: 13.5, color: mutedText),
              ),
              Text(
                '${day.screenHours.toStringAsFixed(1)} hrs',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Text(
                      state.isLeaderboardActive
                          ? 'You are in the top ${day.topPercentile}%'
                          : 'You are in the top --%',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.darkMint : AppColors.lightTeal,
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          state.setDestination(AppDestination.leaderboard),
                      child: Text(
                        'Leaderboard',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFF72C6EF)
                              : AppColors.lightNavy,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => state.setDestination(AppDestination.idnfls),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.coral.withAlpha(32),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.coral.withAlpha(110)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, size: 14, color: AppColors.coral),
                      SizedBox(width: 4),
                      Text(
                        'IDNFLS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.coral,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ImprovementGraphView extends StatelessWidget {
  const _ImprovementGraphView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final showExtra = state.settings.showExtraInfo;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark ? AppColors.darkMint : AppColors.lightNavy;
    final mutedText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                "Last 20 days' performance",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: headingColor,
                ),
              ),
            ),
            IconButton(
              tooltip: showExtra ? 'Hide extra info' : 'Show extra info',
              onPressed: state.toggleExtraInfo,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                showExtra
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                size: 20,
                color: isDark ? AppColors.darkMint : AppColors.lightTeal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (!state.hasAnyFocusData)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
            decoration: BoxDecoration(
              color: (isDark ? AppColors.darkBg : AppColors.lightCard)
                  .withAlpha(150),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Icon(Icons.show_chart_rounded, size: 34, color: mutedText),
                const SizedBox(height: 8),
                Text(
                  'No data yet',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Data analysis starts automatically as soon as you begin your first focus session.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: mutedText),
                ),
              ],
            ),
          )
        else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const _LegendDot(color: AppColors.coral, label: 'Screen Time'),
              const SizedBox(width: 18),
              _LegendDot(
                color: isDark ? AppColors.darkMint : AppColors.lightTeal,
                label: 'Focus Time',
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(
              painter: _SmoothCurveChartPainter(
                points: state.performanceData,
                isDark: isDark,
              ),
            ),
          ),
          if (showExtra) ...[
            const SizedBox(height: 10),
            Center(
              child: Text(
                'Total tracked focus: ${state.formattedTotalStudyTime} across ${state.totalCompletedSessions} sessions.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: mutedText,
                ),
              ),
            ),
          ],
        ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
      ],
    );
  }
}

/// Renders smooth cubic Bezier curves scaling cleanly from real user logs
class _SmoothCurveChartPainter extends CustomPainter {
  final List<PerformancePoint> points;
  final bool isDark;

  _SmoothCurveChartPainter({required this.points, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    double highest = 0;
    for (final p in points) {
      if (p.focusHours > highest) highest = p.focusHours;
      if (p.screenHours > highest) highest = p.screenHours;
    }
    final double maxY = highest <= 0
        ? 4.0
        : (highest < 0.5 ? 1.0 : (highest * 1.25).ceilToDouble());

    const double leftPad = 26;
    const double bottomPad = 18;
    final chartW = size.width - leftPad - 6;
    final chartH = size.height - bottomPad - 8;

    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withAlpha(20)
      ..strokeWidth = 1;

    final labelStyle = TextStyle(
      fontSize: 9.5,
      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
    );

    for (int i = 0; i <= 4; i++) {
      final yVal = (maxY / 4) * i;
      final y = 8 + chartH - (yVal / maxY) * chartH;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - 4, y), gridPaint);
      final label =
          yVal % 1 == 0 ? yVal.round().toString() : yVal.toStringAsFixed(1);
      final tp = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    List<Offset> mapSeries(double Function(PerformancePoint p) getter) {
      final dx = chartW / (points.length - 1);
      return List.generate(points.length, (i) {
        final x = leftPad + dx * i;
        final val = getter(points[i]).clamp(0.0, maxY);
        final y = 8 + chartH - (val / maxY) * chartH;
        return Offset(x, y);
      });
    }

    void drawSmoothArea(List<Offset> pts, Color color) {
      final strokePath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 0; i < pts.length - 1; i++) {
        final p0 = pts[i];
        final p1 = pts[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        strokePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      final fillPath = Path.from(strokePath)
        ..lineTo(pts.last.dx, 8 + chartH)
        ..lineTo(pts.first.dx, 8 + chartH)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withAlpha(115), color.withAlpha(14)],
        ).createShader(Rect.fromLTWH(leftPad, 8, chartW, chartH));

      final linePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(fillPath, fillPaint);
      canvas.drawPath(strokePath, linePaint);
    }

    drawSmoothArea(mapSeries((p) => p.screenHours), AppColors.coral);
    drawSmoothArea(
      mapSeries((p) => p.focusHours),
      isDark ? AppColors.darkMint : AppColors.lightTeal,
    );

    for (int i = 0; i < points.length; i += 4) {
      final x = leftPad + (chartW / (points.length - 1)) * i;
      final tp = TextPainter(
        text: TextSpan(text: points[i].label, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, size.height - bottomPad + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothCurveChartPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.points != points;
}

class _LeaderboardPreviewView extends StatelessWidget {
  const _LeaderboardPreviewView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: accent.withAlpha(20),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withAlpha(80)),
          ),
          child: Row(
            children: [
              Icon(Icons.groups_rounded, color: accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Leaderboard Pending',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Activates automatically once more users join Riodart. Your progress (${state.formattedTotalStudyTime}) is being tracked.',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => state.setDestination(AppDestination.leaderboard),
            icon: const Icon(Icons.arrow_forward_rounded, size: 16),
            label: const Text('Open Leaderboard'),
          ),
        ),
      ],
    );
  }
}
