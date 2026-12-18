@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

rem ---------------------------------------------------------------
rem KIP (yayin / temiz) ILK UC HARFINDEN TANINIYOR.
rem    "yerel.bat yayin" yerine Turkce klavyeyle "yayin" yerine
rem    "yay(i noktasiz)n" yazilinca betik tanimiyor, deneme moduna
rem    dusuyor ve kelimeyi Expo'ya KLASOR ADI diye veriyordu:
rem      ConfigError: ...\yay?n\package.json does not exist
rem    Ilk uc harf ASCII oldugu icin klavye ne yazarsa yazsin tutuyor.
rem    Tanimayan bir kelimede ise derleme HIC baslamiyor.
rem ---------------------------------------------------------------
set "KIP="
if not "%~1"=="" set "KIP=%~1"
if defined KIP if /i "!KIP:~0,3!"=="yay" set "KIP=yayin"
if defined KIP if /i "!KIP:~0,3!"=="tem" set "KIP=temiz"
if defined KIP if /i not "!KIP!"=="yayin" if /i not "!KIP!"=="temiz" goto bilinmeyen

echo ============================================
echo  Prizma - yerel Android derlemesi
echo ============================================
echo.
echo  yerel.bat          telefonda/emulatorde dene (hata ayiklama)
echo  yerel.bat temiz    ayni sey, C++ ciktilarini silerek
echo  yerel.bat yayin    Play'e gidecek AAB + test icin APK
echo.

rem ---------------------------------------------------------------
rem YAYIN IMZASI ONCE KONTROL EDILIYOR
rem    Eksikse 20 dakikalik derlemenin SONUNDA patlamasin diye en
rem    basta duruyor. Anahtar ve sifreler PROJEDE DEGIL, kullanicinin
rem    kendi Gradle ayarinda (%USERPROFILE%\.gradle\gradle.properties).
rem ---------------------------------------------------------------
if /i "%KIP%"=="yayin" (
  if not exist "%USERPROFILE%\.gradle\gradle.properties" goto imzayok
  findstr /c:"PRIZMA_UPLOAD_STORE_FILE" "%USERPROFILE%\.gradle\gradle.properties" >nul || goto imzayok
  echo  Yayin imzasi tanimli.
  echo.
)

rem ---------------------------------------------------------------
rem 1) ANDROID SDK
rem    Elle ANDROID_HOME ayarlamak iki kez yanlis yola yazilmasina
rem    yol acti. Burada ARANIYOR; bulunamazsa derleme hic
rem    baslamadan duruyor ve nereye bakacagini soyluyor.
rem ---------------------------------------------------------------
rem ---------------------------------------------------------------
rem 0) ACIK GRADLE SURECLERINI ONCE DURDUR
rem
rem    Bu en basta olmak ZORUNDA. Acik bir Gradle daemon
rem    node_modules icindeki .jar ve .so dosyalarini tutuyor;
rem    npm install o dosyalari tasimaya calisinca
rem      EBUSY: resource busy or locked, rename '...classes.jar'
rem    diye patliyor ve node_modules YARIM kaliyor. Sonrasinda
rem    "module expo is not installed" hatasi geliyor ve sebebi
rem    ekranin cok yukarisinda kaldigi icin bulunamiyor.
rem
rem    Once gradlew ile nazikce, o da yoksa java sureclerini
rem    dogrudan kapatarak. Kapatilan sey yalnizca derleme
rem    daemon'u; acik bir uygulama degil.
rem ---------------------------------------------------------------
if exist "android\gradlew.bat" (
  pushd android
  call gradlew.bat --stop >nul 2>&1
  popd
)
taskkill /f /im java.exe >nul 2>&1
echo [0/7] eski derleme surecleri durduruldu

set "SDK="
for %%P in (
  "%LOCALAPPDATA%\Android\Sdk"
  "%USERPROFILE%\AppData\Local\Android\Sdk"
  "%PROGRAMFILES%\Android\Sdk"
  "C:\Android\Sdk"
) do if exist "%%~P\platform-tools\adb.exe" if not defined SDK set "SDK=%%~P"

