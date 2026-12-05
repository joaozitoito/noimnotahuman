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

-- roleta: HUMANO ◄──┼──► VISITANTE
local roleta = Instance.new("Frame")
roleta.Position = UDim2.fromScale(0.05, 0.69)
roleta.Size = UDim2.fromScale(0.83, 0.035)
roleta.BackgroundColor3 = Color3.fromRGB(120, 20, 20)
roleta.BorderSizePixel = 0
roleta.Visible = false
local bordaR = Instance.new("UIStroke")
bordaR.Color = BRANCO
bordaR.Thickness = 2
bordaR.Parent = roleta
local cR = Instance.new("UICorner")
cR.CornerRadius = UDim.new(1, 0)
cR.Parent = roleta
roleta.Parent = area

local zona = Instance.new("Frame")
zona.BackgroundColor3 = Color3.fromRGB(30, 170, 70)
zona.BorderSizePixel = 0
zona.Size = UDim2.fromScale(0.5, 1)
local cZ = Instance.new("UICorner")
cZ.CornerRadius = UDim.new(1, 0)
cZ.Parent = zona
zona.Parent = roleta

local tH = label(roleta, UDim2.fromScale(0.02, 0.1), UDim2.fromScale(0.4, 0.8), BRANCO, Enum.Font.GothamBlack)
tH.Text = "HUMANO"
tH.ZIndex = 3
local tV = label(roleta, UDim2.fromScale(0.58, 0.1), UDim2.fromScale(0.4, 0.8), BRANCO, Enum.Font.GothamBlack)
tV.Text = "VISITANTE"
tV.TextXAlignment = Enum.TextXAlignment.Right
tV.ZIndex = 3

local ponteiro = Instance.new("Frame")
ponteiro.AnchorPoint = Vector2.new(0.5, 0.5)
ponteiro.Position = UDim2.fromScale(0, 0.5)
ponteiro.Size = UDim2.new(0, 7, 1.8, 0)
local cP = Instance.new("UICorner")
cP.CornerRadius = UDim.new(1, 0)
cP.Parent = ponteiro
ponteiro.BackgroundColor3 = Color3.new(1, 1, 1)
ponteiro.BorderSizePixel = 0
ponteiro.ZIndex = 4
ponteiro.Parent = roleta

-- "POR UM FIO!" e carimbo
local aviso = label(area, UDim2.fromScale(0.05, 0.735), UDim2.fromScale(0.83, 0.04), Color3.fromRGB(255, 220, 60), Enum.Font.GothamBlack)
aviso.TextXAlignment = Enum.TextXAlignment.Center

local carimbo = label(area, UDim2.fromScale(0.04, 0.78), UDim2.fromScale(0.85, 0.1), VERDE, Enum.Font.GothamBlack) -- abaixo da roleta: não cobre o avatar
local contorno = Instance.new("UIStroke")
contorno.Thickness = 5
contorno.Parent = carimbo
carimbo.TextXAlignment = Enum.TextXAlignment.Center
carimbo.TextStrokeColor3 = Color3.new(0, 0, 0)
carimbo.ZIndex = 10
carimbo.Visible = false
local escala = escalaDe(carimbo)

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- balão de fala na tela: pequeno, em cima da cabeça, e nunca sai da área 9:16
-- (nem encosta nos botões do TikTok à direita)
local baloes: { [Model]: { f: TextLabel, ate: number } } = {}
local function balao(rig: Model, texto: string, dur: number)
	if baloes[rig] then baloes[rig].f:Destroy() end
	local f = Instance.new("TextLabel")
	f.AnchorPoint = Vector2.new(0.5, 1)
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
	local e = escalaDe(f)
	e.Scale = 0
	tween(e, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	baloes[rig] = { f = f, ate = os.clock() + dur }
end

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	local origem, tam = area.AbsolutePosition, area.AbsoluteSize
	if tam.X == 0 then return end
	for rig, b in baloes do
		local cabeca = rig.Parent and rig:FindFirstChild("Head") :: BasePart?
		if os.clock() > b.ate or not cabeca then
			b.f:Destroy()
			baloes[rig] = nil
			continue
		end
		-- ponto logo acima do topo da cabeça
		local p = camera:WorldToViewportPoint(cabeca.Position + Vector3.new(0, cabeca.Size.Y * 0.5 + 0.6, 0))
		if p.Z < 0 then
			b.f.Visible = false -- atrás da câmera
			continue
		end
		local meia = b.f.AbsoluteSize.X / 2 / tam.X
		local alto = b.f.AbsoluteSize.Y / tam.Y
		local x = math.clamp((p.X - origem.X) / tam.X, 0.03 + meia, 0.88 - meia)
		local y = math.clamp((p.Y - origem.Y) / tam.Y, 0.03 + alto, 0.97)
		b.f.Position = UDim2.fromScale(x, y)
		b.f.Visible = true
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
		roleta.Visible = true
		zona.Size = UDim2.fromScale(dados.chance, 1)
		-- ponteiro vai e volta, desacelerando, e para no alvo: 2 idas e voltas + alvo
		local T = Config.TEMPO_ROLETA - 0.1
		local D = 4 + dados.alvo
		local t0 = os.clock()
		while giro == meu do
			local t = math.min((os.clock() - t0) / T, 1)
			local x = D * (1 - (1 - t) ^ 3) % 2
			ponteiro.Position = UDim2.fromScale(x <= 1 and x or 2 - x, 0.5)
			if t >= 1 then break end
			RunService.RenderStepped:Wait()
		end
		if giro == meu and dados.quase then
			aviso.Text = "POR UM FIO!"
		end
	elseif tipo == "veredito" then
		for _, t in tiles do t.frame.Visible = false end -- abre espaço pro balãozinho de fala
		carimbo.Text = dados.aprovado and "HUMANO" or "VISITANTE"
		carimbo.TextColor3 = dados.aprovado and VERDE or VERMELHO
		carimbo.Rotation = dados.aprovado and -4 or 8
		carimbo.Visible = true
		pop(escala, 3, 0.35)
		if dados.ouro then pop(valorEscala, 1.6, 0.5) end
		task.wait(Config.TEMPO_VEREDITO - 0.2)
		if giro == meu then esconderTudo() end
	end
end)
