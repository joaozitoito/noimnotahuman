// Ponte TikTok Live -> Roblox (GDD §9.1).
// O Roblox não recebe HTTP de fora, então ele busca: GET /events?after=<id> com header X-Secret.
// Uso:  node index.js            (lê TIKTOK_USER do .env / ambiente)
//       node index.js --fake     (eventos aleatórios, sem live)
const http = require("http");
const fs = require("fs");
const path = require("path");

// .env simples (CHAVE=valor por linha), sem dependência
const envPath = path.join(__dirname, ".env");
if (fs.existsSync(envPath)) {
  for (const linha of fs.readFileSync(envPath, "utf8").split(/\r?\n/)) {
    const m = linha.match(/^\s*([A-Z_]+)\s*=\s*(.*)\s*$/);
    if (m && !(m[1] in process.env)) process.env[m[1]] = m[2];
  }
}

// erro solto não derruba a ponte no meio da live (o .bat ainda reinicia se cair de vez)
process.on("uncaughtException", (err) => console.log("Erro (a ponte continua):", err?.message || err));
process.on("unhandledRejection", (err) => console.log("Erro (a ponte continua):", err?.message || err));

const FAKE = process.argv.includes("--fake");
const PORT = Number(process.env.PORT || 3000);
const SECRET = process.env.SECRET || "";
const TIKTOK_USER = process.env.TIKTOK_USER || "";
const MAX_GUARDADOS = 1000; // live de horas: nada acumula
const POR_PEDIDO = 50;

if (!SECRET) {
  console.error("Falta SECRET no .env (qualquer texto longo; o mesmo vai no Config.luau).");
  process.exit(1);
}

const bootId = String(Date.now()); // ponte reiniciou -> Roblox vê bootId novo e zera o "after"
let proximoId = 1;
let eventos = [];
let ultimoPolling = Date.now();

function publicar(e) {
  const ev = { id: proximoId++, type: e.type, tiktokUser: e.tiktokUser || "", text: e.text || "", coins: e.coins || 0, giftName: e.giftName || "", likeCount: e.likeCount || 0 };
  eventos.push(ev);
  if (eventos.length > MAX_GUARDADOS) eventos = eventos.slice(-MAX_GUARDADOS);
  console.log(`[${ev.id}] ${ev.type} @${ev.tiktokUser} ${ev.text}${ev.coins ? " " + ev.coins + " moedas" : ""}${ev.likeCount ? " " + ev.likeCount + " likes" : ""}`);
}

// --- servidor pro Roblox ---
http
  .createServer((req, res) => {
    const url = new URL(req.url, "http://x");
    if (url.pathname !== "/events") {
      res.writeHead(404).end();
      return;
    }
    if (req.headers["x-secret"] !== SECRET) {
      res.writeHead(401).end();
      return;
    }
    ultimoPolling = Date.now();
    const after = Number(url.searchParams.get("after") || 0);
    const novos = eventos.filter((e) => e.id > after).slice(0, POR_PEDIDO);
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify({ bootId, events: novos }));
  })
  .listen(PORT, () => console.log(`Ponte ouvindo em http://localhost:${PORT}/events ${FAKE ? "(modo --fake)" : "(live @" + TIKTOK_USER + ")"}`));

// sinal de vida: Roblox parou de buscar?
setInterval(() => {
  if (Date.now() - ultimoPolling > 60000) console.log("ALERTA: ROBLOX PAROU (60 s sem polling)");
}, 30000);

// --- origem dos eventos ---
if (FAKE) {
  const nicks = ["Roblox", "builderman", "rafaelcpret", "kkkkk entra eu", "nick_que_nao_existe_123", "Shedletsky", "@stickmasterluke", "oi"];
  const quem = () => "fake_" + Math.floor(Math.random() * 40);
  setInterval(() => {
    const r = Math.random();
    if (r < 0.75) publicar({ type: "chat", tiktokUser: quem(), text: nicks[Math.floor(Math.random() * nicks.length)] });
    else if (r < 0.9) publicar({ type: "like", tiktokUser: quem(), likeCount: 1 + Math.floor(Math.random() * 15) });
    else if (r < 0.93) publicar({ type: "follow", tiktokUser: quem() });
    else {
      // um de cada faixa da tabelinha do jogo
      const [coins, giftName] = [[1, "Rose"], [5, "Finger Heart"], [10, "Drone"], [20, "UFO"], [30, "Doughnut"], [50, "Meteoro"], [99, "Paper Crane"], [100, "Rolo"], [199, "Catapulta"], [299, "Foguete"], [500, "Money Gun"], [1000, "Galaxy"]][Math.floor(Math.random() * 12)];
      publicar({ type: "gift", tiktokUser: quem(), coins, giftName });
    }
  }, 1500);
} else {
  if (!TIKTOK_USER) {
    console.error("Falta TIKTOK_USER no .env (o @ da conta que faz a live, sem o @).");
    process.exit(1);
  }
  const { TikTokLiveConnection, WebcastEvent, ControlEvent } = require("tiktok-live-connector");
  // SIGN_API_KEY (EulerStream, grátis) só é preciso se a conexão reclamar de limite/assinatura
  const conexao = new TikTokLiveConnection(TIKTOK_USER, { enableExtendedGiftInfo: false, signApiKey: process.env.SIGN_API_KEY || undefined });

  // lib 2.x usa o proto v3: @ = user.displayId, texto = content, likes = count, presente = gift.*; o "||" cobre o formato antigo
  const arroba = (d) => d.user?.displayId || d.user?.uniqueId;
  conexao.on(WebcastEvent.CHAT, (d) => publicar({ type: "chat", tiktokUser: arroba(d), text: d.content ?? d.comment }));
  conexao.on(WebcastEvent.LIKE, (d) => publicar({ type: "like", tiktokUser: arroba(d), likeCount: d.count ?? d.likeCount }));
  conexao.on(WebcastEvent.SOCIAL, (d) => {
    if (String(d.common?.displayText?.key || d.displayType || "").includes("follow")) publicar({ type: "follow", tiktokUser: arroba(d) });
  });
  conexao.on(WebcastEvent.GIFT, (d) => {
    const gift = d.gift || d.giftDetails || {};
    // combo só conta no fim (repeatEnd), com o total
    if ((gift.type ?? gift.giftType) === 1 && !d.repeatEnd) return;
    const coins = (gift.diamondCount || 0) * (d.repeatCount || 1);
    publicar({ type: "gift", tiktokUser: arroba(d), coins, giftName: String(gift.name || gift.giftName || d.giftName || "") });
  });

  // reconexão pra sempre: 5 s, 10 s, 30 s, depois a cada 60 s
  const esperas = [5, 10, 30];
  let tentativa = 0;
  async function conectar() {
    try {
      const estado = await conexao.connect();
      tentativa = 0;
      console.log(`Conectado na live de @${TIKTOK_USER} (sala ${estado.roomId})`);
    } catch (err) {
      const s = esperas[tentativa] ?? 60;
      tentativa++;
      console.log(`Não conectou (${err?.message || err}). Tentando de novo em ${s} s...`);
      setTimeout(conectar, s * 1000);
    }
  }
  conexao.on(ControlEvent.DISCONNECTED, () => {
    console.log("Desconectou do TikTok.");
    setTimeout(conectar, 5000);
  });
  conectar();
}

