/* PRİZMA reklam katmanı
   provider: 'none'    -> gerçek reklam yok; ödüllü butonlar kısa geri sayımla ödül verir
             'adsense' -> Google H5 Games Ads (adBreak). Onaylı AdSense hesabı + kendi alan adı gerekir.
   Reklam açmak için: provider'ı 'adsense' yap, adsenseClient'a 'ca-pub-XXXXXXXXXXXXXXXX' yaz, testteyken testMode:true bırak. */
(function(){
  const CFG = { provider: 'none', adsenseClient: '', testMode: true, interstitialEvery: 3 };
  window.PRIZMA_ADS_CFG = CFG;
  if (CFG.provider !== 'adsense' || !CFG.adsenseClient) return;
  const s = document.createElement('script'); s.async = true; s.crossOrigin = 'anonymous';
  s.src = 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=' + CFG.adsenseClient;
  if (CFG.testMode) s.setAttribute('data-adbreak-test', 'on');
  document.head.appendChild(s);
  window.adsbygoogle = window.adsbygoogle || [];
  const push = o => window.adsbygoogle.push(o);
  window.adBreak = o => push(o); window.adConfig = o => push(o);
  window.adConfig({ preloadAdBreaks: 'on', sound: 'on' });
  window.PrizmaAds = {
    rewarded(cb){ let viewed = false, called = false; const fin = v => { if (!called){ called = true; cb(v); } };
      window.adBreak({ type: 'reward', name: 'prizma-reward', beforeReward: show => show(), adViewed: () => { viewed = true; }, adDismissed: () => fin(false), adBreakDone: () => fin(viewed) }); },
    interstitial(){ window.adBreak({ type: 'next', name: 'prizma-next' }); }
  };
})();

/* ---- Satın alma (Reklamsız) ----
   Gerçek ödeme için bir sağlayıcı bağla: window.PrizmaPay = { buy(id, cb){ ... cb(true/false) } }
   (Google Play Faturalandırma / Stripe / iyzico). Ödeme doğrulanmadan PrizmaGrantNoAds() çağırma. */