if not defined SDK (
  echo [HATA] Android SDK bulunamadi.
  echo.
  echo Android Studio - Settings - Languages ^& Frameworks - Android SDK
  echo yolundaki "Android SDK Location" degerini bana soyle.
  echo.
  if not defined TOPLU pause
  exit /b 1
)
echo [1/7] SDK      : %SDK%
set "ANDROID_HOME=%SDK%"
set "ANDROID_SDK_ROOT=%SDK%"

rem ---------------------------------------------------------------
rem 2) JAVA - SURUM 17 ya da 21 OLMAK ZORUNDA
rem
rem    AGP'nin CMake adimi Java 24+ ile
rem    "restricted method in java.lang.System has been called"
rem    diye patliyor. Bu bir UYARI metni ama AGP onu hata sayiyor.
rem
rem    ONEMLI: Android Studio'nun kendi Java'si (jbr) HER ZAMAN
rem    uygun DEGIL. Bu makinede jbr surum 25 cikti, yani sorunun
rem    kendisiydi. O yuzden gercek bir 17/21 araniyor; bulunamazsa
rem    derleme hic baslamiyor.
rem ---------------------------------------------------------------
set "JDK="
rem Bu makinede kurulu olan surum - once buna bakiliyor.
if exist "C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot\bin\java.exe" set "JDK=C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot"
for /d %%D in ("%USERPROFILE%\.jdks\*17*")                do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%USERPROFILE%\.jdks\*21*")                do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Eclipse Adoptium\jdk-17*") do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Eclipse Adoptium\jdk-21*") do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Java\jdk-17*")             do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Java\jdk-21*")             do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Microsoft\jdk-17*")        do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Microsoft\jdk-21*")        do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Amazon Corretto\jdk17*")   do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Amazon Corretto\jdk21*")   do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Zulu\zulu-17*")            do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"
for /d %%D in ("%PROGRAMFILES%\Zulu\zulu-21*")            do if exist "%%~D\bin\java.exe" if not defined JDK set "JDK=%%~D"

if not defined JDK (
  echo.
  echo [HATA] Java 17 ya da 21 bulunamadi.
  echo.
  echo Bu makinedeki Java AGP icin COK YENI. Android Studio'nun
  echo kendi Java'si da uygun degil ^(surum 25^).
  echo.
  echo EN KOLAY COZUM - Android Studio indirsin:
  echo   File - Settings - Build, Execution, Deployment
  echo        - Build Tools - Gradle
  echo   "Gradle JDK" kutusu - "Download JDK..."
  echo   Version: 17   Vendor: Eclipse Temurin   - Download
  echo.
  echo ALTERNATIF: adoptium.net - Temurin 17 LTS - Windows x64 .msi
  echo.
  echo Kurduktan sonra bu dosyayi tekrar calistir.
  echo.
  if not defined TOPLU pause
  exit /b 1
)
echo [2/7] Java     : %JDK%
set "JAVA_HOME=%JDK%"
set "PATH=%JAVA_HOME%\bin;%SDK%\platform-tools;%PATH%"

rem ---------------------------------------------------------------
rem 2.2) NDK - SURUM VE SAGLAMLIK
rem
rem    expo-updates C++ tasiyor, yani proje NDK'ya ihtiyac duyuyor.
rem    Istenen surum react-native/gradle/libs.versions.toml'da yaziyor:
rem    27.1.12297006.
rem
rem    ASIL TUZAK YARIM INMIS KLASOR. Android Studio indirmeyi
rem    yarida birakirsa klasor olusuyor ama icinde source.properties
rem    olmuyor. Gradle ndk klasorundeki HER surumu tariyor ve
rem    bozugu gorunce duruyor:
rem      [CXX1101] NDK at ...\ndk\27.0.12077973 did not have a
rem      source.properties file
rem    Hata mesaji "NDK yok" demiyor, "bu klasor bozuk" diyor - ama
rem    derleme yine de durdugu icin dogru surum kurulu olsa bile is
rem    bitmiyor. O yuzden burada ONCE bozuklar taraniyor.
rem ---------------------------------------------------------------
set "NDK_ISTENEN=27.1.12297006"
if exist "node_modules\react-native\gradle\libs.versions.toml" (
  for /f "usebackq delims=" %%v in (`node scripts\ndk-surum.js`) do set "NDK_ISTENEN=%%v"
)
set "NDK_BOZUK="
set "NDK_VAR="

