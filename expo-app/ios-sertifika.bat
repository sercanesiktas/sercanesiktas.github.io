@echo off
chcp 65001 >nul
cd /d "%~dp0"
if not exist node_modules\node-forge\package.json (call npm install --save-dev --no-audit --no-fund node-forge || goto hata)
node scripts\ios-sertifika.js || goto hata
goto son
:hata
echo.
echo HATA. Yukaridaki satirlari oldugu gibi gonder.
:son
pause