// --- túnel automático: abre o cloudflared, pega o endereço e entrega pro jogo sozinho ---
// Com ROBLOX_API_KEY + UNIVERSE_ID no .env, grava o endereço no DataStore "Ponte" (o mesmo do /ponte);
// o jogo lê de 30 em 30 s. Sem chave: copia "/ponte <url>" pra colar no chat, como antes.
const { spawn } = require("child_process");
const crypto = require("crypto");

async function entregarUrl(url) {
  const chave = process.env.ROBLOX_API_KEY;
  const universo = process.env.UNIVERSE_ID;
  if (!chave || !universo) {
    const cmd = "/ponte " + url;
    const clip = spawn("clip");
    clip.on("error", () => {});
    clip.stdin.on("error", () => {});
    clip.stdin.end(cmd);
    console.log(`\n  COPIADO! Cole no chat do jogo:  ${cmd}\n  (com ROBLOX_API_KEY e UNIVERSE_ID no .env isso fica automático)\n`);
    return;
  }
  const corpo = JSON.stringify(url);
  const md5 = crypto.createHash("md5").update(corpo).digest("base64");
  const api = `https://apis.roblox.com/datastores/v1/universes/${universo}/standard-datastores/datastore/entries/entry?datastoreName=Ponte&entryKey=url`;
  for (let tentativa = 1; tentativa <= 5; tentativa++) {
    try {
      const r = await fetch(api, { method: "POST", headers: { "x-api-key": chave, "content-type": "application/json", "content-md5": md5 }, body: corpo });
      if (r.ok) {
        console.log(`\n  ENDEREÇO ENTREGUE PRO JOGO: ${url}\n  (o jogo pega sozinho em até 30 s; não precisa colar nada)\n`);
        return;
      }
      console.log(`Roblox recusou o endereço (HTTP ${r.status}): ${await r.text()}`);
    } catch (err) {
      console.log("Falhou mandar o endereço pro Roblox:", err?.message || err);
    }
    await new Promise((ok) => setTimeout(ok, 10000));
  }
}

if (process.env.TUNEL !== "0") {
  const caminhos = [
    "cloudflared",
    path.join(process.env["ProgramFiles(x86)"] || "C:\\Program Files (x86)", "cloudflared", "cloudflared.exe"),
    path.join(process.env.ProgramFiles || "C:\\Program Files", "cloudflared", "cloudflared.exe"),
  ];
  let qual = 0;
  let tunel = null;
  const abrirTunel = () => {
    const cf = spawn(caminhos[qual], ["tunnel", "--url", `http://localhost:${PORT}`]);
    tunel = cf;
    let abriu = false;
    let achou = false;
    const ler = (buf) => {
      const m = String(buf).match(/https:\/\/[a-z0-9-]+\.trycloudflare\.com/);
      if (m && !achou) {
        achou = true;
        entregarUrl(m[0]);
      }
    };
    cf.stdout.on("data", ler);
    cf.stderr.on("data", ler);
    cf.on("spawn", () => {
      abriu = true;
      console.log("Abrindo o túnel... (o endereço sai em alguns segundos)");
    });
    cf.on("error", (err) => {
      if (!abriu && qual < caminhos.length - 1) {
        qual++;
        abrirTunel();
      } else if (!abriu) {
        console.log("Não achei o cloudflared. Instale com: winget install Cloudflare.cloudflared");
      }
    });
    cf.on("exit", () => {
      if (!abriu) return;
      console.log("Túnel fechou. Abrindo outro em 5 s...");
      setTimeout(abrirTunel, 5000);
    });
  };
  abrirTunel();
  process.on("exit", () => tunel?.kill());
}
