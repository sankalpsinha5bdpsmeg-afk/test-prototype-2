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

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 12;
  int _step = 0;
  bool _saving = false;
  bool _routedAfterAuth = false;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _dobCtrl = TextEditingController();
  final TextEditingController _parentEmailCtrl = TextEditingController();

  String _heardFrom = '';
  String _currentClass = '';
  String _board = '';
  final Set<String> _exams = {};
  String _studyFrequency = '';
  String _singleGo = '';
  final Set<String> _distractions = {};
  String _phoneUsage = '';
  int _dailyGoalHours = 2;
  StudyPlanType _studyPlan = StudyPlanType.focusAchiever;
  String? _errorText;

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
    _nameCtrl.dispose();
    _dobCtrl.dispose();
    _parentEmailCtrl.dispose();
    super.dispose();
  }

  bool get _needsBoard => _currentClass.isNotEmpty && _currentClass != 'Others';

  bool _validateCurrentStep() {
    switch (_step) {
      case 0:
        if (!AuthService.isValidDisplayName(_nameCtrl.text)) {
          _errorText = 'Enter a name between 2 and 24 characters.';
          return false;
        }
        return true;
      case 1:
        if (_heardFrom.isEmpty) {
          _errorText = 'Pick an option to continue.';
          return false;
        }
        return true;
      case 2:
        final raw = _dobCtrl.text.trim();
        if (!RegExp(r'^\d{2}/\d{2}/\d{2}$').hasMatch(raw)) {
          _errorText = 'Use dd/mm/yy format (for example, 14/08/11).';
          return false;
        }
        final parts = raw.split('/');
        final day = int.tryParse(parts[0]) ?? 0;
        final month = int.tryParse(parts[1]) ?? 0;
        if (day < 1 || day > 31 || month < 1 || month > 12) {
          _errorText = 'Please enter a valid day and month.';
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
        birthDob: _dobCtrl.text.trim(),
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
      );

  Future<void> _onNext() async {
    HapticFeedback.selectionClick();
    if (!_validateCurrentStep()) {
      setState(() {});
      return;
    }
    setState(() => _errorText = null);

    if (_step < _totalSteps - 1) {
      setState(() => _step++);
      return;
    }

    final draft = _buildDraft();
    final state = AppStateScope.of(context);
    if (widget.isAlreadyAuthenticated || state.isAuthenticated) {
      setState(() => _saving = true);
      await state.completeOnboarding(
        displayName: draft.displayName,
        heardFrom: draft.heardFrom,
        birthDob: draft.birthDob,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final progress = (_step + 1) / _totalSteps;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  if (_step > 0)
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _errorText = null;
                          _step--;
                        });
                      },
                      icon: const Icon(Icons.arrow_back_rounded),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: RiodartLogo(size: 28),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: isDark
                            ? AppColors.darkSurfaceAlt
                            : AppColors.lightSurfaceAlt,
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_step + 1}/$_totalSteps',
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.04, 0),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey<int>(_step),
                    child: _buildStepBody(isDark, accent, muted),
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
                        : Text(
                            _step == _totalSteps - 1
                                ? (widget.isAlreadyAuthenticated
                                    ? 'Launch RioDart'
                                    : 'Continue to Sign Up')
                                : 'Continue',
                          ),
                  ),
                  if (_step == 0 && !widget.isAlreadyAuthenticated) ...[
                    const SizedBox(height: 10),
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
          const SizedBox(height: 24),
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
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? accent.withAlpha(isDark ? 36 : 24) : surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : border,
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: selected ? accent : null),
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
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? accent : border,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody(bool isDark, Color accent, Color muted) {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'What should we call you?',
              'Your display name shows on your study profile and rankings (2–24 characters).',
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
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: accent.withAlpha(isDark ? 24 : 18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: accent.withAlpha(80)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.bolt_rounded, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Built to help you reclaim hours from scrolling with smart app blocking, deep focus timers, and sword ranks.',
                      style: TextStyle(fontSize: 12.5, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'How did you hear about RioDart?',
              'Helps us know where our scholars discover us.',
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

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'When Were You Born?',
              'Enter your date of birth in dd/mm/yy format.',
              muted,
            ),
            TextField(
              controller: _dobCtrl,
              keyboardType: TextInputType.datetime,
              inputFormatters: [_DobSlashFormatter()],
              decoration: const InputDecoration(
                labelText: 'Date of Birth (dd/mm/yy)',
                hintText: '14/08/11',
                prefixIcon: Icon(Icons.cake_outlined),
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
                final sel = _currentClass == cls;
                return ChoiceChip(
                  label: Text(cls),
                  selected: sel,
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
              'Be honest — no judgment, just a baseline.',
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
              'Sets your starting Pomodoro comfort zone.',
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
              'Pick every distraction you want RioDart to help you beat.',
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
              'We compare this against your real focus blocks once Usage Access is enabled.',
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
              'You can adjust this anytime from Settings (1–24 hrs).',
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
            const SizedBox(height: 12),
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
              'Choose your focus plan',
              'Sessions gradually level up as you finish blocks.',
              muted,
            ),
            ...StudyPlanType.values.map(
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
          ],
        );

      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              'Almost ready — Parent’s Email',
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
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.coral.withAlpha(isDark ? 30 : 20),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.coral.withAlpha(90)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_clock_rounded,
                      color: AppColors.coral, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This address is tied to your Emergency Stop accountability screen inside RioDart so quitting a deep focus session takes deliberate intent.',
                      style: TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
    }
  }
}

class _DobSlashFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 6 ? digits.substring(0, 6) : digits;
    final buf = StringBuffer();
    for (int i = 0; i < clipped.length; i++) {
      if (i == 2 || i == 4) buf.write('/');
      buf.write(clipped[i]);
    }
    final formatted = buf.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
