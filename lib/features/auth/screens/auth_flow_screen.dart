import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/core/widgets/riodart_logo.dart';
import 'package:riodart/models/study_models.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';

enum AuthEntryMode { login, createAccount }

enum _AuthStep {
  methodChoice,
  returningLogin,
  name,
  studentClass,
  board,
  emailAndPassword,
  verifyCode,
  parentEmail,
}

class AuthFlowScreen extends StatefulWidget {
  final AuthEntryMode initialMode;
  final String dob;
  final String heardFrom;
  final List<String> exams;
  final String studyFrequency;
  final String singleGoDuration;
  final List<String> distractions;
  final String phoneUsage;
  final String bestStudyTime;
  final int dailyStudyHours;
  final StudyPlanType plan;

  const AuthFlowScreen({
    super.key,
    required this.initialMode,
    this.dob = '',
    this.heardFrom = '',
    this.exams = const [],
    this.studyFrequency = '',
    this.singleGoDuration = '',
    this.distractions = const [],
    this.phoneUsage = '',
    this.bestStudyTime = '',
    this.dailyStudyHours = 2,
    this.plan = StudyPlanType.focusAchiever,
  });

  @override
  State<AuthFlowScreen> createState() => _AuthFlowScreenState();
}

class _AuthFlowScreenState extends State<AuthFlowScreen> {
  late _AuthStep _step;
  final List<_AuthStep> _history = [];

  String _authMethod = 'email';
  String _googleEmail = '';

  final _nameCtrl = TextEditingController();
  bool _isOtherClass = false;
  bool _pickedClassChoice = false;
  final _classCtrl = TextEditingController();
  String _board = '';

  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();
  bool _hidePw = true;

  final _codeCtrl = TextEditingController();
  String _expectedCode = '';
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  final _parentCtrl = TextEditingController();

