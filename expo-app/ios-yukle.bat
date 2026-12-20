@echo off
setlocal
cd /d "%~dp0"

rem ---------------------------------------------------------------
rem Prizma - bitmis iOS derlemesini App Store Connect'e (TestFlight) yukler.
rem
rem eas-ios.bat derlemeyi baslatir; yukleme adiminda Apple ID sorarsa
rem pencere Ctrl+C ile kapatilabilir, derleme Expo'da devam eder.
rem Derleme bitince (expo.dev'de "Finished") bu dosya calistirilir:
rem en son iOS derlemesini API anahtariyla (apple-anahtar.bat) yukler,
rem Apple ID ve sifre sormaz. eas.json > submit > ascAppId dolu olmali.
rem ---------------------------------------------------------------

set EAS_NO_VCS=1
set EXPO_NO_GIT_STATUS=1
set EXPO_NO_CAPABILITY_SYNC=1

if not exist "apple-anahtar.bat" goto anahtaryok
call "apple-anahtar.bat"
if not exist "%EXPO_ASC_API_KEY_PATH%" goto anahtaryok
node eklentiler\eas-anahtar.js || goto hata

echo En son iOS derlemesi App Store Connect'e yukleniyor...
call npx -y eas-cli@latest submit -p ios --profile ios-yayin --latest --non-interactive || goto hata

echo.
echo ============================================
echo  Yuklendi. 10-30 dakika icinde App Store Connect
echo  ^> TestFlight'ta gorunur.
echo ============================================
pause
exit /b 0

:anahtaryok
echo apple-anahtar.bat ya da icindeki .p8 dosyasi bulunamadi.
goto hata

:hata
echo.
echo ============================================
echo  Yukleme tamamlanamadi. Son satirlari gonder.
echo ============================================
pause
exit /b 1
