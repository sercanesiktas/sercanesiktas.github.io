@echo off
setlocal
cd /d "%~dp0"

rem ---------------------------------------------------------------
rem Prizma - TEK TIKLA IKI MAGAZA (kanka, 2026-10-14)
rem
rem   yayinla.bat   1) Android: Play'e gidecek AAB'yi bu bilgisayarda
rem                    derler (yerel.bat yayin). Cikti: cikti\ klasoru.
rem                 2) iOS: Expo'nun Mac'inde derler ve App Store
rem                    Connect'e kendisi yukler (eas-ios.bat).
rem
rem Surum numaralarini zip'i hazirlarken biz artiriyoruz (app.json:
rem version, ios.buildNumber, android.versionCode); elle bir sey
rem degistirme.
rem
rem Sana kalan: AAB'yi Play Console'a yuklemek ve iki magazada da
rem yeni surumu "incelemeye gonder"mek.
rem ---------------------------------------------------------------

set "TOPLU=1"
for /f "usebackq delims=" %%v in (`node -p "const e=require('./app.json').expo; e.version+' (iOS '+e.ios.buildNumber+', Android '+e.android.versionCode+')'"`) do set "SURUM=%%v"

echo ============================================
echo  Prizma yayin: Android + iOS
echo  Surum: %SURUM%
echo ============================================
echo.

echo [1/2] Android derleniyor (yerel.bat yayin)...
call yerel.bat yayin
if errorlevel 1 goto android_hata
echo.
echo [1/2] Android TAMAM - AAB cikti klasorunde.
echo.

echo [2/2] iOS derleniyor ve App Store Connect'e yukleniyor (eas-ios.bat)...
call eas-ios.bat
if errorlevel 1 goto ios_hata
echo.
echo ============================================
echo  IKISI DE TAMAM
echo  - Android: cikti\ klasorundeki .aab dosyasini Play Console'a yukle.
echo  - iOS: islem bitince TestFlight'ta gorunur; App Store Connect'te
echo    yeni surumu acip bu build'i sec ve "Submit for Review"a bas.
echo ============================================
pause
exit /b 0

:android_hata
echo.
echo  ANDROID DERLEMESI DURDU. iOS'a gecilmedi.
echo  Yukaridaki hata mesajini (ya da derleme-hatasi.txt dosyasini) at.
pause
exit /b 1

:ios_hata
echo.
echo  ANDROID TAMAM, iOS DURDU.
echo  Android AAB'si cikti\ klasorunde hazir; iOS hatasini at.
pause
exit /b 1
