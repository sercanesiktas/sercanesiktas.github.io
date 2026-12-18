@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul
rem ---------------------------------------------------------------
rem Prizma - Android yukleme anahtarini (keystore) TEK SEFERDE uretir
rem ve %USERPROFILE%\.gradle\gradle.properties dosyasina yazar.
rem Bir kez calistir. Anahtar zaten varsa dokunmaz.
rem Anahtar ve SIFRE.txt'yi YEDEKLE (USB / bulut). Kaybedersen Play'de
rem uygulamayi guncelleyemezsin.
rem ---------------------------------------------------------------
set "DIR=C:\PrizmaAnahtar"
set "KS=%DIR%\prizma-yukleme.keystore"
set "GP=%USERPROFILE%\.gradle\gradle.properties"

if exist "%GP%" findstr /c:"PRIZMA_UPLOAD_STORE_FILE" "%GP%" >nul && (
  echo Imza zaten tanimli: %GP%
  echo Yapilacak bir sey yok.
  pause & exit /b 0
)
if exist "%KS%" (
  echo [HATA] %KS% zaten var ama gradle.properties'te tanimli degil.
  echo Eski anahtari SILME; bana yaz, birlikte baglariz.
  pause & exit /b 1
)

rem keytool'u bul
set "KT="
where keytool >nul 2>&1 && set "KT=keytool"
if not defined KT if defined JAVA_HOME if exist "%JAVA_HOME%\bin\keytool.exe" set "KT=%JAVA_HOME%\bin\keytool.exe"
if not defined KT for /d %%D in ("%PROGRAMFILES%\Eclipse Adoptium\jdk-*" "%USERPROFILE%\.jdks\*" "%PROGRAMFILES%\Java\jdk*" "%PROGRAMFILES%\Android\Android Studio\jbr") do if exist "%%~D\bin\keytool.exe" if not defined KT set "KT=%%~D\bin\keytool.exe"
if not defined KT (
  echo [HATA] keytool bulunamadi. Java 17 kurulu olmali ^(yerel.bat de ayni sorunu verirdi^).
  pause & exit /b 1
)

rem rastgele sifre (harf+rakam, 20 karakter)
for /f "usebackq delims=" %%p in (`powershell -NoProfile -Command "-join ((48..57)+(65..90)+(97..122) | Get-Random -Count 20 | %% {[char]$_})"`) do set "SIFRE=%%p"
if not defined SIFRE (echo [HATA] sifre uretilemedi. & pause & exit /b 1)

if not exist "%DIR%" mkdir "%DIR%"
"%KT%" -genkeypair -v -storetype PKCS12 -keystore "%KS%" -alias prizma -keyalg RSA -keysize 2048 -validity 10000 -storepass %SIFRE% -keypass %SIFRE% -dname "CN=Prizma, O=Prizma, C=TR" || (echo [HATA] anahtar uretilemedi. & pause & exit /b 1)

if not exist "%USERPROFILE%\.gradle" mkdir "%USERPROFILE%\.gradle"
>> "%GP%" echo.
>> "%GP%" echo PRIZMA_UPLOAD_STORE_FILE=C:/PrizmaAnahtar/prizma-yukleme.keystore
>> "%GP%" echo PRIZMA_UPLOAD_STORE_PASSWORD=%SIFRE%
>> "%GP%" echo PRIZMA_UPLOAD_KEY_ALIAS=prizma
>> "%GP%" echo PRIZMA_UPLOAD_KEY_PASSWORD=%SIFRE%

> "%DIR%\SIFRE.txt" echo Prizma yukleme anahtari
>> "%DIR%\SIFRE.txt" echo Dosya : %KS%
>> "%DIR%\SIFRE.txt" echo Alias : prizma
>> "%DIR%\SIFRE.txt" echo Sifre : %SIFRE%

echo.
echo ============================================
echo  TAMAM. Anahtar ve ayar yazildi.
echo  YEDEKLE: %DIR%  klasorunun TAMAMINI ^(keystore + SIFRE.txt^)
echo  baska bir yere kopyala. Kaybolursa geri getirilemez.
echo  Simdi yayinla.bat ya da "yerel.bat yayin" calistir.
echo ============================================
pause
