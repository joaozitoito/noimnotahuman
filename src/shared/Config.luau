-- Todos os números ajustáveis do jogo ficam aqui.
return {
	-- posições no mapa (studs). A casa fica em Z > 0; a trilha vai pra Z negativo.
	MARCA = Vector3.new(0, 3, -9), -- onde o visitante para na frente da janela
	FILA_INICIO_Z = -22, -- 1º lugar da fila
	FILA_ESPACO = 7, -- distância entre os lugares
	FILA_VISIVEL = 4, -- quantos ficam parados na trilha (pré-carregados)
	SURGE_Z = -110, -- de onde os novos vêm andando, lá no fundo
	PORTA = Vector3.new(18, 3, -13), -- pra onde o aprovado anda (sai de cena à direita)

	-- tempos do ciclo (segundos), seção 3 do documento
	VELOCIDADE = 11,
	VELOCIDADE_LONGE = 24, -- corre quando está a mais de LONGE studs do lugar (vem do fundo, fila andou)
	LONGE = 12,
	TEMPO_SCAN = 1, -- holograma azul na plataforma antes do laudo
	TEMPO_INSPECAO = 3, -- itens pipocando na grade + valor contando
	MAX_ITENS = 10,
	TEMPO_ROLETA = 2.4, -- roda gira 5 voltas e desacelera
	TEMPO_VEREDITO = 2,

	-- reprovado voando
	FORCA_VOO = Vector3.new(15, 95, -70), -- pra cima, pouco pro lado (a tela 9:16 é estreita) e pra trás (quintal)
	SUMIR_DEPOIS = 3,
	FREEZE = 0.3,

	-- animações padrão R15 do Roblox
	ANIM_OLHAR = "rbxassetid://507766666", -- idle olhando em volta
	ANIM_COMEMORAR = "rbxassetid://507770677", -- cheer
	ANIM_TCHAU = "rbxassetid://507770239",
	ANIM_APONTAR = "rbxassetid://507770453",
	ANIM_RIR = "rbxassetid://507770818",
	-- pose/emote quando chega na janela (sorteado)
	ANIM_CHEGADA = { "rbxassetid://507770239", "rbxassetid://507770453", "rbxassetid://507770818", "rbxassetid://507770677", "rbxassetid://507776043", "rbxassetid://507777268" },
	ANIM_APROVADO = "rbxassetid://97090370019340", -- passinho do Jamal (emote "Passinho do Jamal" do catálogo, EMOVA)
	ANIM_DANCAS = { "rbxassetid://507776043", "rbxassetid://507777268" }, -- /e dance2, dance3 (aprovado comum)

	-- falas bobas no balãozinho (GDD: jogo pra assistir rindo)
	FALAS_CHEGADA = { "oi sou humano 100%", "abre aí rapidinho", "eu juro que sou gente", "tem wifi?", "vim pela pizza", "não sou um robô", "boa noite humano", "pode confiar", "só quero um copo d'água", "eu moro aqui do lado" },
	FALAS_APROVADO = { "UHUUL", "EU SABIA", "sou humano mesmo kkk", "mamãe olha eu", "GG" },
	FALAS_REPROVADO = { "NÃÃÃO", "AAAAAAA", "MAS EU SOU HUMANO", "isso é golpe", "me solta", "mamãeee" },
	ZOEIRA_FILA = { 2, 5 }, -- a cada tantos segundos alguém da fila faz uma graça

	-- veredito (seção 5): faixa de preço -> classificação e chance base de ser humano
	FAIXAS_PRECO = {
		{ ate = 15, nome = "POBRETÃO", chance = 0.45 },
		{ ate = 250, nome = "CIDADÃO COMUM", chance = 0.55 },
		{ ate = 1500, nome = "ARRUMADINHO", chance = 0.50 },
		{ ate = math.huge, nome = "OSTENTAÇÃO", chance = 0.35 },
	},
	ID_HEADLESS = 134082579, -- Headless Horseman (cabeça)
	ID_KORBLOX = 139607718, -- Korblox Deathspeaker (perna direita)
	OURO_MIN = 2000, -- chuva de dinheiro dourada: só avatar de 2k+ R$ aprovado...
	OURO_CHANCE = 0.5, -- ...e mesmo assim é sorte
	CHANCE_QUASE = 0.25, -- roleta para colada na borda da zona ("POR UM FIO!")

	-- presentes por valor (moedas somadas da pessoa); vale o maior degrau alcançado (tabelinha da live)
	PRESENTE_MALUCA = 5, -- roleta maluca no julgamento dela
	PRESENTE_BONUS = 30, -- +BONUS_CHANCE de ser aprovado
	BONUS_CHANCE = 0.2,
	PRESENTE_GARANTIDO = 99, -- aprovação garantida
	PRESENTE_OURO = 500, -- aprovação + chuva de ouro
	LIKES_APAGAO = 500, -- a cada tantas curtidas da live, o próximo julgamento tem APAGÃO

	-- narração do porteiro: um mp3 só com as 29 falas (audio/porteiro.mp3); 0 = sem voz até subir o áudio
	NARRACAO_ID = 112153333077865,
	NARRACAO2_ID = 126639843402299, -- audio/porteiro2.mp3 (falas extras); 0 = só o primeiro
	NARRACAO_VOLUME = 1,
	FALA_PAUSA = 6, -- silêncio mínimo entre uma fala e outra
	CTA_INTERVALO = 90, -- de tanto em tanto tempo o porteiro chama o chat (nick / presente)

	-- eventos aleatórios pra o ciclo não ser sempre igual (nunca o mesmo duas vezes seguidas)
	EVENTO_CHANCE = 0.5,
	TEMPO_APAGAO = 1.8, -- luz cai antes do veredito
	EXTRA_MALUCA = 1.6, -- roleta maluca gira mais e dá ré
	PERGUNTAS = {
		{ p = "QUANTO É 2 + 2?", r = { "PEIXE", "22", "sim", "depende do dia" } },
		{ p = "VOCÊ É HUMANO?", r = { "não", "talvez", "sim (mentira)", "bip bop" } },
		{ p = "QUAL SEU NOME?", r = { "humano", "esqueci", "o mesmo de ontem" } },
		{ p = "QUE DIA É HOJE?", r = { "terça de 1987", "dia de pizza", "ontem" } },
		{ p = "O QUE VOCÊ COME?", r = { "pilha", "gente", "arroz e parafuso" } },
	},

	-- eventos novos (update de interação)
	ESCALA_GIGANTE = 1.7,
	ESCALA_MINI = 0.45,
	-- diretor de eventos: peso 3 = comum, 2 = incomum, 1 = raro; não repete nos últimos 3 visitantes
	EVENTOS_PESO = {
		pergunta = 3, festa = 3, bolas = 3, maluca = 3,
		furafila = 2, gigante = 2, mini = 2, gemeo = 2, invisivel = 2, turbo = 2,
		gaiola = 2, meteoro = 2, drone = 2,
		apagao = 1,
	},
	FAMILIA = { gigante = "tamanho", mini = "tamanho" }, -- mesma família não sai em seguida
	-- jeito de sair do reprovado (modelos do Blender em ReplicatedStorage > Eventos)
	SAIDAS = { voo = 3, bigorna = 1, foguete = 1, alcapao = 1, catapulta = 1 },
	TURBO_VOO = 2.2, -- LANÇAMENTO TURBO: reprovado voa tantas vezes mais forte
	BOLAS = 18, -- CHOVEU BOLA

	-- reação na hora a cada presente (moedas do presente, não somadas)
	PRESENTE_TERREMOTO = 30, -- tela treme e a fila pula
	PRESENTE_CHUVA = 500, -- chuva de ouro na hora
	-- degraus por presente (vale o maior que couber; os de baixo continuam: fura-fila, maluca, terremoto)
	PRESENTE_DRONE = 10, -- DRONE escaneia o próximo visitante da janela
	PRESENTE_UFO = 20, -- UFO abduz quem está na janela e quem mandou rouba a vez
	PRESENTE_METEORO = 50, -- METEORO cai na fila na hora
	PRESENTE_ROLO = 100, -- ROLO COMPRESSOR atropela a fila inteira
	PRESENTE_CATAPULTA = 199, -- quem está na janela sai de CATAPULTA no veredito (aprovado ou não)
	PRESENTE_FOGUETE = 299, -- quem está na janela sai de FOGUETE no veredito
	-- presente caro (um só, não somado) toca cinemática dedicada; cada degrau = mais longa e mais exagerada
	CINEMATICA_NIVEIS = {
		{ min = 500, dur = 6 },
		{ min = 1000, dur = 8 }, -- Galáxia
		{ min = 5000, dur = 10 },
		{ min = 20000, dur = 13 }, -- Leão, Universo
	},
	-- barra de HYPE: moedas enchem, cai devagar; cheia = MODO CAOS (evento em todo visitante)
	HYPE_META = 150,
	HYPE_CAI = 1, -- moedas por segundo que a barra perde
	CAOS_VISITANTES = 3,

	DICAS = { -- rodam embaixo do mural da fila
		"comenta seu NICK do Roblox pra entrar na fila",
		"🎁 presente = fura-fila e roleta maluca",
		"🚁 10 moedas = DRONE escaneia o próximo",
		"🛸 20 moedas = UFO rouba a vez de quem tá na janela",
		"☄️ 50 moedas = METEORO na fila",
		"🚧 100 moedas = ROLO COMPRESSOR na fila",
		"🪨 199 moedas = CATAPULTA em quem tá na janela",
		"🚀 299 moedas = FOGUETE em quem tá na janela",
		"❤️ curtidas enchem a barra do APAGÃO",
	},

	-- fila vazia: andarilhos (UserIds conhecidos); falhou carregar = avatar padrão
	ANDARILHOS = { 1, 156, 261, 3, 16 },
	AMIGOS_DE = "rafaelcpret", -- andarilhos vêm da friendlist dessa conta; nil = só a lista acima
	MAX_AMIGOS = 200,

	-- fila da live (GDD §4)
	FILA_MAX = 30,
	COOLDOWN = 120, -- segundos até a mesma pessoa poder entrar de novo

	-- ponte (GDD §9.1): URL/segredo nos atributos PonteUrl/PonteSegredo do ServerStorage
	POLL = 1,
	SIMULAR_NO_STUDIO = true, -- sem PonteUrl, o Studio inventa comentários pra testar
	SIM_INTERVALO = NumberRange.new(2, 6),
}
