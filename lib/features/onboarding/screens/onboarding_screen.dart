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
  // Step 0 = App Introduction (no questions)
  // Steps 1..13 = 13 onboarding & setup steps (Date of Birth removed)
  static const int _questionSteps = 13;
  static const int _lastStepIndex = _questionSteps; // 13

  int _step = 0;
  bool _saving = false;
  bool _routedAfterAuth = false;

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
        state.loadInstalledApps();
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppStateScope.of(context);
    if (_nameCtrl.text.isEmpty && state.account.displayName.isNotEmpty) {
      _nameCtrl.text = state.account.displayName;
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
      } else if (next == 13 && state.installedApps.isEmpty) {
        state.loadInstalledApps();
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
              'Choose distracting apps before you start. Nothing can be unblocked mid-session.',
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
    final query = _
