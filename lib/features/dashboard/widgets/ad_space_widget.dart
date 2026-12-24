import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/main.dart';

/// Permanent sponsored Google AdMob 320x50 BannerAd slot (no hide toggle in settings).
class AdSpaceWidget extends StatefulWidget {
  const AdSpaceWidget({super.key});

  @override
  State<AdSpaceWidget> createState() => _AdSpaceWidgetState();
}

class _AdSpaceWidgetState extends State<AdSpaceWidget> {
  BannerAd? _banner;
  bool _loaded = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    adsReadyNotifier.addListener(_tryLoad);
    _tryLoad();
  }

  void _tryLoad() {
    if (!adsReadyNotifier.value || _loading || _banner != null || !mounted) {
      return;
    }
    _loading = true;
    final ad = BannerAd(
      adUnitId: AppConstants.androidBannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          if (!mounted) {
            loadedAd.dispose();
            return;
          }
          setState(() {
            _banner = loadedAd as BannerAd;
            _loaded = true;
            _loading = false;
          });
        },
        onAdFailedToLoad: (failedAd, _) {
          failedAd.dispose();
          if (mounted) {
            setState(() {
              _banner = null;
              _loaded = false;
              _loading = false;
            });
          }
        },
      ),
    );
    ad.load();
  }

  @override
  void dispose() {
    adsReadyNotifier.removeListener(_tryLoad);
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _banner == null) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: border.withAlpha(110),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  'Sponsored',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: muted,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'AdMob Banner',
                style: TextStyle(fontSize: 9.5, color: muted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: _banner!.size.width.toDouble(),
            height: _banner!.size.height.toDouble(),
            child: AdWidget(ad: _banner!),
          ),
        ],
      ),
    );
  }
}
