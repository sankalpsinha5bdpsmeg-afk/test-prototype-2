import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';

class IdnflsScreen extends StatefulWidget {
  const IdnflsScreen({super.key});

  @override
  State<IdnflsScreen> createState() => _IdnflsScreenState();
}

class _IdnflsScreenState extends State<IdnflsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _search = '';
  bool _loadedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        AppStateScope.of(context).loadInstalledApps();
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    final state = AppStateScope.of(context);
    await Future.wait([
      state.loadInstalledApps(),
      state.refreshPermissionsAndScreenTime(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final filteredApps = state.installedApps
        .where((a) =>
            _search.isEmpty ||
            a.label.toLowerCase().contains(_search) ||
            a.packageName.toLowerCase().contains(_search))
        .toList();

    final bool blockingNow = state.hasAccessibilityPermission &&
        state.isTimerRunning &&
        !state.currentSegment.isBreak;
    final String statusLabel = !state.hasAccessibilityPermission
        ? 'Off'
        : (blockingNow ? 'Blocking' : 'Armed');
    final Color statusColor = !state.hasAccessibilityPermission
        ? AppColors.coral
        : (blockingNow ? AppColors.coral : accent);

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'IDNFLS',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withAlpha(24),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: statusColor.withAlpha(90)),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'I Do Not Feel Like Studying — start small and build momentum.',
                    style: TextStyle(fontSize: 13, color: muted),
                  ),
                  const SizedBox(height: 16),

                  // Quick Sprint Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Zero-friction quick start',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Commit to just a few minutes. Momentum handles the rest.',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            for (final mins in const [5, 10, 15]) ...[
                              Expanded(
                                child: FilledButton.tonal(
                                  onPressed: () => state.startQuickSprint(mins),
                                  child: Text(
                                    '${mins}m sprint',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              if (mins != 15) const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Tracked Distracting Apps',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${state.selectedBlockedPackages.length} selected',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh apps & permissions',
                        visualDensity: VisualDensity.compact,
                        onPressed: state.isLoadingApps ? null : _refreshAll,
                        icon: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Blocked during active focus sessions and used for Guardian & Paragon ranks.',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  const SizedBox(height: 10),

                  if (!state.hasUsagePermission) ...[
                    _PermissionPromptCard(
                      icon: Icons.query_stats_rounded,
                      color: AppColors.amber,
                      accent: accent,
                      message:
                          'Grant Usage Access so RioDart can record screen time and verify clean streaks.',
                      actionLabel: 'Grant',
                      onTap: state.requestUsageAccess,
                    ),
                    const SizedBox(height: 10),
                  ],

                  if (!state.hasAccessibilityPermission) ...[
                    _PermissionPromptCard(
                      icon: Icons.block_rounded,
                      color: AppColors.coral,
                      accent: accent,
                      message:
                          'Enable Accessibility so selected apps are blocked during active focus sessions.',
                      actionLabel: 'Enable',
                      onTap: state.requestAccessibilityAccess,
                    ),
                    const SizedBox(height: 10),
                  ],

                  if (state.lastForegroundPackage.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Last detected app: ${state.lastForegroundPackage}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                    ),
                  ],

                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) =>
                        setState(() => _search = v.trim().toLowerCase()),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      hintText: 'Search installed apps',
                      suffixIcon: _search.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _search = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),

          if (state.isLoadingApps && filteredApps.isEmpty)
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 152),
              sliver: SliverToBoxAdapter(
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            )
          else if (filteredApps.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 152),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    state.installedApps.isEmpty
                        ? 'Installed app list appears on Android devices with this APK installed.'
                        : 'No apps match your search.',
                    style: TextStyle(fontSize: 12.5, color: muted),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 152),
              sliver: SliverList.builder(
                itemCount: filteredApps.length,
                itemBuilder: (context, i) {
                  final app = filteredApps[i];
                  final isFirst = i == 0;
                  final isLast = i == filteredApps.length - 1;
                  final blocked =
                      state.selectedBlockedPackages.contains(app.packageName);

                  final itemRadius = BorderRadius.vertical(
                    top: isFirst ? const Radius.circular(16) : Radius.zero,
                    bottom: isLast ? const Radius.circular(16) : Radius.zero,
                  );

                  return Container(
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: itemRadius,
                      border: Border(
                        left: BorderSide(color: border),
                        right: BorderSide(color: border),
                        top: isFirst ? BorderSide(color: border) : BorderSide.none,
                        bottom: BorderSide(color: border),
                      ),
                    ),
                    child: CheckboxListTile(
                      value: blocked,
                      shape: RoundedRectangleBorder(borderRadius: itemRadius),
                      activeColor: AppColors.coral,
                      title: Text(
                        app.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        app.packageName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                      onChanged: (_) =>
                          state.toggleBlockedPackage(app.packageName),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _PermissionPromptCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color accent;
  final String message;
  final String actionLabel;
  final VoidCallback onTap;

  const _PermissionPromptCard({
    required this.icon,
    required this.color,
    required this.accent,
    required this.message,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(90)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 19),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              actionLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
