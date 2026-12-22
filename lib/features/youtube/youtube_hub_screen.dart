import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';

class _LectureItem {
  final String title;
  final String channel;
  final String duration;
  final String subject;

  const _LectureItem({
    required this.title,
    required this.channel,
    required this.duration,
    required this.subject,
  });
}

class YoutubeHubScreen extends StatefulWidget {
  const YoutubeHubScreen({super.key});

  @override
  State<YoutubeHubScreen> createState() => _YoutubeHubScreenState();
}

class _YoutubeHubScreenState extends State<YoutubeHubScreen> {
  String _selectedSubject = 'All';

  static const _lectures = [
    _LectureItem(
      title: 'Kinematics 2D — Complete Projectile Motion',
      channel: 'Physics Focused',
      duration: '42:15',
      subject: 'Physics',
    ),
    _LectureItem(
      title: 'Biomolecules & Protein Structures Revision',
      channel: 'ChemCore Academy',
      duration: '28:40',
      subject: 'Chemistry',
    ),
    _LectureItem(
      title: 'Calculus & Derivatives Intuition',
      channel: 'MathLab Visuals',
      duration: '35:10',
      subject: 'Maths',
    ),
    _LectureItem(
      title: 'Mole Concept & Stoichiometry Rapid Drill',
      channel: 'ChemCore Academy',
      duration: '31:05',
      subject: 'Chemistry',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final filtered = _selectedSubject == 'All'
        ? _lectures
        : _lectures.where((e) => e.subject == _selectedSubject).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        const Text(
          'YouTube Learning Hub',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Distraction-free lecture queue — no Shorts, no recommendation traps.',
          style: TextStyle(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'Physics', 'Chemistry', 'Maths'].map((sub) {
              final selected = sub == _selectedSubject;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(sub),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedSubject = sub),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        ...filtered.map((item) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.coral.withAlpha(35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.play_circle_fill_rounded,
                    color: AppColors.coral,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.channel} • ${item.duration}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Study with timer',
                  onPressed: () => state.startQuickSprint(25),
                  icon: const Icon(Icons.timer_outlined),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
