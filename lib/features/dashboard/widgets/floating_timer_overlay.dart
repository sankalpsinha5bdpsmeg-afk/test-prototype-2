import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';

/// Opens the server-backed Emergency Stop dialog:
/// 1) 6-digit Parent Email Code via Supabase `emergency-stop` Edge Function
/// 2) Limited Force Exit (4 per IST month, server-enforced + offline queue)
void showRiodartEmergencyStopDialog(BuildContext context, AppState state) {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _EmergencyStopDialog(state: state),
  );
}

class TotalSessionSegmentBar extends StatelessWidget {
  final AppState state;
  final double height;

  const TotalSessionSegmentBar({
    super.key,
    required this.state,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final focusColor = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final trackColor =
        isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated;
    final segments = state.activeSegments;

    return Row(
      children: List.generate(segments.length, (i) {
        final seg = segments[i];
        final isActive = i == state.currentSegmentIndex;
        final isDone = i < state.currentSegmentIndex;
        final double fill = isDone
            ? 1.0
            : isActive
                ? (1.0 - state.timerProgress).clamp(0.0, 1.0).toDouble()
                : 0.0;
        final color = seg.isBreak ? AppColors.coral : focusColor;

        return Expanded(
          flex: seg.minutes.clamp(1, 240),
          child: Container(
            height: height,
            margin: EdgeInsets.only(right: i == segments.length - 1 ? 0 : 4),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: BorderRadius.circular(99),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fill,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class FloatingTimerOverlay extends StatelessWidget {
  const FloatingTimerOverlay({super.key});

  void _showMusicSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => AnimatedBuilder(
        animation: state,
        builder: (_, __) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ambient Focus Audio',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.volume_down_rounded, size: 20),
                    Expanded(
                      child: Slider(
                        value: state.focusAudioVolume,
                        onChanged: state.setFocusAudioVolume,
                      ),
                    ),
                    const Icon(Icons.volume_up_rounded, size: 20),
                  ],
                ),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: AppConstants.focusMusicTracks.map((track) {
                        final sel = state.selectedFocusMusic == track;
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            track == 'Silent Mode'
                                ? Icons.volume_off_rounded
                                : Icons.graphic_eq_rounded,
                          ),
                          title: Text(
                            track,
                            style: TextStyle(
                              fontWeight:
                                  sel ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          trailing:
                              sel ? const Icon(Icons.check_rounded) : null,
                          onTap: () => state.selectFocusMusic(track),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddTargetDialog(BuildContext context, AppState state) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Target'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Solve 10 problems'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              state.addTask(ctrl.text);
              Navigator.of(ctx).pop();
            },
            child: const Text('Add'),
          ),
        ],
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
    final surfaceAlt =
        isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    // WHOLE-SCREEN ZEN MODE TIMER
    if (mode == TimerOverlayMode.fullscreen) {
      final totalPct = (state.overallTimelineProgress * 100).round();
      return Positioned.fill(
        child: Material(
          color: isDark ? AppColors.darkBg : AppColors.lightBg,
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Row(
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
                            horizontal: 13, vertical: 6),
                        decoration: BoxDecoration(
                          color: accent.withAlpha(isDark ? 34 : 24),
                          borderRadius: BorderRadius.circular(99),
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
                          color: state.isFocusMusicPlaying ? accent : null,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                    children: [
                      Center(
                        child: SizedBox(
                          width: 226,
                          height: 226,
                          child: CustomPaint(
                            painter: _TimerArcPainter(
                              progress: state.timerProgress,
                              trackColor: surfaceAlt,
                              activeColor: accent,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    state.formattedTimer,
                                    style: const TextStyle(
                                      fontSize: 46,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -1.6,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    state.selectedBlockedPackages.isEmpty
                                        ? '0 apps blocked'
                                        : '${state.selectedBlockedPackages.length} apps locked',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Total Session Progress',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '$totalPct% · ${state.formattedTotalRemaining} left',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TotalSessionSegmentBar(state: state, height: 10),
                            const SizedBox(height: 8),
                            Text(
                              'Focus counted: ${state.formatDurationCompact(state.totalSessionFocusOnlySeconds)} (breaks excluded)',
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: state.addTwoMinutes,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('+2 min'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: () {
                                HapticFeedback.mediumImpact();
                                state.toggleTimerRunning();
                              },
                              icon: Icon(
                                state.isTimerRunning
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label:
                                  Text(state.isTimerRunning ? 'Pause' : 'Start'),
                            ),
                          ),
                        ],
                      ),
                      if (state.isTimerRunning) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            backgroundColor:
                                AppColors.coral.withAlpha(isDark ? 34 : 20),
                            foregroundColor: AppColors.coral,
                          ),
                          onPressed: () =>
                              showRiodartEmergencyStopDialog(context, state),
                          icon: const Icon(Icons.emergency_rounded, size: 18),
                          label: const Text('Emergency Stop'),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Session Targets',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  onPressed: () =>
                                      _showAddTargetDialog(context, state),
                                  icon: const Icon(
                                      Icons.add_circle_outline_rounded,
                                      size: 20),
                                ),
                              ],
                            ),
                            if (state.tasks.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  'Tap + to pin targets for this study block.',
                                  style:
                                      TextStyle(fontSize: 12.5, color: muted),
                                ),
                              )
                            else
                              ...state.tasks.map(
                                (t) => CheckboxListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  value: t.isCompleted,
                                  onChanged: (_) => state.toggleTask(t.id),
                                  title: Text(
                                    t.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      decoration: t.isCompleted
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => _showMusicSheet(context, state),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.headphones_rounded,
                                  color: state.isFocusMusicPlaying
                                      ? accent
                                      : muted),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      state.selectedFocusMusic,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      state.isFocusMusicPlaying
                                          ? 'Playing offline · tap to switch'
                                          : 'Muted · tap to choose soundscape',
                                      style: TextStyle(
                                          fontSize: 11.5, color: muted),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: state.toggleFocusMusic,
                                icon: Icon(
                                  state.isFocusMusicPlaying
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_fill_rounded,
                                  color: accent,
                                  size: 28,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // EXPANDED TIMER CARD
    if (mode == TimerOverlayMode.card) {
      return Positioned(
        left: 16,
        right: 16,
        bottom: 84 + safeBottom,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
          decoration: BoxDecoration(
            color: surface.withAlpha(246),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 120 : 32),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () =>
                        state.setOverlayMode(TimerOverlayMode.fullscreen),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: CustomPaint(
                        painter: _TimerArcPainter(
                          progress: state.timerProgress,
                          trackColor: surfaceAlt,
                          activeColor: accent,
                          strokeWidth: 4.8,
                        ),
                        child: Center(
                          child: Icon(Icons.open_in_full_rounded,
                              size: 16, color: accent),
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
                            '${state.currentPhaseLabel} · ${state.formattedTotalRemaining} left',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                          Text(
                            state.formattedTimer,
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (state.isTimerRunning)
                    IconButton(
                      tooltip: 'Emergency Stop',
                      onPressed: () =>
                          showRiodartEmergencyStopDialog(context, state),
                      icon: const Icon(Icons.emergency_rounded,
                          color: AppColors.coral, size: 22),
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
                  IconButton(
                    onPressed: () =>
                        state.setOverlayMode(TimerOverlayMode.pill),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TotalSessionSegmentBar(state: state, height: 5),
            ],
          ),
        ),
      );
    }

    // COMPACT PILL
    return Positioned(
      right: 16,
      bottom: 84 + safeBottom,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          state.setOverlayMode(TimerOverlayMode.card);
        },
        child: Container(
          width: 106,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: surface.withAlpha(246),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 110 : 28),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 6.5,
                    height: 6.5,
                    decoration: BoxDecoration(
                      color: state.isTimerRunning ? accent : AppColors.amber,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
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
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: state.overallTimelineProgress,
                  minHeight: 3,
                  backgroundColor: surfaceAlt,
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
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
    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0).toDouble();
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
  }

  @override
  bool shouldRepaint(covariant _TimerArcPainter old) =>
      old.progress != progress || old.activeColor != activeColor;
}

class _EmergencyStopDialog extends StatefulWidget {
  final AppState state;

  const _EmergencyStopDialog({required this.state});

  @override
  State<_EmergencyStopDialog> createState() => _EmergencyStopDialogState();
}

class _EmergencyStopDialogState extends State<_EmergencyStopDialog> {
  final TextEditingController _pinCtrl = TextEditingController();
  bool _sending = false;
  bool _verifying = false;
  bool _forcing = false;
  bool _codeSent = false;
  bool _confirmingForceExit = false;
  String? _statusMsg;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.state.loadForceExitsLeft();
    });
  }

  @override
  void dispose() {
    _pinCtrl.clear();
    _pinCtrl.dispose();
    super.dispose();
  }

  String _mapStatusMessage(String status) {
    switch (status) {
      case 'sent':
        return 'Code sent to your parent. It works for 10 minutes.';
      case 'wait':
        return 'Wait a minute before asking again.';
      case 'daily_limit':
        return 'No more codes today.';
      case 'email_change_pending':
        return 'A new parent email starts working after 7 days.';
      case 'bad_email':
        return 'Add a valid parent email in Settings.';
      case 'own_email':
        return 'Use your parent’s email, not yours.';
      case 'wrong_code':
        return 'Wrong or expired code.';
      case 'server_error':
        return 'Email service error on the server. Please try again later or use Force Exit.';
      default:
        return status.isNotEmpty
            ? status
            : 'Could not reach the server. Check your connection and try again.';
    }
  }

  Future<void> _sendCode() async {
    final parentEmail = widget.state.account.parentEmail.trim();
    if (!AuthService.isValidEmail(parentEmail)) {
      setState(() {
        _statusIsError = true;
        _statusMsg = _mapStatusMessage('bad_email');
      });
      return;
    }

    setState(() {
      _sending = true;
      _statusMsg = null;
      _statusIsError = false;
    });
    try {
      final status = await AuthService.sendEmergencyStopCode(parentEmail);
      if (!mounted) return;
      final ok = status == 'sent';
      setState(() {
        if (ok) _codeSent = true;
        _statusIsError = !ok;
        _statusMsg = _mapStatusMessage(status);
      });
    } on FunctionException catch (e) {
      if (!mounted) return;
      final st = AuthService.extractEdgeStatus(e.details);
      setState(() {
        _statusIsError = true;
        _statusMsg = _mapStatusMessage(
          st.isNotEmpty ? st : (e.status >= 500 ? 'server_error' : ''),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusIsError = true;
        _statusMsg =
            'Could not send code right now. Check your internet connection.';
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verifyCode() async {
    final code = _pinCtrl.text.trim();
    if (code.length != 6) {
      setState(() {
        _statusIsError = true;
        _statusMsg = 'Enter the 6-digit code sent to your parent.';
      });
      return;
    }

    setState(() {
      _verifying = true;
      _statusMsg = null;
      _statusIsError = false;
    });
    try {
      final status = await AuthService.verifyEmergencyStopCode(code);
      if (!mounted) return;
      if (status == 'approved') {
        HapticFeedback.heavyImpact();
        _pinCtrl.clear();
        widget.state.completeEmergencyStop();
        Navigator.of(context).pop();
      } else {
        setState(() {
          _statusIsError = true;
          _statusMsg = _mapStatusMessage(
            status.isNotEmpty ? status : 'wrong_code',
          );
        });
      }
    } on FunctionException catch (e) {
      if (!mounted) return;
      final st = AuthService.extractEdgeStatus(e.details);
      setState(() {
        _statusIsError = true;
        _statusMsg = _mapStatusMessage(
          st.isNotEmpty
              ? st
              : (e.status >= 500 ? 'server_error' : 'wrong_code'),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusIsError = true;
        _statusMsg =
            'Could not verify right now. Check your internet connection.';
      });
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _confirmForceExit() async {
    setState(() {
      _forcing = true;
      _statusMsg = null;
      _statusIsError = false;
    });
    final res = await widget.state.attemptForceExit();
    if (!mounted) return;
    setState(() {
      _forcing = false;
      _confirmingForceExit = false;
    });

    if (res.allowed) {
      HapticFeedback.heavyImpact();
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            res.usedOffline
                ? 'Session ended offline. ${res.remaining} force exit(s) left this month (will sync when online).'
                : 'Session ended. ${res.remaining} force exit(s) left this month.',
          ),
        ),
      );
    } else {
      setState(() {
        _statusIsError = true;
        _statusMsg =
            'No force exits left this month. Ask your parent for a code.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final surfaceAlt =
        isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;

    return AnimatedBuilder(
      animation: widget.state,
      builder: (_, __) {
        final left = widget.state.forceExitsLeft;
        final parentEmail = widget.state.account.parentEmail.trim();
        final busy = _sending || _verifying || _forcing;

        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.emergency_rounded, color: AppColors.coral),
              SizedBox(width: 8),
              Text('Emergency Stop'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  parentEmail.isNotEmpty
                      ? 'Request a 6-digit code sent to $parentEmail.'
                      : 'Add a valid parent email in Settings to use parent codes.',
                  style: TextStyle(fontSize: 13, color: muted, height: 1.35),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: busy ? null : _sendCode,
                  icon: _sending
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.mail_outline_rounded, size: 18),
                  label: Text(
                    _codeSent ? 'Send New Code' : 'Send Code to Parent',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pinCtrl,
                  enabled: !busy,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 6,
                  ),
                  decoration: const InputDecoration(
                    labelText: '6-digit parent code',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: busy ? null : _verifyCode,
                  child: _verifying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Verify & End Session'),
                ),
                if (_statusMsg != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: (_statusIsError ? AppColors.coral : accent)
                          .withAlpha(isDark ? 34 : 20),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _statusMsg!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _statusIsError ? AppColors.coral : accent,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Divider(height: 1, color: surfaceAlt),
                const SizedBox(height: 14),
                if (!_confirmingForceExit)
                  OutlinedButton.icon(
                    onPressed: (busy || left <= 0)
                        ? null
                        : () => setState(() => _confirmingForceExit = true),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: left > 0
                          ? AppColors.coral.withAlpha(isDark ? 28 : 16)
                          : surfaceAlt,
                      foregroundColor: left > 0 ? AppColors.coral : muted,
                    ),
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: Text(
                      widget.state.isForceExitLoading
                          ? 'Force Exit (checking...)'
                          : 'Force Exit ($left left this month)',
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.coral.withAlpha(isDark ? 30 : 18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Use 1 of your $left monthly force exits to end this session early? Resets on the 1st (IST).',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(
                                          () => _confirmingForceExit = false,
                                        ),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: busy ? null : _confirmForceExit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.coral,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 40),
                                ),
                                child: _forcing
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Confirm'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(context).pop(),
              child: const Text('Keep Focusing'),
            ),
          ],
        );
      },
    );
  }
}
