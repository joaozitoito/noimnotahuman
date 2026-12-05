# Ponte TikTok → Roblox

O Roblox não recebe chamadas de fora, então o jogo **busca** os eventos da ponte a cada 1 s.

```
TikTok Live → ponte (este Node) → túnel (ngrok/cloudflared) → jogo no Roblox
```

## Uma vez só

1. `npm install` nesta pasta.
2. Copie `.env.example` para `.env` e preencha `TIKTOK_USER` (seu @ sem o @) e `SECRET` (um texto longo qualquer).
3. No Studio: **Configurações de experiência → Segurança → Permitir solicitações HTTP**.
4. No Studio, selecione **ServerStorage** e adicione dois atributos de texto:
   - `PonteUrl` = o endereço do túnel (ex.: `https://seu-dominio.ngrok-free.app`)
   - `PonteSegredo` = o mesmo `SECRET` do `.env`

   Ficam no place, fora do git. Sem `PonteUrl`, o Studio usa o simulador de comentários (só pra testar).

## Toda live

1. `iniciar-ponte.bat` (ou `npm start`). Pra testar sem live: `npm run fake`.
2. Em outro terminal: `cloudflared tunnel --url http://localhost:3000` e copie o endereço `https://….trycloudflare.com`.
3. Abra o jogo publicado e, no chat, digite `/ponte https://….trycloudflare.com` (só o dono do jogo pode). Fica salvo; só precisa repetir quando o endereço do túnel mudar.
4. O terminal da ponte mostra cada comentário/presente; se o jogo parar de buscar, aparece `ALERTA: ROBLOX PAROU`.
5. Anti-AFK: perto dos 20 min parado o jogo se reconecta sozinho (alguns segundos de carregamento).

## Como a fila lê o comentário

- Comentário que parece nick do Roblox e existe → puxa esse avatar e fica vinculado ao @ do TikTok pela live toda.
- Qualquer outro comentário → entra com avatar padrão (ou com o avatar já vinculado).
- Na plaquinha e no laudo aparece o **@ do TikTok** (passa pelo filtro de texto do Roblox).
- 1 lugar por pessoa, 2 min de espera depois de julgado, limite de 30 (cheia: sai o mais antigo sem presente).
- Presente: fura a fila.
