@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo === PRIZMA: yerel test ===
if not exist node_modules (call npm install || goto :hata)
call npm run sync || goto :hata
call npx expo start
goto :son
:hata
echo HATA olustu.
pause
:son
