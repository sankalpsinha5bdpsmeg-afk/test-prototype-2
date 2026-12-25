import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/widgets/ad_widgets.dart';

enum LabType { projectile, pendulum, ohmsLaw, unitCircle, quadratic }

class InteractiveLabScreen extends StatelessWidget {
  final LabType lab;

  const InteractiveLabScreen({super.key, required this.lab});

  String get _title => switch (lab) {
        LabType.projectile => 'Projectile Motion Lab',
        LabType.pendulum => 'Simple Pendulum Lab',
        LabType.ohmsLaw => "Ohm's Law Circuit Lab",
        LabType.unitCircle => 'Unit Circle & Trig',
        LabType.quadratic => 'Quadratic Graph Explorer',
      };

  @override
  Widget build(BuildContext context) {
    final body = switch (lab) {
      LabType.projectile => const _ProjectileLab(),
      LabType.pendulum => const _PendulumLab(),
      LabType.ohmsLaw => const _OhmsLawLab(),
      LabType.unitCircle => const _UnitCircleLab(),
      LabType.quadratic => const _QuadraticLab(),
    };

    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            body,
            const SizedBox(height: 16),
            const RiodartBannerAd(),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;

  const _StatChip(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10.5)),
          ],
        ),
      ),
    );
  }
}

// 1. PROJECTILE MOTION SIMULATOR
class _ProjectileLab extends StatefulWidget {
  const _ProjectileLab();

  @override
  State<_ProjectileLab> createState() => _ProjectileLabState();
}

