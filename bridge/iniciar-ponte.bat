@echo off
cd /d "%~dp0"
if not exist node_modules call npm install
:loop
node index.js %*
echo Ponte caiu. Reiniciando em 5 s...
timeout /t 5 >nul
goto loop
