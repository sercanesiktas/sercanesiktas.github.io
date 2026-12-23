// Oyun (WebView) ile uygulama arasindaki kopru. Oyun sayfasi yuklenmeden once calistirilir.
// Oyundaki beklenen arayuz: window.PrizmaAds.rewarded(cb) / .interstitial()
export const bridgeScript = enabled => `
(function(){
  var cbs = {}, n = 0;
  function post(o){ window.ReactNativeWebView.postMessage(JSON.stringify(o)); }
  window.PRIZMA_NATIVE = true;
  window.__errs = [];
  window.addEventListener('error', function(e){ window.__errs.push((e.message||'err')+' @'+(e.filename||'').split('/').pop()+':'+(e.lineno||0)); });
  window.addEventListener('unhandledrejection', function(e){ window.__errs.push('promise: '+(e.reason&&e.reason.message||e.reason)); });
  window.__prizmaAd = function(id, ok){ var f = cbs[id]; delete cbs[id]; if (f) f(!!ok); };
  window.PrizmaNotif = { sync: function(on, claimed, ask, f){ var id = ++n; cbs[id] = f; post({ t: 'notif', id: id, on: !!on, claimed: !!claimed, ask: !!ask }); } };
  window.PrizmaHaptic = function(k){ post({ t: 'haptic', k: k }); };
  ${enabled ? `window.PrizmaAds = {
    rewarded: function(f){ var id = ++n; cbs[id] = f; post({ t: 'rewarded', id: id }); },
    interstitial: function(){ post({ t: 'interstitial' }); }
  };` : ''}
})();
true;`;
