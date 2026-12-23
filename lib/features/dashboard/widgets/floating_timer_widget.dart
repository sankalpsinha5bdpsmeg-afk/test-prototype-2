import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/study_session/screens/emergency_stop_screen.dart';
import 'package:riodart/services/app_state.dart';

class FloatingTimerWidget extends StatelessWidget {
  const FloatingTimerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    switch (state.overlayMode) {
      case TimerOverlayMode.hidden:
        return const SizedBox.shrink();
      case TimerOverlayMode.pill:
        return const _MiniFloatingTimerPill();
      case TimerOverlayMode.card:
      case TimerOverlayMode.fullscreen:
        return _SmoothFloatingPomodoroDialog(
          isFullScreen: state.overlayMode == TimerOverlayMode.fullscreen,
        );
    }
  }
}

class _MiniFloatingTimerPill extends StatelessWidget {
  const _MiniFloatingTimerPill();

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: const EdgeInsets.only(right: 16, bottom: 14),
        child: GestureDetector(
          onTap: () => state.setOverlayMode(TimerOverlayMode.card),
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) < -120) {
              state.setOverlayMode(TimerOverlayMode.card);
            }
          },
          child: CustomPaint(
            painter: _PillGradientProgressPainter(progress: state.timerProgress),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF132633) : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(95),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.formattedTimer,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: isDark ? AppColors.darkMint : AppColors.lightNavy,
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: state.toggleFocusMusic,
                    onLongPress: () => _showMusicPicker(context, state),
                    child: Icon(
                      state.isFocusMusicPlaying
                          ? Icons.headphones_rounded
                          : Icons.headset_off_rounded,
                      size: 19,
                      color: isDark ? AppColors.darkMint : AppColors.lightTeal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PillGradientProgressPainter extends CustomPainter {
  final double progress;

  _PillGradientProgressPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(999));

    final bgPaint = Paint()
      ..color = Colors.white.withAlpha(32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(rrect, bgPaint);

    if (progress <= 0) return;

    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final metric = metrics.first;
    final extracted = metric.extractPath(0, metric.length * progress);

    final fgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.timerPurple, AppColors.timerPink, AppColors.darkMint],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(extracted, fgPaint);
  }

  @override
  bool shouldRepaint(covariant _PillGradientProgressPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Smoothly draggable floating 3D Pomodoro Dialog (half-screen default -> full-screen -> mini pill)
class _SmoothFloatingPomodoroDialog extends StatefulWidget {
  final bool isFullScreen;

  const _SmoothFloatingPomodoroDialog({required this.isFullScreen});

  @override
  State<_SmoothFloatingPomodoroDialog> createState() =>
      _SmoothFloatingPomodoroDialogState();
}

class _SmoothFloatingPomodoroDialogState
    extends State<_SmoothFloatingPomodoroDialog> {
  double? _liveHeight;
  bool _isDragging = false;
  bool _editMode = false;

  String _fmtClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bodyH = MediaQuery.of(context).size.height - 140;
    final halfH = (bodyH * 0.54).clamp(355.0, 470.0);
    final fullH = (bodyH * 0.94).clamp(520.0, bodyH);

    final double targetHeight =
        _liveHeight ?? (widget.isFullScreen ? fullH : halfH);
    final double effectiveHeight = targetHeight.clamp(220.0, fullH);

    final secondaryBtnBg =
        isDark ? const Color(0xFF1D3544) : const Color(0xFFE3ECEA);
    final secondaryBtnFg = isDark ? AppColors.darkMint : AppColors.lightNavy;

    final startClock = state.sessionStartTime ?? DateTime.now();
    final endClock = startClock.add(
      Duration(seconds: state.totalSessionPlannedSeconds),
    );

    return Stack(
      children: [
        // Subtle dim scrim behind dialog; tapping outside smoothly collapses to pill
        Positioned.fill(
          child: GestureDetector(
            onTap: () => state.setOverlayMode(TimerOverlayMode.pill),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              color: Colors.black.withAlpha(widget.isFullScreen ? 110 : 65),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedContainer(
            duration:
                _isDragging ? Duration.zero : const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            height: effectiveHeight,
            margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0E1F29) : AppColors.lightSurface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: (isDark ? AppColors.darkMint : AppColors.lightTeal)
                    .withAlpha(185),
                width: 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(isDark ? 165 : 65),
                  blurRadius: 30,
                  spreadRadius: 2,
                  offset: const Offset(0, 14),
                ),
                BoxShadow(
                  color: AppColors.timerPurple.withAlpha(32),
                  blurRadius: 18,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Smoothly draggable top handle bar
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (_) {
                    setState(() {
                      _isDragging = true;
                      _liveHeight = widget.isFullScreen ? fullH : halfH;
                    });
                  },
                  onVerticalDragUpdate: (details) {
                    setState(() {
                      final current = _liveHeight ?? halfH;
                      _liveHeight =
                          (current - details.delta.dy).clamp(180.0, fullH);
                    });
                  },
                  onVerticalDragEnd: (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    final current = _liveHeight ?? halfH;
                    TimerOverlayMode nextMode;

                    if (velocity > 550) {
                      nextMode = widget.isFullScreen
                          ? TimerOverlayMode.card
                          : TimerOverlayMode.pill;
                    } else if (velocity < -550) {
                      nextMode = TimerOverlayMode.fullscreen;
                    } else if (current > (halfH + fullH) / 2) {
                      nextMode = TimerOverlayMode.fullscreen;
                    } else if (current < halfH * 0.72) {
                      nextMode = TimerOverlayMode.pill;
                    } else {
                      nextMode = TimerOverlayMode.card;
                    }

                    setState(() {
                      _isDragging = false;
                      _liveHeight = null;
                    });
                    state.setOverlayMode(nextMode);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: Container(
                        width: 52,
                        height: 5,
                        decoration: BoxDecoration(
                          color: (isDark
                                  ? AppColors.darkMint
                                  : AppColors.lightTeal)
                              .withAlpha(155),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 4),

                // Main Row: Circular Pomodoro Ring + User Study Goals
                Expanded(
                  child: Row(
                    children: [
                      // Left: Tap circular timer to choose Pomodoro duration (40 / 40+10+40 / 40+10+40+10+40 / 15..S)
                      Expanded(
                        flex: 5,
                        child: Center(
                          child: GestureDetector(
                            onTap: () =>
                                _showPomodoroPickerSheet(context, state),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: CustomPaint(
                                painter: _CircularTimerPainter(
                                  progress: state.timerProgress,
                                  isDark: isDark,
                                  isBreak: state.currentSegment.isBreak,
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        state.formattedTimer,
                                        style: TextStyle(
                                          fontSize:
                                              widget.isFullScreen ? 28 : 22,
                                          fontWeight: FontWeight.w800,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                          color: isDark
                                              ? AppColors.darkMint
                                              : AppColors.lightNavy,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: secondaryBtnBg,
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          state.currentPhaseLabel,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: secondaryBtnFg,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 12),

                      // Right: Student Study Goals + Secondary Circular '+' & Edit buttons (NO '-' button, NO red buttons)
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: [
                            Expanded(
                              child: state.tasks.isEmpty
                                  ? Center(
                                      child: Text(
                                        'No goals yet.\nTap + to write yours.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.lightTextSecondary,
                                        ),
                                      ),
                                    )
                                  : ListView.separated(
                                      itemCount: state.tasks.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 7),
                                      itemBuilder: (context, index) {
                                        final task = state.tasks[index];
                                        return GestureDetector(
                                          onTap: () {
                                            if (_editMode) {
                                              _showAddOrEditTaskDialog(
                                                context,
                                                state,
                                                existingId: task.id,
                                                initialTitle: task.title,
                                              );
                                            } else {
                                              state.toggleTask(task.id);
                                            }
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 9,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? const Color(0xFF172D3B)
                                                  : AppColors.lightCard,
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  task.isCompleted
                                                      ? Icons
                                                          .check_circle_rounded
                                                      : Icons
                                                          .radio_button_unchecked,
                                                  size: 17,
                                                  color: task.isCompleted
                                                      ? AppColors.progressStart
                                                      : (isDark
                                                          ? AppColors
                                                              .darkTextSecondary
                                                          : AppColors
                                                              .lightTextSecondary),
                                                ),
                                                const SizedBox(width: 7),
                                                Expanded(
                                                  child: Text(
                                                    task.title,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      decoration: task
                                                              .isCompleted
                                                          ? TextDecoration
                                                              .lineThrough
                                                          : null,
                                                    ),
                                                  ),
                                                ),
                                                if (_editMode)
                                                  GestureDetector(
                                                    onTap: () => state
                                                        .deleteTask(task.id),
                                                    child: Icon(
                                                      Icons.close_rounded,
                                                      size: 16,
                                                      color: secondaryBtnFg,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                            const SizedBox(height: 8),
                            // Two clean secondary circular buttons matching ref design: '+' and Edit pencil
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _SecondaryCircleBtn(
                                  icon: Icons.add_rounded,
                                  bgColor: secondaryBtnBg,
                                  fgColor: secondaryBtnFg,
                                  tooltip: 'Add study goal',
                                  onTap: () =>
                                      _showAddOrEditTaskDialog(context, state),
                                ),
                                const SizedBox(width: 12),
                                _SecondaryCircleBtn(
                                  icon: _editMode
                                      ? Icons.check_rounded
                                      : Icons.edit_rounded,
                                  bgColor: _editMode
                                      ? AppColors.darkMint
                                      : secondaryBtnBg,
                                  fgColor: _editMode
                                      ? AppColors.darkBg
                                      : secondaryBtnFg,
                                  tooltip: _editMode
                                      ? 'Done editing'
                                      : 'Edit goals',
                                  onTap: () =>
                                      setState(() => _editMode = !_editMode),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Segmented Pomodoro Timeline Bar + Clock Stamps (matches 1st ref screen)
                Column(
                  children: [
                    Row(
                      children: List.generate(state.activeSegments.length, (i) {
                        final seg = state.activeSegments[i];
                        final isDone = i < state.currentSegmentIndex;
                        final isCurrent = i == state.currentSegmentIndex;
                        final segFill = isDone
                            ? 1.0
                            : (isCurrent
                                ? (1.0 - state.timerProgress).clamp(0.0, 1.0)
                                : 0.0);
                        return Expanded(
                          flex: seg.minutes,
                          child: Container(
                            height: 6,
                            margin: EdgeInsets.only(
                              right: i < state.activeSegments.length - 1 ? 4 : 0,
                            ),
                            decoration: BoxDecoration(
                              color: seg.isBreak
                                  ? AppColors.timerPurple.withAlpha(65)
                                  : (isDark ? Colors.white : Colors.black)
                                      .withAlpha(24),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: segFill,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: seg.isBreak
                                        ? AppColors.timerPink
                                        : AppColors.darkMint,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmtClock(startClock),
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        GestureDetector(
                          onTap: () =>
                              _showPomodoroPickerSheet(context, state),
                          child: Text(
                            '${state.totalSessionPlannedSeconds ~/ 60}m plan • tap to change',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.darkMint
                                  : AppColors.lightTeal,
                            ),
                          ),
                        ),
                        Text(
                          _fmtClock(endClock),
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Bottom Controls: +2m, Waveform + Headphones (long press music), Emergency Stop
                Row(
                  children: [
                    InkWell(
                      onTap: state.addTwoMinutes,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: secondaryBtnBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.more_time_rounded,
                                size: 17, color: secondaryBtnFg),
                            const SizedBox(width: 4),
                            Text(
                              '+2m',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: secondaryBtnFg,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: state.toggleFocusMusic,
                      onLongPress: () => _showMusicPicker(context, state),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 8),
                        decoration: BoxDecoration(
                          color: state.isFocusMusicPlaying
                              ? AppColors.progressStart.withAlpha(42)
                              : secondaryBtnBg,
                          borderRadius: BorderRadius.circular(14),
                          border: state.isFocusMusicPlaying
                              ? Border.all(color: AppColors.progressStart)
                              : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.graphic_eq_rounded,
                              size: 17,
                              color: state.isFocusMusicPlaying
                                  ? AppColors.darkMint
                                  : secondaryBtnFg,
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              state.isFocusMusicPlaying
                                  ? Icons.headphones_rounded
                                  : Icons.headset_off_rounded,
                              size: 17,
                              color: state.isFocusMusicPlaying
                                  ? AppColors.darkMint
                                  : secondaryBtnFg,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EmergencyStopScreen(),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: AppColors.coral.withAlpha(36),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.coral.withAlpha(120),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.circle, size: 9, color: AppColors.coral),
                            SizedBox(width: 6),
                            Text(
                              'Emergency Stop',
                              style: TextStyle(
                                fontSize: 12.5,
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
            ),
          ),
        ),
      ],
    );
  }
}

class _SecondaryCircleBtn extends StatelessWidget {
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final String tooltip;
  final VoidCallback onTap;

  const _SecondaryCircleBtn({
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: fgColor),
        ),
      ),
    );
  }
}

/// Pomodoro Session Picker driven by the user's onboarding plan + progression
void _showPomodoroPickerSheet(BuildContext context, AppState state) {
  final presets = state.pomodoroPresets;
  final maxCustom = state.currentStudyBlockMinutes;
  double customMins =
      (maxCustom > 15 ? (maxCustom - 5).clamp(15, maxCustom) : 15).toDouble();

  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final muted = isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${state.studyPlan.displayName} Sessions',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Current block: ${state.currentStudyBlockMinutes}m study / '
                    '${state.currentBreakBlockMinutes}m break '
                    '(grows +5m every 3 completed blocks).',
                    style: TextStyle(fontSize: 12.5, color: muted),
                  ),
                  const SizedBox(height: 14),
                  ...presets.map((p) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tileColor: isDark
                            ? const Color(0xFF172D3B)
                            : AppColors.lightCard,
                        leading: CircleAvatar(
                          backgroundColor: AppColors.darkMint.withAlpha(35),
                          child: Text(
                            '${p.blockCount}x',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        title: Text(
                          '${p.totalMinutes} min',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text('Pattern: ${p.formulaLabel} min'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          state.selectPomodoroBlockCount(p.blockCount);
                          Navigator.pop(ctx);
                        },
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  const Text(
                    'Short Custom Session (min 15m)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Slider(
                          value: customMins,
                          min: 15,
                          max: maxCustom.toDouble(),
                          divisions: maxCustom > 15 ? (maxCustom - 15) : 1,
                          label: '${customMins.round()} min',
                          onChanged: (v) => setSheetState(() => customMins = v),
                        ),
                      ),
                      Text(
                        '${customMins.round()}m',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          state.selectCustomShortPomodoro(customMins.round());
                          Navigator.pop(ctx);
                        },
                        child: const Text('Use'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

void _showMusicPicker(BuildContext context, AppState state) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose Focus Music',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ...AppConstants.focusMusicTracks.map((track) {
                final selected = state.selectedFocusMusic == track;
                return ListTile(
                  leading: Icon(
                    selected
                        ? Icons.graphic_eq_rounded
                        : Icons.music_note_rounded,
                    color: selected ? AppColors.progressStart : null,
                  ),
                  title: Text(track),
                  trailing: selected ? const Icon(Icons.check_rounded) : null,
                  onTap: () {
                    state.selectFocusMusic(track);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}

void _showAddOrEditTaskDialog(
  BuildContext context,
  AppState state, {
  String? existingId,
  String? initialTitle,
}) {
  final controller = TextEditingController(text: initialTitle ?? '');
  final isEditing = existingId != null;

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(isEditing ? 'Edit Study Goal' : 'Write Your Study Goal'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Enter what you want to finish',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (isEditing) {
              state.editTask(existingId, controller.text);
            } else {
              state.addTask(controller.text);
            }
            Navigator.pop(ctx);
          },
          child: Text(isEditing ? 'Save' : 'Add'),
        ),
      ],
    ),
  );
}

class _CircularTimerPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  final bool isBreak;

  _CircularTimerPainter({
    required this.progress,
    required this.isDark,
    required this.isBreak,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;

    final trackPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withAlpha(22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: isBreak
            ? const [
                AppColors.progressStart,
                AppColors.darkMint,
                AppColors.progressStart,
              ]
            : const [
                AppColors.timerPurple,
                AppColors.timerPink,
                AppColors.timerPurple,
              ],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11.5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularTimerPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isDark != isDark ||
      oldDelegate.isBreak != isBreak;
}
