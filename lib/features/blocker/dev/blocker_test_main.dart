import 'package:flutter/widgets.dart';

import '../data/blocker_platform.dart';

void main() => runApp(const _TestApp());

class _TestApp extends StatelessWidget {
  const _TestApp();

  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: _TestScreen(),
      );
}

class _TestScreen extends StatefulWidget {
  const _TestScreen();

  @override
  State<_TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<_TestScreen> with WidgetsBindingObserver {
  final _platform = BlockerPlatform();
  String _status = 'Loading...';
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final pong = await _platform.ping();
      final access = await _platform.isAccessibilityEnabled();
      final on = await _platform.isBlockingEnabled();
      final list = await _platform.getBlockedPackages();
      final fg = await _platform.getLastForeground();
      if (!mounted) return;
      setState(() {
        _enabled = on;
        _status = 'Bridge ping: ${pong ?? "(no reply)"}\n'
            'Accessibility: ${access ? "ON" : "OFF"}\n'
            'Blocking: ${on ? "ON" : "OFF"}\n\n'
            'Blocked list:\n${list.isEmpty ? "(empty)" : list.join("\n")}\n\n'
            'Last app seen:\n${fg['package'] ?? "(none yet)"}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'ERROR: $e');
    }
  }

  Future<void> _runSafe(Future<void> Function() action) async {
    try {
      await action();
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'ERROR: $e');
    }
  }

  Future<void> _setList() => _runSafe(
        () => _platform.setBlockedPackages(
          ['com.instagram.android', 'com.google.android.youtube'],
        ),
      );

  Future<void> _toggle() =>
      _runSafe(() => _platform.setBlockingEnabled(!_enabled));

  Future<void> _openSettings() => _runSafe(() async {
        await _platform.openAccessibilitySettings();
      });

  Widget _button(String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1D333D),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFBCE8D0),
              fontSize: 16,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF142630),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _status,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFBCE8D0),
                    fontSize: 16,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 18),
                _button('Open Accessibility settings', _openSettings),
                _button('Set blocked: YouTube + Instagram', _setList),
                _button(
                  _enabled ? 'Turn blocking OFF' : 'Turn blocking ON',
                  _toggle,
                ),
                _button('Refresh', _refresh),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
