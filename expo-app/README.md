# Prizma — Expo uygulaması

Oyun (`../oyun`) bir WebView içinde, tamamen çevrimdışı çalışır. Uygulamaya paketlenir, internet gerekmez.

## Kurulum
```bash
cd expo-app
npm install
npx expo start          # telefonda Expo Go ile oyun açılır (reklam kapalı, sahte sayaç çalışır)
```

## Kısayollar (Windows)
- `yerel.bat` : oyunu telefonda test et (Expo Go)
- `yayin.bat` (= `eas-yukle.bat`) : oyunu kopyalar, build alır ve Play Store'a otomatik yollar. `yayin ios` App Store için, `yayin test` test APK içindir.
- İlk seferde bir kez: `eas login` ve Play Console'da uygulamayı oluşturup ilk .aab'i elle yüklemek gerekir (Google kuralı), sonrası otomatik.

## Reklamı açmak (akşam yapılacak tek iş)
1. AdMob'da uygulamayı ekle, **App ID** ve **Ödüllü** + **Geçiş** reklam birimi ID'lerini al.
2. `ads.config.js` dosyasını doldur (hepsi tek dosyada, yorumlar içinde anlatıyor).
3. Test için `useTestAds: true` kalsın, yayından önce `false` yap.
4. Reklam modülü Expo Go'da çalışmaz, build al:
```bash
npm i -g eas-cli && eas login
eas build -p android --profile preview     # test APK
eas build -p android --profile production  # Play Store (.aab)
eas build -p ios --profile production      # App Store
eas submit -p android   /   eas submit -p ios
```
Bundle id / paket adı `com.prizma.game` (`app.config.js`), istersen değiştir.

## Oyunu güncellemek
`../oyun` içinde değişiklik yapınca: `npm run sync` (dosyaları uygulamaya kopyalar), sonra yeni build.

## Nasıl çalışır
- `App.js`: oyun dosyalarını ilk açılışta cihaza açar, WebView ile yükler.
- `src/bridge.js`: oyuna `window.PrizmaAds` (ödüllü / geçiş reklamı) enjekte eder.
- `src/ads.js`: AdMob (react-native-google-mobile-ads). Reklam yüklenmezse veya izlenmezse ödül verilmez.
- Reklamsız satın alma ve para paketleri henüz bağlı değil; oyunda "çok yakında" der (RevenueCat / `expo-iap` ile bağlanabilir, oyundaki kanca: `window.PrizmaPay.buy(id, cb)`).
- Ses/müzik lisansı: `../oyun/sfx/LISANS.txt` (CC0).