if exist "%SDK%\ndk" (
  for /d %%D in ("%SDK%\ndk\*") do (
    if exist "%%~D\source.properties" (
      if /i "%%~nxD"=="%NDK_ISTENEN%" set "NDK_VAR=1"
    ) else (
      set "NDK_BOZUK=%%~D"
    )
  )
)

if defined NDK_BOZUK (
  echo.
  echo [HATA] Bozuk NDK klasoru bulundu:
  echo        !NDK_BOZUK!
  echo.
  echo Bu klasorde source.properties yok - yarim inmis.
  echo Gradle ndk klasorundeki her surumu tariyor ve bozugu gorunce
  echo duruyor, dogru surum kurulu olsa bile.
  echo.
  echo YAP: yukaridaki klasoru TAMAMEN sil, sonra bu dosyayi
  echo      yeniden calistir.
  echo.
  if not defined TOPLU pause
  exit /b 1
)

if not defined NDK_VAR (
  echo.
  echo [HATA] NDK %NDK_ISTENEN% kurulu degil.
  echo.
  echo Android Studio - Tools - SDK Manager - SDK Tools sekmesi
  echo sag altta "Show Package Details" isaretle
  echo NDK ^(Side by side^) altindan %NDK_ISTENEN% sec - Apply
  echo.
  echo Ya da komut satirindan:
  echo   cd %%LOCALAPPDATA%%\Android\Sdk\cmdline-tools\latest\bin
  echo   sdkmanager "ndk;%NDK_ISTENEN%"
  echo.
  if not defined TOPLU pause
  exit /b 1
)
echo [2.5/7] NDK      : %NDK_ISTENEN%

rem ---------------------------------------------------------------
rem 2.5) BAGIMLILIKLAR
rem    node_modules zipte YOK (yuzlerce megabayt ve her makinede
rem    yeniden uretilebiliyor). Yeni cikarilmis bir klasorde ilk is
rem    npm install.
rem
rem    Kontrol "node_modules" klasorune degil ICINDEKI expo'ya
rem    bakiyor: yarim kalmis bir kurulumda klasor var ama modul yok
rem    ve hata yine ayni yerde patliyor.
rem ---------------------------------------------------------------
rem    YENI PAKET EKLENDIYSE DE KURULUYOR. Yalniz "expo var mi"ya
rem    bakilinca, package.json'a sonradan eklenen bir paket (or.
rem    expo-store-review) hic kurulmuyor ve derleme "Unable to
rem    resolve module" diye patliyordu. Burada package.json'daki
rem    HER paketin node_modules'ta olup olmadigina bakiliyor.
set "EKSIK="
node -e "const d=require('./package.json').dependencies||{};const fs=require('fs');process.exit(Object.keys(d).every(k=>fs.existsSync('node_modules/'+k+'/package.json'))?0:1)" || set "EKSIK=1"
if not exist "node_modules\expo\package.json" set "EKSIK=1"
if defined EKSIK (
  echo [3/7] bagimliliklar eksik, npm install calisiyor...
  echo       Ilk kurulum birkac dakika surebilir.
  rem  "|| goto" kullaniliyor: blok icindeki "if errorlevel 1"
  rem  npm.cmd'den donen kodu guvenilir sekilde gormedi ve betik
  rem  npm patlamasina ragmen prebuild'e devam etti. Sonuc daha
  rem  kotuydu: "module expo is not installed" diye ikinci bir
  rem  hata, asil sebep ekranin yukarisinda kalmis.
  call npm install || goto npmhata
  rem  Cikis kodu 0 donse bile sonucu DOGRULA: EBUSY'de npm bazi
  rem  paketleri yarim birakip yine de 0 donebiliyor.
  if not exist "node_modules\expo\package.json" goto npmhata
) else (
  echo [3/7] bagimliliklar yerinde
)

