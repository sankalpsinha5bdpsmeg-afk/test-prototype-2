import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/widgets/ad_widgets.dart';

class AppBlockerScreen extends StatefulWidget {
  const AppBlockerScreen({super.key});

  @override
  State<AppBlockerScreen> createState() => _AppBlockerScreenState();
}

class _AppBlockerScreenState extends State<AppBlockerScreen>
    with WidgetsBindingObserver {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _onlyBlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = AppStateScope.of(context);
      state.refreshPermissionsAndScreenTime();
      if (state.installedApps.isEmpty) state.loadInstalledApps();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed && mounted) {
      AppStateScope.of(context).refreshPermissionsAndScreenTime();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchCtrl.dispose();
    super.dispose();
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('App Blocker'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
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
                                      horizontal: 12,
                                    ),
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
                  const SizedBox(height: 12),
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
                        onSelected: (_) =>
                            setState(() => _onlyBlocked = false),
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
              padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
              sliver: SliverToBoxAdapter(
                child: RiodartBannerAd(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
