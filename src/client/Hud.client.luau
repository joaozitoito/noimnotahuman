-- HUD do julgamento: ficha do sujeito (foto, valor contando, nota), grade de itens com preço,
-- laudo, roleta do veredito e carimbo. Tudo dentro da área 9:16 e longe da lateral direita (botões do TikTok).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Fx = ReplicatedStorage:WaitForChild("Fx")

local VERDE = Color3.fromRGB(60, 255, 120)
local VERMELHO = Color3.fromRGB(255, 50, 50)
local BRANCO = Color3.fromRGB(230, 255, 235)
local OURO = Color3.fromRGB(255, 205, 60)
local FUNDO = Color3.fromRGB(10, 14, 20)
local rng = Random.new()

-- efeitos sonoros (biblioteca grátis do Roblox: Pro Sound Effects / APM)
local SoundService = game:GetService("SoundService")
local SONS = {
	item = { "rbxassetid://9114213410", 0.5 },
	tique = { "rbxassetid://9126016225", 0.35 },
	carimbo = { "rbxassetid://9114026047", 1 },
	humano = { "rbxassetid://1841800152", 0.6 },
	visitante = { "rbxassetid://85047859986879", 0.6 },
	voo = { "rbxassetid://9126229255", 0.8 },
	apagao = { "rbxassetid://9117869243", 0.9 },
	fio = { "rbxassetid://9125648149", 0.7 },
	caixa = { "rbxassetid://9113728049", 0.8 },
}
local sons: { [string]: Sound } = {}
for nome, d in SONS do
	local snd = Instance.new("Sound")
	snd.Name = "Sfx_" .. nome
	snd.SoundId = d[1]
	snd.Volume = d[2]
	snd.Parent = SoundService
	sons[nome] = snd
end
local function tocar(nome: string, tom: number?)
	local snd = sons[nome]
	if not snd then return end
	if tom then
		local c = snd:Clone() -- tom diferente sem cortar o que já está tocando
		c.PlaybackSpeed = tom
		c.Parent = SoundService
		c:Play()
		c.Ended:Once(function() c:Destroy() end)
	else
		SoundService:PlayLocalSound(snd)
	end
end

-- narração do porteiro: um áudio só com as falas em sequência; cada fala = {início, fim} em segundos
local FALAS = {
	{ 0.0, 1.45 }, { 2.95, 5.25 }, { 6.2, 9.3 }, { 9.78, 11.6 }, { 12.05, 14.1 }, -- 1-5 chegada
	{ 14.53, 16.7 }, { 17.02, 19.05 }, { 19.33, 22.55 }, { 22.93, 24.7 }, -- 6-9 inspeção (8 = roupa padrão)
	{ 25.1, 26.5 }, { 26.93, 28.55 }, { 28.88, 31.35 }, -- 10-12 roleta
	{ 31.73, 33.45 }, { 33.73, 35.85 }, { 36.13, 37.95 }, { 38.2, 40.85 }, -- 13-16 humano
	{ 41.3, 43.2 }, { 43.55, 45.4 }, { 45.75, 47.42 }, { 47.7, 50.26 }, -- 17-20 visitante
	{ 50.4, 52.5 }, { 52.78, 54.89 }, { 54.93, 57.14 }, { 57.25, 59.45 }, { 59.49, 61.13 }, -- 21 fio, 22 pergunta, 23 fura-fila, 24 apagão, 25 maluca
	{ 61.15, 63.93 }, { 63.96, 66.73 }, { 66.77, 68.58 }, { 68.66, 71.36 }, -- 26-27 chamada, 28 presente, 29 fila vazia
}
local GRUPOS = {
	chegada = { 1, 2, 3, 4, 5 },
	itens = { 6, 7, 9 },
	padrao = { 8 },
	roleta = { 10, 11, 12 },
	humano = { 13, 14, 15, 16 },
	visitante = { 17, 18, 19, 20 },
	fio = { 21 },
	pergunta = { 22 },
	furafila = { 23 },
	apagao = { 24 },
	maluca = { 25 },
	chamada = { 26, 27 },
	presente = { 28 },
}
-- falas extras (audio/porteiro2.mp3): { momento, início, fim já com folga } em segundos
local FALAS2 = {
	{ "chegada", 0.03, 1.39 }, { "chegada", 2.43, 4.75 }, { "chegada", 5.57, 7.74 }, { "chegada", 8.37, 9.26 },
	{ "chegada", 9.95, 12.19 }, { "itens", 13.04, 14.99 }, { "itens", 15.71, 17.71 }, { "itens", 18.47, 20.43 },
	{ "itens", 21.19, 23.51 }, { "padrao", 24.15, 26.23 }, { "padrao", 26.59, 30.19 }, { "roleta", 30.48, 31.87 },
	{ "roleta", 32.64, 34.66 }, { "roleta", 34.73, 36.1 }, { "roleta", 36.17, 38.65 }, { "humano", 39.33, 41.51 },
	{ "humano", 41.77, 43.23 }, { "humano", 43.65, 45.19 }, { "humano", 45.36, 47.35 }, { "visitante", 47.59, 48.75 },
	{ "visitante", 49.31, 50.99 }, { "visitante", 51.2, 52.91 }, { "visitante", 53.11, 54.55 }, { "fio", 54.72, 57.31 },
	{ "fio", 57.51, 58.89 }, { "pergunta", 58.96, 60.97 }, { "apagao", 61.04, 62.51 }, { "maluca", 62.74, 65.07 },
	{ "furafila", 65.28, 66.83 }, { "chamada", 66.95, 69.27 }, { "chamada", 69.43, 71.91 }, { "chamada", 72.08, 74.39 },
	{ "presente", 74.46, 77.06 }, { "presente", 77.13, 79.86 },
}
local function novaVoz(id: number, nome: string): Sound?
	if id == 0 then return nil end
	local snd = Instance.new("Sound")
	snd.Name = nome
	snd.SoundId = "rbxassetid://" .. id
	snd.Volume = Config.NARRACAO_VOLUME
	snd.Parent = SoundService
	return snd
