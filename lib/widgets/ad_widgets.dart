import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/main.dart';

/// Unclipped Google AdMob 320x50 BannerAd slot.
class RiodartBannerAd extends StatefulWidget {
  const RiodartBannerAd({super.key});

  @override
  State<RiodartBannerAd> createState() => _RiodartBannerAdState();
}

class _RiodartBannerAdState extends State<RiodartBannerAd> {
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
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Sponsored',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: muted,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: SizedBox(
              width: _banner!.size.width.toDouble(),
              height: _banner!.size.height.toDouble(),
              child: AdWidget(ad: _banner!),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom-factory NativeAd backed by native Android RiodartNativeAdFactory.
/// Keeps every advertiser asset strictly inside NativeAdView bounds across
/// phones, foldables, and wide landscape tablets.
class RiodartNativeAd extends StatefulWidget {
  final TemplateType templateType;

  const RiodartNativeAd({
    super.key,
    this.templateType = TemplateType.medium,
  });

  @override
  State<RiodartNativeAd> createState() => _RiodartNativeAdState();
}

class _RiodartNativeAdState extends State<RiodartNativeAd> {
  static const String _factoryId = 'riodart_native_ad';

  NativeAd? _native;
  bool _loaded = false;
  bool _loading = false;
  bool? _builtForDark;

  @override
  void initState() {
    super.initState();
    adsReadyNotifier.addListener(_tryLoad);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_builtForDark != null && _builtForDark != isDark) {
      _native?.dispose();
      _native = null;
      _loaded = false;
      _loading = false;
    }
    _builtForDark = isDark;
    _tryLoad();
  }

  void _tryLoad() {
    if (!adsReadyNotifier.value || _loading || _native != null || !mounted) {
      return;
    }
    final isDark = _builtForDark ?? true;
    final isMedium = widget.templateType == TemplateType.medium;

    _loading = true;
    final ad = NativeAd(
      adUnitId: AppConstants.androidNativeAdUnitId,
      factoryId: _factoryId,
      customOptions: <String, Object>{
        'isDark': isDark,
        'variant': isMedium ? 'medium' : 'small',
      },
      request: const AdRequest(),
      nativeAdOptions: NativeAdOptions(
        adChoicesPlacement: AdChoicesPlacement.topRightCorner,
        mediaAspectRatio: MediaAspectRatio.landscape,
      ),
      listener: NativeAdListener(
        onAdLoaded: (loadedAd) {
          if (!mounted) {
            loadedAd.dispose();
            return;
          }
          setState(() {
            _native = loadedAd as NativeAd;
            _loaded = true;
            _loading = false;
          });
        },
        onAdFailedToLoad: (failedAd, _) {
          failedAd.dispose();
          if (mounted) {
            setState(() {
              _native = null;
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
    _native?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _native == null) return const SizedBox.shrink();
    final isMedium = widget.templateType == TemplateType.medium;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxW =
            constraints.hasBoundedWidth ? constraints.maxWidth : 400.0;
        final double targetW =
            isMedium ? math.min(maxW, 400.0) : math.min(maxW, 520.0);
        final double targetH = isMedium ? 368.0 : 120.0;
        if (targetW < 280.0) return const SizedBox.shrink();

        return Center(
          child: SizedBox(
            width: targetW,
            height: targetH,
            child: AdWidget(ad: _native!),
          ),
        );
      },
    );
  }
}
