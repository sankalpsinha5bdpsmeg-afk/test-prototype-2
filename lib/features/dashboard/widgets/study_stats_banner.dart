import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/services/app_state.dart';

class StudyStatsBanner extends StatelessWidget {
  const StudyStatsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final primaryText = isDark ? AppColors.darkMint : AppColors.lightNavy;
    final subText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final milestone = state.nextMilestone;

    final targetHoursText = state.hasCustomTarget
        ? '${state.customTargetHours.toStringAsFixed(state.customTargetHours % 1 == 0 ? 0 : 1)}h'
        : '--h';

    return Container(
      padding: const EdgeInsets.all(18),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8,
                  children: [
                    Text(
                      state.formattedTotalStudyTime,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: primaryText,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Studied',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          color: subText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _showTargetDialog(context, state),
                child: SwordBadge(color: milestone.color, size: 42),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    height: 8,
                    color: isDark
                        ? Colors.white.withAlpha(24)
                        : Colors.black.withAlpha(20),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: state.milestoneProgress,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.progressStart,
                              AppColors.progressEnd,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                targetHoursText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 15, color: milestone.color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  state.hasCustomTarget
                      ? '${state.customTargetName.isEmpty ? "My Target" : state.customTargetName} • '
                          '${state.hoursRemainingForTarget.toStringAsFixed(1)} hrs left'
                      : 'No target set yet — tap Set Target to create yours',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: subText,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _showTargetDialog(context, state),
                icon: const Icon(Icons.edit_rounded, size: 14),
                label: Text(
                  state.hasCustomTarget ? 'Edit' : 'Set Target',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showTargetDialog(BuildContext context, AppState state) {
    final nameController = TextEditingController(
      text: state.hasCustomTarget ? state.customTargetName : '',
    );
    final hoursController = TextEditingController(
      text: state.hasCustomTarget
          ? state.customTargetHours.toStringAsFixed(
              state.customTargetHours % 1 == 0 ? 0 : 1,
            )
          : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set Your Study Target'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Target Name',
                hintText: 'e.g., Gold Sword or Finals Prep',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: hoursController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Target Hours',
                hintText: 'Enter hours (e.g., 20)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final hrs = double.tryParse(hoursController.text.trim()) ?? 0;
              state.setCustomTarget(nameController.text, hrs);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
