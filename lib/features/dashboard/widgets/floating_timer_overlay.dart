import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';

class TotalSessionSegmentBar extends StatelessWidget {
  final AppState state;
  final double height;

  const TotalSessionSegmentBar({
    super.key,
    required this.state,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final track = isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;

    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: state.overallTimelineProgress,
        minHeight: height,
        backgroundColor: track,
        valueColor: AlwaysStoppedAnimation<Color>(
          state.currentSegment.isBreak ? AppColors.coral : accent,
        ),
      ),
    );
  }
}

class FloatingTimerOverlay extends StatelessWidget {
  const FloatingTimerOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    if (state.overlayMode == TimerOverlayMode.hidden) {
      return const SizedBox.shrink();
    }

    if (state.overlayMode == TimerOverlayMode.fullscreen) {
      return _FullscreenZenTimer(state: state);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final surface = isDark
        ? AppColors.darkSurface.withAlpha(242)
        : AppColors.lightSurface.withAlpha(246);
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final bottomOffset = 88 + MediaQuery.paddingOf(context).bottom;

    if (state.overlayMode == TimerOverlayMode.pill) {
      return Positioned(
        right: 16,
        bottom: bottomOffset,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            state.setOverlayMode(TimerOverlayMode.card);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: (state.currentSegment.isBreak
                            ? AppColors.coral
                            : accent)
                        .withAlpha(90),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(isDark ? 110 : 30),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      state.isTimerRunning
                          ? Icons.timer_rounded
                          : Icons.play_circle_fill_rounded,
                      size: 18,
                      color: state.currentSegment.isBreak
                          ? AppColors.coral
                          : accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      state.formattedTimer,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.open_in_full_rounded,
                      size: 14,
                      color: muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Expanded Card Popup
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomOffset,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: accent.withAlpha(70)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(isDark ? 130 : 36),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.currentPhaseLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: state.currentSegment.isBreak
                                  ? AppColors.coral
                                  : accent,
                            ),
                          ),
                          Text(
                            state.formattedTimer,
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.2,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zen Mode',
                      onPressed: () =>
                          state.setOverlayMode(TimerOverlayMode.fullscreen),
                      icon: const Icon(Icons.fullscreen_rounded),
                    ),
                    IconButton(
                      tooltip: 'Minimize',
                      onPressed: () =>
                          state.setOverlayMode(TimerOverlayMode.pill),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TotalSessionSegmentBar(state: state, height: 6),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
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
                        label: Text(state.isTimerRunning ? 'Pause' : 'Start'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: state.addTwoMinutes,
                      child: const Text('+2m'),
                    ),
                    if (state.isTimerRunning) ...[
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Emergency Stop',
                        style: IconButton.styleFrom(
                          foregroundColor: AppColors.coral,
                        ),
                        onPressed: () =>
                            showRiodartEmergencyStopDialog(context, state),
                        icon: const Icon(Icons.emergency_rounded),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FullscreenZenTimer extends StatelessWidget {
  final AppState state;

  const _FullscreenZenTimer({required this.state});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final bg = isDark ? const Color(0xFF070E12) : const Color(0xFFF3F8F6);
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Positioned.fill(
      child: Material(
        color: bg,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'ZEN MODE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                        color: accent,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () =>
                          state.setOverlayMode(TimerOverlayMode.card),
                      icon: const Icon(Icons.close_fullscreen_rounded),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  state.currentPhaseLabel,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: state.currentSegment.isBreak
                        ? AppColors.coral
                        : accent,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  state.formattedTimer,
                  style: const TextStyle(
                    fontSize: 68,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -2.4,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 18),
                TotalSessionSegmentBar(state: state, height: 8),
                const SizedBox(height: 10),
                Text(
                  'Remaining total: ${state.formattedTotalRemaining}',
                  style: TextStyle(fontSize: 13, color: muted),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: state.toggleTimerRunning,
                      icon: Icon(
                        state.isTimerRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                          state.isTimerRunning ? 'Pause Focus' : 'Start Focus'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: state.toggleFocusMusic,
                      icon: Icon(
                        state.isFocusMusicPlaying
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                      ),
                      label: Text(state.selectedFocusMusic),
                    ),
                  ],
                ),
                if (state.isTimerRunning) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () =>
                        showRiodartEmergencyStopDialog(context, state),
                    style:
                        TextButton.styleFrom(foregroundColor: AppColors.coral),
                    icon: const Icon(Icons.emergency_rounded, size: 18),
                    label: const Text('Emergency Stop'),
                  ),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showRiodartEmergencyStopDialog(BuildContext context, AppState state) {
  final codeCtrl = TextEditingController();
  bool sending = false;
  bool verifying = false;
  bool codeSent = false;
  String? statusText;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        final parentEmail = state.account.parentEmail.trim();
        return AlertDialog(
          title: const Text(
            'Emergency Stop',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                parentEmail.isNotEmpty
                    ? 'Send a 6-digit OTP to $parentEmail to unlock and stop this focus session.'
                    : 'No parent email set. Add one in Settings or use a monthly Force Exit.',
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.amber.withAlpha(28),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Tip: The OTP email may arrive in your Spam or Promotions folder.',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
              if (codeSent) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: '6-digit OTP code',
                    counterText: '',
                  ),
                ),
              ],
              if (statusText != null) ...[
                const SizedBox(height: 8),
                Text(
                  statusText!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.coral,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Keep Focusing'),
            ),
            if (parentEmail.isNotEmpty && !codeSent)
              FilledButton(
                onPressed: sending
                    ? null
                    : () async {
                        setDialogState(() {
                          sending = true;
                          statusText = null;
                        });
                        try {
                          await AuthService.sendEmergencyStopCode(parentEmail);
                          setDialogState(() {
                            codeSent = true;
                            sending = false;
                            statusText =
                                'OTP sent! Check Inbox, Spam, or Promotions.';
                          });
                        } catch (e) {
                          setDialogState(() {
                            sending = false;
                            statusText = AuthService.friendlyError(e);
                          });
                        }
                      },
                child: sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send OTP'),
              ),
            if (codeSent)
              FilledButton(
                onPressed: verifying
                    ? null
                    : () async {
                        setDialogState(() {
                          verifying = true;
                          statusText = null;
                        });
                        try {
                          await AuthService.verifyEmergencyStopCode(
                              codeCtrl.text);
                          state.completeEmergencyStop();
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        } catch (e) {
                          setDialogState(() {
                            verifying = false;
                            statusText = AuthService.friendlyError(e);
                          });
                        }
                      },
                child: verifying
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Verify & Stop'),
              ),
            if (state.forceExitsLeft > 0)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.coral),
                onPressed: () async {
                  final res = await state.attemptForceExit();
                  if (!ctx.mounted) return;
                  if (res.allowed) {
                    Navigator.of(ctx).pop();
                  } else {
                    setDialogState(() {
                      statusText = 'No Force Exits remaining this month.';
                    });
                  }
                },
                child: Text('Force Exit (${state.forceExitsLeft} left)'),
              ),
          ],
        );
      },
    ),
  );
}
