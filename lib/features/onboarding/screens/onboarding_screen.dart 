import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/features/dashboard/screens/dashboard_screen.dart';
import 'package:riodart/services/app_state.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 13;
  int _step = 0;

  String? _heardFrom;
  final TextEditingController _birthYearCtrl = TextEditingController();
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
    _birthYearCtrl.dispose();
    super.dispose();
  }

  StudyPlanType get _suggestedPlan {
    switch (_singleGoDuration) {
      case 'Less than 25 minutes':
        return StudyPlanType.focusBuilder;
      case '25 to 40 minutes':
        return StudyPlanType.focusDeveloper;
      case 'More than 40 minutes':
      default:
        return StudyPlanType.focusAchiever;
    }
  }

  StudyPlanType get _effectivePlan => _selectedPlan ?? _suggestedPlan;

  int get _effectiveDailyHours => _dailyStudyHours ?? 2;

  int _sessionsForPlan(StudyPlanType plan) {
    final dailyMins = _effectiveDailyHours * 60;
    final studyMins = plan.baseStudyMinutes;
    return (dailyMins / studyMins).ceil();
  }

  bool get _canContinue {
    switch (_step) {
      case 0:
      case 1:
      case 12:
        return true;
      case 2:
        return _heardFrom != null;
      case 3:
        final yr = int.tryParse(_birthYearCtrl.text.trim());
        return yr != null && yr >= 1950 && yr <= 2022;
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
      case 11:
        return true;
      default:
        return false;
    }
  }

  void _showNotReady() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1E3544),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: const Text(
            'Feature Not Ready Yet',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
  }

  Future<void> _nextStep() async {
    if (!_canContinue) return;

    if (_step == 10 && _selectedPlan == null) {
      _selectedPlan = _suggestedPlan;
    }

    if (_step < _totalSteps - 1) {
      setState(() => _step++);
      return;
    }

    // Final step: save onboarding answers and enter Dashboard permanently
    final state = AppStateScope.of(context);
    await state.completeOnboarding(
      heardFrom: _heardFrom ?? '',
      birthYear: _birthYearCtrl.text.trim(),
      exams: _selectedExams.toList(),
      studyFrequency: _studyFrequency ?? '',
      singleGoDuration: _singleGoDuration ?? '',
      distractions: _selectedDistractions.toList(),
      phoneUsage: _phoneUsage ?? '',
      bestStudyTime: _bestStudyTime ?? '',
      dailyStudyHours: _effectiveDailyHours,
      plan: _effectivePlan,
    );

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => const DashboardShellScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _prevStep() {
    if (_step > 0) {
      setState(() => _step--);
    }
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFF0E1F28);
    const mintBtn = Color(0xFFC2EBD2);
    const disabledBtn = Color(0xFF233642);

    final String ctaText = _step == 0
        ? 'Get started'
        : (_step == _totalSteps - 1 ? 'Create account' : 'Continue');

    final double progress =
        _step == 0 ? 0.0 : (_step / (_totalSteps - 1)).clamp(0.0, 1.0);

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) {
          _prevStep();
        }
      },
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: Column(
            children: [
              // Top Bar: Back button (steps 1..12) + Persistent "Log in" on EVERY page
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 0),
                child: Row(
                  children: [
                    if (_step > 0)
                      IconButton(
                        onPressed: _prevStep,
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      )
                    else
                      const SizedBox(width: 48, height: 48),
                    const Spacer(),
                    TextButton(
                      onPressed: _showNotReady,
                      child: const Text(
                        'Log in',
                        style: TextStyle(
                          color: Color(0xFFD6E4EC),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Centered responsive body (clean on both phones & Android tablets)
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
                                height: 6,
                                width: double.infinity,
                                color: const Color(0xFF2A3E4A),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: progress,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: mintBtn,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 28),
                          ],
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              switchInCurve: Curves.easeOutCubic,
                              child: KeyedSubtree(
                                key: ValueKey(_step),
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _buildStepContent(),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 10, bottom: 20),
                            child: SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      _canContinue ? mintBtn : disabledBtn,
                                  foregroundColor: _canContinue
                                      ? const Color(0xFF0E1F28)
                                      : const Color(0xFF758B98),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: _canContinue ? _nextStep : null,
                                child: Text(
                                  ctaText,
                                  style: const TextStyle(
                                    fontSize: 15.5,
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

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            SizedBox(height: 76),
            RiodartLogo(size: 86, forceDark: true),
            SizedBox(height: 28),
            Text(
              'Welcome to RioDart',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Put your phone away without a fight, and study with a plan.',
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                color: Color(0xFF8EA8B5),
              ),
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'How RioDart helps',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.4,
              ),
            ),
            SizedBox(height: 26),
            _FeatureHighlightRow(
              icon: Icons.timer_outlined,
              title: 'Focus timer',
              subtitle: 'Study and break sessions that grow',
            ),
            SizedBox(height: 22),
            _FeatureHighlightRow(
              icon: Icons.block_rounded,
              title: 'App blocking',
              subtitle: 'Distracting apps stay shut while you study',
            ),
            SizedBox(height: 22),
            _FeatureHighlightRow(
              icon: Icons.auto_graph_rounded,
              title: 'Progress',
              subtitle: 'See your study time go up week by week',
            ),
          ],
        );

      case 2:
        return _buildSingleChoiceStep(
          title: 'How did you hear about RioDart?',
          options: const [
            'Friends or classmates',
            'Instagram',
            'YouTube',
            'Play Store',
            'Teacher or parent',
            'Somewhere else',
          ],
          selectedValue: _heardFrom,
          onSelect: (v) => setState(() => _heardFrom = v),
        );

      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What year were you born?',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'We only need the year.',
              style: TextStyle(fontSize: 14, color: Color(0xFF8EA8B5)),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _birthYearCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'For example, 2009',
                hintStyle: const TextStyle(color: Color(0xFF6B8492)),
                filled: true,
                fillColor: const Color(0xFF213744),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 17,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFFC2EBD2),
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ],
        );

      case 4:
        return _buildMultiChoiceStep(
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
          selectedValues: _selectedExams,
          onToggle: (v) => setState(() {
            if (_selectedExams.contains(v)) {
              _selectedExams.remove(v);
            } else {
              _selectedExams.add(v);
            }
          }),
        );

      case 5:
        return _buildSingleChoiceStep(
          title: 'How often do you study?',
          options: const [
            'Every day',
            'Most days',
            'A few days a week',
            'Only before exams',
          ],
          selectedValue: _studyFrequency,
          onSelect: (v) => setState(() => _studyFrequency = v),
        );

      case 6:
        return _buildSingleChoiceStep(
          title: 'How long can you study in one go?',
          subtitle: 'Be honest. We will start from here.',
          options: const [
            'Less than 25 minutes',
            '25 to 40 minutes',
            'More than 40 minutes',
          ],
          selectedValue: _singleGoDuration,
          onSelect: (v) => setState(() {
            _singleGoDuration = v;
            _selectedPlan = _suggestedPlan;
          }),
        );

      case 7:
        return _buildMultiChoiceStep(
          title: 'What distracts you the most?',
          subtitle: 'Choose all that apply.',
          options: const [
            'Reels and short videos',
            'Games',
            'Chatting',
            'YouTube',
            'Movies and series',
            'Music',
            'Friends or family',
            'Noise around me',
          ],
          selectedValues: _selectedDistractions,
          onToggle: (v) => setState(() {
            if (_selectedDistractions.contains(v)) {
              _selectedDistractions.remove(v);
            } else {
              _selectedDistractions.add(v);
            }
          }),
        );

      case 8:
        return _buildSingleChoiceStep(
          title: 'How long are you on your phone each day?',
          subtitle: 'A guess is fine.',
          options: const [
            'Less than 2 hours',
            '2 to 4 hours',
            '4 to 6 hours',
            'More than 6 hours',
          ],
          selectedValue: _phoneUsage,
          onSelect: (v) => setState(() => _phoneUsage = v),
        );

      case 9:
        return _buildSingleChoiceStep(
          title: 'When do you study best?',
          options: const [
            'Early morning',
            'Afternoon',
            'Evening',
            'Late night',
          ],
          selectedValue: _bestStudyTime,
          onSelect: (v) => setState(() => _bestStudyTime = v),
        );

      case 10:
        final hourOptions = const [
          (1, '1 hour'),
          (2, '2 hours'),
          (3, '3 hours'),
          (4, '4 hours'),
          (6, '6 hours'),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'How much do you want to study each day?',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You can change this later.',
              style: TextStyle(fontSize: 14, color: Color(0xFF8EA8B5)),
            ),
            const SizedBox(height: 22),
            ...hourOptions.map((item) {
              final selected = _dailyStudyHours == item.$1;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _OptionTile(
                  title: item.$2,
                  selected: selected,
                  onTap: () => setState(() => _dailyStudyHours = item.$1),
                ),
              );
            }),
          ],
        );

      case 11:
        final suggested = _suggestedPlan;
        final active = _effectivePlan;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose your study plan',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We suggest ${suggested.displayName}. Sessions get longer as you improve.',
              style: const TextStyle(fontSize: 14, color: Color(0xFF8EA8B5)),
            ),
            const SizedBox(height: 22),
            ...StudyPlanType.values.map((plan) {
              final sessions = _sessionsForPlan(plan);
              final selected = active == plan;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _OptionTile(
                  title: plan.displayName,
                  subtitle:
                      '${plan.baseStudyMinutes} min study, ${plan.baseBreakMinutes} min break. '
                      '$sessions sessions for ${_effectiveDailyHours}h.',
                  selected: selected,
                  onTap: () => setState(() => _selectedPlan = plan),
                ),
              );
            }),
          ],
        );

      case 12:
      default:
        final plan = _effectivePlan;
        final sessions = _sessionsForPlan(plan);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 36),
            const Icon(
              Icons.check_circle_outline_rounded,
              size: 62,
              color: Color(0xFFC2EBD2),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your plan is ready',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${plan.displayName}: $sessions sessions of ${plan.baseStudyMinutes} minutes a day. '
              'Create an account to save it.',
              style: const TextStyle(
                fontSize: 15,
                height: 1.45,
                color: Color(0xFF8EA8B5),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildSingleChoiceStep({
    required String title,
    String? subtitle,
    required List<String> options,
    required String? selectedValue,
    required ValueChanged<String> onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -0.4,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 14, color: Color(0xFF8EA8B5)),
          ),
        ],
        const SizedBox(height: 22),
        ...options.map((opt) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _OptionTile(
              title: opt,
              selected: selectedValue == opt,
              onTap: () => onSelect(opt),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMultiChoiceStep({
    required String title,
    required String subtitle,
    required List<String> options,
    required Set<String> selectedValues,
    required ValueChanged<String> onToggle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 14, color: Color(0xFF8EA8B5)),
        ),
        const SizedBox(height: 22),
        ...options.map((opt) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _OptionTile(
              title: opt,
              selected: selectedValues.contains(opt),
              onTap: () => onToggle(opt),
            ),
          );
        }),
      ],
    );
  }
}

class _FeatureHighlightRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureHighlightRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, color: const Color(0xFFC2EBD2), size: 22),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF8EA8B5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: 18,
          vertical: subtitle == null ? 16 : 14,
        ),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF213A47) : const Color(0xFF172C37),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? const Color(0xFFC2EBD2).withAlpha(110)
                : Colors.white.withAlpha(14),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF8EA8B5),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (selected)
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Color(0xFFC2EBD2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 15,
                  color: Color(0xFF0E1F28),
                ),
              )
            else
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF6B8492),
                    width: 1.8,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
