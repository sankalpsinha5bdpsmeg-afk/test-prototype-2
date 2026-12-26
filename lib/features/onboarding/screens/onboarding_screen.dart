import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/auth/screens/auth_flow_screen.dart';
import 'package:riodart/features/shell/main_shell.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';
import 'package:riodart/widgets/riodart_logo.dart';

class OnboardingScreen extends StatefulWidget {
  final bool isAlreadyAuthenticated;

  const OnboardingScreen({
    super.key,
    this.isAlreadyAuthenticated = false,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with WidgetsBindingObserver {
  static const int _questionSteps = 13;
  static const int _lastStepIndex = _questionSteps;

  int _step = 0;
  bool _saving = false;
  bool _routedAfterAuth = false;
  bool _autoSelectedDistractions = false;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _parentEmailCtrl = TextEditingController();
  final TextEditingController _appSearchCtrl = TextEditingController();

  String _heardFrom = '';
  String _currentClass = '';
  String _board = '';
  final Set<String> _exams = {};
  String _studyFrequency = '';
  String _singleGo = '';
  final Set<String> _distractions = {};
  String _phoneUsage = '';
  int _dailyGoalHours = 2;
  StudyPlanType _studyPlan = StudyPlanType.focusDeveloper;
  final Set<String> _selectedBlockedApps = {};
  String? _errorText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed && mounted) {
      final state = AppStateScope.of(context);
      state.refreshPermissionsAndScreenTime();
      if (_step == 13 && state.installedApps.isEmpty) {
        _loadAndAutoSelectApps(state);
      }
    }
  }

  Future<void> _loadAndAutoSelectApps(AppState state) async {
    if (state.installedApps.isEmpty) {
      await state.loadInstalledApps();
    }
    if (!mounted) return;
    if (!_autoSelectedDistractions && state.installedApps.isNotEmpty) {
      final detected = state.detectInstalledDistractingPackages();
      setState(() {
        _autoSelectedDistractions = true;
        _selectedBlockedApps.addAll(detected);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppStateScope.of(context);
    if (_nameCtrl.text.isEmpty && state.account.displayName.isNotEmpty) {
      _nameCtrl.text = state.account.displayName;
    }
    if (_step == 13 && !_autoSelectedDistractions && state.installedApps.isNotEmpty) {
      final detected = state.detectInstalledDistractingPackages();
      _autoSelectedDistractions = true;
      _selectedBlockedApps.addAll(detected);
    }
    if (!widget.isAlreadyAuthenticated &&
        state.isAuthenticated &&
        !_routedAfterAuth) {
      _routedAfterAuth = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        if (state.hasCompletedOnboarding) {
          await PendingOnboardingDraft.clear();
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const MainShell()),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameCtrl.dispose();
    _parentEmailCtrl.dispose();
    _appSearchCtrl.dispose();
    super.dispose();
  }

  bool get _needsBoard => _currentClass.isNotEmpty && _currentClass != 'Others';

  bool _validateCurrentStep() {
    switch (_step) {
      case 0:
        return true;
      case 1:
        if (!AuthService.isValidDisplayName(_nameCtrl.text)) {
          _errorText = 'Enter a name between 2 and 24 characters.';
          return false;
        }
        return true;
      case 2:
        if (_heardFrom.isEmpty) {
          _errorText = 'Pick an option to continue.';
          return false;
        }
        return true;
      case 3:
        if (_currentClass.isEmpty) {
          _errorText = 'Select your current class.';
          return false;
        }
        if (_needsBoard && _board.isEmpty) {
          _errorText = 'Select your board.';
          return false;
        }
        return true;
      case 4:
        if (_exams.isEmpty) {
          _errorText = 'Choose at least one goal or exam.';
          return false;
        }
        return true;
      case 5:
        if (_studyFrequency.isEmpty) {
          _errorText = 'Select your current study frequency.';
          return false;
        }
        return true;
      case 6:
        if (_singleGo.isEmpty) {
          _errorText = 'Select your single-session focus range.';
          return false;
        }
        return true;
      case 7:
        if (_distractions.isEmpty) {
          _errorText = 'Pick at least one distraction.';
          return false;
        }
        return true;
      case 8:
        if (_phoneUsage.isEmpty) {
          _errorText = 'Pick your average daily phone usage.';
          return false;
        }
        return true;
      case 9:
      case 10:
      case 12:
      case 13:
        return true;
      case 11:
        if (!AuthService.isValidEmail(_parentEmailCtrl.text)) {
          _errorText = 'Enter a valid parent email address for Emergency Stop.';
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  PendingOnboardingDraft _buildDraft() => PendingOnboardingDraft(
        displayName: _nameCtrl.text.trim(),
        heardFrom: _heardFrom,
        currentClass: _currentClass,
        board: _needsBoard ? _board : '',
        exams: _exams.toList(),
        studyFrequency: _studyFrequency,
        singleGoDuration: _singleGo,
        distractions: _distractions.toList(),
        phoneUsage: _phoneUsage,
        dailyStudyHours: _dailyGoalHours,
        planIndex: _studyPlan.index,
        parentEmail: _parentEmailCtrl.text.trim(),
        blockedPackages: _selectedBlockedApps.toList(),
      );

  Future<void> _onNext() async {
    HapticFeedback.selectionClick();
    if (!_validateCurrentStep()) {
      setState(() {});
      return;
    }
    setState(() => _errorText = null);

    if (_step < _lastStepIndex) {
      final next = _step + 1;
      setState(() => _step = next);
      final state = AppStateScope.of(context);
      if (next == 12) {
        state.refreshPermissionsAndScreenTime();
      } else if (next == 13) {
        _loadAndAutoSelectApps(state);
      }
      return;
    }

    final draft = _buildDraft();
    final state = AppStateScope.of(context);
    if (widget.isAlreadyAuthenticated || state.isAuthenticated) {
      setState(() => _saving = true);
      await state.completeOnboarding(
        displayName: draft.displayName,
        heardFrom: draft.heardFrom,
        currentClass: draft.currentClass,
        board: draft.board,
        exams: draft.exams,
        studyFrequency: draft.studyFrequency,
        singleGoDuration: draft.singleGoDuration,
        distractions: draft.distractions,
        phoneUsage: draft.phoneUsage,
        dailyStudyHours: draft.dailyStudyHours,
        plan: _studyPlan,
        parentEmail: draft.parentEmail,
        initialBlockedPackages: draft.blockedPackages,
      );
      await PendingOnboardingDraft.clear();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const MainShell()),
      );
    } else {
      await PendingOnboardingDraft.save(draft);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AuthFlowScreen(
            initialMode: AuthMode.signUp,
            pendingDraft: draft,
          ),
        ),
      );
    }
  }

  void _openLoginDirect() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AuthFlowScreen(initialMode: AuthMode.login),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final isIntro = _step == 0;
    final double progress =
        isIntro ? 0.0 : (_step / _questionSteps).clamp(0.0, 1.0).toDouble();

    final ctaLabel = isIntro
        ? 'Get Started'
        : _step == _lastStepIndex
            ? (widget.isAlreadyAuthenticated
                ? 'Launch Riodart'
                : 'Continue to Sign Up')
            : (_step == 12 ? 'Next: Select Apps' : 'Continue');

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (!isIntro)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 18, 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(() {
                        _errorText = null;
                        _step--;
                      }),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 5,
                          backgroundColor: isDark
                              ? AppColors.darkSurfaceAlt
                              : AppColors.lightSurfaceAlt,
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$_step/$_questionSteps',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _step == 13
                  ? _buildAppPickerStep(state, isDark, accent, muted)
                  : SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        22,
                        isIntro ? 28 : 18,
                        22,
                        24,
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        child: KeyedSubtree(
                          key: ValueKey<int>(_step),
                          child: _buildStepBody(state, isDark, accent, muted),
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_errorText != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        _errorText!,
                        style: const TextStyle(
                          color: AppColors.coral,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: _saving ? null : _onNext,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : Text(ctaLabel),
                  ),
                  if (isIntro && !widget.isAlreadyAuthenticated) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _openLoginDirect,
                      child: Text(
                        'Already have an account? Log in',
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroSlide(bool isDark, Color accent, Color muted) {
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            const RiodartLogo(size: 52),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Riodart',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.9,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppConstants.studioLabel,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.2,
                    color: muted,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 30),
        const Text(
          'Take back your focus.\nStudy on your terms.',
          style: TextStyle(
            fontSize: 31,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.9,
            height: 1.12,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Built to beat endless scrolling with locked study blocks, honest screen-time tracking, and interactive learning.',
          style: TextStyle(
            fontSize: 15,
            color: muted,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 28),
        _IntroFeatureRow(
          surface: surface,
          iconBg: accent.withAlpha(isDark ? 34 : 24),
          iconColor: accent,
          muted: muted,
          icon: Icons.timer_rounded,
          title: 'Continuous Focus & Zen Mode',
          subtitle:
              'Pomodoro blocks flow smoothly with breaks excluded from focus time and offline ambient soundscapes.',
        ),
        const SizedBox(height: 12),
        _IntroFeatureRow(
          surface: surface,
          iconBg: AppColors.coral.withAlpha(isDark ? 36 : 22),
          iconColor: AppColors.coral,
          muted: muted,
          icon: Icons.shield_rounded,
          title: 'Smart App Locking',
          subtitle:
              'Distracting apps like Instagram, YouTube, and OTTs are auto-protected during sessions.',
        ),
        const SizedBox(height: 12),
        _IntroFeatureRow(
          surface: surface,
          iconBg: AppColors.amber.withAlpha(isDark ? 34 : 24),
          iconColor: AppColors.amber,
          muted: muted,
          icon: Icons.insights_rounded,
          title: 'Screen Time & Sword Ranks',
          subtitle:
              'Track real daily screen time against deep focus and climb through 10 Riodart swords.',
        ),
        const SizedBox(height: 12),
        _IntroFeatureRow(
          surface: surface,
          iconBg: const Color(0xFF6D8EFF).withAlpha(isDark ? 36 : 24),
          iconColor: const Color(0xFF6D8EFF),
          muted: muted,
          icon: Icons.science_rounded,
          title: 'IDNFLS Interactive Learning',
          subtitle:
              'Turn notes into playable study games, explore physics & math sims, and watch lectures distraction-free.',
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'Takes about a minute to personalize your setup.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
        ),
      ],
    );
  }

  Widget _heading(String title, String subtitle, Color muted) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14.5, color: muted, height: 1.4),
          ),
          const SizedBox(height: 22),
        ],
      );

  Widget _optionTile({
    required String label,
    String? subtitle,
    required bool selected,
    required bool isDark,
    required Color accent,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: selected ? accent.withAlpha(isDark ? 36 : 24) : surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: selected ? accent : muted),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: selected ? accent : null,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 12.5, color: muted),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: selected ? accent : muted.withAlpha(110),
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _permissionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool granted,
    required Color accent,
    required bool isDark,
    required VoidCallback onGrant,
  }) {
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: granted ? accent.withAlpha(isDark ? 28 : 20) : surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (granted ? accent : AppColors.amber).withAlpha(32),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              granted ? Icons.check_rounded : icon,
              color: granted ? accent : AppColors.amber,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12, color: muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (granted)
            Text(
              'Ready',
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            )
          else
            FilledButton(
              onPressed: onGrant,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: const Text('Grant', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Widget _buildAppPickerStep(
    AppState state,
    bool isDark,
    Color accent,
    Color muted,
  ) {
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final query = _appSearchCtrl.text.trim().toLowerCase();
    final filtered = state.installedApps.where((app) {
      if (query.isEmpty) return true;
      return app.label.toLowerCase().contains(query) ||
          app.packageName.toLowerCase().contains(query);
    }).toList();

    // Sort auto-selected/blocked apps to the top so the user sees them immediately
    filtered.sort((a, b) {
      final aSel = _selectedBlockedApps.contains(a.packageName) ? 0 : 1;
      final bSel = _selectedBlockedApps.contains(b.packageName) ? 0 : 1;
      if (aSel != bSel) return aSel.compareTo(bSel);
      return a.label.toLowerCase().compareTo(b.label.toLowerCase());
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Blocked Distracting Apps',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.coral.withAlpha(isDark ? 36 : 24),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${_selectedBlockedApps.length} blocked',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coral,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.coral.withAlpha(isDark ? 32 : 18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.coral.withAlpha(80)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.shield_rounded,
                        color: AppColors.coral, size: 19),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Distracting apps like Instagram, YouTube, Netflix, Hotstar, OTTs & social media are automatically toggled ON for focus sessions. You can adjust any switch below or later in Settings.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _appSearchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search installed apps...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'No apps loaded yet. Tap Reload or continue and manage them in Settings → App Blocker anytime.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: muted, fontSize: 13),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => _loadAndAutoSelectApps(state),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Reload Apps'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final app = filtered[i];
                        final checked =
                            _selectedBlockedApps.contains(app.packageName);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: checked
                                ? AppColors.coral.withAlpha(isDark ? 36 : 20)
                                : surface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: SwitchListTile(
                            value: checked,
                            onChanged: (v) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                if (v) {
                                  _selectedBlockedApps.add(app.packageName);
                                } else {
                                  _selectedBlockedApps.remove(app.packageName);
                                }
                              });
                            },
                            activeColor: AppColors.coral,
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
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildStepBody(
    AppState state,
    bool isDark,
    Color accent,
    Color muted,
  ) {
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    switch (_step) {
      case 0:
        return _buildIntroSlide(isDark, accent, muted);

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'What should we call you?',
              'Your display name shows on your profile and daily rankings (2–24 characters).',
              muted,
            ),
            TextField(
              controller: _nameCtrl,
              maxLength: 24,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'First name or nickname',
                hintText: 'e.g. Aarav',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'How did you hear about Riodart?',
              'Helps us know where scholars discover us.',
              muted,
            ),
            ...AppConstants.heardFromOptions.map(
              (o) => _optionTile(
                label: o,
                selected: _heardFrom == o,
                isDark: isDark,
                accent: accent,
                onTap: () => setState(() => _heardFrom = o),
              ),
            ),
          ],
        );

      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'Current class & board',
              'Personalizes your study goals and weekly pace.',
              muted,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppConstants.classOptions.map((cls) {
                return ChoiceChip(
                  label: Text(cls),
                  selected: _currentClass == cls,
                  onSelected: (_) => setState(() {
                    _currentClass = cls;
                    if (cls == 'Others') _board = '';
                  }),
                );
              }).toList(),
            ),
            if (_needsBoard) ...[
              const SizedBox(height: 22),
              Text(
                'Which board?',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: muted,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.boardOptions.map((b) {
                  return ChoiceChip(
                    label: Text(b),
                    selected: _board == b,
                    onSelected: (_) => setState(() => _board = b),
                  );
                }).toList(),
              ),
            ],
          ],
        );

      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'Which exams are you aiming for?',
              'Select as many as apply.',
              muted,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: AppConstants.examOptions.map((exam) {
                final sel = _exams.contains(exam);
                return FilterChip(
                  label: Text(exam),
                  selected: sel,
                  onSelected: (v) => setState(() {
                    if (v) {
                      _exams.add(exam);
                    } else {
                      _exams.remove(exam);
                    }
                  }),
                );
              }).toList(),
            ),
          ],
        );

      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'How often do you study right now?',
              'Be honest — just your starting baseline.',
              muted,
            ),
            ...AppConstants.studyFrequencyOptions.map(
              (o) => _optionTile(
                label: o,
                selected: _studyFrequency == o,
                isDark: isDark,
                accent: accent,
                onTap: () => setState(() => _studyFrequency = o),
              ),
            ),
          ],
        );

      case 6:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'How long can you focus in a single go?',
              'Sets your Pomodoro comfort zone.',
              muted,
            ),
            ...AppConstants.singleGoOptions.map(
              (o) => _optionTile(
                label: o,
                selected: _singleGo == o,
                isDark: isDark,
                accent: accent,
                onTap: () => setState(() => _singleGo = o),
              ),
            ),
          ],
        );

      case 7:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'What pulls you off track?',
              'Pick every distraction you want Riodart to help you beat.',
              muted,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: AppConstants.distractionOptions.map((d) {
                final sel = _distractions.contains(d);
                return FilterChip(
                  label: Text(d),
                  selected: sel,
                  onSelected: (v) => setState(() {
                    if (v) {
                      _distractions.add(d);
                    } else {
                      _distractions.remove(d);
                    }
                  }),
                );
              }).toList(),
            ),
          ],
        );

      case 8:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'Average daily phone usage?',
              'We compare this against your real tracked screen time.',
              muted,
            ),
            ...AppConstants.phoneUsageOptions.map(
              (o) => _optionTile(
                label: o,
                selected: _phoneUsage == o,
                isDark: isDark,
                accent: accent,
                onTap: () => setState(() => _phoneUsage = o),
              ),
            ),
          ],
        );

      case 9:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'Set your daily study goal',
              'Adjust anytime from Settings (1–24 hrs).',
              muted,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                '$_dailyGoalHours ${_dailyGoalHours == 1 ? 'hour' : 'hours'} / day',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: accent,
                  letterSpacing: -1,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Slider(
              value: _dailyGoalHours.toDouble(),
              min: 1,
              max: 24,
              divisions: 23,
              label: '${_dailyGoalHours}h',
              onChanged: (v) => setState(() => _dailyGoalHours = v.round()),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [1, 2, 3, 4, 6, 8].map((h) {
                return ChoiceChip(
                  label: Text('${h}h'),
                  selected: _dailyGoalHours == h,
                  onSelected: (_) => setState(() => _dailyGoalHours = h),
                );
              }).toList(),
            ),
          ],
        );

      case 10:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'Choose your starting focus plan',
              'Your journey evolves automatically: Day 14 → Developer, Day 35 → Achiever, Day 60 → Common Ground. Missed days don’t reset it, and you can change your plan anytime in Settings.',
              muted,
            ),
            ...StudyPlanInfo.startingPlans.map(
              (plan) => _optionTile(
                label: plan.displayName,
                subtitle: plan.subtitle,
                icon: plan == StudyPlanType.focusAchiever
                    ? Icons.local_fire_department_rounded
                    : plan == StudyPlanType.focusDeveloper
                        ? Icons.trending_up_rounded
                        : Icons.spa_rounded,
                selected: _studyPlan == plan,
                isDark: isDark,
                accent: accent,
                onTap: () => setState(() => _studyPlan = plan),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.emoji_events_rounded, color: accent, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'All paths meet at Common Ground (45m focus / 10m break) after 60 cumulative study days.',
                      style: TextStyle(fontSize: 12.5, color: muted, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      case 11:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              "Parent's Email",
              'It Will Be Used For Emergency Stop',
              muted,
            ),
            TextField(
              controller: _parentEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: "Parent's email (required)",
                hintText: 'parent@example.com',
                prefixIcon: Icon(Icons.shield_outlined),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.coral.withAlpha(isDark ? 30 : 18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.mark_email_read_rounded,
                      color: AppColors.coral, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'When you request an Emergency Stop, Riodart emails a 6-digit OTP to this address (check Inbox, Spam, or Promotions).',
                      style: TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'Set up protection & tracking',
              'Grant these once so screen time, exact break alarms, floating timer, and app locking work cleanly.',
              muted,
            ),
            _permissionCard(
              icon: Icons.insights_rounded,
              title: 'Usage Access',
              subtitle: 'Records your full daily screen time vs. focus curves.',
              granted: state.hasUsagePermission,
              accent: accent,
              isDark: isDark,
              onGrant: state.requestUsageAccess,
            ),
            _permissionCard(
              icon: Icons.picture_in_picture_alt_rounded,
              title: 'Display Over Other Apps',
              subtitle: 'Shows the mini countdown bar above other apps.',
              granted: state.hasOverlayPermission,
              accent: accent,
              isDark: isDark,
              onGrant: state.requestOverlayAccess,
            ),
            _permissionCard(
              icon: Icons.accessibility_new_rounded,
              title: 'Accessibility Blocker',
              subtitle: 'Locks blocked apps while a focus block is running.',
              granted: state.hasAccessibilityPermission,
              accent: accent,
              isDark: isDark,
              onGrant: state.requestAccessibilityAccess,
            ),
            _permissionCard(
              icon: Icons.notifications_active_rounded,
              title: 'Notifications',
              subtitle:
                  'Break start alerts, back-to-focus pings & daily sword progress.',
              granted: state.hasNotificationPermission,
              accent: accent,
              isDark: isDark,
              onGrant: state.requestNotificationAccess,
            ),
            _permissionCard(
              icon: Icons.alarm_rounded,
              title: 'Alarms & Reminders',
              subtitle:
                  'Fires exact break, back-to-focus & completion alerts while locked.',
              granted: state.hasExactAlarmPermission,
              accent: accent,
              isDark: isDark,
              onGrant: state.requestExactAlarmAccess,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Android 13+ tip: If Accessibility appears greyed out ("Restricted setting"), open Settings → Apps → Riodart → ⋮ → Allow restricted settings.',
                style: TextStyle(fontSize: 11.5, color: muted, height: 1.35),
              ),
            ),
          ],
        );
    }
  }
}

class _IntroFeatureRow extends StatelessWidget {
  final Color surface;
  final Color iconBg;
  final Color iconColor;
  final Color muted;
  final IconData icon;
  final String title;
  final String subtitle;

  const _IntroFeatureRow({
    required this.surface,
    required this.iconBg,
    required this.iconColor,
    required this.muted,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