  final _loginEmailCtrl = TextEditingController();
  final _loginPwCtrl = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _step = widget.initialMode == AuthEntryMode.login
        ? _AuthStep.returningLogin
        : _AuthStep.methodChoice;
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameCtrl.dispose();
    _classCtrl.dispose();
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    _confirmPwCtrl.dispose();
    _codeCtrl.dispose();
    _parentCtrl.dispose();
    _loginEmailCtrl.dispose();
    _loginPwCtrl.dispose();
    super.dispose();
  }

  void _push(_AuthStep next) {
    _history.add(_step);
    setState(() {
      _error = null;
      _step = next;
    });
  }

  void _back() {
    if (_history.isNotEmpty) {
      setState(() {
        _error = null;
        _step = _history.removeLast();
      });
    } else {
      Navigator.of(context).pop(false);
    }
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_resendCooldown <= 1) {
        t.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _openGooglePicker() async {
    final saved = await AuthService.getSavedGoogleAccounts();
    final addCtrl = TextEditingController();
    if (!mounted) return;

    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Choose Google Account'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...saved.map((em) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.darkCard,
                      child: Icon(Icons.account_circle_rounded,
                          size: 18, color: AppColors.darkMint),
                    ),
                    title: Text(em, style: const TextStyle(fontSize: 13.5)),
                    onTap: () => Navigator.pop(ctx, em),
                  )),
              const Divider(height: 18),
              const Text(
                'Add another Google account',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: addCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'you@gmail.com',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final em = addCtrl.text.trim();
              if (AuthService.isValidEmail(em)) Navigator.pop(ctx, em);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (chosen == null || !mounted) return;

    final existing = await AuthService.getAccountByEmail(chosen);
    if (existing != null && widget.initialMode == AuthEntryMode.login) {
      await _finishWithAccount(existing.copyWith(isSignedIn: true), null);
      return;
    }

    _authMethod = 'google';
    _googleEmail = chosen;
    _emailCtrl.text = chosen;
    _push(_AuthStep.name);
  }

  Future<void> _submitReturningLogin() async {
    final em = _loginEmailCtrl.text.trim();
    final pw = _loginPwCtrl.text;
    if (!AuthService.isValidEmail(em)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (pw.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }
    final acct = await AuthService.signInWithEmail(email: em, password: pw);
    if (acct == null) {
      setState(() => _error = 'No matching account found on this device.');
      return;
    }
    await _finishWithAccount(acct.copyWith(isSignedIn: true), null);
  }

  void _sendVerificationCode() {
    _expectedCode = AuthService.generateSixDigitCode();
    _codeCtrl.clear();
    _startCooldown();
  }

  Future<void> _finishWithAccount(UserAccount acct, String? password) async {
    await AuthService.registerLocalAccount(account: acct, password: password);
    if (!mounted) return;
    final state = AppStateScope.of(context);
    if (state.hasCompletedOnboarding) {
      await state.saveAccount(acct);
    } else {
      await state.completeOnboarding(
        heardFrom: widget.heardFrom,
        birthDob: widget.dob,
        exams: widget.exams,
        studyFrequency: widget.studyFrequency,
        singleGoDuration: widget.singleGoDuration,
        distractions: widget.distractions,
        phoneUsage: widget.phoneUsage,
        bestStudyTime: widget.bestStudyTime,
        dailyStudyHours: widget.dailyStudyHours,
        plan: widget.plan,
        signedInAccount: acct,
      );
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _completeSignup() async {
    final parent = _parentCtrl.text.trim();
    if (parent.isEmpty) {
      setState(() => _error = 'Enter your parent\'s email to continue.');
      return;
    }
    if (!AuthService.isValidEmail(parent)) {
      setState(() => _error = 'Enter a valid parent email address.');
      return;
    }
    final acct = UserAccount(
      name: _nameCtrl.text.trim(),
      dob: widget.dob,
      currentClass: _isOtherClass ? 'Others' : _classCtrl.text.trim(),
      isOtherClass: _isOtherClass,
      board: _isOtherClass ? '' : _board,
      email: (_authMethod == 'google' ? _googleEmail : _emailCtrl.text).trim(),
      authMethod: _authMethod,
      emailVerified: true,
      parentEmail: parent,
      isSignedIn: true,
    );
    await _finishWithAccount(acct, _authMethod == 'email' ? _pwCtrl.text : null);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _history.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: AppColors.darkBg,
        appBar: AppBar(
          leading: IconButton(
            onPressed: _back,
            icon: const Icon(Icons.arrow_back_rounded,
                color: AppColors.darkTextPrimary),
          ),
          title: const RiodartWordmark(fontSize: 18),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: KeyedSubtree(
                        key: ValueKey(_step),
                        child: _buildStep(),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.coral,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case _AuthStep.methodChoice:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Create your account',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5)),
            const SizedBox(height: 8),
            const Text(
              'Save your study plan, sword rank, and leaderboard name.',
              style: TextStyle(color: AppColors.darkTextSecondary, fontSize: 14),
            ),
            const SizedBox(height: 28),
            _PrimaryBtn(
              label: 'Continue with Email',
              icon: Icons.mail_outline_rounded,
              onTap: () {
                _authMethod = 'email';
                _push(_AuthStep.name);
              },
            ),
            const SizedBox(height: 12),
            _SecondaryBtn(
              label: 'Continue with Google',
              icon: Icons.g_mobiledata_rounded,
              onTap: _openGooglePicker,
            ),
            const SizedBox(height: 22),
            Center(
              child: TextButton(
                onPressed: () => _push(_AuthStep.returningLogin),
                child: const Text(
                  'Already have an account? Log in',
                  style: TextStyle(color: AppColors.darkMint),
                ),
              ),
            ),
          ],
        );

      case _AuthStep.returningLogin:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Welcome back',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5)),
            const SizedBox(height: 8),
            const Text('Sign in with email or your Google account.',
                style: TextStyle(color: AppColors.darkTextSecondary, fontSize: 14)),
            const SizedBox(height: 24),
            TextField(
              controller: _loginEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email address'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _loginPwCtrl,
              obscureText: _hidePw,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _hidePw = !_hidePw),
                  icon: Icon(_hidePw
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _PrimaryBtn(label: 'Log in', onTap: _submitReturningLogin),
            const SizedBox(height: 12),
            _SecondaryBtn(
              label: 'Continue with Google',
              icon: Icons.g_mobiledata_rounded,
              onTap: _openGooglePicker,
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: () => _push(_AuthStep.methodChoice),
                child: const Text('New here? Create an account',
                    style: TextStyle(color: AppColors.darkMint)),
              ),
            ),
          ],
        );

      case _AuthStep.name:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('What should we call you',
                style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5)),
            const SizedBox(height: 8),
            const Text(
              'This name will appear on the RioDart leaderboard.',
              style: TextStyle(color: AppColors.darkTextSecondary, fontSize: 14),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Your display name'),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 22),
            _PrimaryBtn(
              label: 'Continue',
              onTap: () {
                if (_nameCtrl.text.trim().length < 2) {
                  setState(() => _error = 'Enter at least 2 characters.');
                  return;
                }
                _push(_AuthStep.studentClass);
              },
            ),
          ],
        );

      case _AuthStep.studentClass:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Current class',
                style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5)),
            const SizedBox(height: 8),
            const Text('Write your class or choose Others.',
                style: TextStyle(color: AppColors.darkTextSecondary, fontSize: 14)),
            const SizedBox(height: 22),
            _ChoiceTile(
              title: 'Write your class',
              selected: _pickedClassChoice && !_isOtherClass,
              onTap: () => setState(() {
                _pickedClassChoice = true;
                _isOtherClass = false;
                _error = null;
              }),
            ),
            if (_pickedClassChoice && !_isOtherClass) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _classCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Class (e.g., 9, 10, 12)',
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
            ],
            const SizedBox(height: 12),
            _ChoiceTile(
              title: 'Others',
              selected: _pickedClassChoice && _isOtherClass,
              onTap: () => setState(() {
                _pickedClassChoice = true;
                _isOtherClass = true;
                _board = '';
                _error = null;
              }),
            ),
            const SizedBox(height: 24),
            _PrimaryBtn(
              label: 'Continue',
              onTap: () {
                if (!_pickedClassChoice) {
                  setState(() => _error = 'Choose one option to continue.');
                  return;
                }
                if (_isOtherClass) {
                  _push(_authMethod == 'google'
                      ? _AuthStep.parentEmail
                      : _AuthStep.emailAndPassword);
                } else {
                  if (_classCtrl.text.trim().isEmpty) {
                    setState(() => _error = 'Enter your current class.');
                    return;
                  }
                  _push(_AuthStep.board);
                }
              },
            ),
          ],
        );

      case _AuthStep.board:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select your board',
                style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5)),
            const SizedBox(height: 22),
            for (final b in const ['ICSE', 'CBSE', 'OTHER'])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ChoiceTile(
                  title: b,
                  selected: _board == b,
                  onTap: () => setState(() {
                    _board = b;
                    _error = null;
                  }),
                ),
              ),
            const SizedBox(height: 18),
            _PrimaryBtn(
              label: 'Continue',
              onTap: () {
                if (_board.isEmpty) {
                  setState(() => _error = 'Select your board.');
                  return;
                }
                _push(_authMethod == 'google'
                    ? _AuthStep.parentEmail
                    : _AuthStep.emailAndPassword);
              },
            ),
          ],
        );

      case _AuthStep.emailAndPassword:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your email & password',
                style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5)),
            const SizedBox(height: 8),
            const Text(
              'We will send a 6-digit confirmation code to your registered email.',
              style: TextStyle(color: AppColors.darkTextSecondary, fontSize: 14),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email address'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pwCtrl,
              obscureText: _hidePw,
              decoration: InputDecoration(
                labelText: 'Create password',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _hidePw = !_hidePw),
                  icon: Icon(_hidePw
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmPwCtrl,
              obscureText: _hidePw,
              decoration: const InputDecoration(labelText: 'Confirm password'),
            ),
            const SizedBox(height: 22),
            _PrimaryBtn(
              label: 'Send 6-digit code',
              onTap: () {
                final em = _emailCtrl.text.trim();
                if (!AuthService.isValidEmail(em)) {
                  setState(() => _error = 'Enter a valid email address.');
                  return;
                }
                if (_pwCtrl.text.length < 6) {
                  setState(() => _error = 'Password must be at least 6 characters.');
                  return;
                }
                if (_pwCtrl.text != _confirmPwCtrl.text) {
                  setState(() => _error = 'Passwords do not match.');
                  return;
                }
                _sendVerificationCode();
                _push(_AuthStep.verifyCode);
              },
            ),
          ],
        );

      case _AuthStep.verifyCode:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Verify your email',
                style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5)),
            const SizedBox(height: 8),
            Text(
              'Enter the 6-digit confirmation code sent to ${_emailCtrl.text.trim()}.',
              style: const TextStyle(
                  color: AppColors.darkTextSecondary, fontSize: 14),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.darkCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.darkBorder),
              ),
              child: Text(
                'Local verification mode (backend email hook pending) · Code: $_expectedCode',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.darkMint,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _codeCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: 8,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              decoration: const InputDecoration(hintText: '000000'),
            ),
            const SizedBox(height: 20),
            _PrimaryBtn(
              label: 'Verify & continue',
              onTap: () {
                if (_codeCtrl.text.trim() != _expectedCode) {
                  setState(() => _error = 'Incorrect 6-digit code.');
                  return;
                }
                _push(_AuthStep.parentEmail);
              },
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: _resendCooldown > 0 ? null : _sendVerificationCode,
                child: Text(
                  _resendCooldown > 0
                      ? 'Resend code in ${_resendCooldown}s'
                      : 'Resend 6-digit code',
                ),
              ),
            ),
          ],
        );

      case _AuthStep.parentEmail:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Parent\'s email',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.darkCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.coral.withAlpha(110)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 18,
                    color: AppColors.coral,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'It Will Be Used For Emergency Stop',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkTextPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _parentCtrl,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _completeSignup(),
              decoration: const InputDecoration(
                labelText: 'Parent\'s email',
              ),
            ),
            const SizedBox(height: 22),
            _PrimaryBtn(
              label: 'Finish setup',
              onTap: _completeSignup,
            ),
          ],
        );
    }
  }
}

class _PrimaryBtn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  const _PrimaryBtn({required this.label, this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkMint,
          foregroundColor: AppColors.darkBg,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: onTap,
        icon: icon != null ? Icon(icon, size: 20) : const SizedBox.shrink(),
        label: Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _SecondaryBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SecondaryBtn(
      {required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          side: const BorderSide(color: AppColors.darkBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 24),
        label: Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceTile(
      {required this.title, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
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
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkTextPrimary)),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? AppColors.darkMint : AppColors.darkTextSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
