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
          onAdFailedToLoad: (ad, _) {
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
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 2, bottom: 8),
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        decoration: BoxDecoration(
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 0.8,
          ),
        ),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
