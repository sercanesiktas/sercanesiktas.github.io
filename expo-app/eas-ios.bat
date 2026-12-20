@echo off
setlocal
cd /d "%~dp0"

rem ---------------------------------------------------------------
rem Prizma - iOS derlemesi (Expo EAS, Mac gerekmiyor)
rem
rem   eas-ios.bat     iOS paketini Expo'nun Mac'inde derler ve
rem                   App Store Connect'e (TestFlight) yukler.
rem
rem Android bundan ETKILENMIYOR: o yine yerel.bat ile bu bilgisayarda.
rem
rem HER YAYINDA app.json > ios.buildNumber bir artirilmali; Apple ayni
rem numarayla ikinci yuklemeyi reddediyor. App Store'a YENI SURUM
rem olarak gidecekse "version" da artirilmali (1.0.0 -> 1.0.1).
rem
rem Gonderilmeyen dosyalar .easignore'da (anahtarlar, android, cikti).
rem ---------------------------------------------------------------

rem Proje git deposu degil; EAS dosyalari .easignore'a gore topluyor.
set EAS_NO_VCS=1
set EXPO_NO_GIT_STATUS=1
rem Apple gelistirici portalina yetenek senkronizasyonu KAPALI: yerel imza kullaniliyor, Apple ID sifresi sorulmasin.
set EXPO_NO_CAPABILITY_SYNC=1

where node >nul 2>&1 || goto nodeyok

rem Yeni eklenen paketler de kurulsun: package.json'daki HER paket node_modules'ta mi?
set "EKSIK="
node -e "const d=require('./package.json').dependencies||{};const fs=require('fs');process.exit(Object.keys(d).every(k=>fs.existsSync('node_modules/'+k+'/package.json'))?0:1)" || set "EKSIK=1"
if not exist "node_modules\expo\package.json" set "EKSIK=1"
if defined EKSIK (
  echo [1/4] bagimliliklar kuruluyor...
  call npm install || goto hata
) else (
  echo [1/4] bagimliliklar yerinde
)

node scripts\reklam-yaz.js || goto hata
echo [2/4] Expo hesabi kontrol ediliyor...
call npx -y eas-cli@latest whoami >nul 2>&1
if errorlevel 1 (
  echo       Expo hesabinla giris yap ^(expo.dev^):
  call npx -y eas-cli@latest login || goto hata
)

rem Ilk seferde proje Expo'da bir kez olusturuluyor ve app.json'a
rem projectId yaziliyor. Sonraki calistirmalarda bu adim atlaniyor.
node -e "const e=require('./app.json').expo; process.exit(e.extra && e.extra.eas && e.extra.eas.projectId ? 0 : 1)"
if errorlevel 1 (
  echo [3/4] proje Expo'ya baglaniyor ^(bir kez^)...
  call npx -y eas-cli@latest init || goto hata
) else (
  echo [3/4] proje bagli
)

rem APPLE GIRISI YERINE API ANAHTARI (istege bagli).
rem apple-anahtar.bat varsa (apple-anahtar.ornek.bat'tan kopyalanip
rem doldurulur) Apple ID ve sifre sorulmuyor; Expo App Store Connect API
rem anahtariyla sertifika olusturuyor ve yukluyor. Dosya ve .p8 bu
rem bilgisayarda kaliyor, Expo'ya gonderilmiyor (.easignore).
rem Parantez blogu KULLANILMIYOR: blok icindeki %DEGISKEN% blok okunurken
rem acildigi icin call ile atanan degerler gorunmezdi.
if not exist "apple-anahtar.bat" goto anahtarsiz
call "apple-anahtar.bat"
if not exist "%EXPO_ASC_API_KEY_PATH%" goto anahtaryok
echo       Apple girisi: API anahtari (%EXPO_ASC_KEY_ID%)
node eklentiler\eas-anahtar.js || goto hata
:anahtarsiz

echo [4/4] iOS derlemesi basliyor. Ilk seferde Apple hesabinla giris
echo       isteyecek; imza sertifikasini Expo kendisi olusturuyor.
echo       Derleme Expo'nun sunucusunda 15-30 dakika suruyor, bitince
echo       App Store Connect'e kendiliginden yukleniyor.
echo.
call npx -y eas-cli@latest build -p ios --profile ios-yayin --auto-submit || goto hata

echo.
echo ============================================
echo  Yuklendi. 10-30 dakika icinde App Store Connect
echo  ^> TestFlight'ta gorunur.
echo ============================================
if not defined TOPLU pause
exit /b 0

:anahtaryok
echo apple-anahtar.bat icindeki .p8 dosyasi bulunamadi:
echo   %EXPO_ASC_API_KEY_PATH%
goto hata

:nodeyok
echo Node.js bulunamadi. nodejs.org'dan LTS surumunu kur.
if not defined TOPLU pause
exit /b 1

:hata
echo.
echo ============================================
echo  iOS derlemesi tamamlanamadi.
echo  Yukaridaki son kirmizi satirlari oldugu gibi gonder.
echo ============================================
if not defined TOPLU pause
exit /b 1
