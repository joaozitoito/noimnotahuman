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
	moeda(t, UDim2.fromScale(0.1, 0.75), UDim2.fromScale(0.2, 0.17))
	local p = label(t, UDim2.fromScale(0.32, 0.72), UDim2.fromScale(0.6, 0.24), OURO, Enum.Font.GothamBlack)
	tiles[i] = { frame = t, img = img, preco = p, escala = escalaDe(t) }
end

-- laudo (classificação e anomalias)
local laudo = painel(area, UDim2.fromScale(0.05, 0.6), UDim2.fromScale(0.83, 0.07))
laudo.Visible = false
local linhas = {}
for i = 1, 2 do
	linhas[i] = label(laudo, UDim2.fromScale(0.04, 0.08 + (i - 1) * 0.45), UDim2.fromScale(0.92, 0.38), BRANCO, Enum.Font.Code)
end

-- roleta redonda (zona 55–75%): fatias verdes = HUMANO (chance), vermelhas = VISITANTE.
-- Gira várias voltas, desacelera e para no alvo que o servidor decidiu; o ponteiro fica no topo.
local FATIAS, BARRAS = 12, 72
local roleta = Instance.new("Frame")
roleta.AnchorPoint = Vector2.new(0.5, 0.5)
roleta.Position = UDim2.fromScale(0.45, 0.655)
roleta.Size = UDim2.fromScale(0.4, 0.4)
roleta.BackgroundTransparency = 1
roleta.Visible = false
local quadrado = Instance.new("UIAspectRatioConstraint")
quadrado.AspectRatio = 1
quadrado.Parent = roleta
roleta.Parent = area
local roletaEscala = escalaDe(roleta)

-- raios atrás da roda: só aparecem no resultado
local raios = Instance.new("Frame")
raios.AnchorPoint = Vector2.new(0.5, 0.5)
raios.Position = UDim2.fromScale(0.5, 0.5)
raios.Size = UDim2.fromScale(1.7, 1.7)
raios.BackgroundTransparency = 1
raios.Visible = false
raios.ZIndex = 1
raios.Parent = roleta
local barrasRaio = {}
for i = 0, 15 do
	local h = Instance.new("Frame")
	h.AnchorPoint = Vector2.new(0.5, 0.5)
	h.Position = UDim2.fromScale(0.5, 0.5)
	h.Size = UDim2.fromScale(1, 1)
	h.BackgroundTransparency = 1
	h.Rotation = i * 360 / 16
	local r = Instance.new("Frame")
	r.AnchorPoint = Vector2.new(0.5, 1)
	r.Position = UDim2.fromScale(0.5, 0.5)
	r.Size = UDim2.fromScale(0.07, 0.5)
	r.BorderSizePixel = 0
	local g = Instance.new("UIGradient") -- some na ponta
	g.Rotation = 90
	g.Transparency = NumberSequence.new(1, 0)
	g.Parent = r
	r.Parent = h
	h.Parent = raios
	table.insert(barrasRaio, r)
end

local roda = Instance.new("Frame")
roda.AnchorPoint = Vector2.new(0.5, 0.5)
roda.Position = UDim2.fromScale(0.5, 0.5)
roda.Size = UDim2.fromScale(1, 1)
roda.BackgroundColor3 = FUNDO
roda.ZIndex = 2
local cRoda = Instance.new("UICorner")
cRoda.CornerRadius = UDim.new(0.5, 0)
cRoda.Parent = roda
local aro = Instance.new("UIStroke")
aro.Color = BRANCO
aro.Thickness = 5
aro.Parent = roda
roda.Parent = roleta

-- cada barra é um raio da roda; juntas viram as fatias (gira em volta do centro pelo suporte do tamanho da roda)
local barras: { Frame } = {}
for i = 0, BARRAS - 1 do
	local suporte = Instance.new("Frame")
	suporte.AnchorPoint = Vector2.new(0.5, 0.5)
	suporte.Position = UDim2.fromScale(0.5, 0.5)
	suporte.Size = UDim2.fromScale(0.97, 0.97)
	suporte.BackgroundTransparency = 1
	suporte.Rotation = (i + 0.5) * 360 / BARRAS
	suporte.ZIndex = 2 -- a HUD usa ZIndex global: tem que ficar por cima do fundo da roda
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Position = UDim2.fromScale(0.5, 0.5)
	b.Size = UDim2.fromScale(0.055, 0.5)
	b.BorderSizePixel = 0
	b.ZIndex = 2
	b.Parent = suporte
	suporte.Parent = roda
	barras[i + 1] = b
end

local function rotuloNaRoda(texto: string): (Frame, TextLabel)
	local suporte = Instance.new("Frame")
	suporte.AnchorPoint = Vector2.new(0.5, 0.5)
	suporte.Position = UDim2.fromScale(0.5, 0.5)
	suporte.Size = UDim2.fromScale(1, 1)
	suporte.BackgroundTransparency = 1
	suporte.ZIndex = 3
	local t = label(suporte, UDim2.fromScale(0.5, 0.2), UDim2.fromScale(0.5, 0.12), BRANCO, Enum.Font.GothamBlack)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.Text = texto
	t.ZIndex = 3
	suporte.Parent = roda
	return suporte, t
end
local rotH = rotuloNaRoda("HUMANO")
local rotV = rotuloNaRoda("VISITANTE")

