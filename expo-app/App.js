import React, { useEffect, useRef, useState } from 'react';
import { Animated, BackHandler, Easing, Image, Platform, StatusBar, StyleSheet, Text, View, useWindowDimensions } from 'react-native';
import { WebView } from 'react-native-webview';
import { Asset } from 'expo-asset';
import * as FS from 'expo-file-system/legacy';
import { activateKeepAwakeAsync } from 'expo-keep-awake';
import * as SplashScreen from 'expo-splash-screen';
import { GAME_FILES, GAME_VERSION } from './gameFiles';
import { initAds, showRewarded, showInterstitial, adsAvailable } from './src/ads';
import { syncReminders } from './src/notify';
import * as Haptics from 'expo-haptics';
import { bridgeScript } from './src/bridge';

SplashScreen.preventAutoHideAsync().catch(() => {});
const DIR = FS.documentDirectory + 'prizma-game/';

// Oyun dosyalarini uygulama icinden cihaz klasorune acar (sadece ilk acilista / guncellemede)
async function prepare(onProg) {
  const stamp = DIR + '.v';
  let cur = '';
  try { cur = await FS.readAsStringAsync(stamp); } catch (e) {}
  if (cur === GAME_VERSION) return;
  await FS.deleteAsync(DIR, { idempotent: true });
  await FS.makeDirectoryAsync(DIR, { intermediates: true });
  let i = 0;
  for (const [name, mod] of GAME_FILES) {
    onProg && onProg(++i / GAME_FILES.length);
    const a = Asset.fromModule(mod);
    await a.downloadAsync();
    const to = DIR + name;
    const dir = to.slice(0, to.lastIndexOf('/') + 1);
    if (dir !== DIR) await FS.makeDirectoryAsync(dir, { intermediates: true });
    await FS.copyAsync({ from: a.localUri || a.uri, to });
  }
  await FS.writeAsStringAsync(stamp, GAME_VERSION);
}

