import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';

class EmergencyStopScreen extends StatefulWidget {
  const EmergencyStopScreen({super.key});

  @override
  State<EmergencyStopScreen> createState() => _EmergencyStopScreenState();
}

class _EmergencyStopScreenState extends State<EmergencyStopScreen> {
  int _adCountdown = 5;
  bool _adCompleted = false;
  Timer? _timer;
  late final String _parentUnlockCode;
  final TextEditingController _codeController = TextEditingController();
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _parentUnlockCode =
        'RIO-${100000 + rng.nextInt(899999)}'; // Unique session token
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_adCountdown > 1) {
        setState(() => _adCountdown--);
      } else {
        t.cancel();
        setState(() => _adCountdown = 0);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _verifyParentUnlock(AppState state) {
    if (_codeController.text.trim().toUpperCase() == _parentUnlockCode) {
      state.completeEmergencyStop();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session unlocked by parent verification.'),
        ),
      );
    } else {
      setState(() => _errorMsg = 'Invalid code. Scan the QR on a parent device.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!_adCompleted) {
      // Step 1: 5-second skippable ad before Emergency Stop QR screen
      return Scaffold(
        appBar: AppBar(
          title: const Text('Emergency Stop — Free Mode'),
          automaticallyImplyLeading: false,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : AppColors.lightCard,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.coral.withAlpha(110)),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.ondemand_video_rounded,
                        size: 56,
                        color: AppColors.coral,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Sponsored Ad Break',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'In Free Mode, watch this short ad before requesting a parent emergency unlock.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: _adCountdown == 0
                            ? () => setState(() => _adCompleted = true)
                            : null,
                        child: Text(
                          _adCountdown > 0
                              ? 'Skip Ad in ${_adCountdown}s'
                              : 'Skip Ad & Continue',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Return to Study Session'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Step 2: Unique QR Code & Parent Override Verification
    return Scaffold(
      appBar: AppBar(title: const Text('Parent Verification Required')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'Have a parent scan this unique QR code to stop your active study session.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: QrImageView(
                data: 'riodart://parent-unlock?token=$_parentUnlockCode',
                version: QrVersions.auto,
                size: 210,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            SelectableText(
              'Verification Token: $_parentUnlockCode',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _codeController,
              decoration: InputDecoration(
                labelText: 'Parent Override Code',
                hintText: 'Enter code from parent scan',
                errorText: _errorMsg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => _verifyParentUnlock(state),
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Confirm Parent Stop'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
