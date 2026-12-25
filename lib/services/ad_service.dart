import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/main.dart';

class AdService {
  AdService._();

  static InterstitialAd? _interstitial;
  static RewardedAd? _rewarded;
  static bool _loadingInterstitial = false;
  static bool _loadingRewarded = false;
  static DateTime? _lastInterstitialShown;

  static void warmUp() {
    if (!adsReadyNotifier.value) {
      adsReadyNotifier.addListener(_onReady);
      return;
    }
    _preloadInterstitial();
    _preloadRewarded();
  }

  static void _onReady() {
    if (!adsReadyNotifier.value) return;
    _preloadInterstitial();
    _preloadRewarded();
  }

  static void _preloadInterstitial() {
    if (!adsReadyNotifier.value || _loadingInterstitial || _interstitial != null) {
      return;
    }
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AppConstants.androidInterstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          _loadingInterstitial = false;
        },
        onAdFailedToLoad: (_) {
          _interstitial = null;
          _loadingInterstitial = false;
        },
      ),
    );
  }

  static void _preloadRewarded() {
    if (!adsReadyNotifier.value || _loadingRewarded || _rewarded != null) {
      return;
    }
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: AppConstants.androidRewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          _loadingRewarded = false;
        },
        onAdFailedToLoad: (_) {
          _rewarded = null;
          _loadingRewarded = false;
        },
      ),
    );
  }

  static bool get hasRewardedReady => _rewarded != null;

  /// Shows an interstitial on entering IDNFLS with a 45-second cooldown to protect UX & ad health.
  static void showInterstitialIfReady() {
    final now = DateTime.now();
    if (_lastInterstitialShown != null &&
        now.difference(_lastInterstitialShown!).inSeconds < 45) {
      return;
    }
    final ad = _interstitial;
    if (ad == null) {
      _preloadInterstitial();
      return;
    }
    _interstitial = null;
    _lastInterstitialShown = now;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _preloadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _preloadInterstitial();
      },
    );
    ad.show();
  }

  /// Shows a Rewarded Video Ad before Emergency Stop QR unlock.
  static void showRewardedAd({
    required VoidCallback onRewardEarned,
    required VoidCallback onUnavailable,
  }) {
    final ad = _rewarded;
    if (ad == null) {
      _preloadRewarded();
      onUnavailable();
      return;
    }
    _rewarded = null;
    bool earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _preloadRewarded();
        if (!earned) onUnavailable();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _preloadRewarded();
        onUnavailable();
      },
    );
    ad.show(
      onUserEarnedReward: (_, __) {
        earned = true;
        onRewardEarned();
      },
    );
  }
}