export default function App() {
  const [ready, setReady] = useState(false);
  const [err, setErr] = useState('');
  const web = useRef(null);
  const [prog, setProg] = useState(0);
  const [loaded, setLoaded] = useState(false);
  const [gone, setGone] = useState(false);
  const [diag, setDiag] = useState('');
  const [stat, setStat] = useState('');
  const [lay, setLay] = useState('');
  const win = useWindowDimensions();
  const fade = useRef(new Animated.Value(1)).current;
  const pulse = useRef(new Animated.Value(0)).current;
  const logoS = useRef(new Animated.Value(0.526)).current;
  const txtA = useRef(new Animated.Value(0)).current;
  const t0 = useRef(Date.now()).current;
  useEffect(() => {
    // logo yerel acilis ekranindaki yerinde (tam orta) baslar, yerinde buyur; yazilar altindan belirir
    Animated.parallel([
      Animated.timing(logoS, { toValue: 1, duration: 800, easing: Easing.out(Easing.cubic), useNativeDriver: true }),
      Animated.timing(txtA, { toValue: 1, duration: 600, delay: 250, useNativeDriver: true }),
    ]).start();
    Animated.loop(Animated.sequence([
      Animated.timing(pulse, { toValue: 1, duration: 1400, easing: Easing.inOut(Easing.quad), useNativeDriver: true }),
      Animated.timing(pulse, { toValue: 0, duration: 1400, easing: Easing.inOut(Easing.quad), useNativeDriver: true }),
    ])).start();
  }, []);
  useEffect(() => { const id = setTimeout(() => setDiag(d => d || 'Oyun sayfası 10 sn içinde yüklenmedi'), 10000); return () => clearTimeout(id); }, []);
  useEffect(() => { const id = setTimeout(() => setLoaded(true), 12000); return () => clearTimeout(id); }, []);
  // Oyun yuklendikten sonra en az 1.8 sn marka ekrani, sonra yumusak gecis
  useEffect(() => {
    if (!loaded) return;
    const wait = 1000;   // yerel gorsel kalktiktan sonra yumusak gecis (en erken ~700ms sonra kalkar)
    const id = setTimeout(() => Animated.timing(fade, { toValue: 0, duration: 600, useNativeDriver: true }).start(() => setGone(true)), wait);
    return () => clearTimeout(id);
  }, [loaded]);

  useEffect(() => {
    activateKeepAwakeAsync().catch(() => {});
    initAds();
    prepare(setProg).then(() => setReady(true)).catch(e => setErr(String(e && e.message || e)));
  }, []);
  useEffect(() => { const id = setTimeout(() => SplashScreen.hideAsync().catch(() => {}), 7000); return () => clearTimeout(id); }, []);   // yedek: oyun 'hazir' demezse yine de kapat
  // Yerel acilis gorselini ancak (1) bizim ayni gorsel ekranda CIZILDIKTEN ve (2) oyun 'hazir' dedikten sonra kaldir.
  const gate = useRef({ img: 0, ready: false, done: false }).current;
  const tryHide = () => {
    if (gate.done || !gate.ready || !gate.img) return;
    const wait = Math.max(0, gate.img + 700 - Date.now());     // gorselin decode+ilk cizimi icin pay
    gate.done = true; setTimeout(() => SplashScreen.hideAsync().catch(() => {}), wait);
  };
  const hideNative = () => { gate.ready = true; tryHide(); };

  useEffect(() => {
    if (Platform.OS !== 'android') return;
    const h = BackHandler.addEventListener('hardwareBackPress', () => {
      web.current && web.current.injectJavaScript("var b=document.getElementById('pausebtn');if(b)b.click();true;");
      return true;
    });
    return () => h.remove();
  }, []);

  const reply = (id, ok) => web.current && web.current.injectJavaScript(`window.__prizmaAd&&window.__prizmaAd(${id},${ok ? 'true' : 'false'});true;`);
  const onMessage = e => {
    let m; try { m = JSON.parse(e.nativeEvent.data); } catch (x) { return; }
    if (m.t === 'ready') { setLoaded(true); hideNative(); }
    else if (m.t === 'st') { setStat('sayfa ' + m.w + 'x' + m.h + ' · kare ' + m.fr + (m.errs && m.errs.length ? ' · HATA: ' + m.errs.join(' | ') : '')); }
    else if (m.t === 'err') setDiag('JS: ' + m.msg);
    else if (m.t === 'rewarded') showRewarded(ok => reply(m.id, ok));
    else if (m.t === 'interstitial') showInterstitial();
    else if (m.t === 'notif') syncReminders(!!m.on, !!m.claimed, !!m.ask).then(ok => reply(m.id, ok));
    else if (m.t === 'haptic') { try { m.k === 'h' ? Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Heavy) : m.k === 'm' ? Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium) : Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light); } catch (x) {} }
  };

  const intro = !gone && (
    <Animated.View pointerEvents="none" style={[s.intro, { opacity: fade }]}>
      <Image source={require('./assets/splash-full.png')} style={{ position: 'absolute', top: 0, left: 0, width: win.width, height: win.height }} resizeMode="cover" fadeDuration={0} onLoad={() => { gate.img = Date.now(); tryHide(); }} />
      {(err || diag) ? (
        <View style={{ position: 'absolute', left: 16, right: 16, bottom: 60, alignItems: 'center' }}>
          <Text style={s.err}>{err ? 'Oyun açılamadı: ' + err : diag}</Text>
        </View>
      ) : null}
    </Animated.View>
  );
  return (
    <View style={s.root}>
      <StatusBar hidden />
      {ready && (
        <WebView
          ref={web}
          source={{ uri: DIR + 'index.html' }}
          originWhitelist={['*']}
          style={{ position: 'absolute', top: 0, left: 0, width: win.width, height: win.height, backgroundColor: '#161a66' }}
          onLayout={e => setLay(Math.round(e.nativeEvent.layout.width) + 'x' + Math.round(e.nativeEvent.layout.height))}
          javaScriptEnabled
          domStorageEnabled
          allowFileAccess
          allowFileAccessFromFileURLs
          allowUniversalAccessFromFileURLs
          allowingReadAccessToURL={DIR}
          mediaPlaybackRequiresUserAction={false}
          allowsInlineMediaPlayback
          bounces={false}
          overScrollMode="never"
          scrollEnabled={false}
          showsVerticalScrollIndicator={false}
          contentInsetAdjustmentBehavior="never"
          setSupportMultipleWindows={false}
          injectedJavaScriptBeforeContentLoaded={bridgeScript(adsAvailable)}
          injectedJavaScript={LOADED_JS}
          onError={e => setDiag('WebView: ' + (e.nativeEvent.description || e.nativeEvent.code))}
          onHttpError={e => setDiag('HTTP ' + e.nativeEvent.statusCode)}
          onMessage={onMessage}
        />
      )}
      {intro}
    </View>
  );
}
const LOADED_JS = `(function(){var go=function(){try{window.ReactNativeWebView.postMessage(JSON.stringify({t:'st',fr:window.__fr||0,w:innerWidth,h:innerHeight,errs:window.__errs||[]}))}catch(e){}};go();setInterval(go,400);})();true;`;
const s = StyleSheet.create({ intro: { ...StyleSheet.absoluteFillObject, backgroundColor: '#161a66' }, logo: { width: 220, height: 220 }, title: { color: '#fff', fontSize: 44, fontWeight: '900', letterSpacing: 4, marginTop: 8 }, sub: { color: '#ffd24a', fontSize: 16, fontWeight: '700', marginTop: 8 }, bar: { width: 200, height: 8, borderRadius: 4, backgroundColor: 'rgba(255,255,255,.15)', marginTop: 36, overflow: 'hidden' }, barIn: { height: 8, borderRadius: 4, backgroundColor: '#ffd24a' }, stat: { color: 'rgba(255,255,255,.55)', fontSize: 11, marginTop: 14, textAlign: 'center', paddingHorizontal: 20 }, err: { color: '#ff9a9a', textAlign: 'center', paddingHorizontal: 28, marginTop: 24, fontSize: 12 }, root: { flex: 1, backgroundColor: '#161a66' }, c: { flex: 1, backgroundColor: '#0b0830', alignItems: 'center', justifyContent: 'center' }, w: { flex: 1, alignSelf: 'stretch', backgroundColor: '#0b0830' }, t: { color: '#fff', textAlign: 'center', padding: 24 } });
