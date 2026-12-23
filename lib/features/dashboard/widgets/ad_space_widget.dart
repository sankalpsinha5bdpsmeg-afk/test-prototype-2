import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/main.dart' show adsReadyNotifier;

class AdSpaceWidget extends StatefulWidget {
  const AdSpaceWidget({super.key});

  @override
  State<AdSpaceWidget> createState() => _AdSpaceWidgetState();
}

class _AdSpaceWidgetState extends State<AdSpaceWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _loadFailed = false;
  bool _requested = false;

  @override
  void initState() {
    super.initState();
    if (adsReadyNotifier.value) {
      _loadBanner();
    } else {
      adsReadyNotifier.addListener(_onAdsReady);
    }
  }

  void _onAdsReady() {
    if (adsReadyNotifier.value && !_requested) {
      _loadBanner();
    }
  }

  void _loadBanner() {
    _requested = true;
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      _loadFailed = true;
      return;
    }

    try {
      final ad = BannerAd(
        adUnitId: AppConstants.androidBannerTestAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (mounted) {
              setState(() {
                _bannerAd = ad as BannerAd;
                _isLoaded = true;
              });
            }
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            if (mounted) {
              setState(() => _loadFailed = true);
            }
          },
        ),
      );
      ad.load();
    } catch (_) {
      if (mounted) {
        setState(() => _loadFailed = true);
      }
    }
  }

  @override
  void dispose() {
    adsReadyNotifier.removeListener(_onAdsReady);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadFailed || !_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(top: 2, bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF11222D) : AppColors.lightCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withAlpha(14),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : Colors.black).withAlpha(16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'AD',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Sponsored',
                style: TextStyle(
                  fontSize: 10.5,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
