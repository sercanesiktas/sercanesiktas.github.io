@echo off
rem ---------------------------------------------------------------
rem Apple ID ve sifre yerine App Store Connect API anahtari.
rem
rem 1) Bu dosyayi KOPYALA, adini  apple-anahtar.bat  yap.
rem 2) App Store Connect > Users and Access > Integrations >
rem    App Store Connect API > Team Keys > +  (Access: Admin)
rem    indirilen AuthKey_XXXXXXXXXX.p8 dosyasini bu klasordeki
rem    "anahtarlar" klasorune koy.
rem 3) App Store Connect > Apps > Prizma > App Information > Apple ID
rem    (10 haneli sayi) ASC_APP_ID satirina.
rem 4) Asagidaki dort satiri doldur. Dosya ve .p8 Expo'ya GITMIYOR
rem    (.easignore), kimseyle paylasma.
rem ---------------------------------------------------------------
set EXPO_ASC_KEY_ID=XXXXXXXXXX
set EXPO_ASC_ISSUER_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
set EXPO_ASC_API_KEY_PATH=%~dp0anahtarlar\AuthKey_XXXXXXXXXX.p8
set ASC_APP_ID=0000000000

rem Bunlar sabit, dokunma.
set EXPO_APPLE_TEAM_ID=64DALS68Z9
set EXPO_APPLE_TEAM_TYPE=INDIVIDUAL
