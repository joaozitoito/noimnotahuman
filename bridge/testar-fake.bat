@echo off
rem Ponte com comentarios/likes/presentes falsos, sem live. Feche a ponte de verdade antes (mesma porta).
cd /d "%~dp0"
if not exist node_modules call npm install
netstat -ano | findstr /r /c:":3000 .*LISTENING" >nul && (
  echo Porta 3000 ocupada: feche a janela do iniciar-ponte.bat e tente de novo.
  pause
  exit /b 1
)
node index.js --fake
pause