-- miolo
local miolo = Instance.new("TextLabel")
miolo.AnchorPoint = Vector2.new(0.5, 0.5)
miolo.Position = UDim2.fromScale(0.5, 0.5)
miolo.Size = UDim2.fromScale(0.24, 0.24)
miolo.BackgroundColor3 = FUNDO
miolo.Font = Enum.Font.GothamBlack
miolo.TextScaled = true
miolo.TextColor3 = BRANCO
miolo.Text = "?"
miolo.ZIndex = 4
local cM = Instance.new("UICorner")
cM.CornerRadius = UDim.new(0.5, 0)
cM.Parent = miolo
local bM = Instance.new("UIStroke")
bM.Color = BRANCO
bM.Thickness = 3
bM.Parent = miolo
miolo.Parent = roleta
local mioloEscala = escalaDe(miolo)

-- ponteiro fixo no topo
local ponteiro = Instance.new("TextLabel")
ponteiro.AnchorPoint = Vector2.new(0.5, 0.35)
ponteiro.Position = UDim2.fromScale(0.5, 0)
ponteiro.Size = UDim2.fromScale(0.2, 0.2)
ponteiro.BackgroundTransparency = 1
ponteiro.Font = Enum.Font.GothamBlack
ponteiro.TextScaled = true
ponteiro.Text = "▼"
ponteiro.TextColor3 = OURO
ponteiro.TextStrokeTransparency = 0
ponteiro.ZIndex = 5
ponteiro.Parent = roleta
local ponteiroEscala = escalaDe(ponteiro)

local function pintarRoda(chance: number)
	for i, b in barras do
		local f = (i - 0.5) / BARRAS
		local claro = math.floor(f * FATIAS) % 2 == 0
		if f < chance then
			b.BackgroundColor3 = claro and Color3.fromRGB(40, 210, 95) or Color3.fromRGB(25, 150, 65)
		else
			b.BackgroundColor3 = claro and Color3.fromRGB(225, 45, 45) or Color3.fromRGB(150, 25, 30)
		end
	end
	-- rótulos no meio de cada zona, lendo de dentro pra fora
	rotH.Rotation = chance * 180
	rotV.Rotation = (chance + 1) * 180
	roda.Rotation = 0
	aro.Color = BRANCO
	miolo.Text = "?"
	miolo.TextColor3 = BRANCO
	raios.Visible = false
end

-- "POR UM FIO!" e carimbo
local aviso = label(area, UDim2.fromScale(0.05, 0.495), UDim2.fromScale(0.83, 0.035), Color3.fromRGB(255, 220, 60), Enum.Font.GothamBlack)
aviso.TextXAlignment = Enum.TextXAlignment.Center

local carimbo = label(area, UDim2.fromScale(0.04, 0.6), UDim2.fromScale(0.85, 0.1), VERDE, Enum.Font.GothamBlack) -- carimbado em cima da roleta (zona 55–75%)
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
	if tipo == "scan" then
		giro += 1
		esconderTudo()
		return
	end
	giro += 1
	local meu = giro

	if tipo == "laudo" then
		esconderTudo()
		-- ficha entra com pulo
		ficha.Visible = true
		pop(fichaEscala, 0.3, 0.35)
		emoji.Text = "❔"
		nota.Text = "?/10"
		contador.Value = 0
		valor.Text = "0"
		nome.Text = dados.roblox ~= "—" and ("@" .. dados.roblox) or dados.sujeito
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
			t.img.Image = "rbxthumb://type=Asset&id=" .. item.id .. "&w=150&h=150"
			t.preco.Text = item.preco > 0 and formatar(item.preco) or "OFF"
			t.preco.TextColor3 = item.preco > 0 and OURO or Color3.fromRGB(150, 150, 150)
			t.frame.Visible = true
			pop(t.escala, 0, 0.25)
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
		-- várias voltas, desacelerando (quint), parando com o alvo embaixo do ponteiro
		local T = Config.TEMPO_ROLETA - 0.15
		local final = -(360 * 5 + dados.alvo * 360)
		local t0 = os.clock()
		local fatia = -1
		while giro == meu do
			local t = math.min((os.clock() - t0) / T, 1)
			roda.Rotation = final * (1 - (1 - t) ^ 5)
			-- tique: o ponteiro pula a cada fatia que passa
			local f = math.floor(((-roda.Rotation) % 360) / 360 * FATIAS)
			if f ~= fatia then
				fatia = f
				ponteiro.Rotation = rng:NextNumber(-25, -12)
				tween(ponteiro, 0.12, { Rotation = 0 })
			end
			if t >= 1 then break end
			RunService.RenderStepped:Wait()
		end
		if giro == meu and dados.quase then
			aviso.Text = "POR UM FIO!"
			pop(escalaDe(aviso), 1.6, 0.3)
		end
	elseif tipo == "veredito" then
		for _, t in tiles do t.frame.Visible = false end -- abre espaço pro balãozinho de fala
		carimbo.Text = dados.aprovado and "HUMANO" or "VISITANTE"
		carimbo.TextColor3 = dados.aprovado and VERDE or VERMELHO
		carimbo.Rotation = dados.aprovado and -4 or 8
		carimbo.Visible = true
		pop(escala, 3, 0.35)
		-- roda: aro e miolo na cor do resultado, pulo e raios girando atrás
		local cor = dados.aprovado and VERDE or VERMELHO
		aro.Color = cor
		miolo.Text = dados.aprovado and "✓" or "✕"
		miolo.TextColor3 = cor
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
