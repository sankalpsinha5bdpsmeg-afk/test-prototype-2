import 'package:flutter/material.dart';
import 'package:riodart/widgets/riodart_logo.dart';

class RiodartLoadingView extends StatelessWidget {
  const RiodartLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wordmarkColor = isDark
        ? Colors.white.withAlpha(230)
        : const Color(0xFF0E1B24).withAlpha(230);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RiodartLogo(size: 86),
                  SizedBox(height: 16),
                  Text(
                    'Riodart',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.9,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  wordmarkColor,
                  BlendMode.srcIn,
                ),
                child: Image.asset(
                  'assets/images/1798274768340.png',
                  height: 20,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
