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
        return const _ExpandedFloatingTimer(isFullScreen: false);
      case TimerOverlayMode.fullscreen:
        return const _ExpandedFloatingTimer(isFullScreen: true);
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
            if ((details.primaryVelocity ?? 0) < -150) {
              state.setOverlayMode(TimerOverlayMode.card);
            }
          },
          child: CustomPaint(
            painter: _PillGradientProgressPainter(progress: state.timerProgress),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(90),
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
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => state.setOverlayMode(TimerOverlayMode.card),
                    child: Icon(
                      Icons.open_in_full_rounded,
                      size: 17,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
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
      ..color = Colors.white.withAlpha(35)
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

class _ExpandedFloatingTimer extends StatefulWidget {
  final bool isFullScreen;

  const _ExpandedFloatingTimer({required this.isFullScreen});

  @override
  State<_ExpandedFloatingTimer> createState() => _ExpandedFloatingTimerState();
}

class _ExpandedFloatingTimerState extends State<_ExpandedFloatingTimer> {
  double _dragDeltaY = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenH = MediaQuery.of(context).size.height;

    final cardHeight = widget.isFullScreen ? screenH * 0.84 : 385.0;

    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        height: cardHeight,
        margin: widget.isFullScreen
            ? const EdgeInsets.fromLTRB(8, 8, 8, 8)
            : const EdgeInsets.fromLTRB(12, 0, 12, 10),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkBg : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: (isDark ? AppColors.darkMint : AppColors.lightTeal)
                .withAlpha(180),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(isDark ? 155 : 55),
              blurRadius: 28,
              spreadRadius: 2,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: AppColors.timerPurple.withAlpha(35),
              blurRadius: 18,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (d) => _dragDeltaY += d.delta.dy,
              onVerticalDragEnd: (_) {
                if (_dragDeltaY < -45) {
                  state.setOverlayMode(TimerOverlayMode.fullscreen);
                } else if (_dragDeltaY > 45) {
                  state.setOverlayMode(
                    widget.isFullScreen
                        ? TimerOverlayMode.card
                        : TimerOverlayMode.pill,
                  );
                }
                _dragDeltaY = 0;
              },
              onTap: () {
                state.setOverlayMode(
                  widget.isFullScreen
                      ? TimerOverlayMode.card
                      : TimerOverlayMode.fullscreen,
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    Container(
                      width: 54,
                      height: 5,
                      decoration: BoxDecoration(
                        color: (isDark ? AppColors.darkMint : AppColors.lightTeal)
                            .withAlpha(150),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.isFullScreen
                          ? 'Drag down for popup'
                          : 'Drag up for full screen • down for mini pill',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 6),

            Expanded(
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: GestureDetector(
                        onTap: () => _showSessionTimerDialog(context, state),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: CustomPaint(
                            painter: _CircularTimerPainter(
                              progress: state.timerProgress,
                              isDark: isDark,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    state.formattedTimer,
                                    style: TextStyle(
                                      fontSize: widget.isFullScreen ? 28 : 22,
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
                                  Text(
                                    state.isTimerRunning
                                        ? (state.isCountdownMode
                                            ? 'Focusing'
                                            : 'Open Focus')
                                        : 'Tap to set timer',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.lightTextSecondary,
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

                  Expanded(
                    flex: 5,
                    child: Column(
                      children: [
                        Expanded(
                          child: state.tasks.isEmpty
                              ? Center(
                                  child: Text(
                                    'No goals written yet.\nTap + to add your own.',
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
                                      const SizedBox(height: 6),
                                  itemBuilder: (context, index) {
                                    final task = state.tasks[index];
                                    return GestureDetector(
                                      onTap: () => state.toggleTask(task.id),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.darkCard
                                              : AppColors.lightCard,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              task.isCompleted
                                                  ? Icons.check_circle_rounded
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
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  decoration: task.isCompleted
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null,
                                                ),
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: () =>
                                                  state.deleteTask(task.id),
                                              child: Icon(
                                                Icons.close_rounded,
                                                size: 15,
                                                color: isDark
                                                    ? AppColors
                                                        .darkTextSecondary
                                                    : AppColors
                                                        .lightTextSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton.filledTonal(
                              onPressed: () => _showAddTaskDialog(context, state),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              tooltip: 'Add your goal',
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 6),
                            IconButton.filledTonal(
                              onPressed: () =>
                                  _showSessionTimerDialog(context, state),
                              icon: const Icon(Icons.timer_outlined, size: 18),
                              tooltip: 'Set session duration',
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 6),
                            IconButton.filledTonal(
                              onPressed: () =>
                                  state.setOverlayMode(TimerOverlayMode.pill),
                              icon: const Icon(Icons.minimize_rounded, size: 18),
                              tooltip: 'Collapse to mini pill',
                              visualDensity: VisualDensity.compact,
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

            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: state.isCountdownMode
                          ? (1 - state.timerProgress).clamp(0.0, 1.0)
                          : state.timerProgress,
                      minHeight: 6,
                      backgroundColor:
                          (isDark ? Colors.white : Colors.black).withAlpha(25),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.darkMint,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                InkWell(
                  onTap: state.addTwoMinutes,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.more_time_rounded, size: 17),
                        SizedBox(width: 4),
                        Text(
                          '+2m',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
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
                  child: Tooltip(
                    message: 'Hold to change focus music',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(
                        color: state.isFocusMusicPlaying
                            ? AppColors.progressStart.withAlpha(45)
                            : (isDark
                                ? AppColors.darkCard
                                : AppColors.lightCard),
                        borderRadius: BorderRadius.circular(14),
                        border: state.isFocusMusicPlaying
                            ? Border.all(color: AppColors.progressStart)
                            : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            state.isFocusMusicPlaying
                                ? Icons.music_note_rounded
                                : Icons.headphones_rounded,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            state.isFocusMusicPlaying ? 'On' : 'Music',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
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
                      color: AppColors.coral.withAlpha(42),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.coral.withAlpha(140)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.circle, size: 10, color: AppColors.coral),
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
    );
  }
}

void _showSessionTimerDialog(BuildContext context, AppState state) {
  final controller = TextEditingController();
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Set Focus Timer'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Duration in minutes',
              hintText: 'Leave 0 for open stopwatch (00:00:00)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            state.setSessionTargetMinutes(0);
            Navigator.pop(ctx);
          },
          child: const Text('Open (00:00)'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final mins = int.tryParse(controller.text.trim()) ?? 0;
            state.setSessionTargetMinutes(mins);
            Navigator.pop(ctx);
          },
          child: const Text('Set'),
        ),
      ],
    ),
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

void _showAddTaskDialog(BuildContext context, AppState state) {
  final controller = TextEditingController();
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Write Your Study Goal'),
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
            state.addTask(controller.text);
            Navigator.pop(ctx);
          },
          child: const Text('Add'),
        ),
      ],
    ),
  );
}

class _CircularTimerPainter extends CustomPainter {
  final double progress;
  final bool isDark;

  _CircularTimerPainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;

    final trackPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withAlpha(24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final arcPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [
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
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}
