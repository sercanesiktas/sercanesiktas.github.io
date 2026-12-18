# Prizma — Expo uygulaması

Oyun (`../oyun`) bir WebView içinde, çevrimdışı çalışır (uygulamaya paketlenir). HayalAI ile aynı yayın düzeni:

| Dosya | Ne yapar |
|---|---|
| `yerel.bat` | Telefonda/emülatörde dene (Android, bu bilgisayarda derler) |
| `yerel.bat yayin` | Play'e gidecek **AAB** + test **APK** (`cikti\` klasörü) |
| `eas-ios.bat` | iOS'u Expo'nun Mac'inde derler, App Store Connect'e yükler |
| `yayinla.bat` | İkisini art arda yapar |
| `ios-yukle.bat` | Bitmiş iOS derlemesini sadece yükler |

## İlk kurulum (bir kez)
1. `npm install`
2. **Android imzası**: `anahtar-uret.bat` çalıştır (anahtarı üretir, ayarı yazar; HayalAI'dan ayrı anahtar). Elle yapmak istersen: `%USERPROFILE%\.gradle\gradle.properties` dosyasına
   ```
   PRIZMA_UPLOAD_STORE_FILE=C:/PrizmaAnahtar/prizma-yukleme.keystore
   PRIZMA_UPLOAD_STORE_PASSWORD=SIFREN
   PRIZMA_UPLOAD_KEY_ALIAS=prizma
   PRIZMA_UPLOAD_KEY_PASSWORD=SIFREN
   ```
   Anahtar yoksa: `keytool -genkeypair -v -storetype PKCS12 -keystore prizma-yukleme.keystore -alias prizma -keyalg RSA -keysize 2048 -validity 10000`
   (Anahtarı ve şifreyi kaybetme, yedekle.)
3. **iOS**: `apple-anahtar.ornek.bat` → `apple-anahtar.bat` kopyala, doldur (HayalAI'daki gibi). App Store Connect'te Prizma uygulamasını oluştur (bundle id: `app.hayalai.prizma`).
4. **Paket adı** `app.hayalai.prizma` yer tutucu: Play'e ilk yüklemeden önce `app.json` içinde (ios.bundleIdentifier + android.package) istediğin gibi değiştir; sonra değişmez.

## Reklamı açmak
`ads.config.js` içine AdMob'dan Prizma'nın **App ID** + **Ödüllü** + **Geçiş** kimliklerini yaz (Android ve iOS ayrı), `useTestAds: false` yap, `yayinla.bat`. `useTestAds:false` iken eksik kimlik varsa derleme durur (test kimliğiyle yayına çıkmasın diye). Kimlikler `app.json`'a betik tarafından yazılır, elle dokunma.

## Sürüm
Her yayında `app.json`: `android.versionCode` ve `ios.buildNumber` bir artır (Play/Apple aynı numarayı ikinci kez kabul etmez).

## Oyunu güncellemek
`../oyun` değişince: `npm run sync`, sonra yayın.

## Nasıl çalışır
- `App.js`: oyun dosyalarını ilk açılışta cihaza açar, WebView ile yükler. `src/bridge.js`: oyuna `window.PrizmaAds` enjekte eder; `src/ads.js`: AdMob (ödüllü/geçiş).
- Reklam yüklenmez veya sonuna kadar izlenmezse ödül verilmez. Expo Go'da reklam modülü yok, oyun sahte sayaçla çalışır.
- Satın alma (para paketleri, reklamsız) bağlı değil, oyunda "çok yakında" der; kanca `window.PrizmaPay.buy(id, cb)`.
- Ses/müzik lisansı: `../oyun/sfx/LISANS.txt` (CC0).
- app-ads.txt: HayalAI ile aynı AdMob hesabı kullanılıyorsa `hayalai.app/app-ads.txt` içinde zaten bulunan yayıncı satırı yeterli; yeni satır gerekmez.
