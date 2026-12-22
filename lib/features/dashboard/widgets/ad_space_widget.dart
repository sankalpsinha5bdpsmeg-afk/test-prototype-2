import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/main.dart' show adsReadyNotifier;

/// Google AdMob banner clearly separated from app content.
/// Collapses gracefully without breaking the layout if an ad fails to load.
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
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBg : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withAlpha(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Sponsored • Google AdMob',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: _bannerAd!.size.width.toDouble(),
            height: _bannerAd!.size.height.toDouble(),
            child: AdWidget(ad: _bannerAd!),
          ),
        ],
      ),
    );
  }
}
