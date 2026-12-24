import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/features/auth/screens/auth_flow_screen.dart';
import 'package:riodart/features/dashboard/screens/dashboard_screen.dart';
import 'package:riodart/services/app_state.dart';

class _DobInputFormatter extends TextInputFormatter {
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

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 13;
  int _step = 0;

  String? _heardFrom;
  final TextEditingController _dobCtrl = TextEditingController();
  final Set<String> _selectedExams = {};
  String? _studyFrequency;
  String? _singleGoDuration;
  final Set<String> _selectedDistractions = {};
  String? _phoneUsage;
  String? _bestStudyTime;
  int? _dailyStudyHours;
  StudyPlanType? _selectedPlan;

  @override
  void dispose() {
    _dobCtrl.dispose();
    super.dispose();
  }

  StudyPlanType get _suggestedPlan {
    switch (_singleGoDuration) {
      case 'Less than 25 minutes':
        return StudyPlanType.focusBuilder;
      case '25 to 40 minutes':
        return StudyPlanType.focusDeveloper;
      default:
        return StudyPlanType.focusAchiever;
    }
  }

  StudyPlanType get _effectivePlan => _selectedPlan ?? _suggestedPlan;
  int get _effectiveDailyHours => _dailyStudyHours ?? 2;

  int _sessionsForPlan(StudyPlanType plan) =>
      ((_effectiveDailyHours * 60) / plan.baseStudyMinutes).ceil();

  bool _isValidDob(String raw) {
    final m = RegExp(r'^(\d{2})/(\d{2})/(\d{2})$').firstMatch(raw.trim());
    if (m == null) return false;
    final day = int.parse(m.group(1)!);
    final month = int.parse(m.group(2)!);
    final yy = int.parse(m.group(3)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return false;
    final fullYear = yy <= 26 ? 2000 + yy : 1900 + yy;
    final check = DateTime(fullYear, month, day);
    return check.year == fullYear && check.month == month && check.day == day;
  }

  bool get _canContinue {
    switch (_step) {
      case 0:
      case 1:
      case 11:
      case 12:
        return true;
      case 2:
        return _heardFrom != null;
      case 3:
        return _isValidDob(_dobCtrl.text);
      case 4:
        return _selectedExams.isNotEmpty;
      case 5:
        return _studyFrequency != null;
      case 6:
        return _singleGoDuration != null;
      case 7:
        return _selectedDistractions.isNotEmpty;
      case 8:
        return _phoneUsage != null;
      case 9:
        return _bestStudyTime != null;
      case 10:
        return _dailyStudyHours != null;
      default:
        return false;
    }
  }

  Future<void> _openAuth(AuthEntryMode mode) async {
    final state = AppStateScope.of(context);
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AuthFlowScreen(
          initialMode: mode,
          dob: _isValidDob(_dobCtrl.text) ? _dobCtrl.text.trim() : '',
          heardFrom: _heardFrom ?? '',
          exams: _selectedExams.toList(),
          studyFrequency: _studyFrequency ?? '',
          singleGoDuration: _singleGoDuration ?? '',
          distractions: _selectedDistractions.toList(),
          phoneUsage: _phoneUsage ?? '',
          bestStudyTime: _bestStudyTime ?? '',
          dailyStudyHours: _effectiveDailyHours,
          plan: _effectivePlan,
        ),
      ),
    );

