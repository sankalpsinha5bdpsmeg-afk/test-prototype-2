import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';

class FloatingTimerOverlay extends StatelessWidget {
  const FloatingTimerOverlay({super.key});

  void _showEmergencyStopDialog(BuildContext context, AppState state) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EmergencyStopDialog(
        parentEmail: state.account.parentEmail,
        onConfirmStop: () {
          state.completeEmergencyStop();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _showMusicSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Text(
                'Ambient Focus Soundscape',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
            ...AppConstants.focusMusicTracks.map((track) {
              final sel = state.selectedFocusMusic == track;
              return ListTile(
                leading: Icon(
                  track == 'Silent Mode'
                      ? Icons.volume_off_rounded
                      : Icons.graphic_eq_rounded,
                ),
                title: Text(track),
                trailing: sel ? const Icon(Icons.check_rounded) : null,
                onTap: () {
                  state.selectFocusMusic(track);
                  Navigator.of(ctx).pop();
                },
              );
            }),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final mode = state.overlayMode;
    if (mode == TimerOverlayMode.hidden) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = state.currentSegment.isBreak
        ? AppColors.coral
        : (isDark ? AppColors.darkMint : AppColors.lightTeal);
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    if (mode == TimerOverlayMode.fullscreen) {
      return Positioned.fill(
        child: Material(
          color: isDark ? AppColors.darkBg : AppColors.lightBg,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () =>
                            state.setOverlayMode(TimerOverlayMode.card),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded,
                            size: 28),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: accent.withAlpha(32),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: accent.withAlpha(110)),
                        ),
                        child: Text(
                          state.currentPhaseLabel,
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => _showMusicSheet(context, state),
                        icon: Icon(
                          state.isFocusMusicPlaying
                              ? Icons.music_note_rounded
                              : Icons.music_off_rounded,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 248,
                    height: 248,
                    child: CustomPaint(
                      painter: _TimerArcPainter(
                        progress: state.timerProgress,
                        trackColor: border,
                        activeColor: accent,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              state.formattedTimer,
                              style: TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              state.selectedBlockedPackages.isEmpty
                                  ? 'No apps blocked yet'
                                  : '${state.selectedBlockedPackages.length} apps shielded',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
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
                  const SizedBox(height: 24),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: state.overallTimelineProgress,
                      minHeight: 6,
                      backgroundColor: border,
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: state.addTwoMinutes,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('+2m'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          state.toggleTimerRunning();
                        },
                        icon: Icon(
                          state.isTimerRunning
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(state.isTimerRunning ? 'Pause' : 'Start'),
                      ),
                    ],
                  ),
                  if (state.isTimerRunning) ...[
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: () => _showEmergencyStopDialog(context, state),
                      icon: const Icon(Icons.emergency_rounded,
                          color: AppColors.coral, size: 18),
                      label: const Text(
                        'Emergency Stop',
                        style: TextStyle(
                          color: AppColors.coral,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (mode == TimerOverlayMode.card) {
      return Positioned(
        left: 16,
        right: 16,
        bottom: 84 + safeBottom,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surface.withAlpha(244),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accent.withAlpha(110)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 95 : 28),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => state.setOverlayMode(TimerOverlayMode.fullscreen),
                child: SizedBox(
                  width: 50,
                  height: 50,
                  child: CustomPaint(
                    painter: _TimerArcPainter(
                      progress: state.timerProgress,
                      trackColor: border,
                      activeColor: accent,
                      strokeWidth: 4.5,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.open_in_full_rounded,
                        size: 16,
                        color: accent,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () =>
                      state.setOverlayMode(TimerOverlayMode.fullscreen),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.currentPhaseLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      Text(
                        state.formattedTimer,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  state.toggleTimerRunning();
                },
                icon: Icon(
                  state.isTimerRunning
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () => state.setOverlayMode(TimerOverlayMode.pill),
                icon: const Icon(Icons.unfold_less_rounded, size: 20),
              ),
            ],
          ),
        ),
      );
    }

    // Compact draggable-style pill above floating nav bar
    return Positioned(
      right: 16,
      bottom: 84 + safeBottom,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          state.setOverlayMode(TimerOverlayMode.card);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: surface.withAlpha(245),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: accent.withAlpha(135)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 90 : 24),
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
                  color: state.isTimerRunning ? accent : AppColors.amber,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                state.formattedTimer,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimerArcPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color activeColor;
  final double strokeWidth;

  const _TimerArcPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    this.strokeWidth = 10,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - strokeWidth;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth,
    );
    if (progress > 0.02) {
      final angle = -math.pi / 2 + sweep;
      final tip = Offset(c.dx + math.cos(angle) * r, c.dy + math.sin(angle) * r);
      canvas.drawCircle(tip, strokeWidth * 0.62, Paint()..color = activeColor);
    }
  }

  @override
  bool shouldRepaint(covariant _TimerArcPainter old) =>
      old.progress != progress || old.activeColor != activeColor;
}

class _EmergencyStopDialog extends StatefulWidget {
  final String parentEmail;
  final VoidCallback onConfirmStop;

  const _EmergencyStopDialog({
    required this.parentEmail,
    required this.onConfirmStop,
  });

  @override
  State<_EmergencyStopDialog> createState() => _EmergencyStopDialogState();
}

class _EmergencyStopDialogState extends State<_EmergencyStopDialog> {
  double _holdProgress = 0.0;
  Timer? _holdTimer;

  void _startHold() {
    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      setState(() {
        _holdProgress += 0.025;
        if (_holdProgress >= 1.0) {
          t.cancel();
          HapticFeedback.heavyImpact();
          widget.onConfirmStop();
        }
      });
    });
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    setState(() => _holdProgress = 0.0);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parentLabel = widget.parentEmail.isNotEmpty
        ? widget.parentEmail
        : 'no parent email configured';
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.emergency_rounded, color: AppColors.coral),
          SizedBox(width: 8),
          Text('Emergency Stop'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Take a breath before ending your focus block early. Registered Emergency Stop contact:',
            style: TextStyle(fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 8),
          Text(
            parentLabel,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.coral,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _holdProgress,
              minHeight: 8,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.coral),
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTapDown: (_) => _startHold(),
            onTapUp: (_) => _cancelHold(),
            onTapCancel: _cancelHold,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.coral.withAlpha(32),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.coral),
              ),
              child: const Center(
                child: Text(
                  'Hold 2s to End Session',
                  style: TextStyle(
                    color: AppColors.coral,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Keep Focusing'),
        ),
      ],
    );
  }
}
