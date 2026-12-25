import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/idnfls/screens/interactive_labs_screen.dart';
import 'package:riodart/features/idnfls/screens/study_game_studio_screen.dart';
import 'package:riodart/widgets/ad_widgets.dart';

class IdnflsScreen extends StatelessWidget {
  const IdnflsScreen({super.key});

  void _openLab(BuildContext context, LabType lab) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => InteractiveLabScreen(lab: lab)),
    );
  }

  void _openGameStudio(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const StudyGameStudioScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    const labs = [
      _LabCardData(
        LabType.projectile,
        'Projectile Motion',
        'Angle, velocity & gravity physics sim',
        Icons.rocket_launch_rounded,
        AppColors.coral,
      ),
      _LabCardData(
        LabType.pendulum,
        'Simple Pendulum',
        'Harmonic motion & KE/PE bars',
        Icons.sync_rounded,
        AppColors.amber,
      ),
      _LabCardData(
        LabType.ohmsLaw,
        "Ohm's Law Circuit",
        'Live electron flow & bulb power',
        Icons.bolt_rounded,
        AppColors.gold,
      ),
      _LabCardData(
        LabType.unitCircle,
        'Unit Circle & Trig',
        'Drag angle to visualize sin & cos',
        Icons.track_changes_rounded,
        AppColors.darkMint,
      ),
      _LabCardData(
        LabType.quadratic,
        'Quadratic Explorer',
        'Live parabola, vertex & roots',
        Icons.show_chart_rounded,
        AppColors.silver,
      ),
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 148),
        children: [
          const Text(
            'IDNFLS',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            'Interactive learning games, simulations & visual math.',
            style: TextStyle(fontSize: 12.5, color: muted),
          ),
          const SizedBox(height: 14),

          // Topic / Study Notes -> 4 Interactive Games Studio
          Material(
            color: accent.withAlpha(isDark ? 34 : 22),
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openGameStudio(context),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.sports_esports_rounded,
                        color: isDark ? const Color(0xFF0A1B16) : Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Create Games from Your Notes',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Type a topic or upload .txt / .md notes to play Match Sprint, Cloze Blitz, Flashflip & Speed Quiz.',
                            style: TextStyle(
                              fontSize: 12,
                              color: muted,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),

          const Text(
            'Interactive Learning Labs',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            'Physics simulations, virtual experiments & visual mathematics.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 10),
          ...labs.map(
            (l) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: l.color.withAlpha(32),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(l.icon, color: l.color, size: 20),
                  ),
                  title: Text(
                    l.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  subtitle: Text(
                    l.subtitle,
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openLab(context, l.type),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          const RiodartNativeAd(templateType: TemplateType.medium),
          const SizedBox(height: 10),
          const RiodartBannerAd(),
          const SizedBox(height: 10),
          const RiodartNativeAd(templateType: TemplateType.small),
        ],
      ),
    );
  }
}

class _LabCardData {
  final LabType type;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _LabCardData(
    this.type,
    this.title,
    this.subtitle,
    this.icon,
    this.color,
  );
}