    if (result == true && mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (_, __, ___) => const DashboardShellScreen(),
          transitionsBuilder: (_, a, __, c) =>
              FadeTransition(opacity: a, child: c),
        ),
        (_) => false,
      );
    } else if (state.hasCompletedOnboarding && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardShellScreen()),
      );
    }
  }

  void _nextStep() {
    if (!_canContinue) return;
    if (_step == 10 && _selectedPlan == null) _selectedPlan = _suggestedPlan;
    if (_step < _totalSteps - 1) {
      setState(() => _step++);
    } else {
      _openAuth(AuthEntryMode.createAccount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctaText = _step == 0
        ? 'Get started'
        : (_step == _totalSteps - 1 ? 'Create account' : 'Continue');
    final progress = _step == 0 ? 0.0 : (_step / (_totalSteps - 1)).clamp(0.0, 1.0);

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) setState(() => _step--);
      },
      child: Scaffold(
        backgroundColor: AppColors.darkBg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 0),
                child: Row(
                  children: [
                    if (_step > 0)
                      IconButton(
                        onPressed: () => setState(() => _step--),
                        icon: const Icon(Icons.arrow_back_rounded,
                            color: AppColors.darkTextPrimary, size: 22),
                      )
                    else
                      const SizedBox(width: 48, height: 48),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _openAuth(AuthEntryMode.login),
                      child: const Text(
                        'Log in',
                        style: TextStyle(
                          color: AppColors.darkMint,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_step > 0) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                height: 4,
                                width: double.infinity,
                                color: AppColors.darkCard,
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: progress,
                                  child: Container(color: AppColors.darkMint),
                                ),
                              ),
                            ),
                            const SizedBox(height: 28),
                          ],
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 210),
                              child: KeyedSubtree(
                                key: ValueKey(_step),
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _buildStep(),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 10, bottom: 20),
                            child: SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _canContinue
                                      ? AppColors.darkMint
                                      : AppColors.darkCard,
                                  foregroundColor: _canContinue
                                      ? AppColors.darkBg
                                      : AppColors.darkTextSecondary,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _canContinue ? _nextStep : null,
                                child: Text(
                                  ctaText,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 76),
            RiodartLogo(size: 76, forceDark: true, showRoundedBox: true),
            SizedBox(height: 28),
            Text(
              'Welcome to RioDart',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.darkTextPrimary,
                letterSpacing: -0.6,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Put your phone away without a fight, and study with a plan.',
              style: TextStyle(
                fontSize: 15,
                height: 1.48,
                color: AppColors.darkTextSecondary,
              ),
            ),
          ],
        );

      case 1:
        return const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How RioDart helps',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkTextPrimary,
                    letterSpacing: -0.5)),
            SizedBox(height: 28),
            _HelpRow(Icons.timer_outlined, 'Focus timer',
                'Adaptive Pomodoro blocks that grow with consistency'),
            SizedBox(height: 22),
            _HelpRow(Icons.block_rounded, 'Distraction guard',
                'Tracks blocked apps and rewards clean study streaks'),
            SizedBox(height: 22),
            _HelpRow(Icons.show_chart_rounded, 'Real screen balance',
                'Compares focus hours against non-focus screen time'),
          ],
        );

      case 2:
        return _singleChoice(
          title: 'How did you hear about RioDart?',
          options: const [
            'Friends or classmates',
            'Instagram',
            'YouTube',
            'Play Store',
            'Teacher or parent',
            'Somewhere else',
          ],
          value: _heardFrom,
          onSelect: (v) => setState(() => _heardFrom = v),
        );

      case 3:
        final invalid = _dobCtrl.text.length == 8 && !_isValidDob(_dobCtrl.text);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'When Were You Born?',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.darkTextPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter your date of birth as dd/mm/yy.',
              style: TextStyle(fontSize: 14, color: AppColors.darkTextSecondary),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _dobCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [_DobInputFormatter()],
              style: const TextStyle(
                color: AppColors.darkTextPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'dd/mm/yy',
                hintStyle: const TextStyle(color: AppColors.darkTextSecondary),
                errorText: invalid ? 'Enter a valid calendar date' : null,
              ),
            ),
          ],
        );

      case 4:
        return _multiChoice(
          title: 'Which exam are you preparing for?',
          subtitle: 'Choose all that apply.',
          options: const [
            'School exams',
            'Board exams',
            'JEE',
            'NEET',
            'CUET',
            'Something else',
          ],
          values: _selectedExams,
          onToggle: (v) => setState(() {
            _selectedExams.contains(v)
                ? _selectedExams.remove(v)
                : _selectedExams.add(v);
          }),
        );

      case 5:
        return _singleChoice(
          title: 'How often do you study?',
          options: const [
            'Every day',
            'Most days',
            'A few days a week',
            'Only before exams',
          ],
          value: _studyFrequency,
          onSelect: (v) => setState(() => _studyFrequency = v),
        );

      case 6:
        return _singleChoice(
          title: 'How long can you study in one go?',
          subtitle: 'Be honest. We will build up from here.',
          options: const [
            'Less than 25 minutes',
            '25 to 40 minutes',
            'More than 40 minutes',
          ],
          value: _singleGoDuration,
          onSelect: (v) => setState(() {
            _singleGoDuration = v;
            _selectedPlan = _suggestedPlan;
          }),
        );

      case 7:
        return _multiChoice(
          title: 'What distracts you the most?',
          subtitle: 'Choose all that apply.',
          options: const [
            'Reels and short videos',
            'Games',
            'Chatting',
            'YouTube',
            'Movies and series',
            'Music',
            'Daydreaming',
            'Friends or family',
            'Noise around me',
          ],
          values: _selectedDistractions,
          onToggle: (v) => setState(() {
            _selectedDistractions.contains(v)
                ? _selectedDistractions.remove(v)
                : _selectedDistractions.add(v);
          }),
        );

      case 8:
        return _singleChoice(
          title: 'How long are you on your phone each day?',
          subtitle: 'A guess is fine.',
          options: const [
            'Less than 2 hours',
            '2 to 4 hours',
            '4 to 6 hours',
            'More than 6 hours',
          ],
          value: _phoneUsage,
          onSelect: (v) => setState(() => _phoneUsage = v),
        );

      case 9:
        return _singleChoice(
          title: 'When do you study best?',
          options: const ['Early morning', 'Afternoon', 'Evening', 'Late night'],
          value: _bestStudyTime,
          onSelect: (v) => setState(() => _bestStudyTime = v),
        );

      case 10:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('How much do you want to study each day?',
                style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkTextPrimary,
                    letterSpacing: -0.4)),
            const SizedBox(height: 8),
            const Text('You can change this later.',
                style:
                    TextStyle(fontSize: 14, color: AppColors.darkTextSecondary)),
            const SizedBox(height: 22),
            for (final item in const [
              (1, '1 hour'),
              (2, '2 hours'),
              (3, '3 hours'),
              (4, '4 hours'),
              (6, '6 hours'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _OptionCard(
                  title: item.$2,
                  selected: _dailyStudyHours == item.$1,
                  onTap: () => setState(() => _dailyStudyHours = item.$1),
                ),
              ),
          ],
        );

      case 11:
        final suggested = _suggestedPlan;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Choose your study plan',
                style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkTextPrimary,
                    letterSpacing: -0.4)),
            const SizedBox(height: 8),
            Text(
              'Recommended: ${suggested.displayName}. Sessions grow as you complete blocks.',
              style: const TextStyle(
                  fontSize: 14, color: AppColors.darkTextSecondary),
            ),
            const SizedBox(height: 22),
            ...StudyPlanType.values.map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _OptionCard(
                    title: p.displayName,
                    subtitle:
                        '${p.baseStudyMinutes}m study, ${p.baseBreakMinutes}m break · ${_sessionsForPlan(p)} sessions for ${_effectiveDailyHours}h',
                    selected: _effectivePlan == p,
                    onTap: () => setState(() => _selectedPlan = p),
                  ),
                )),
          ],
        );

      default:
        final plan = _effectivePlan;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 36),
            const Icon(Icons.check_circle_outline_rounded,
                size: 56, color: AppColors.darkMint),
            const SizedBox(height: 22),
            const Text('Your plan is ready',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkTextPrimary,
                    letterSpacing: -0.5)),
            const SizedBox(height: 10),
            Text(
              '${plan.displayName}: ${_sessionsForPlan(plan)} sessions of ${plan.baseStudyMinutes} minutes daily. Create your account to lock it in.',
              style: const TextStyle(
                  fontSize: 15,
                  height: 1.48,
                  color: AppColors.darkTextSecondary),
            ),
          ],
        );
    }
  }

  Widget _singleChoice({
    required String title,
    String? subtitle,
    required List<String> options,
    required String? value,
    required ValueChanged<String> onSelect,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkTextPrimary,
                  letterSpacing: -0.4)),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.darkTextSecondary)),
          ],
          const SizedBox(height: 22),
          ...options.map((o) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _OptionCard(
                  title: o,
                  selected: value == o,
                  onTap: () => onSelect(o),
                ),
              )),
        ],
      );

  Widget _multiChoice({
    required String title,
    required String subtitle,
    required List<String> options,
    required Set<String> values,
    required ValueChanged<String> onToggle,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkTextPrimary,
                  letterSpacing: -0.4)),
          const SizedBox(height: 8),
          Text(subtitle,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.darkTextSecondary)),
          const SizedBox(height: 22),
          ...options.map((o) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _OptionCard(
                  title: o,
                  selected: values.contains(o),
                  onTap: () => onToggle(o),
                ),
              )),
        ],
      );
}

class _HelpRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _HelpRow(this.icon, this.title, this.subtitle);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.darkMint, size: 22),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkTextPrimary)),
              const SizedBox(height: 3),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 13.5, color: AppColors.darkTextSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _OptionCard({
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
            horizontal: 16, vertical: subtitle == null ? 15 : 13),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1A2D37) : AppColors.darkSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppColors.darkMint.withAlpha(140)
                : AppColors.darkBorder,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.darkTextPrimary)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(subtitle!,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.darkTextSecondary)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.darkMint : Colors.transparent,
                border: Border.all(
                  color: selected ? AppColors.darkMint : AppColors.darkBorder,
                  width: 1.8,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check_rounded,
                      size: 13, color: AppColors.darkBg)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