end
-- banco por momento: { som, início, fim }; o 2º áudio (falas extras) entra quando tiver ID
local banco: { [string]: { { any } } } = {}
local voz1, voz2 = novaVoz(Config.NARRACAO_ID, "Porteiro"), novaVoz(Config.NARRACAO2_ID, "Porteiro2")
for grupo, ns in GRUPOS do
	banco[grupo] = {}
	if voz1 then
		for _, n in ns do
			-- vai do fim da fala anterior até o começo da próxima: a fala sai inteira mesmo se a marcação errar um pouco
			local ini = math.max(FALAS[n][1] - 0.12, n > 1 and FALAS[n - 1][2] + 0.02 or 0)
			local fim = FALAS[n + 1] and FALAS[n + 1][1] - 0.1 or FALAS[n][2] + 0.8
			table.insert(banco[grupo], { voz1, ini, fim })
		end
	end
end
if voz2 then
	for i, f in FALAS2 do
		local fim = FALAS2[i + 1] and FALAS2[i + 1][2] - 0.1 or f[3] + 0.8
		table.insert(banco[f[1]], { voz2, math.max(f[2] - 0.1, 0), fim })
	end
end
-- respiro: depois de cada fala o porteiro fica quieto FALA_PAUSA s; chance de falar em cada momento (1 = sempre)
local CHANCE_FALA = {
	chegada = 1, itens = 1, padrao = 1, roleta = 1, humano = 1, visitante = 1,
} -- eventos, fio, presente e chamada sempre
local falaVez, ultimaFala, livreEm = 0, 0, 0
local recentes: { [string]: { any } } = {} -- últimas falas de cada momento, pra não repetir
local tocando: Sound? = nil
local function falar(grupo: string)
	local g = banco[grupo]
	if not g or #g == 0 or os.clock() < livreEm then return end
	if rng:NextNumber() > (CHANCE_FALA[grupo] or 1) then return end
	local rec = recentes[grupo] or {}
	recentes[grupo] = rec
	local livres = {}
	for _, f in g do
		if not table.find(rec, f) then table.insert(livres, f) end
	end
	local f = livres[rng:NextInteger(1, #livres)]
	table.insert(rec, f)
	if #rec > math.floor(#g / 2) then table.remove(rec, 1) end -- evita repetir as últimas metade das falas do momento
	local snd, ini, fim = f[1], f[2], f[3]
	if tocando and tocando ~= snd then tocando:Stop() end
	tocando = snd
	falaVez += 1
	local vez = falaVez
	ultimaFala = os.clock()
	livreEm = ultimaFala + (fim - ini) + Config.FALA_PAUSA
	snd.TimePosition = ini
	snd:Play()
	-- para pela posição do áudio (não por relógio): se o som demorar a começar, a fala não corta
	task.spawn(function()
		while falaVez == vez and snd.IsPlaying and snd.TimePosition < fim do task.wait() end
		if falaVez == vez then snd:Stop() end
	end)
end

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false

local area = Instance.new("Frame")
area.BackgroundTransparency = 1
area.AnchorPoint = Vector2.new(0.5, 0.5)
area.Position = UDim2.fromScale(0.5, 0.5)
area.Size = UDim2.fromScale(1, 1)
local ar = Instance.new("UIAspectRatioConstraint")
ar.AspectRatio = 9 / 16
ar.Parent = area
area.Parent = gui

local function tween(obj: Instance, t: number, props: { [string]: any }, estilo: Enum.EasingStyle?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function label(parent: Instance, pos: UDim2, size: UDim2, cor: Color3, fonte: Enum.Font): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = pos
	t.Size = size
	t.Font = fonte
	t.TextScaled = true
	t.TextColor3 = cor
	t.TextStrokeTransparency = 0
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = ""
	t.Parent = parent
	return t
end

local function painel(parent: Instance, pos: UDim2, size: UDim2): Frame
	local f = Instance.new("Frame")
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = FUNDO
	f.BackgroundTransparency = 0.08
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.12, 0)
	c.Parent = f
	local b = Instance.new("UIStroke")
	b.Color = Color3.new(1, 1, 1)
	b.Transparency = 0.86
	b.Thickness = 2
	b.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	b.Parent = f
	f.Parent = parent
	return f
end

local function escalaDe(obj: Instance): UIScale
	local s = Instance.new("UIScale")
	s.Parent = obj
	return s
end

-- moedinha "R$" dourada
local function moeda(parent: Instance, pos: UDim2, size: UDim2)
	local m = Instance.new("TextLabel")
	m.Position = pos
	m.Size = size
	m.BackgroundColor3 = OURO
	m.BorderSizePixel = 0
	m.Font = Enum.Font.GothamBlack
	m.Text = "R$"
	m.TextScaled = true
	m.TextColor3 = Color3.fromRGB(120, 80, 0)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = m
	local q = Instance.new("UIAspectRatioConstraint")
	q.Parent = m
	local aro = Instance.new("UIStroke")
	aro.Color = Color3.fromRGB(138, 90, 0)
	aro.Thickness = 2
	aro.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	aro.Parent = m
	m.Parent = parent
	return m
end

-- ficha do sujeito (canto superior esquerdo, abaixo do REC/relógio)
local ficha = painel(area, UDim2.fromScale(0.04, 0.172), UDim2.fromScale(0.56, 0.12))
ficha.Visible = false
local fichaEscala = escalaDe(ficha)

local emoji = label(ficha, UDim2.fromScale(0.03, 0.04), UDim2.fromScale(0.2, 0.5), BRANCO, Enum.Font.GothamBlack)
emoji.TextXAlignment = Enum.TextXAlignment.Center
emoji.TextStrokeTransparency = 1
local emojiEscala = escalaDe(emoji)
local nota = label(ficha, UDim2.fromScale(0.03, 0.5), UDim2.fromScale(0.2, 0.2), BRANCO, Enum.Font.GothamBlack)
nota.TextXAlignment = Enum.TextXAlignment.Center

moeda(ficha, UDim2.fromScale(0.26, 0.1), UDim2.fromScale(0.12, 0.36))
local valor = label(ficha, UDim2.fromScale(0.41, 0.06), UDim2.fromScale(0.57, 0.44), OURO, Enum.Font.GothamBlack)
local valorEscala = escalaDe(valor)

local foto = Instance.new("ImageLabel")
foto.Position = UDim2.fromScale(0.26, 0.56)
foto.Size = UDim2.fromScale(0.3, 0.38)
foto.BackgroundColor3 = Color3.fromRGB(40, 50, 60)
foto.BorderSizePixel = 0
local fc = Instance.new("UICorner")
fc.CornerRadius = UDim.new(1, 0)
fc.Parent = foto
local aroFoto = Instance.new("UIStroke")
aroFoto.Color = OURO
aroFoto.Thickness = 3
aroFoto.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
aroFoto.Parent = foto
local fq = Instance.new("UIAspectRatioConstraint")
fq.Parent = foto
foto.Parent = ficha
-- sem foto (avatar padrão): interrogação no lugar
local semFoto = label(foto, UDim2.fromScale(0.2, 0.15), UDim2.fromScale(0.6, 0.7), BRANCO, Enum.Font.GothamBlack)
semFoto.TextXAlignment = Enum.TextXAlignment.Center
semFoto.Text = "?"
local nome = label(ficha, UDim2.fromScale(0.44, 0.56), UDim2.fromScale(0.53, 0.2), BRANCO, Enum.Font.GothamBlack)
local classe = label(ficha, UDim2.fromScale(0.44, 0.77), UDim2.fromScale(0.53, 0.16), OURO, Enum.Font.GothamBlack)

-- grade de itens (coluna à direita do visitante, antes da faixa dos botões do TikTok)
local grade = Instance.new("Frame")
grade.BackgroundTransparency = 1
grade.Position = UDim2.fromScale(0.655, 0.2)
grade.Size = UDim2.fromScale(0.215, 0.34)
grade.Parent = area
local COLUNAS, LINHAS = 2, 5
local tiles = {}
for i = 1, Config.MAX_ITENS do
	local col = (i - 1) % COLUNAS
	local lin = (i - 1) // COLUNAS
	local t = painel(grade, UDim2.fromScale(col / COLUNAS + 0.02, lin / LINHAS + 0.01), UDim2.fromScale(1 / COLUNAS - 0.04, 1 / LINHAS - 0.02))
	t.Visible = false
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Position = UDim2.fromScale(0.15, 0.02)
	img.Size = UDim2.fromScale(0.7, 0.7)
	img.Parent = t
	-- o acessório de verdade, em 3D, girando dentro do quadrinho
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Position = UDim2.fromScale(0.04, -0.06)
	vp.Size = UDim2.fromScale(0.92, 0.86)
	vp.Ambient = Color3.fromRGB(170, 170, 170)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-1, -1.5, -1)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	vp.Parent = t
	moeda(t, UDim2.fromScale(0.1, 0.75), UDim2.fromScale(0.2, 0.17))
	local p = label(t, UDim2.fromScale(0.32, 0.72), UDim2.fromScale(0.6, 0.24), OURO, Enum.Font.GothamBlack)
	tiles[i] = { frame = t, img = img, vp = vp, cam = cam, preco = p, escala = escalaDe(t), peca = nil :: BasePart?, t0 = 0, giro0 = 0 }
end

-- põe uma cópia solta do Handle do acessório no viewport e enquadra pelo tamanho
local function montar3D(tile, acc: Instance?): boolean
	if tile.peca then tile.peca:Destroy() tile.peca = nil end
	local h = acc and acc:FindFirstChild("Handle")
	if not (h and h:IsA("BasePart")) then return false end
	local c = h:Clone()
	for _, d in c:GetChildren() do
		if not (d:IsA("DataModelMesh") or d:IsA("SurfaceAppearance") or d:IsA("Decal")) then d:Destroy() end
	end
	c.Anchored = true
	c.Transparency = 0
	c.CFrame = CFrame.new()
	c.Parent = tile.vp
	local ext = c.Size
	local m = c:FindFirstChildOfClass("SpecialMesh")
	if m then ext *= m.Scale end
	local r = math.max(ext.Magnitude * 0.5, 0.2)
	local d = r / math.tan(math.rad(tile.cam.FieldOfView / 2)) * 1.05
	tile.cam.CFrame = CFrame.lookAt(Vector3.new(0, r * 0.35, d), Vector3.zero)
	tile.peca = c
	return true
end

-- entra girando rápido (2 voltas desacelerando), depois fica rodando devagar e flutuando
RunService.RenderStepped:Connect(function()
	local agora = os.clock()
	for _, tile in tiles do
		local pc = tile.peca
		if pc and tile.frame.Visible then
			local t = agora - tile.t0
			local entrada = 1 - (1 - math.min(t / 0.7, 1)) ^ 3
			local ang = tile.giro0 + entrada * math.pi * 4 + t * 1.2
			pc.CFrame = CFrame.new(0, math.sin(t * 2.6) * 0.06 * pc.Size.Magnitude, 0) * CFrame.Angles(0.18, ang, 0)
		end
	end
end)

-- laudo (classificação e anomalias)
local laudo = painel(area, UDim2.fromScale(0.05, 0.68), UDim2.fromScale(0.83, 0.07)) -- abaixo do corpo, onde a roleta entra depois
laudo.Visible = false
local linhas = {}
for i = 1, 2 do
	linhas[i] = label(laudo, UDim2.fromScale(0.04, 0.08 + (i - 1) * 0.45), UDim2.fromScale(0.92, 0.38), BRANCO, Enum.Font.Code)
end

-- roleta redonda (design do Figma, frames 4 e 5): duas fatias lisas, HUMANO verde (chance) e
-- VISITANTE vermelho, aro escuro com borda dourada e lâmpadas, ponteiro dourado no topo.
-- Gira várias voltas, desacelera e para no alvo que o servidor decidiu.
local TIQUES, LAMPADAS = 24, 16
local VERDE_RODA = Color3.fromRGB(34, 197, 94)
local VERMELHO_RODA = Color3.fromRGB(220, 38, 38)

local function circulo(parent: Instance, tam: number, cor: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(tam, tam)
	f.BackgroundColor3 = cor
	f.BorderSizePixel = 0
	f.ZIndex = z
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	f.Parent = parent
	return f
end

-- Frame do tamanho do pai, girado: o que estiver "em cima" dele aponta pro ângulo (horário a partir do topo)
local function suporte(parent: Instance, ang: number, z: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundTransparency = 1
	f.Rotation = ang
	f.ZIndex = z
	f.Parent = parent
	return f
end

local roleta = Instance.new("Frame")
roleta.AnchorPoint = Vector2.new(0.5, 0.5)
roleta.Position = UDim2.fromScale(0.5, 0.74) -- centro da tela, embaixo, pra não roubar o foco do avatar
roleta.Size = UDim2.fromScale(0.42, 0.42)
roleta.BackgroundTransparency = 1
roleta.Visible = false
local quadrado = Instance.new("UIAspectRatioConstraint")
quadrado.AspectRatio = 1
quadrado.Parent = roleta
roleta.Parent = area
local roletaEscala = escalaDe(roleta)

-- raios atrás da roda: só aparecem no resultado
local raios = suporte(roleta, 0, 1)
raios.Size = UDim2.fromScale(1.75, 1.75)
raios.Visible = false
local barrasRaio = {}
for i = 0, 15 do
	local r = Instance.new("Frame")
	r.AnchorPoint = Vector2.new(0.5, 1)
	r.Position = UDim2.fromScale(0.5, 0.5)
	r.Size = UDim2.fromScale(0.07, 0.5)
	r.BorderSizePixel = 0
	r.ZIndex = 1
	local g = Instance.new("UIGradient") -- some na ponta
	g.Rotation = 90
	g.Transparency = NumberSequence.new(1, 0)
	g.Parent = r
	r.Parent = suporte(raios, i * 360 / 16, 1)
	table.insert(barrasRaio, r)
end

-- aro: anel escuro com borda dourada (fica parado; só a roda gira)
local anel = circulo(roleta, 1, Color3.fromRGB(22, 22, 32), 2)
local borda = Instance.new("UIStroke")
borda.Color = OURO
borda.Thickness = 4
borda.Parent = anel
local lampadas: { Frame } = {}
for i = 0, LAMPADAS - 1 do
	local l = circulo(suporte(anel, (i + 0.5) * 360 / LAMPADAS, 3), 0.045, BRANCO, 3)
	l.Position = UDim2.fromScale(0.5, 0.045)
	lampadas[i + 1] = l
end

-- roda que gira
local roda = circulo(roleta, 0.86, VERMELHO_RODA, 3)
roda.BackgroundTransparency = 1
-- fatia de ângulo qualquer = disco base + duas metades (gradiente com corte seco no meio)
local base = circulo(roda, 1, VERMELHO_RODA, 3)
local function metade(z: number): (Frame, UIGradient)
	local m = circulo(roda, 1, VERDE_RODA, z)
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.499, 0),
		NumberSequenceKeypoint.new(0.5, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = m
	return m, g
end
local meia1, grad1 = metade(4)
local meia2, grad2 = metade(5)

-- divisórias brancas nas bordas da fatia verde
local function divisoria(): Frame
	local s = suporte(roda, 0, 6)
	local d = Instance.new("Frame")
	d.AnchorPoint = Vector2.new(0.5, 1)
	d.Position = UDim2.fromScale(0.5, 0.5)
	d.Size = UDim2.fromScale(0.014, 0.5)
	d.BackgroundColor3 = Color3.new(1, 1, 1)
	d.BorderSizePixel = 0
	d.ZIndex = 6
	d.Parent = s
	return s
end
local div1, div2 = divisoria(), divisoria()

-- tiquezinhos na borda da roda (dão a sensação de velocidade)
for i = 0, TIQUES - 1 do
	local tq = Instance.new("Frame")
	tq.AnchorPoint = Vector2.new(0.5, 0)
	tq.Position = UDim2.fromScale(0.5, 0.02)
	tq.Size = UDim2.fromScale(0.008, 0.05)
	tq.BackgroundColor3 = Color3.new(1, 1, 1)
	tq.BackgroundTransparency = 0.45
	tq.BorderSizePixel = 0
	tq.ZIndex = 6
	tq.Parent = suporte(roda, i * 360 / TIQUES, 6)
end

-- rótulos: orbitam com a roda mas ficam sempre em pé
local function rotulo(texto: string): (Frame, TextLabel)
	local s = suporte(roda, 0, 7)
	local t = label(s, UDim2.fromScale(0.5, 0.17), UDim2.fromScale(0.34, 0.08), BRANCO, Enum.Font.GothamBlack)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.Text = texto
	t.ZIndex = 7
	return s, t
end
local supH, rotH = rotulo("HUMANO")
local supV, rotV = rotulo("VISITANTE")
local function endireitar()
	rotH.Rotation = -(supH.Rotation + roda.Rotation)
	rotV.Rotation = -(supV.Rotation + roda.Rotation)
end

-- brilho de volume por cima (parado)
local brilho = circulo(roleta, 0.86, Color3.new(1, 1, 1), 8)
local gB = Instance.new("UIGradient")
gB.Rotation = 90
gB.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.8),
	NumberSequenceKeypoint.new(0.45, 1),
	NumberSequenceKeypoint.new(1, 0.7),
})
gB.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0, 0, 0))
gB.Parent = brilho

