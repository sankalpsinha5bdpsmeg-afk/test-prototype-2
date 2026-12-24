import 'dart:math' as math;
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
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final accent = state.currentSegment.isBreak
        ? AppColors.coral
        : (isDark ? AppColors.darkMint : AppColors.lightTeal);

    return Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: EdgeInsets.only(right: 16, bottom: 92 + bottomSafe),
        child: GestureDetector(
          onTap: () => state.setOverlayMode(TimerOverlayMode.card),
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) < -120) {
              state.setOverlayMode(TimerOverlayMode.card);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: state.isTimerRunning
                    ? accent.withAlpha(170)
                    : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(isDark ? 110 : 32),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: state.isTimerRunning ? accent : AppColors.darkTextSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  state.formattedTimer,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightNavy,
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
                    size: 16,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
    final mq = MediaQuery.of(context);
    final bodyH = math.max(
      260.0,
      mq.size.height - mq.viewInsets.bottom - mq.padding.top - 108,
    );
    final fullH = math.max(250.0, bodyH * 0.94);
    final halfH = (bodyH * 0.56).clamp(240.0, fullH);

    final double targetHeight =
        _liveHeight ?? (widget.isFullScreen ? fullH : halfH);
    final double effectiveHeight = targetHeight.clamp(220.0, fullH);

    final secondaryBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final secondaryFg = isDark ? AppColors.darkMint : AppColors.lightNavy;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final startClock = state.sessionStartTime ?? DateTime.now();
    final endClock = startClock.add(
      Duration(seconds: state.totalSessionPlannedSeconds),
    );

    return Stack(
      children: [
        // Scrim behind modal dialog — tap outside collapses to mini pill
        Positioned.fill(
          child: GestureDetector(
            onTap: () => state.setOverlayMode(TimerOverlayMode.pill),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              color: Colors.black.withAlpha(widget.isFullScreen ? 125 : 75),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedContainer(
            duration:
                _isDragging ? Duration.zero : const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            height: effectiveHeight,
            margin: EdgeInsets.fromLTRB(10, 0, 10, 10 + mq.padding.bottom),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: state.currentSegment.isBreak
                    ? AppColors.coral.withAlpha(150)
                    : (isDark ? AppColors.darkMint : AppColors.lightTeal)
                        .withAlpha(120),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(isDark ? 155 : 55),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              children: [
                // Smooth finger-tracked drag handle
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
                    if (velocity > 520) {
                      nextMode = widget.isFullScreen
                          ? TimerOverlayMode.card
                          : TimerOverlayMode.pill;
                    } else if (velocity < -520) {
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
                        width: 46,
                        height: 4,
                        decoration: BoxDecoration(
                          color: (isDark
                                  ? AppColors.darkMint
                                  : AppColors.lightTeal)
                              .withAlpha(130),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                ),

                if (!state.hasOverlayPermission &&
                    state.settings.enableSystemOverlay)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: state.requestOverlayAccess,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.layers_outlined,
                                size: 13, color: AppColors.amber),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Enable "Display over other apps" for outside-app floating pill',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10.5, color: muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Main Content: Circular Timer Ring + Goals List
                Expanded(
                  child: Row(
                    children: [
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
                                  child: Padding(
                                    padding: const EdgeInsets.all(18),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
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
                                          const SizedBox(height: 5),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: secondaryBg,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              state.currentPhaseLabel,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: secondaryFg,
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
                        ),
                      ),
                      const SizedBox(width: 12),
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
                                          color: muted,
                                        ),
                                      ),
                                    )
                                  : ListView.separated(
                                      itemCount: state.tasks.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 6),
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
                                                horizontal: 10, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: secondaryBg,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(color: border),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  task.isCompleted
                                                      ? Icons
                                                          .check_circle_rounded
                                                      : Icons
                                                          .radio_button_unchecked,
                                                  size: 16,
                                                  color: task.isCompleted
                                                      ? AppColors.progressStart
                                                      : muted,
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
                                                      size: 15,
                                                      color: secondaryFg,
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
                            // Two secondary-colored circular controls: '+' and Edit/Done (no red, no '-')
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _SecondaryCircleBtn(
                                  icon: Icons.add_rounded,
                                  bgColor: secondaryBg,
                                  fgColor: secondaryFg,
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
                                      ? (isDark
                                          ? AppColors.darkMint
                                          : AppColors.lightTeal)
                                      : secondaryBg,
                                  fgColor: _editMode
                                      ? (isDark
                                          ? AppColors.darkBg
                                          : Colors.white)
                                      : secondaryFg,
                                  tooltip:
                                      _editMode ? 'Done editing' : 'Edit goals',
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

                // Segmented Pomodoro timeline + clock timestamps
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
                            height: 5,
                            margin: EdgeInsets.only(
                              right: i < state.activeSegments.length - 1 ? 4 : 0,
                            ),
                            decoration: BoxDecoration(
                              color: seg.isBreak
                                  ? AppColors.coral.withAlpha(45)
                                  : (isDark ? Colors.white : Colors.black)
                                      .withAlpha(22),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: segFill,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: seg.isBreak
                                        ? AppColors.coral
                                        : (isDark
                                            ? AppColors.darkMint
                                            : AppColors.lightTeal),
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
                        Text(_fmtClock(startClock),
                            style: TextStyle(fontSize: 10, color: muted)),
                        GestureDetector(
                          onTap: () =>
                              _showPomodoroPickerSheet(context, state),
                          child: Text(
                            '${state.totalSessionPlannedSeconds ~/ 60}m plan · tap to adjust',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: secondaryFg,
                            ),
                          ),
                        ),
                        Text(_fmtClock(endClock),
                            style: TextStyle(fontSize: 10, color: muted)),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Action Row: Play/Pause, +2m, Music, Emergency Stop
                Row(
                  children: [
                    InkWell(
                      onTap: state.toggleTimerRunning,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkMint
                              : AppColors.lightTeal,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          state.isTimerRunning
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 18,
                          color: isDark ? AppColors.darkBg : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: state.addTwoMinutes,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: secondaryBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '+2m',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: secondaryFg,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: state.toggleFocusMusic,
                      onLongPress: () => _showMusicPicker(context, state),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: state.isFocusMusicPlaying
                              ? AppColors.progressStart.withAlpha(42)
                              : secondaryBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          state.isFocusMusicPlaying
                              ? Icons.graphic_eq_rounded
                              : Icons.headphones_rounded,
                          size: 18,
                          color: secondaryFg,
                        ),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EmergencyStopScreen(),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.coral.withAlpha(28),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.coral.withAlpha(110),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shield_outlined,
                                size: 14, color: AppColors.coral),
                            SizedBox(width: 5),
                            Text(
                              'Emergency Stop',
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
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Icon(icon, size: 18, color: fgColor),
        ),
      ),
    );
  }
}

void _showPomodoroPickerSheet(BuildContext context, AppState state) {
  final presets = state.pomodoroPresets;
  final maxCustom = state.currentStudyBlockMinutes;
  double customMins =
      (maxCustom > 15 ? (maxCustom - 5).clamp(15, maxCustom) : 15).toDouble();

  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final muted =
            isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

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
                      fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Current block: ${state.currentStudyBlockMinutes}m study / '
                  '${state.currentBreakBlockMinutes}m break (+5m every 3 blocks).',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                const SizedBox(height: 14),
                ...presets.map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        tileColor:
                            isDark ? AppColors.darkCard : AppColors.lightCard,
                        leading: CircleAvatar(
                          backgroundColor: AppColors.darkMint.withAlpha(32),
                          child: Text('${p.blockCount}x',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 12.5)),
                        ),
                        title: Text('${p.totalMinutes} min',
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('Pattern: ${p.formulaLabel} min'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          state.selectPomodoroBlockCount(p.blockCount);
                          Navigator.pop(ctx);
                        },
                      ),
                    )),
                const SizedBox(height: 8),
                const Text('Short Custom Session (min 15m)',
                    style:
                        TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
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
                    Text('${customMins.round()}m',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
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
    ),
  );
}

void _showMusicPicker(BuildContext context, AppState state) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Focus Ambience',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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
    ),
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
        decoration:
            const InputDecoration(hintText: 'Enter what you want to finish'),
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

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = (isDark ? Colors.white : Colors.black).withAlpha(20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final arcColor = isBreak
        ? AppColors.coral
        : (isDark ? AppColors.darkMint : AppColors.lightTeal);

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = arcColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularTimerPainter old) =>
      old.progress != progress ||
      old.isDark != isDark ||
      old.isBreak != isBreak;
}
