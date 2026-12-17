@echo off
chcp 65001 >nul
cd /d "%~dp0"
rem Kullanim:  eas-yukle.bat            -> Android uretim build + Play Store'a otomatik gonder
rem            eas-yukle.bat ios        -> iOS uretim build + App Store'a otomatik gonder
rem            eas-yukle.bat test       -> Android test APK (magazaya gondermez)
set PLAT=android
if /i "%1"=="ios" set PLAT=ios
echo === PRIZMA: oyunu uygulamaya kopyala ===
if not exist node_modules (call npm install || goto :hata)
call npm run sync || goto :hata
where eas >nul 2>nul || (call npm i -g eas-cli || goto :hata)
if /i "%1"=="test" (
  call eas build -p android --profile preview --non-interactive || goto :hata
  goto :son
)
echo === PRIZMA: %PLAT% build + magazaya gonder ===
call eas build -p %PLAT% --profile production --auto-submit --non-interactive || goto :hata
goto :son
:hata
echo HATA olustu. (ilk seferde once:  eas login   ve   eas build:configure)
pause
exit /b 1
:son
echo TAMAM.
pause
