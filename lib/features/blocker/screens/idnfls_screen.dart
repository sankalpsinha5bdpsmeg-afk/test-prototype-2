import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/idnfls/screens/interactive_labs_screen.dart';
import 'package:riodart/features/idnfls/screens/study_game_studio_screen.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/widgets/ad_widgets.dart';

class IdnflsScreen extends StatefulWidget {
  const IdnflsScreen({super.key});

  @override
  State<IdnflsScreen> createState() => _IdnflsScreenState();
}

class _IdnflsScreenState extends State<IdnflsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _onlyBlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = AppStateScope.of(context);
      state.refreshPermissionsAndScreenTime();
      if (state.installedApps.isEmpty) state.loadInstalledApps();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openLab(LabType lab) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => InteractiveLabScreen(lab: lab)),
    );
  }

  void _openGameStudio() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const StudyGameStudioScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final locked = !state.canEditBlockedApps;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = state.installedApps.where((app) {
      if (_onlyBlocked &&
          !state.selectedBlockedPackages.contains(app.packageName)) {
        return false;
      }
      if (query.isEmpty) return true;
      return app.label.toLowerCase().contains(query) ||
          app.packageName.toLowerCase().contains(query);
    }).toList();

    final labs = const [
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
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const Text(
                  'IDNFLS',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  'Interactive learning games, simulations & app lock.',
                  style: TextStyle(fontSize: 12.5, color: muted),
                ),
                const SizedBox(height: 14),

                // Topic / Study Notes -> 4 Interactive Games Studio
                Material(
                  color: accent.withAlpha(isDark ? 34 : 22),
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _openGameStudio,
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
                              color: isDark
                                  ? const Color(0xFF0A1B16)
                                  : Colors.white,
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

                // STEM Interactive Labs
                const Text(
                  'Interactive Learning Labs',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  'Physics simulations, virtual experiments & visual math.',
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
                        onTap: () => _openLab(l.type),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Unclipped Native & Banner Ads
                const RiodartNativeAd(templateType: TemplateType.medium),
                const SizedBox(height: 10),
                const RiodartBannerAd(),
                const SizedBox(height: 20),

                // App Blocker Section
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'App Blocker',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: (locked ? AppColors.coral : accent)
                            .withAlpha(isDark ? 36 : 24),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        locked
                            ? 'Locked (${state.selectedBlockedPackages.length})'
                            : '${state.selectedBlockedPackages.length} selected',
                        style: TextStyle(
                          color: locked ? AppColors.coral : accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (locked)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.coral.withAlpha(isDark ? 34 : 20),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock_rounded,
                            color: AppColors.coral, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Apps cannot be blocked or unblocked during an active session.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              state.hasAccessibilityPermission
                                  ? Icons.verified_user_rounded
                                  : Icons.warning_amber_rounded,
                              color: state.hasAccessibilityPermission
                                  ? accent
                                  : AppColors.amber,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                state.hasAccessibilityPermission
                                    ? 'Accessibility Blocker Active'
                                    : 'Enable Accessibility to block apps',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            if (!state.hasAccessibilityPermission)
                              FilledButton(
                                onPressed: state.requestAccessibilityAccess,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                ),
                                child: const Text('Enable'),
                              ),
                          ],
                        ),
                        if (!state.hasAccessibilityPermission) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Android 13+ tip: If greyed out ("Restricted setting"), open Settings → Apps → Riodart → ⋮ → Allow restricted settings.',
                            style: TextStyle(fontSize: 11.5, color: muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const RiodartNativeAd(templateType: TemplateType.small),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search installed apps...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: Text('All (${state.installedApps.length})'),
                      selected: !_onlyBlocked,
                      onSelected: (_) => setState(() => _onlyBlocked = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                        'Blocked (${state.selectedBlockedPackages.length})',
                      ),
                      selected: _onlyBlocked,
                      onSelected: (_) => setState(() => _onlyBlocked = true),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: state.loadInstalledApps,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ]),
            ),
          ),
          if (state.isLoadingApps)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filtered.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverToBoxAdapter(
                child: Text(
                  _onlyBlocked
                      ? 'No apps selected yet. Switch to All to choose apps to lock.'
                      : 'No apps found matching your search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.builder(
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final app = filtered[i];
                  final blocked = state.selectedBlockedPackages
                      .contains(app.packageName);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: SwitchListTile(
                        value: blocked,
                        onChanged: locked
                            ? null
                            : (_) =>
                                state.toggleBlockedPackage(app.packageName),
                        title: Text(
                          app.label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        subtitle: Text(
                          app.packageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                        secondary: Icon(
                          locked
                              ? Icons.lock_rounded
                              : (blocked
                                  ? Icons.block_rounded
                                  : Icons.apps_rounded),
                          color: blocked ? AppColors.coral : muted,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 148),
            sliver: SliverToBoxAdapter(
              child: RiodartBannerAd(),
            ),
          ),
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