rem ---------------------------------------------------------------
rem 4) YEREL PROJE
rem    android klasoru app.json'dan uretiliyor. Yoksa uretiliyor;
rem    varsa dokunulmuyor - her seferinde --clean yapmak 15 dakika
rem    bosa derleme demek.
rem ---------------------------------------------------------------
rem    YAYINDA HER SEFERINDE BASTAN. android klasoru app.json'dan
rem    uretilen bir sey; elle duzenlenmiyor. Eski bir klasorle
rem    yayin derlemesi yapilirsa app.json'daki son degisiklikler
rem    (imza, kapali guncelleme, surum numarasi) icine HIC girmez
rem    ve Play'e yanlis dosya gider.
node scripts\reklam-yaz.js || goto hata
if /i "%KIP%"=="yayin" (
  echo [4/7] yayin: android klasoru app.json'dan bastan uretiliyor...
  set EXPO_NO_GIT_STATUS=1
  call npx expo prebuild --platform android --clean || goto hata
) else if not exist "android\build.gradle" (
  echo [4/7] android klasoru yok, uretiliyor...
  call npx expo prebuild --platform android || goto hata
) else (
  echo [4/7] android klasoru yerinde
)

rem ---------------------------------------------------------------
rem 5) SDK YOLUNU PROJEYE YAZ
rem    Ortam degiskeni bir sebeple tutmazsa Gradle buraya bakiyor.
rem    Duz egik cizgi bilerek: ters egik cizgi bu dosyada kacis
rem    karakteri sayiliyor ve "C\:\\Users\\..." yazmak gerekiyor.
rem ---------------------------------------------------------------
set "SDKD=%SDK:\=/%"
> "android\local.properties" echo sdk.dir=%SDKD%
echo [5/7] local.properties yazildi

rem ---------------------------------------------------------------
rem 5) JAVA'YI PROJEYE SABITLE
rem    Gradle kendi arka plan surecini (daemon) JAVA_HOME'dan
rem    bagimsiz baslatabiliyor. Bu satir tartismayi bitiriyor.
rem
rem    ONCE BOS SATIR, SONRA OZELLIK - ZORUNLU.
rem    Expo'nun urettigi gradle.properties'in SON SATIRI yeni satir
rem    karakteriyle bitmiyor. Dogrudan ">>" ile eklenince ozellik o
rem    satirin DEGERINE yapisiyor:
rem
rem      expo.inlineModules.watchedDirectories=[]org.gradle.java.home=C:/...
rem
rem    Bozulan deger node'a arguman olarak gidiyor, betik cozemeyip
rem    1 ile donuyor ve derleme "Process 'command 'node'' finished
rem    with non-zero exit value 1" diye, GOREV ADI OLMADAN patliyor.
rem    Bulmasi zor bir hata; bos satir onu tamamen engelliyor.
rem
rem    findstr ayrica BOZULMUS satiri da temizliyor: bir kez bozulmus
rem    bir dosyada yalnizca bos satir eklemek yetmez, eski yapisik
rem    satir orada durur. O satirla birlikte Expo'nun kendi
rem    "expo.inlineModules.watchedDirectories" ozelligi de siliniyor
rem    ama bu zararsiz: eklenti o ozellik yoksa bos listeye dusuyor
rem    (ExpoAutolinkingPlugin.kt: findProperty(...) ?: emptyList()),
rem    yani deger "[]" ile ayni.
rem ---------------------------------------------------------------
rem ---------------------------------------------------------------
rem    GRADLE BELLEGI 2 GB -> 4 GB (2026-10-11).
rem    Expo'nun varsayilani -Xmx2048m / Metaspace 512m. Yayin
rem    derlemesinde AAB bittikten sonra Gradle "running out of JVM
rem    Metaspace" deyip sureci kapatti; ardindan gelen APK paketleme
rem    adimi (app:packageRelease, IncrementalSplitterRunnable)
rem    bellek yetmedigi icin patladi. Dort islemci mimarisi icin C++
rem    ciktisi paketleniyor; 2 GB dar kaliyor.
rem ---------------------------------------------------------------
set "JAVAD=%JAVA_HOME:\=/%"
findstr /v /c:"org.gradle.java.home" /c:"org.gradle.jvmargs" "android\gradle.properties" > "android\gp.tmp"
move /y "android\gp.tmp" "android\gradle.properties" >nul
>> "android\gradle.properties" echo.
>> "android\gradle.properties" echo org.gradle.java.home=%JAVAD%
>> "android\gradle.properties" echo org.gradle.jvmargs=-Xmx4096m -XX:MaxMetaspaceSize=1024m -Dfile.encoding=UTF-8
echo [6/7] gradle.properties'e Java yolu ve bellek ayari yazildi

