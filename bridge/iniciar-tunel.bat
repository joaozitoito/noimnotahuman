@echo off
rem Tunel cloudflared -> ponte (porta 3000). Mostra o endereco e ja copia o "/ponte ..." pro chat do jogo.
rem Deixe esta janela aberta durante a live; fechou = o jogo perde a ponte.
set "CF=cloudflared"
where cloudflared >nul 2>nul
if errorlevel 1 set "CF=%ProgramFiles(x86)%\cloudflared\cloudflared.exe"
echo Abrindo o tunel... (o endereco aparece em alguns segundos)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Continue'; & $env:CF tunnel --url http://localhost:3000 2>&1 | ForEach-Object { $l = [string]$_; if ($l -match 'https://[a-z0-9-]+\.trycloudflare\.com') { $c = '/ponte ' + $Matches[0]; Set-Clipboard $c; Write-Host ''; Write-Host '  COPIADO! Cole no chat do jogo:' -ForegroundColor Green; Write-Host ('  ' + $c) -ForegroundColor Yellow; Write-Host '  (o endereco pode levar ~1 min pra funcionar; deixe esta janela aberta)'; Write-Host '' } elseif ($l -match ' ERR ') { Write-Host $l -ForegroundColor Red } }"
pause
