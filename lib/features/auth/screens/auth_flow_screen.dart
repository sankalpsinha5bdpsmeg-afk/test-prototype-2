import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/shell/main_shell.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';
import 'package:riodart/widgets/riodart_logo.dart';

enum AuthMode { signUp, login, verifyOtp, forgotPassword, resetPassword }

class PendingOnboardingDraft {
  static const String _prefKey = 'riodart_pending_onboarding_v3';

  final String displayName;
  final String heardFrom;
  final String currentClass;
  final String board;
  final List<String> exams;
  final String studyFrequency;
  final String singleGoDuration;
  final List<String> distractions;
  final String phoneUsage;
  final int dailyStudyHours;
  final int planIndex;
  final String parentEmail;
  final List<String> blockedPackages;

  const PendingOnboardingDraft({
    required this.displayName,
    required this.heardFrom,
    required this.currentClass,
    required this.board,
    required this.exams,
    required this.studyFrequency,
    required this.singleGoDuration,
    required this.distractions,
    required this.phoneUsage,
    required this.dailyStudyHours,
    required this.planIndex,
    required this.parentEmail,
    required this.blockedPackages,
  });

  Map<String, dynamic> toMap() => {
        'displayName': displayName,
        'heardFrom': heardFrom,
        'currentClass': currentClass,
        'board': board,
        'exams': exams,
        'studyFrequency': studyFrequency,
        'singleGoDuration': singleGoDuration,
        'distractions': distractions,
        'phoneUsage': phoneUsage,
        'dailyStudyHours': dailyStudyHours,
        'planIndex': planIndex,
        'parentEmail': parentEmail,
        'blockedPackages': blockedPackages,
      };

  factory PendingOnboardingDraft.fromMap(Map<String, dynamic> m) =>
      PendingOnboardingDraft(
        displayName: m['displayName']?.toString() ?? '',
        heardFrom: m['heardFrom']?.toString() ?? '',
        currentClass: m['currentClass']?.toString() ?? '',
        board: m['board']?.toString() ?? '',
        exams: (m['exams'] as List?)?.map((e) => e.toString()).toList() ?? [],
        studyFrequency: m['studyFrequency']?.toString() ?? '',
        singleGoDuration: m['singleGoDuration']?.toString() ?? '',
        distractions:
            (m['distractions'] as List?)?.map((e) => e.toString()).toList() ??
                [],
        phoneUsage: m['phoneUsage']?.toString() ?? '',
        dailyStudyHours: (m['dailyStudyHours'] as num?)?.toInt() ?? 2,
        planIndex: (m['planIndex'] as num?)?.toInt() ?? 1,
        parentEmail: m['parentEmail']?.toString() ?? '',
        blockedPackages: (m['blockedPackages'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
      );

  static Future<void> save(PendingOnboardingDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, jsonEncode(draft.toMap()));
  }

  static Future<PendingOnboardingDraft?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefKey);
    if (raw == null) return null;
    try {
      return PendingOnboardingDraft.fromMap(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }
}

class AuthFlowScreen extends StatefulWidget {
  final AuthMode initialMode;
  final PendingOnboardingDraft? pendingDraft;

  const AuthFlowScreen({
    super.key,
    this.initialMode = AuthMode.login,
    this.pendingDraft,
  });

  @override
  State<AuthFlowScreen> createState() => _AuthFlowScreenState();
}

class _AuthFlowScreenState extends State<AuthFlowScreen> {
  late AuthMode _mode;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();

  StreamSubscription<AuthState>? _authSub;
  bool _busy = false;
  bool _googleBusy = false;
  bool _obscure = true;
  bool _navigated = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;