-- miolo escuro com anel dourado
local miolo = circulo(roleta, 0.24, FUNDO, 9)
local mioloTexto = label(miolo, UDim2.fromScale(0.2, 0.18), UDim2.fromScale(0.6, 0.64), BRANCO, Enum.Font.GothamBlack)
mioloTexto.TextXAlignment = Enum.TextXAlignment.Center
mioloTexto.ZIndex = 9
local bM = Instance.new("UIStroke")
bM.Color = OURO
bM.Thickness = 4
bM.Parent = miolo
local mioloEscala = escalaDe(miolo)

-- ponteiro dourado fixo no topo
local ponteiro = Instance.new("TextLabel")
ponteiro.AnchorPoint = Vector2.new(0.5, 0.3)
ponteiro.Position = UDim2.fromScale(0.5, 0)
ponteiro.Size = UDim2.fromScale(0.17, 0.17)
ponteiro.BackgroundTransparency = 1
ponteiro.Font = Enum.Font.GothamBlack
ponteiro.TextScaled = true
ponteiro.Text = "▼"
ponteiro.TextColor3 = OURO
ponteiro.TextStrokeTransparency = 0
ponteiro.ZIndex = 10
ponteiro.Parent = roleta

local function pintarRoda(chance: number)
	local a = chance * 360
	-- metade visível com gradiente girado em ρ cobre os ângulos [180+ρ, 360+ρ]
	if a <= 180 then
		base.BackgroundColor3 = VERMELHO_RODA
		meia1.BackgroundColor3, grad1.Rotation = VERDE_RODA, 180 -- verde em [0,180]
		meia2.BackgroundColor3, grad2.Rotation = VERMELHO_RODA, a - 180 -- vermelho em [a, a+180]
	else
		base.BackgroundColor3 = VERDE_RODA
		meia1.BackgroundColor3, grad1.Rotation = VERMELHO_RODA, 0 -- vermelho em [180,360]
		meia2.BackgroundColor3, grad2.Rotation = VERDE_RODA, a - 360 -- verde em [a-180, a]
	end
	div1.Rotation, div2.Rotation = 0, a
	supH.Rotation = a / 2
	supV.Rotation = (a + 360) / 2
	roda.Rotation = 0
	endireitar()
	borda.Color = OURO
	bM.Color = OURO
	mioloTexto.Text = "?"
	mioloTexto.TextColor3 = BRANCO
	raios.Visible = false
	for i, l in lampadas do l.BackgroundColor3 = i % 2 == 0 and OURO or BRANCO end
