import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/auth_service.dart';

class EmergencyStopScreen extends StatefulWidget {
  const EmergencyStopScreen({super.key});

  @override
  State<EmergencyStopScreen> createState() => _EmergencyStopScreenState();
}

class _EmergencyStopScreenState extends State<EmergencyStopScreen> {
  final _codeCtrl = TextEditingController();
  final _parentCtrl = TextEditingController();
  late String _approvalCode;
  String? _error;

  @override
  void initState() {
    super.initState();
    _approvalCode = AuthService.generateSixDigitCode();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _parentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final parentEmail = state.account.parentEmail.trim();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final qrData =
        'riodart://emergency-stop?parent=$parentEmail&student=${Uri.encodeComponent(state.account.name)}&code=$_approvalCode';

    return Scaffold(
      appBar: AppBar(title: const Text('Emergency Stop')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.coral.withAlpha(20),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.coral.withAlpha(100)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shield_outlined,
                        color: AppColors.coral, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Parent Approval Required',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            parentEmail.isNotEmpty
                                ? 'Registered parent email: $parentEmail'
                                : 'It Will Be Used For Emergency Stop',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (parentEmail.isEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Register Parent\'s Email First',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'It Will Be Used For Emergency Stop',
                        style: TextStyle(fontSize: 12.5, color: muted),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _parentCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'Parent\'s email',
                          errorText: _error,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: FilledButton(
                          onPressed: () async {
                            final em = _parentCtrl.text.trim();
                            if (!AuthService.isValidEmail(em)) {
                              setState(() =>
                                  _error = 'Enter a valid email address.');
                              return;
                            }
                            setState(() => _error = null);
                            await state.updateParentEmail(em);
                          },
                          child: const Text('Save Parent Email'),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: QrImageView(
                          data: qrData,
                          version: QrVersions.auto,
                          size: 168,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Ask your parent to scan or enter the approval code',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: muted),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color:
                              isDark ? AppColors.darkCard : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Local verification mode (backend email hook pending) · Code: $_approvalCode',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 7,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    labelText: '6-digit parent approval code',
                    errorText: _error,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.coral,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      if (_codeCtrl.text.trim() != _approvalCode) {
                        setState(() => _error = 'Invalid approval code.');
                        return;
                      }
                      state.completeEmergencyStop();
                      Navigator.of(context).pop();
                    },
                    child: const Text(
                      'Confirm Emergency Stop',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => setState(() {
                      _approvalCode = AuthService.generateSixDigitCode();
                      _codeCtrl.clear();
                      _error = null;
                    }),
                    child: const Text('Generate New Code'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
