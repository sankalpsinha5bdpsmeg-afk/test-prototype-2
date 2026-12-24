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

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = state.installedApps.where((app) {
      if (_onlyBlocked && !state.selectedBlockedPackages.contains(app.packageName)) {
        return false;
      }
      if (query.isEmpty) return true;
      return app.label.toLowerCase().contains(query) ||
          app.packageName.toLowerCase().contains(query);
    }).toList();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'App Blocker',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Text(
                            'Select the apps to lock while a focus session runs.',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withAlpha(isDark ? 36 : 24),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: accent.withAlpha(110)),
                      ),
                      child: Text(
                        '${state.selectedBlockedPackages.length} selected',
                        style: TextStyle(
                          color: accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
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
                                    : 'Enable Accessibility Service to block apps',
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
                            'Android 13+ tip: If greyed out ("Restricted setting"), open Settings → Apps → RioDart → ⋮ → Allow restricted settings.',
                            style: TextStyle(fontSize: 11.5, color: muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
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
                          'Blocked (${state.selectedBlockedPackages.length})'),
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
              ],
            ),
          ),
          Expanded(
            child: state.isLoadingApps
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _onlyBlocked
                                ? 'No apps blocked yet. Switch to All and pick the apps you want locked during focus.'
                                : 'No apps found matching your search.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: muted),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 140),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final app = filtered[i];
                          final blocked = state.selectedBlockedPackages
                              .contains(app.packageName);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: SwitchListTile(
                              value: blocked,
                              onChanged: (_) =>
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
                                blocked
                                    ? Icons.lock_rounded
                                    : Icons.apps_rounded,
                                color: blocked ? AppColors.coral : muted,
                              ),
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