end

-- "POR UM FIO!" e carimbo
local aviso = label(area, UDim2.fromScale(0.05, 0.495), UDim2.fromScale(0.83, 0.04), Color3.fromRGB(255, 220, 60), Enum.Font.GothamBlack)
aviso.TextXAlignment = Enum.TextXAlignment.Center

local carimbo = label(area, UDim2.fromScale(0.15, 0.54), UDim2.fromScale(0.7, 0.075), VERDE, Enum.Font.GothamBlack) -- logo acima da roleta, sem cobrir a roda
local contorno = Instance.new("UIStroke")
contorno.Thickness = 5
contorno.Parent = carimbo
carimbo.TextXAlignment = Enum.TextXAlignment.Center
carimbo.TextStrokeColor3 = Color3.new(0, 0, 0)
carimbo.ZIndex = 10
carimbo.Visible = false
local escala = escalaDe(carimbo)

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- balão de fala na tela: pequeno, sempre à ESQUERDA da cabeça (com rabinho apontando pra ela), sem cobrir o rosto,
-- e nunca sai da área 9:16 (nem encosta nos botões do TikTok à direita)
local baloes: { [Model]: { f: TextLabel, rabo: Frame, ate: number } } = {}
local function balao(rig: Model, texto: string, dur: number)
	if baloes[rig] then
		baloes[rig].f:Destroy()
		baloes[rig].rabo:Destroy()
	end
	local f = Instance.new("TextLabel")
	f.AutomaticSize = Enum.AutomaticSize.XY
	f.Size = UDim2.new()
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.TextColor3 = Color3.new(0, 0, 0)
	f.Font = Enum.Font.GothamBlack
	f.TextSize = math.max(area.AbsoluteSize.Y * 0.022, 12)
	f.TextWrapped = true
	f.ZIndex = 8
	f.Visible = false
	f.Text = texto
	local max = Instance.new("UISizeConstraint") -- fala comprida quebra em 2 linhas em vez de esticar
	max.MaxSize = Vector2.new(area.AbsoluteSize.X * 0.42, math.huge)
	max.Parent = f
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.45, 0)
	c.Parent = f
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, f.TextSize * 0.6)
	pad.PaddingRight = UDim.new(0, f.TextSize * 0.6)
	pad.PaddingTop = UDim.new(0, f.TextSize * 0.3)
	pad.PaddingBottom = UDim.new(0, f.TextSize * 0.3)
	pad.Parent = f
	local borda = Instance.new("UIStroke")
	borda.Thickness = 2
	borda.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borda.Parent = f
	f.Parent = area
	-- rabinho: quadrado girado atrás do balão, só a ponta aparece
	local rabo = Instance.new("Frame")
	rabo.AnchorPoint = Vector2.new(0.5, 0.5)
	rabo.Size = UDim2.fromOffset(f.TextSize * 0.7, f.TextSize * 0.7)
	rabo.Rotation = 45
	rabo.BackgroundColor3 = Color3.new(1, 1, 1)
	rabo.BorderSizePixel = 0
	rabo.ZIndex = 7
	rabo.Visible = false
	local bR = Instance.new("UIStroke")
	bR.Thickness = 2
	bR.Parent = rabo
	rabo.Parent = area
	local e = escalaDe(f)
	e.Scale = 0
	tween(e, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	baloes[rig] = { f = f, rabo = rabo, ate = os.clock() + dur }
end

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	local origem, tam = area.AbsolutePosition, area.AbsoluteSize
	if tam.X == 0 then return end
	for rig, b in baloes do
		local cabeca = rig.Parent and rig:FindFirstChild("Head") :: BasePart?
		if os.clock() > b.ate or not cabeca then
			b.f:Destroy()
			b.rabo:Destroy()
			baloes[rig] = nil
			continue
		end
		-- bordas esquerda/direita da cabeça na tela (o lado é o da câmera, vale em qualquer plano)
		local r = math.max(cabeca.Size.X, cabeca.Size.Z) * 0.5 + 0.35
		local lado = camera.CFrame.RightVector * r
		local pC = camera:WorldToViewportPoint(cabeca.Position)
		local pE = camera:WorldToViewportPoint(cabeca.Position - lado)
		local pT = camera:WorldToViewportPoint(cabeca.Position + camera.CFrame.UpVector * cabeca.Size.Y * 0.5)
		if pC.Z < 0 then
			b.f.Visible, b.rabo.Visible = false, false -- atrás da câmera
			continue
		end
		local function rel(v: Vector3): Vector2
			return Vector2.new((v.X - origem.X) / tam.X, (v.Y - origem.Y) / tam.Y)
		end
		local esq, topo = rel(pE), rel(pT)
		local largura = b.f.AbsoluteSize.X / tam.X
		local alto = b.f.AbsoluteSize.Y / tam.Y
		local MIN_X = 0.03
		-- sempre do lado esquerdo da cabeça (a direita é dos botões do TikTok); só desliza se encostar na borda
		local y = math.clamp(topo.Y, 0.03 + alto / 2, 0.97 - alto / 2)
		b.f.AnchorPoint = Vector2.new(1, 0.5)
		local x = math.clamp(esq.X, MIN_X + largura, 0.88)
		b.f.Position = UDim2.fromScale(x, y)
		-- rabinho na borda do balão virada pra cabeça, um pouco abaixo do meio
		b.rabo.Position = UDim2.fromScale(x, y + alto * 0.25)
		b.f.Visible, b.rabo.Visible = true, true
	end
end)

