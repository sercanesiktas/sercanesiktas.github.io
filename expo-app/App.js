import React, { useEffect, useRef, useState } from 'react';
import { BackHandler, Platform, StatusBar, StyleSheet, Text, View } from 'react-native';
import { WebView } from 'react-native-webview';
import { Asset } from 'expo-asset';
import * as FS from 'expo-file-system/legacy';
import { activateKeepAwakeAsync } from 'expo-keep-awake';
import * as SplashScreen from 'expo-splash-screen';
import { GAME_FILES, GAME_VERSION } from './gameFiles';
import { initAds, showRewarded, showInterstitial, adsAvailable } from './src/ads';
import { bridgeScript } from './src/bridge';

SplashScreen.preventAutoHideAsync().catch(() => {});
const DIR = FS.documentDirectory + 'prizma-game/';

// Oyun dosyalarini uygulama icinden cihaz klasorune acar (sadece ilk acilista / guncellemede)
async function prepare() {
  const stamp = DIR + '.v';
  let cur = '';
  try { cur = await FS.readAsStringAsync(stamp); } catch (e) {}
  if (cur === GAME_VERSION) return;
  await FS.deleteAsync(DIR, { idempotent: true });
  await FS.makeDirectoryAsync(DIR, { intermediates: true });
  for (const [name, mod] of GAME_FILES) {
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

  useEffect(() => {
    activateKeepAwakeAsync().catch(() => {});
    initAds();
    prepare().then(() => setReady(true)).catch(e => setErr(String(e && e.message || e)));
  }, []);
  useEffect(() => { if (ready || err) SplashScreen.hideAsync().catch(() => {}); }, [ready, err]);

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
    if (m.t === 'rewarded') showRewarded(ok => reply(m.id, ok));
    else if (m.t === 'interstitial') showInterstitial();
  };

  if (err) return <View style={s.c}><Text style={s.t}>Oyun açılamadı{'\n'}{err}</Text></View>;
  if (!ready) return <View style={s.c} />;
  return (
    <View style={s.c}>
      <StatusBar hidden />
      <WebView
        ref={web}
        source={{ uri: DIR + 'index.html' }}
        originWhitelist={['*']}
        style={s.w}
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
        onMessage={onMessage}
      />
    </View>
  );
}
const s = StyleSheet.create({ c: { flex: 1, backgroundColor: '#0b0830', alignItems: 'center', justifyContent: 'center' }, w: { flex: 1, alignSelf: 'stretch', backgroundColor: '#0b0830' }, t: { color: '#fff', textAlign: 'center', padding: 24 } });
