import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';

class IdnflsScreen extends StatefulWidget {
  const IdnflsScreen({super.key});

  @override
  State<IdnflsScreen> createState() => _IdnflsScreenState();
}

class _IdnflsScreenState extends State<IdnflsScreen> {
  String _search = '';
  bool _loadedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      AppStateScope.of(context).loadInstalledApps();
    }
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 152),
      children: [
        const Text(
          'IDNFLS',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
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
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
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
                          style: const TextStyle(fontWeight: FontWeight.w700),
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
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              '${state.selectedBlockedPackages.length} selected',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: accent),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Used to verify clean focus streaks (Guardian) and weekly distracting-app limits (Paragon).',
          style: TextStyle(fontSize: 12, color: muted),
        ),
        const SizedBox(height: 10),

        if (!state.hasUsagePermission) ...[
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: state.requestUsageAccess,
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.amber.withAlpha(20),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.amber.withAlpha(90)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.query_stats_rounded,
                      color: AppColors.amber, size: 19),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Grant Usage Access so RioDart can detect these apps.',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text('Grant',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: accent)),
                ],
              ),
            ),
          ),
        ],

        TextField(
          onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded, size: 19),
            hintText: 'Search installed apps',
          ),
        ),
        const SizedBox(height: 10),

        if (state.isLoadingApps)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (filteredApps.isEmpty)
          Container(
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
          )
        else
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Column(
              children: List.generate(filteredApps.length, (i) {
                final app = filteredApps[i];
                final blocked =
                    state.selectedBlockedPackages.contains(app.packageName);
                return Column(
                  children: [
                    CheckboxListTile(
                      value: blocked,
                      activeColor: AppColors.coral,
                      title: Text(
                        app.label,
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600),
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
                    if (i < filteredApps.length - 1)
                      Divider(height: 1, color: border),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }
}
