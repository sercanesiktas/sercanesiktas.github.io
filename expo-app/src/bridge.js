// Oyun (WebView) ile uygulama arasindaki kopru. Oyun sayfasi yuklenmeden once calistirilir.
// Oyundaki beklenen arayuz: window.PrizmaAds.rewarded(cb) / .interstitial()
export const bridgeScript = enabled => `
(function(){
  var cbs = {}, n = 0;
  function post(o){ window.ReactNativeWebView.postMessage(JSON.stringify(o)); }
  window.PRIZMA_NATIVE = true;
  window.__prizmaAd = function(id, ok){ var f = cbs[id]; delete cbs[id]; if (f) f(!!ok); };
  ${enabled ? `window.PrizmaAds = {
    rewarded: function(f){ var id = ++n; cbs[id] = f; post({ t: 'rewarded', id: id }); },
    interstitial: function(){ post({ t: 'interstitial' }); }
  };` : ''}
})();
true;`;
