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
  int _selectedSegment = 0; // 0: Daily Stats, 1: Graph, 2: Leaderboard

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final stripBg = isDark ? AppColors.darkBg : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final activeBg = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final activeText = isDark ? AppColors.darkBg : Colors.white;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final days = state.weeklyStats;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Deeper shaded 7-day strip
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: stripBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Row(
              children: List.generate(days.length, (i) {
                final day = days[i];
                final isSelected = i == state.selectedDayIndex;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => state.selectDay(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? activeBg
                            : (isDark
                                ? AppColors.darkCard.withAlpha(110)
                                : Colors.white.withAlpha(160)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${day.dayNumber}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? activeText : muted,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            day.dayLetter,
                            style: TextStyle(
                              fontSize: 15.5,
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
          ),

          const SizedBox(height: 12),

          // Segmented Tabs
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: stripBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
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
            duration: const Duration(milliseconds: 210),
            child: _selectedSegment == 0
                ? const _DailyStatsView(key: ValueKey('daily'))
                : _selectedSegment == 1
                    ? const _FocusVsScreenGraphView(key: ValueKey('graph'))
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
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? AppColors.darkCard : AppColors.lightSurface)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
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
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightNavy;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Focused: ${state.selectedDayFocusFormatted} · '
                '${day.completedSessions} sessions',
                style: TextStyle(
                  fontSize: 14,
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
                size: 19,
                color: accent,
              ),
            ),
          ],
        ),
        if (showExtra) ...[
          const SizedBox(height: 6),
          if (state.hasUsagePermission) ...[
            Row(
              children: [
                Text('Screen time (non-focus): ',
                    style: TextStyle(fontSize: 13, color: muted)),
                Text(
                  state.formatHoursCompact(day.nonFocusScreenHours),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.coral,
                  ),
                ),
                const Spacer(),
                Text(
                  'Total: ${state.formatHoursCompact(day.totalScreenHours)}',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
              ],
            ),
          ] else ...[
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: state.requestUsageAccess,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.amber.withAlpha(20),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.amber.withAlpha(80)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.query_stats_rounded,
                        size: 16, color: AppColors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Enable Usage Access to record real screen time',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: primaryText,
                        ),
                      ),
                    ),
                    Text(
                      'Grant',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      'Streak: ${state.currentStreak}d',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    Text('·', style: TextStyle(color: muted)),
                    GestureDetector(
                      onTap: () =>
                          state.setDestination(AppDestination.leaderboard),
                      child: Text(
                        'Rankings',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: accent,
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
                    color: AppColors.coral.withAlpha(24),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.coral.withAlpha(90)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded,
                          size: 14, color: AppColors.coral),
                      SizedBox(width: 4),
                      Text(
                        'IDNFLS',
                        style: TextStyle(
                          fontSize: 11.5,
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

class _FocusVsScreenGraphView extends StatelessWidget {
  const _FocusVsScreenGraphView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark ? AppColors.darkTextPrimary : AppColors.lightNavy;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final today = state.weeklyStats.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // No eye icon here (per feedback)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Last 20 days' performance",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: headingColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Screen time = Total screen time − Focus time',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Refresh usage stats',
              visualDensity: VisualDensity.compact,
              onPressed: state.isScreenTimeLoading
                  ? null
                  : state.refreshPermissionsAndScreenTime,
              icon: state.isScreenTimeLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.refresh_rounded, size: 19, color: accent),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (!state.hasUsagePermission) ...[
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: state.requestUsageAccess,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.amber.withAlpha(18),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.amber.withAlpha(80)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_open_rounded,
                      size: 15, color: AppColors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Grant Usage Access to populate the Screen Time line.',
                      style: TextStyle(fontSize: 11.5, color: headingColor),
                    ),
                  ),
                  Text(
                    'Grant',
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: accent),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (!state.hasAnyFocusData)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkBg : AppColors.lightCard,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(Icons.show_chart_rounded, size: 30, color: muted),
                const SizedBox(height: 8),
                Text(
                  'No data recorded yet',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Start focusing or grant Usage Access to plot real daily data.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: muted),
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
              _LegendDot(color: accent, label: 'Focus Time'),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 160,
            width: double.infinity,
            child: CustomPaint(
              painter: _SmoothCurveChartPainter(
                points: state.performanceData,
                isDark: isDark,
                focusColor: accent,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MiniMetric(
                label: 'Today Focus',
                value: state.formatHoursCompact(today.focusHours),
                valueColor: accent,
              ),
              _MiniMetric(
                label: 'Today Screen',
                value: state.hasUsagePermission
                    ? state.formatHoursCompact(today.nonFocusScreenHours)
                    : '—',
                valueColor: AppColors.coral,
              ),
              _MiniMetric(
                label: 'Sessions',
                value: '${state.totalCompletedSessions}',
                valueColor: headingColor,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MiniMetric({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10.5, color: muted)),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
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
            fontSize: 11,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
      ],
    );
  }
}

class _SmoothCurveChartPainter extends CustomPainter {
  final List<PerformancePoint> points;
  final bool isDark;
  final Color focusColor;

  _SmoothCurveChartPainter({
    required this.points,
    required this.isDark,
    required this.focusColor,
  });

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

    const double leftPad = 28;
    const double bottomPad = 18;
    final chartW = size.width - leftPad - 6;
    final chartH = size.height - bottomPad - 8;

    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withAlpha(18)
      ..strokeWidth = 1;

    final labelStyle = TextStyle(
      fontSize: 9.5,
      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    for (int i = 0; i <= 4; i++) {
      final yVal = (maxY / 4) * i;
      final y = 8 + chartH - (yVal / maxY) * chartH;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - 4, y), gridPaint);
      final label =
          yVal % 1 == 0 ? '${yVal.round()}h' : '${yVal.toStringAsFixed(1)}h';
      final tp = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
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

      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withAlpha(88), color.withAlpha(8)],
          ).createShader(Rect.fromLTWH(leftPad, 8, chartW, chartH)),
      );
      canvas.drawPath(
        strokePath,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
    }

    drawSmoothArea(mapSeries((p) => p.screenHours), AppColors.coral);
    drawSmoothArea(mapSeries((p) => p.focusHours), focusColor);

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
  bool shouldRepaint(covariant _SmoothCurveChartPainter old) =>
      old.isDark != isDark ||
      old.points != points ||
      old.focusColor != focusColor;
}

class _LeaderboardPreviewView extends StatelessWidget {
  const _LeaderboardPreviewView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final eval = state.swordEvaluation;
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
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.groups_outlined, color: accent, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Leaderboard Pending',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Activates once more students join. Saved: ${state.formattedTotalStudyTime} · ${eval.currentRank.name} · ${eval.totalXp} XP',
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => state.setDestination(AppDestination.leaderboard),
            icon: const Icon(Icons.arrow_forward_rounded, size: 15),
            label: const Text('Open Rankings'),
          ),
        ),
      ],
    );
  }
}