rem ---------------------------------------------------------------
rem 6.5) KILITLI YEREL DERLEME CIKTILARI
rem
rem    Windows'ta bir onceki derlemeden kalan .so dosyasi acik
rem    kalabiliyor ve Gradle klasoru silemiyor:
rem      Unable to delete directory '...\cxx\Debug\...\obj\x86_64'
rem      - libc++_shared.so
rem
rem    ONEMLI: bu ciktilar "android" klasorunde DEGIL,
rem    node_modules\<paket>\android\build icinde duruyor. O yuzden
rem    "rmdir /s /q android" bu hatayi COZMUYOR - kullanici klasoru
rem    silip tekrar deniyor ve ayni duvara tosluyor.
rem
rem    Her derlemede silmek pahali (yeniden derleme dakikalar
rem    suruyor), o yuzden yalniz "yerel.bat temiz" denince siliniyor.
rem ---------------------------------------------------------------
if /i "%KIP%"=="temiz" (
  echo [6.5/7] yerel C++ ciktilari siliniyor...
  for /d %%P in (node_modules\*) do (
    if exist "%%~P\android\build\intermediates\cxx" rmdir /s /q "%%~P\android\build\intermediates\cxx" 2>nul
  )
  if exist "node_modules\@sentry\react-native\android\build\intermediates\cxx" rmdir /s /q "node_modules\@sentry\react-native\android\build\intermediates\cxx" 2>nul
  echo        silindi - bu derleme biraz daha uzun surecek.
)

rem ---------------------------------------------------------------
rem 7) ESKI DAEMON'I DURDUR
rem    Acik kalan daemon hem eski Java'yi hem de .so dosyalarini
rem    tutuyor; "Unable to delete directory ... libc++_shared.so"
rem    hatasinin sebebi oydu.
rem ---------------------------------------------------------------
echo [7/7] eski Gradle surecleri durduruluyor...
pushd android
call gradlew.bat --stop >nul 2>&1
popd

echo.
echo --------------------------------------------
"%JAVA_HOME%\bin\java" -version 2>&1 | findstr /i "version"
echo  ^(17 ya da 21 yaziyor olmali^)
echo --------------------------------------------
echo  Derleme basliyor. Ilk sefer 15-25 dakika.
echo --------------------------------------------
echo.

if /i "%KIP%"=="yayin" goto yayin

call npx expo run:android
if errorlevel 1 goto hata

echo.
echo TAMAM.
if not defined TOPLU pause
exit /b 0

