import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';

class IdnflsScreen extends StatelessWidget {
  const IdnflsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        const Text(
          'IDNFLS Mode',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'I Do Not Feel Like Studying — break procrastination with a zero-pressure 5-minute sprint.',
          style: TextStyle(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.coral.withAlpha(110)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.bolt_rounded, color: AppColors.coral, size: 28),
                  SizedBox(width: 8),
                  Text(
                    '5-Minute Friction Breaker',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                '1. Open just one page or one question.\n'
                '2. Commit to 5 minutes only — no guilt if you stop after.\n'
                '3. Momentum usually takes over once you start.',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => state.startQuickSprint(5),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start 5-Min Emergency Sprint'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quick Micro-Sessions',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.timer_rounded, size: 17),
                    label: const Text('10m Warm-up'),
                    onPressed: () => state.startQuickSprint(10),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.timer_rounded, size: 17),
                    label: const Text('15m Light Review'),
                    onPressed: () => state.startQuickSprint(15),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.timer_rounded, size: 17),
                    label: const Text('25m Pomodoro'),
                    onPressed: () => state.startQuickSprint(25),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
