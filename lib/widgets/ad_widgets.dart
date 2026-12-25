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

/// Unclipped AdMob NativeAd template card sized inside Google's recommended bounds:
/// - Medium template: 372dp height (recommended 320–400dp)
/// - Small template: 112dp height (recommended 90–120dp)
/// Zero ClipRRect wrapping so AdChoices and attribution badges are never clipped.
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
    final bg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final ctaBg = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final ctaText = isDark ? const Color(0xFF0A1B16) : Colors.white;

    _loading = true;
    final ad = NativeAd(
      adUnitId: AppConstants.androidNativeAdUnitId,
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
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: widget.templateType,
        mainBackgroundColor: bg,
        cornerRadius: 12.0,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: ctaText,
          backgroundColor: ctaBg,
          style: NativeTemplateFontStyle.bold,
          size: 13.5,
        ),
        primaryTextStyle: NativeTemplateTextStyle(
          textColor: primaryText,
          style: NativeTemplateFontStyle.bold,
          size: 14.5,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: secondaryText,
          style: NativeTemplateFontStyle.normal,
          size: 12.0,
        ),
        tertiaryTextStyle: NativeTemplateTextStyle(
          textColor: secondaryText,
          style: NativeTemplateFontStyle.normal,
          size: 11.0,
        ),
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
    return SizedBox(
      width: double.infinity,
      height: isMedium ? 372 : 112,
      child: AdWidget(ad: _native!),
    );
  }
}