rem ---------------------------------------------------------------
rem YAYIN DERLEMESI
rem    AAB: Play'e yuklenen dosya. APK: testcilere elden vermek ya
rem    da kendi telefonunda denemek icin. Ikisi de AYNI anahtarla
rem    imzali - APK'yi kuran biri sonra Play'den guncelleyebilir.
rem ---------------------------------------------------------------
:yayin
for /f "usebackq delims=" %%v in (`node -p "const e=require('./app.json').expo; e.version+'-'+e.android.versionCode"`) do set SURUM=%%v
echo  Surum: %SURUM%
echo.
set "SONGOREV=app:bundleRelease"
pushd android
echo [AAB] Play icin paket derleniyor...
call gradlew.bat bundleRelease || (popd & goto hata)
popd

rem    AAB HEMEN KOPYALANIYOR. Eskiden iki paket de bitince
rem    kopyalaniyordu; APK adimi patlayinca Play'e gidecek AAB
rem    derlenmis oldugu halde cikti klasorune hic gelmiyordu.
if not exist "cikti" mkdir "cikti"
copy /y "android\app\build\outputs\bundle\release\app-release.aab" "cikti\prizma-%SURUM%.aab" >nul || goto hata
echo.
echo  AAB hazir: cikti\prizma-%SURUM%.aab
echo.

rem    APK ISTEGE BAGLI: yalnizca telefona elden kurup denemek icin.
rem    Alinamazsa derleme basarisiz sayilmiyor, Play'e AAB gidiyor.
set "APKVAR="
pushd android
echo [APK] test icin paket derleniyor...
call gradlew.bat assembleRelease && set "APKVAR=1"
popd
if defined APKVAR copy /y "android\app\build\outputs\apk\release\app-release.apk" "cikti\prizma-%SURUM%.apk" >nul || set "APKVAR="

rem    IMZA DOGRULAMASI - Play'e giden dosyanin, yani AAB'nin
rem    uzerinde. "Android Debug" yaziyorsa dosya hata ayiklama
rem    anahtariyla imzalanmis demek - Play reddeder.
echo.
echo  Imza sahibi:
"%JAVA_HOME%\bin\keytool" -printcert -jarfile "cikti\prizma-%SURUM%.aab" | findstr /c:"Owner" /c:"Sahibi"
"%JAVA_HOME%\bin\keytool" -printcert -jarfile "cikti\prizma-%SURUM%.aab" | findstr /c:"Android Debug" >nul && (
  echo.
  echo  *** DIKKAT: dosya HATA AYIKLAMA anahtariyla imzalanmis. Play'e YUKLEME.
  echo  *** %USERPROFILE%\.gradle\gradle.properties dosyasini kontrol et.
  if not defined TOPLU pause
  exit /b 1
)

echo.
echo ============================================
echo  TAMAM. Dosyalar:
echo    cikti\prizma-%SURUM%.aab   ^<- Play Console'a bu
if defined APKVAR echo    cikti\prizma-%SURUM%.apk   ^<- telefona kurup denemek icin
if not defined APKVAR echo    APK alinamadi - Play icin gerekmiyor, AAB yeterli.
echo ============================================
echo.
echo  Sonraki guncellemede app.json'da android.versionCode'u
echo  BIR ARTIR - Play ayni numarayi ikinci kez kabul etmiyor.
if not defined TOPLU pause
exit /b 0

:bilinmeyen
echo.
echo  *** "%~1" tanimadigim bir kip.
echo.
echo  Kullanim:
echo    yerel.bat          telefonda/emulatorde dene
echo    yerel.bat temiz    ayni sey, temiz derleme
echo    yerel.bat yayin    Play icin AAB + APK
if not defined TOPLU pause
exit /b 1