class _ProjectileLabState extends State<_ProjectileLab>
    with SingleTickerProviderStateMixin {
  double _angleDeg = 45;
  double _speed = 28;
  double _gravity = 9.81;
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..value = 1.0;
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rad = _angleDeg * math.pi / 180.0;
    final flightT = (2 * _speed * math.sin(rad)) / _gravity;
    final range = (_speed * _speed * math.sin(2 * rad)) / _gravity;
    final maxH = math.pow(_speed * math.sin(rad), 2) / (2 * _gravity);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: AnimatedBuilder(
              animation: _anim,
              builder: (_, __) => SizedBox(
                height: 220,
                child: CustomPaint(
                  painter: _ProjectilePainter(
                    rad: rad,
                    speed: _speed,
                    gravity: _gravity,
                    progress: _anim.value,
                    accent: accent,
                    muted: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatChip('Range', '${range.toStringAsFixed(1)} m'),
            _StatChip('Max Height', '${maxH.toStringAsFixed(1)} m'),
            _StatChip('Flight Time', '${flightT.toStringAsFixed(2)} s'),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Launch Angle: ${_angleDeg.round()}°',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _angleDeg,
                  min: 10,
                  max: 85,
                  onChanged: (v) => setState(() => _angleDeg = v),
                ),
                Text('Initial Speed: ${_speed.round()} m/s',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _speed,
                  min: 10,
                  max: 50,
                  onChanged: (v) => setState(() => _speed = v),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Earth (9.81)'),
                      selected: (_gravity - 9.81).abs() < 0.1,
                      onSelected: (_) => setState(() => _gravity = 9.81),
                    ),
                    ChoiceChip(
                      label: const Text('Mars (3.71)'),
                      selected: (_gravity - 3.71).abs() < 0.1,
                      onSelected: (_) => setState(() => _gravity = 3.71),
                    ),
                    ChoiceChip(
                      label: const Text('Moon (1.62)'),
                      selected: (_gravity - 1.62).abs() < 0.1,
                      onSelected: (_) => setState(() => _gravity = 1.62),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    _anim.reset();
                    _anim.forward();
                  },
                  icon: const Icon(Icons.rocket_launch_rounded, size: 18),
                  label: const Text('Launch Projectile'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProjectilePainter extends CustomPainter {
  final double rad;
  final double speed;
  final double gravity;
  final double progress;
  final Color accent;
  final Color muted;

  const _ProjectilePainter({
    required this.rad,
    required this.speed,
    required this.gravity,
    required this.progress,
    required this.accent,
    required this.muted,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final baseY = size.height - 20;
    const startX = 20.0;
    final usableW = size.width - 40.0;
    final usableH = size.height - 42.0;

    canvas.drawLine(
      Offset(10, baseY),
      Offset(size.width - 10, baseY),
      Paint()
        ..color = muted.withAlpha(110)
        ..strokeWidth = 1.5,
    );

    final totalT = (2 * speed * math.sin(rad)) / gravity;
    final scale = math.min(usableW / 260.0, usableH / 120.0);

    final path = Path();
    const steps = 60;
    Offset ball = Offset(startX, baseY);
    for (int i = 0; i <= steps; i++) {
      final frac = i / steps;
      if (frac > progress) break;
      final t = totalT * frac;
      final x = startX + (speed * math.cos(rad) * t) * scale;
      final y = baseY -
          (speed * math.sin(rad) * t - 0.5 * gravity * t * t) * scale;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      ball = Offset(x, y);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(ball, 6.5, Paint()..color = AppColors.coral);
  }

  @override
  bool shouldRepaint(covariant _ProjectilePainter old) =>
      old.rad != rad ||
      old.speed != speed ||
      old.gravity != gravity ||
      old.progress != progress;
}

// 2. SIMPLE PENDULUM LAB
class _PendulumLab extends StatefulWidget {
  const _PendulumLab();

  @override
  State<_PendulumLab> createState() => _PendulumLabState();
}

class _PendulumLabState extends State<_PendulumLab>
    with SingleTickerProviderStateMixin {
  double _lengthM = 1.4;
  double _maxAngleDeg = 32;
  double _gravity = 9.81;
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final period = 2 * math.pi * math.sqrt(_lengthM / _gravity);
    final freq = 1.0 / period;
    final omega = 2 * math.pi / period;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: AnimatedBuilder(
              animation: _anim,
              builder: (_, __) {
                final t = _anim.value * 60.0;
                final thetaMax = _maxAngleDeg * math.pi / 180.0;
                final theta = thetaMax * math.cos(omega * t);
                final peFrac = ((1 - math.cos(theta)) /
                        math.max(0.0001, 1 - math.cos(thetaMax)))
                    .clamp(0.0, 1.0)
                    .toDouble();
                return Column(
                  children: [
                    SizedBox(
                      height: 210,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _PendulumPainter(
                          theta: theta,
                          lengthM: _lengthM,
                          accent: accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text('KE', style: TextStyle(fontSize: 11)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: 1.0 - peFrac,
                              minHeight: 6,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(accent),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text('PE', style: TextStyle(fontSize: 11)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: peFrac,
                              minHeight: 6,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.coral),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatChip('Period (T)', '${period.toStringAsFixed(2)} s'),
            _StatChip('Frequency', '${freq.toStringAsFixed(2)} Hz'),
            _StatChip('Formula', '2π√(L/g)'),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('String Length: ${_lengthM.toStringAsFixed(2)} m',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _lengthM,
                  min: 0.4,
                  max: 3.0,
                  onChanged: (v) => setState(() => _lengthM = v),
                ),
                Text('Release Angle: ${_maxAngleDeg.round()}°',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _maxAngleDeg,
                  min: 10,
                  max: 65,
                  onChanged: (v) => setState(() => _maxAngleDeg = v),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Earth'),
                      selected: (_gravity - 9.81).abs() < 0.1,
                      onSelected: (_) => setState(() => _gravity = 9.81),
                    ),
                    ChoiceChip(
                      label: const Text('Moon'),
                      selected: (_gravity - 1.62).abs() < 0.1,
                      onSelected: (_) => setState(() => _gravity = 1.62),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PendulumPainter extends CustomPainter {
  final double theta;
  final double lengthM;
  final Color accent;

  const _PendulumPainter({
    required this.theta,
    required this.lengthM,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pivot = Offset(size.width / 2, 18);
    final pxLen = (62 + lengthM * 42).clamp(62.0, size.height - 34).toDouble();
    final bob = Offset(
      pivot.dx + pxLen * math.sin(theta),
      pivot.dy + pxLen * math.cos(theta),
    );
    canvas.drawLine(
      Offset(pivot.dx - 38, pivot.dy),
      Offset(pivot.dx + 38, pivot.dy),
      Paint()
        ..color = Colors.grey
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      pivot,
      bob,
      Paint()
        ..color = accent
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(bob, 14, Paint()..color = AppColors.coral);
    canvas.drawCircle(pivot, 4.5, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _PendulumPainter old) =>
      old.theta != theta || old.lengthM != lengthM;
}

// 3. OHM'S LAW CIRCUIT LAB
class _OhmsLawLab extends StatefulWidget {
  const _OhmsLawLab();

  @override
  State<_OhmsLawLab> createState() => _OhmsLawLabState();
}

class _OhmsLawLabState extends State<_OhmsLawLab>
    with SingleTickerProviderStateMixin {
  double _voltage = 12;
  double _resistance = 40;
  late final AnimationController _flow;

  @override
  void initState() {
    super.initState();
    _flow = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentA = _voltage / _resistance;
    final powerW = _voltage * currentA;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: AnimatedBuilder(
              animation: _flow,
              builder: (_, __) => SizedBox(
                height: 200,
                child: CustomPaint(
                  painter: _CircuitPainter(
                    phase: (_flow.value * (0.8 + currentA * 18)) % 1.0,
                    currentA: currentA,
                    accent: accent,
                    muted: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatChip('Current (I)', '${(currentA * 1000).toStringAsFixed(0)} mA'),
            _StatChip('Power (P)', '${powerW.toStringAsFixed(2)} W'),
            _StatChip('Formula', 'V = I × R'),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Voltage (V): ${_voltage.toStringAsFixed(1)} V',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _voltage,
                  min: 1,
                  max: 24,
                  onChanged: (v) => setState(() => _voltage = v),
                ),
                Text('Resistance (R): ${_resistance.round()} Ω',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _resistance,
                  min: 10,
                  max: 500,
                  onChanged: (v) => setState(() => _resistance = v),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CircuitPainter extends CustomPainter {
  final double phase;
  final double currentA;
  final Color accent;
  final Color muted;

  const _CircuitPainter({
    required this.phase,
    required this.currentA,
    required this.accent,
    required this.muted,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(34, 34, size.width - 34, size.height - 34);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(18)),
      Paint()
        ..color = muted.withAlpha(110)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );

    // Animated electron dots around perimeter
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(18)));
    final metric = path.computeMetrics().first;
    final len = metric.length;
    const count = 14;
    for (int i = 0; i < count; i++) {
      final pos = ((i / count) + phase) % 1.0;
      final t = metric.getTangentForOffset(pos * len);
      if (t != null) {
        canvas.drawCircle(t.position, 4.0, Paint()..color = accent);
      }
    }

    // Glowing load bulb at top center
    final bulbCenter = Offset(size.width / 2, rect.top);
    final glowR = (16 + currentA * 18).clamp(16.0, 42.0).toDouble();
    canvas.drawCircle(
      bulbCenter,
      glowR,
      Paint()
        ..color = AppColors.amber
            .withAlpha((45 + currentA * 120).round().clamp(30, 190)),
    );
    canvas.drawCircle(bulbCenter, 13, Paint()..color = AppColors.amber);

    // Battery bar at left center
    final bat = Offset(rect.left, size.height / 2);
    canvas.drawRect(
      Rect.fromCenter(center: bat, width: 16, height: 34),
      Paint()..color = AppColors.coral,
    );
  }

  @override
  bool shouldRepaint(covariant _CircuitPainter old) =>
      old.phase != phase || old.currentA != currentA;
}

// 4. UNIT CIRCLE & TRIG VISUALIZER
class _UnitCircleLab extends StatefulWidget {
  const _UnitCircleLab();

  @override
  State<_UnitCircleLab> createState() => _UnitCircleLabState();
}

class _UnitCircleLabState extends State<_UnitCircleLab> {
  double _deg = 35;

  @override
  Widget build(BuildContext context) {
    final rad = _deg * math.pi / 180.0;
    final sinV = math.sin(rad);
    final cosV = math.cos(rad);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: GestureDetector(
              onPanUpdate: (d) {
                final box = context.findRenderObject() as RenderBox?;
                if (box == null) return;
                final center = Offset(box.size.width / 2, 120);
                final angle = math.atan2(
                  -(d.localPosition.dy - center.dy),
                  d.localPosition.dx - center.dx,
                );
                var deg = angle * 180.0 / math.pi;
                if (deg < 0) deg += 360.0;
                setState(() => _deg = deg.clamp(0.0, 360.0).toDouble());
              },
              child: SizedBox(
                height: 240,
                child: CustomPaint(
                  painter: _UnitCirclePainter(
                    rad: rad,
                    accent: accent,
                    muted: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatChip('sin(θ)', sinV.toStringAsFixed(3)),
            _StatChip('cos(θ)', cosV.toStringAsFixed(3)),
            _StatChip('Radians', '${(rad / math.pi).toStringAsFixed(2)}π'),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Angle θ: ${_deg.round()}°',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _deg,
                  min: 0,
                  max: 360,
                  onChanged: (v) => setState(() => _deg = v),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _UnitCirclePainter extends CustomPainter {
  final double rad;
  final Color accent;
  final Color muted;

  const _UnitCirclePainter({
    required this.rad,
    required this.accent,
    required this.muted,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * 0.38;

    // Axes
    final axis = Paint()
      ..color = muted.withAlpha(90)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(c.dx - r - 18, c.dy), Offset(c.dx + r + 18, c.dy), axis);
    canvas.drawLine(Offset(c.dx, c.dy - r - 18), Offset(c.dx, c.dy + r + 18), axis);

    // Circle
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = muted.withAlpha(110)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final pt = Offset(c.dx + math.cos(rad) * r, c.dy - math.sin(rad) * r);
    // cos leg
    canvas.drawLine(
      c,
      Offset(pt.dx, c.dy),
      Paint()
        ..color = AppColors.amber
        ..strokeWidth = 3.2,
    );
    // sin leg
    canvas.drawLine(
      Offset(pt.dx, c.dy),
      pt,
      Paint()
        ..color = AppColors.coral
        ..strokeWidth = 3.2,
    );
    // hypotenuse
    canvas.drawLine(
      c,
      pt,
      Paint()
        ..color = accent
        ..strokeWidth = 2.6,
    );
    canvas.drawCircle(pt, 7, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _UnitCirclePainter old) => old.rad != rad;
}

// 5. QUADRATIC GRAPH EXPLORER
class _QuadraticLab extends StatefulWidget {
  const _QuadraticLab();

  @override
  State<_QuadraticLab> createState() => _QuadraticLabState();
}

class _QuadraticLabState extends State<_QuadraticLab> {
  double _a = 1;
  double _b = -2;
  double _c = -3;

  @override
  Widget build(BuildContext context) {
    final disc = _b * _b - 4 * _a * _c;
    final vx = _a.abs() < 0.05 ? 0.0 : -_b / (2 * _a);
    final vy = _a * vx * vx + _b * vx + _c;
    final rootsText = _a.abs() < 0.05
        ? 'Linear'
        : disc < 0
            ? 'Complex'
            : disc == 0
                ? vx.toStringAsFixed(1)
                : '${((- _b + math.sqrt(disc)) / (2 * _a)).toStringAsFixed(1)}, ${((- _b - math.sqrt(disc)) / (2 * _a)).toStringAsFixed(1)}';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Text(
                  'y = ${_a.toStringAsFixed(1)}x² + (${_b.toStringAsFixed(1)})x + (${_c.toStringAsFixed(1)})',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: accent,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 210,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _QuadraticPainter(
                      a: _a,
                      b: _b,
                      c: _c,
                      accent: accent,
                      muted: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatChip('Vertex', '(${vx.toStringAsFixed(1)}, ${vy.toStringAsFixed(1)})'),
            _StatChip('Disc (Δ)', disc.toStringAsFixed(1)),
            _StatChip('Roots', rootsText),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('a = ${_a.toStringAsFixed(1)}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _a,
                  min: -3,
                  max: 3,
                  onChanged: (v) => setState(() => _a = v),
                ),
                Text('b = ${_b.toStringAsFixed(1)}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _b,
                  min: -6,
                  max: 6,
                  onChanged: (v) => setState(() => _b = v),
                ),
                Text('c = ${_c.toStringAsFixed(1)}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Slider(
                  value: _c,
                  min: -6,
                  max: 6,
                  onChanged: (v) => setState(() => _c = v),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuadraticPainter extends CustomPainter {
  final double a;
  final double b;
  final double c;
  final Color accent;
  final Color muted;

  const _QuadraticPainter({
    required this.a,
    required this.b,
    required this.c,
    required this.accent,
    required this.muted,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final sx = size.width / 14.0;
    final sy = size.height / 14.0;

    final axis = Paint()
      ..color = muted.withAlpha(110)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), axis);
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), axis);

    final path = Path();
    bool started = false;
    for (double x = -7.0; x <= 7.0; x += 0.12) {
      final y = a * x * x + b * x + c;
      final px = cx + x * sx;
      final py = cy - y * sy;
      if (py >= -40 && py <= size.height + 40) {
        if (!started) {
          path.moveTo(px, py);
          started = true;
        } else {
          path.lineTo(px, py);
        }
      } else {
        started = false;
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    if (a.abs() >= 0.05) {
      final vx = -b / (2 * a);
      final vy = a * vx * vx + b * vx + c;
      canvas.drawCircle(
        Offset(cx + vx * sx, cy - vy * sy),
        5.5,
        Paint()..color = AppColors.coral,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _QuadraticPainter old) =>
      old.a != a || old.b != b || old.c != c;
}
