import { Platform } from 'react-native';
// Reklam modulu Expo Go'da yok (sadece EAS/dev build'de var) — yoksa uygulama calisir, reklam kapali kalir.
let G = null;
try { G = require('react-native-google-mobile-ads'); } catch (e) {}
const mobileAds = G && G.default, RewardedAd = G && G.RewardedAd, InterstitialAd = G && G.InterstitialAd, AdEventType = G && G.AdEventType, RewardedAdEventType = G && G.RewardedAdEventType, TestIds = G && G.TestIds;
const cfg = require('../ads.config');
export const adsAvailable = !!(G && cfg.enabled && mobileAds);

const ids = () => {
  const p = Platform.OS === 'ios' ? cfg.ios : cfg.android;
  return cfg.useTestAds ? { rewarded: TestIds.REWARDED, interstitial: TestIds.INTERSTITIAL } : p;
};

let ready = false;
export function initAds() {
  if (!adsAvailable || ready) return Promise.resolve();
  ready = true;
  return mobileAds().initialize().catch(() => {});
}

// Odullu reklam: cb(true) = izlendi/odul hak edildi, cb(false) = olmadi
export function showRewarded(cb) {
  if (!adsAvailable) return cb(false);
  let done = false, earned = false;
  const fin = v => { if (!done) { done = true; cb(v); } };
  try {
    const ad = RewardedAd.createForAdRequest(ids().rewarded, { requestNonPersonalizedAdsOnly: true });
    const off = [];
    off.push(ad.addAdEventListener(RewardedAdEventType.LOADED, () => ad.show().catch(() => fin(false))));
    off.push(ad.addAdEventListener(RewardedAdEventType.EARNED_REWARD, () => { earned = true; }));
    off.push(ad.addAdEventListener(AdEventType.CLOSED, () => { off.forEach(f => f()); fin(earned); }));
    off.push(ad.addAdEventListener(AdEventType.ERROR, () => { off.forEach(f => f()); fin(false); }));
    ad.load();
    setTimeout(() => fin(false), 20000); // yuklenmezse oyunu bekletme
  } catch (e) { fin(false); }
}

export function showInterstitial() {
  if (!adsAvailable) return;
  try {
    const ad = InterstitialAd.createForAdRequest(ids().interstitial, { requestNonPersonalizedAdsOnly: true });
    const off = [];
    off.push(ad.addAdEventListener(AdEventType.LOADED, () => ad.show().catch(() => {})));
    off.push(ad.addAdEventListener(AdEventType.CLOSED, () => off.forEach(f => f())));
    off.push(ad.addAdEventListener(AdEventType.ERROR, () => off.forEach(f => f())));
    ad.load();
  } catch (e) {}
}