:imzayok
echo.
echo  *** YAYIN IMZASI TANIMLI DEGIL.
echo.
echo  %USERPROFILE%\.gradle\gradle.properties dosyasina su 4 satiri ekle:
echo.
echo    PRIZMA_UPLOAD_STORE_FILE=C:/PrizmaAnahtar/prizma-yukleme.keystore
echo    PRIZMA_UPLOAD_STORE_PASSWORD=SIFREN
echo    PRIZMA_UPLOAD_KEY_ALIAS=prizma
echo    PRIZMA_UPLOAD_KEY_PASSWORD=SIFREN
echo.
echo  Yolda duz bolu (/) kullan. Sonra tekrar calistir.
if not defined TOPLU pause
exit /b 1

:npmhata
echo.
echo ============================================
echo  npm install basarisiz.
echo ============================================
echo.
findstr /C:"EBUSY" "%TEMP%\npm-son.txt" >nul 2>&1
echo  EN SIK SEBEP: node_modules icindeki bir dosya KILITLI.
echo  Genellikle acik bir Gradle daemon, Android Studio ya da
echo  emulator tutuyor.
echo.
echo  SIRAYLA YAP:
echo    1^) Android Studio ve emulatoru KAPAT
echo    2^) taskkill /f /im java.exe
echo    3^) taskkill /f /im node.exe
echo    4^) rmdir /s /q node_modules
echo    5^) npm install
echo.
echo  package-lock.json'u SILME - surumler kayar.
echo  4. adim da "kullanimda" derse Windows'u yeniden baslat,
echo  sonra 4 ve 5'i tekrarla.
echo ============================================
if not defined TOPLU pause
exit /b 1

:hata
echo.
echo ============================================
echo  Derleme basarisiz.
echo ============================================
rem ---------------------------------------------------------------
rem GRADLE HATASI GOREV ADINI YAZMIYOR.
rem    "Process 'command 'node'' finished with non-zero exit value 1"
rem    gibi bir hata, HANGI gorevde patladigini soylemiyor ve bu
rem    bilgi olmadan tani koymak tahmine donuyor. Burada derleme
rem    --stacktrace ile BIR KEZ daha calisiyor; ikinci kosu zaten
rem    onbellekten donuyor ve saniyeler suruyor.
rem
rem    Tum cikti derleme-hatasi.txt'ye yaziliyor, ekrana ise yalniz
rem    ise yarayan satirlar basiliyor.
rem ---------------------------------------------------------------
if exist "android\gradlew.bat" (
  echo  Ayrinti toplaniyor, birkac saniye...
  echo.
  pushd android
  rem Yayin derlemesinde patlayan gorev tekrar calisiyor; yoksa
  rem ayrinti hata ayiklama derlemesinden toplaniyordu ve asil
  rem hatayi hic gostermiyordu.
  if not defined SONGOREV set "SONGOREV=app:assembleDebug"
  call gradlew.bat !SONGOREV! -x lint -x test --stacktrace > "..\derleme-hatasi.txt" 2>&1
  popd

  echo --------------------------------------------
  echo  ONEMLI SATIRLAR
  echo --------------------------------------------
  findstr /C:"Execution failed for task" /C:"What went wrong" /C:"Caused by" /C:"FAILURE:" "derleme-hatasi.txt"
  echo --------------------------------------------

  rem Kilitli .so dosyasi bu hatanin imzasi - cozumu dogrudan yaz.
  findstr /C:"Unable to delete directory" "derleme-hatasi.txt" >nul && (
    echo.
    echo  TANI: yerel C++ ciktisi kilitli kalmis.
    echo.
    echo  1^) Android Studio ve emulatoru KAPAT
    echo  2^) Sonra sunu calistir:
    echo.
    echo       yerel.bat temiz
    echo.
    echo  Not: "rmdir /s /q android" bunu COZMEZ - kilitli dosya
    echo       node_modules icinde, android klasorunde degil.
    echo --------------------------------------------
  )
  echo  Tam kayit: C:\Prizma\derleme-hatasi.txt
  echo.
)
echo  Yukaridaki satirlari oldugu gibi gonder.
echo ============================================
if not defined TOPLU pause
exit /b 1