    // Automatically complete login/signup when returning from Google OAuth
    _authSub = AuthService.authStateChanges.listen((data) {
      if (data.session != null && mounted && !_navigated) {
        final cameFromLogin =
            _mode == AuthMode.login || widget.pendingDraft == null;
        _finishAuthAndRoute(cameFromLogin: cameFromLogin);
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _otpCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _finishAuthAndRoute({required bool cameFromLogin}) async {
    if (_navigated || !mounted) return;
    _navigated = true;

    final state = AppStateScope.of(context);
    final draft = widget.pendingDraft ?? await PendingOnboardingDraft.load();

    if (draft != null && !cameFromLogin) {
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
        plan: StudyPlanType
            .values[draft.planIndex.clamp(0, StudyPlanType.values.length - 1)],
        parentEmail: draft.parentEmail,
        initialBlockedPackages: draft.blockedPackages,
      );
      await PendingOnboardingDraft.clear();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const MainShell()),
        (_) => false,
      );
      return;
    }

    await state.markExistingLoginReady();
    if (!mounted) return;
    // Show the App Blocker confirmation screen even on Login
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const _LoginAppBlockerSetupScreen(),
      ),
      (_) => false,
    );
  }

  Future<void> _signInWithGoogle() async {
    HapticFeedback.selectionClick();
    if (!AuthService.isInitialized) {
      setState(() => _error = 'Auth service not initialized. Check network.');
      return;
    }
    setState(() {
      _googleBusy = true;
      _error = null;
      _info = null;
    });
    try {
      final launched = await AuthService.signInWithGoogle();
      if (!launched && mounted) {
        setState(() => _error = 'Could not open Google sign-in.');
      }
    } catch (e) {
      if (mounted) setState(() => _error = AuthService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _submit() async {
    HapticFeedback.selectionClick();
    if (!AuthService.isInitialized) {
      setState(() => _error = 'Auth service not initialized. Check network.');
      return;
    }
    setState(() {
      _error = null;
      _info = null;
      _busy = true;
    });

    try {
      final email = _emailCtrl.text.trim();
      final pass = _passCtrl.text;

      if (_mode == AuthMode.signUp) {
        if (!AuthService.isValidEmail(email)) {
          throw const FormatException('Enter a valid email address.');
        }
        if (!AuthService.isValidPassword(pass)) {
          throw const FormatException('Password must be at least 8 characters.');
        }
        final res = await AuthService.signUpWithEmail(
          email: email,
          password: pass,
          displayName: widget.pendingDraft?.displayName,
        );

        // Supabase returns empty identities (and sends NO OTP) if email already exists
        final identities = res.user?.identities;
        if (res.session == null &&
            identities != null &&
            identities.isEmpty) {
          setState(() {
            _mode = AuthMode.login;
            _error =
                'An account with this email already exists. Log in or tap "Forgot password?".';
          });
          return;
        }

        if (res.session != null) {
          await _finishAuthAndRoute(cameFromLogin: false);
        } else {
          setState(() {
            _mode = AuthMode.verifyOtp;
            _info =
                'Verification OTP sent to $email. Check your Inbox, Spam, or Promotions folder.';
          });
        }
      } else if (_mode == AuthMode.login) {
        if (!AuthService.isValidEmail(email)) {
          throw const FormatException('Enter a valid email address.');
        }
        if (pass.isEmpty) {
          throw const FormatException('Enter your password.');
        }
        await AuthService.signInWithEmail(email: email, password: pass);
        await _finishAuthAndRoute(cameFromLogin: true);
      } else if (_mode == AuthMode.verifyOtp) {
        if (_otpCtrl.text.trim().length < 6) {
          throw const FormatException('Enter the 6-digit OTP code.');
        }
        await AuthService.verifyEmailCode(
          email: email,
          code: _otpCtrl.text.trim(),
          type: OtpType.signup,
        );
        await _finishAuthAndRoute(cameFromLogin: false);
      } else if (_mode == AuthMode.forgotPassword) {
        if (!AuthService.isValidEmail(email)) {
          throw const FormatException('Enter your account email address.');
        }
        await AuthService.sendPasswordResetCode(email);
        setState(() {
          _mode = AuthMode.resetPassword;
          _info =
              'Reset OTP sent to $email. Check your Inbox, Spam, or Promotions folder.';
        });
      } else if (_mode == AuthMode.resetPassword) {
        if (_otpCtrl.text.trim().length < 6) {
          throw const FormatException('Enter the 6-digit reset OTP.');
        }
        if (!AuthService.isValidPassword(_newPassCtrl.text)) {
          throw const FormatException(
              'New password must be at least 8 characters.');
        }
        await AuthService.verifyRecoveryAndSetPassword(
          email: email,
          code: _otpCtrl.text.trim(),
          newPassword: _newPassCtrl.text,
        );
        await _finishAuthAndRoute(cameFromLogin: true);
      }
    } catch (e) {
      setState(() => _error = AuthService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final showGoogle = _mode == AuthMode.login || _mode == AuthMode.signUp;

    final title = switch (_mode) {
      AuthMode.signUp => 'Create Your Account',
      AuthMode.login => 'Welcome Back',
      AuthMode.verifyOtp => 'Verify Your Email',
      AuthMode.forgotPassword => 'Reset Password',
      AuthMode.resetPassword => 'Enter Reset OTP',
    };

    final cta = switch (_mode) {
      AuthMode.signUp => 'Create Account',
      AuthMode.login => 'Log In',
      AuthMode.verifyOtp => 'Verify & Continue',
      AuthMode.forgotPassword => 'Send Reset OTP',
      AuthMode.resetPassword => 'Update Password',
    };

    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: RiodartLogo(size: 46),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _mode == AuthMode.login
                    ? 'Log in to sync your daily rankings, sword ranks, and blocked apps.'
                    : 'Your focus journey and daily rankings stay synced across devices.',
                style: TextStyle(fontSize: 13.5, color: muted, height: 1.4),
              ),
              if (showGoogle) ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: (_busy || _googleBusy) ? null : _signInWithGoogle,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _googleBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.g_mobiledata_rounded, size: 28),
                  label: const Text(
                    'Continue with Google',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Divider(color: muted.withAlpha(70))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'OR',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: muted,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: muted.withAlpha(70))),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amber.withAlpha(isDark ? 30 : 20),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.mark_email_unread_rounded,
                        size: 18, color: AppColors.amber),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Note: Verification & reset OTP emails may arrive in your Spam or Promotions folder.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (_mode != AuthMode.verifyOtp && _mode != AuthMode.resetPassword)
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
              if (_mode == AuthMode.signUp || _mode == AuthMode.login) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
              ],
              if (_mode == AuthMode.verifyOtp ||
                  _mode == AuthMode.resetPassword) ...[
                TextField(
                  controller: _otpCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: '6-digit OTP code',
                    prefixIcon: Icon(Icons.pin_outlined),
                    counterText: '',
                  ),
                ),
              ],
              if (_mode == AuthMode.resetPassword) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _newPassCtrl,
                  obscureText: _obscure,
                  decoration: const InputDecoration(
                    labelText: 'New password (min 8 chars)',
                    prefixIcon: Icon(Icons.lock_reset_rounded),
                  ),
                ),
              ],
              if (_info != null) ...[
                const SizedBox(height: 12),
                Text(
                  _info!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.coral,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: (_busy || _googleBusy) ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : Text(cta),
              ),
              if (_mode == AuthMode.login) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => setState(() {
                    _error = null;
                    _info = null;
                    _mode = AuthMode.forgotPassword;
                  }),
                  child: const Text('Forgot password?'),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _error = null;
                    _info = null;
                    _mode = AuthMode.signUp;
                  }),
                  child: const Text("Don't have an account? Sign up"),
                ),
              ] else if (_mode == AuthMode.signUp) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => setState(() {
                    _error = null;
                    _info = null;
                    _mode = AuthMode.login;
                  }),
                  child: const Text('Already have an account? Log in'),
                ),
              ] else if (_mode == AuthMode.verifyOtp) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          setState(() {
                            _error = null;
                            _info = null;
                            _busy = true;
                          });
                          try {
                            await AuthService.resendSignupCode(_emailCtrl.text);
                            setState(() {
                              _info =
                                  'OTP resent! Check Inbox, Spam, or Promotions.';
                            });
                          } catch (e) {
                            setState(
                                () => _error = AuthService.friendlyError(e));
                          } finally {
                            if (mounted) setState(() => _busy = false);
                          }
                        },
                  child: const Text('Resend OTP'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown right after Login so returning users also confirm/adjust their
/// auto-blocked distracting apps (Instagram, YouTube, OTTs, etc.).
class _LoginAppBlockerSetupScreen extends StatefulWidget {
  const _LoginAppBlockerSetupScreen();

  @override
  State<_LoginAppBlockerSetupScreen> createState() =>
      _LoginAppBlockerSetupScreenState();
}

class _LoginAppBlockerSetupScreenState
    extends State<_LoginAppBlockerSetupScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final Set<String> _selected = {};
  bool _initialized = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _initApps();
    }
  }

  Future<void> _initApps() async {
    final state = AppStateScope.of(context);
    if (state.installedApps.isEmpty) {
      await state.loadInstalledApps();
    }
    if (!mounted) return;
    setState(() {
      _selected.addAll(state.selectedBlockedPackages);
      _selected.addAll(state.detectInstalledDistractingPackages());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    setState(() => _saving = true);
    final state = AppStateScope.of(context);
    await state.setBlockedPackagesBulk(_selected.toList());
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = state.installedApps.where((app) {
      if (query.isEmpty) return true;
      return app.label.toLowerCase().contains(query) ||
          app.packageName.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      final aSel = _selected.contains(a.packageName) ? 0 : 1;
      final bSel = _selected.contains(b.packageName) ? 0 : 1;
      if (aSel != bSel) return aSel.compareTo(bSel);
      return a.label.toLowerCase().compareTo(b.label.toLowerCase());
    });

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Confirm Blocked Apps',
                          style: TextStyle(
                            fontSize: 25,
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
                          '${_selected.length} blocked',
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
                            'Distracting apps (Instagram, YouTube, Netflix, Hotstar, OTTs & social media) are automatically toggled ON. Review or adjust before entering Riodart.',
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
                    controller: _searchCtrl,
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
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(22, 4, 22, 16),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final app = filtered[i];
                        final checked = _selected.contains(app.packageName);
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
                                  _selected.add(app.packageName);
                                } else {
                                  _selected.remove(app.packageName);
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
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _continue,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Text('Save & Open Riodart'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