local function formatar(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
end

-- carinha pela nota de humanidade (0–10)
local CARAS = { "💀", "😬", "🤨", "😐", "🙂", "😄", "😎", "🤩" }
local function cara(n: number): string
	return CARAS[math.clamp(math.floor(n / 10 * (#CARAS - 1) + 0.5) + 1, 1, #CARAS)]
end

local function pop(s: UIScale, de: number, dur: number?)
	s.Scale = de
	tween(s, dur or 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- faixa de evento aleatório (PERGUNTA, APAGÃO, ROLETA MALUCA, FURA-FILA)
local faixa = Instance.new("Frame")
-- grande e no centro: pequena do lado ninguém via (10/12); fica um instante por cima da grade de itens
faixa.AnchorPoint = Vector2.new(0.5, 0.5)
faixa.Position = UDim2.fromScale(0.5, 0.355) -- logo abaixo da ficha (em 0.27 cobria o nome e as moedas do visitante)
faixa.Size = UDim2.fromScale(0.86, 0.095)
faixa.BackgroundColor3 = Color3.fromRGB(15, 10, 25)
faixa.BackgroundTransparency = 0.25
do
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0.2, 0)
	canto.Parent = faixa
	local borda = Instance.new("UIStroke")
	borda.Color = OURO
	borda.Thickness = 3
	borda.Parent = faixa
end
faixa.Visible = false
faixa.ZIndex = 21
faixa.Parent = area
local faixaEscala = escalaDe(faixa)
local faixaNome = label(faixa, UDim2.fromScale(0.04, 0.04), UDim2.fromScale(0.92, 0.56), OURO, Enum.Font.GothamBlack)
faixaNome.TextXAlignment = Enum.TextXAlignment.Center
faixaNome.ZIndex = 21
local faixaTexto = label(faixa, UDim2.fromScale(0.05, 0.58), UDim2.fromScale(0.9, 0.42), BRANCO, Enum.Font.GothamBlack)
faixaTexto.TextXAlignment = Enum.TextXAlignment.Center
faixaTexto.ZIndex = 21
local faixaVez = 0

-- apagão: tela escura piscando por cima de tudo (menos da faixa)
local breu = Instance.new("Frame")
breu.Size = UDim2.fromScale(1, 1)
breu.BackgroundColor3 = Color3.new(0, 0, 0)
breu.BorderSizePixel = 0
breu.BackgroundTransparency = 1
breu.ZIndex = 20
breu.Parent = area

local function mostrarEvento(dados)
	faixaVez += 1
	local vez = faixaVez
	faixaNome.Text = dados.nome
	faixaTexto.Text = dados.texto or ""
	faixa.Visible = true
	faixa.Rotation = rng:NextNumber(-4, 4)
	pop(faixaEscala, 2.2, 0.35)
	-- rápida: 1,8 s e some encolhendo (com 3,2 s tampava a cabeça do visitante bem na hora da graça)
	task.delay(dados.apagao or 1.8, function()
		if faixaVez ~= vez then return end
		tween(faixaEscala, 0.18, { Scale = 0 })
		task.wait(0.2)
		if faixaVez == vez then faixa.Visible = false end
	end)
	if dados.apagao then
		tocar("apagao")
		-- pisca, apaga de vez e volta
		task.spawn(function()
			for _, tr in { 0, 0.6, 0, 0.4, 0 } do
				breu.BackgroundTransparency = tr
				task.wait(0.08)
			end
			task.wait(dados.apagao - 0.7)
			tween(breu, 0.3, { BackgroundTransparency = 1 })
		end)
	end
end

local contador = Instance.new("NumberValue")
contador.Changed:Connect(function(v) valor.Text = formatar(v) end)

local function esconderTudo()
	ficha.Visible = false
	laudo.Visible = false
	roleta.Visible = false
	carimbo.Visible = false
	aviso.Text = ""
	for _, t in tiles do t.frame.Visible = false end
end

local giro = 0 -- cancela animações antigas quando chega um evento novo

Fx.OnClientEvent:Connect(function(tipo: string, dados: any)
	if tipo == "balao" then
		if dados.rig then balao(dados.rig, dados.texto, dados.dur) end
		return
	end
	if tipo == "evento" then
		mostrarEvento(dados)
		falar(dados.voz or "")
		return
	end
	if tipo == "presente" then
		tocar("caixa") -- a faixa grande do presente é do Live.client
		falar("presente")
		return
	end
	if tipo == "chegada" then
		falar("chegada")
		return
	end
	if tipo == "scan" then
		giro += 1
		esconderTudo()
		return
	end
	-- só laudo/roleta/veredito cancelam a animação anterior: os "medidores" chegam a cada 0,5 s
	-- e cortavam a roleta no meio do giro (ela parava fora do alvo e ficava na tela)
	if tipo ~= "laudo" and tipo ~= "roleta" and tipo ~= "veredito" then return end
	giro += 1
	local meu = giro

	if tipo == "laudo" then
		esconderTudo()
		-- ficha entra com pulo
		ficha.Visible = true
		pop(fichaEscala, 0.3, 0.35)
		falar((dados.preco or 0) == 0 and "padrao" or "itens")
		emoji.Text = "❔"
		nota.Text = "?/10"
		contador.Value = 0
		valor.Text = "0"
		nome.Text = (dados.roblox and dados.roblox ~= "—") and ("@" .. dados.roblox) or (dados.sujeito or "") -- laudo reserva vem sem nick
		classe.Text = ""
		foto.Image = dados.userId and ("rbxthumb://type=AvatarHeadShot&id=" .. dados.userId .. "&w=150&h=150") or ""
		semFoto.Visible = not dados.userId

		-- itens pipocam um a um e o valor vai somando
		local itens = dados.itens or {}
		local passo = math.min(0.22, (Config.TEMPO_INSPECAO - 1) / math.max(#itens, 1))
		local soma = 0
		task.wait(0.25)
		for i, item in itens do
			if giro ~= meu then return end
			local t = tiles[i]
			local em3D = montar3D(t, item.acc)
			t.vp.Visible = em3D
			t.img.Visible = not em3D -- roupa 2D (camisa, calça, rosto) fica na miniatura
			t.img.Image = "rbxthumb://type=Asset&id=" .. item.id .. "&w=150&h=150"
			t.t0 = os.clock()
			t.giro0 = rng:NextNumber(0, math.pi * 2)
			if not em3D then
				t.img.Rotation = -25
				tween(t.img, 0.5, { Rotation = 0 }, Enum.EasingStyle.Back)
			end
			t.preco.Text = item.preco > 0 and formatar(item.preco) or "OFF"
			t.preco.TextColor3 = item.preco > 0 and OURO or Color3.fromRGB(150, 150, 150)
			t.frame.Visible = true
			pop(t.escala, 0, 0.25)
			tocar("item", 0.9 + i * 0.06) -- cada item um pouco mais agudo
			soma += item.preco
			tween(contador, passo * 0.9, { Value = soma })
			pop(valorEscala, 1.25, 0.2)
			task.wait(passo)
		end
		if giro ~= meu then return end
		contador.Value = dados.preco
		classe.Text = dados.classe

		-- nota de humanidade aparece no fim
		local n = math.floor(dados.chance * 10 + 0.5)
		emoji.Text = cara(n)
		nota.Text = n .. "/10"
		pop(emojiEscala, 2, 0.4)

		laudo.Visible = true
		local anom = #dados.anomalias > 0 and table.concat(dados.anomalias, " · ") or "NENHUMA"
		local textos = { "CLASSIFICAÇÃO: " .. dados.classe, "ANOMALIAS: " .. anom }
		for _, l in linhas do l.Text = "" end
		for i, texto in textos do
			for c = 1, #texto, 2 do
				if giro ~= meu then return end
				linhas[i].Text = string.sub(texto, 1, c + 1)
				task.wait(0.012)
			end
			linhas[i].Text = texto
		end
	elseif tipo == "roleta" then
		laudo.Visible = false
		pintarRoda(dados.chance)
		roleta.Visible = true
		pop(roletaEscala, 0.3, 0.3)
		if not dados.maluca then falar("roleta") end -- na maluca quem fala é o evento
		-- várias voltas, desacelerando (quint), parando com o alvo embaixo do ponteiro
		local T = Config.TEMPO_ROLETA - 0.15 + (dados.maluca and Config.EXTRA_MALUCA or 0)
		local final = -(360 * (dados.maluca and 9 or 5) + dados.alvo * 360)
		local t0 = os.clock()
		local fatia = -1
		while giro == meu do
			local t = math.min((os.clock() - t0) / T, 1)
			roda.Rotation = final * (1 - (1 - t) ^ 5)
			if dados.maluca then
				-- dá ré e tranca no caminho, mas termina no mesmo alvo
				roda.Rotation += math.sin(t * math.pi * 5) * 70 * (1 - t)
			end
			endireitar()
			-- tique: o ponteiro pula a cada marquinha que passa e as lâmpadas piscam
			local f = math.floor(((-roda.Rotation) % 360) / 360 * TIQUES)
			if f ~= fatia then
				fatia = f
				ponteiro.Rotation = rng:NextNumber(-25, -12)
				tween(ponteiro, 0.12, { Rotation = 0 })
				tocar("tique")
				for i, l in lampadas do l.BackgroundColor3 = (i + f) % 2 == 0 and OURO or BRANCO end
			end
			if t >= 1 then break end
			RunService.RenderStepped:Wait()
		end
		if giro == meu and dados.quase then
			aviso.Text = "POR UM FIO!"
			tocar("fio")
			falar("fio")
			pop(escalaDe(aviso), 1.6, 0.3)
		end
	elseif tipo == "veredito" then
		for _, t in tiles do t.frame.Visible = false end -- abre espaço pro balãozinho de fala
		carimbo.Text = dados.aprovado and "HUMANO" or "VISITANTE"
		carimbo.TextColor3 = dados.aprovado and VERDE or VERMELHO
		carimbo.Rotation = dados.aprovado and -4 or 8
		carimbo.Visible = true
		tocar("carimbo")
		tocar(dados.aprovado and "humano" or "visitante")
		falar(dados.aprovado and "humano" or "visitante")
		if not dados.aprovado then task.delay(Config.FREEZE, tocar, "voo") end
		pop(escala, 3, 0.35)
		-- roda: aro e miolo na cor do resultado, pulo e raios girando atrás
		local cor = dados.aprovado and VERDE or VERMELHO
		borda.Color = cor
		bM.Color = cor
		mioloTexto.Text = dados.aprovado and "✅" or "❌"
		mioloTexto.TextColor3 = cor
		for _, l in lampadas do l.BackgroundColor3 = cor end
		pop(mioloEscala, 2, 0.4)
		pop(roletaEscala, 1.18, 0.35)
		for _, r in barrasRaio do r.BackgroundColor3 = dados.ouro and OURO or cor end
		raios.Visible = true
		raios.Rotation = 0
		tween(raios, Config.TEMPO_VEREDITO, { Rotation = 60 }, Enum.EasingStyle.Linear)
		if dados.ouro then pop(valorEscala, 1.6, 0.5) end
		task.wait(Config.TEMPO_VEREDITO - 0.2)
		if giro == meu then esconderTudo() end
	end
end)

-- fila parada ou porteiro calado faz tempo: chama o chat (nick / presente)
task.spawn(function()
	while true do
		task.wait(5)
		if os.clock() - ultimaFala > Config.CTA_INTERVALO then falar("chamada") end
	end
end)
