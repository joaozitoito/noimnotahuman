-- Interação com a live: faixa grande a cada presente, medidores (curtidas até o APAGÃO e HYPE),
-- mural "entrou na fila / seguiu", dicas do que comentar
-- e os efeitos rápidos (brilho em quem mandou presente, terremoto, festa).
-- Tudo dentro da área 9:16, longe da faixa direita (botões do TikTok).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Fx = ReplicatedStorage:WaitForChild("Fx")
local camera = workspace.CurrentCamera
local rng = Random.new()

local VERDE = Color3.fromRGB(60, 255, 120)
local OURO = Color3.fromRGB(255, 205, 60)
local ROSA = Color3.fromRGB(255, 80, 160)
local FUNDO = Color3.fromRGB(10, 14, 20)

local gui = Instance.new("ScreenGui")
gui.Name = "Live"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 6 -- acima do Hud e do Juice, abaixo das tarjas 9:16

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

local function texto(parent: Instance, pos: UDim2, size: UDim2, cor: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = pos
	t.Size = size
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = cor
	t.TextStrokeTransparency = 0
	t.Text = ""
	t.Parent = parent
	return t
end

local function caixa(parent: Instance, pos: UDim2, size: UDim2): Frame
	local f = Instance.new("Frame")
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = FUNDO
	f.BackgroundTransparency = 0.25
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.3, 0)
	c.Parent = f
	f.Parent = parent
	return f
end

local function escala(obj: Instance): UIScale
	local s = Instance.new("UIScale")
	s.Parent = obj
	return s
end

local function pop(s: UIScale, de: number, dur: number)
	s.Scale = de
	tween(s, dur, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- barra com rótulo por cima; devolve (preenchimento, rótulo)
local function barra(pos: UDim2, size: UDim2, cor: Color3): (Frame, TextLabel, Frame)
	local f = caixa(area, pos, size)
	local cheio = Instance.new("Frame")
	cheio.BackgroundColor3 = cor
	cheio.BorderSizePixel = 0
	cheio.Size = UDim2.fromScale(0, 1)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.3, 0)
	c.Parent = cheio
	cheio.Parent = f
	local r = texto(f, UDim2.fromScale(0.04, 0.1), UDim2.fromScale(0.92, 0.8), Color3.new(1, 1, 1))
	r.ZIndex = 2
	return cheio, r, f
end

-- ===== medidores (faixa fina entre o topo do TikTok e a ficha) =====
local likeCheio, likeRotulo = barra(UDim2.fromScale(0.04, 0.128), UDim2.fromScale(0.4, 0.032), ROSA)
local hypeCheio, hypeRotulo, hypeCaixa = barra(UDim2.fromScale(0.46, 0.128), UDim2.fromScale(0.4, 0.032), OURO)
local hypeEscala = escala(hypeCaixa)

-- ===== mural (lado esquerdo, embaixo da faixa de evento) =====
local MURAL_LINHAS = 4
local mural = Instance.new("Frame")
mural.BackgroundTransparency = 1
mural.Position = UDim2.fromScale(0.03, 0.385)
mural.Size = UDim2.fromScale(0.4, 0.1)
mural.Parent = area
local lista = Instance.new("UIListLayout")
lista.VerticalAlignment = Enum.VerticalAlignment.Bottom
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.Padding = UDim.new(0.02, 0)
lista.Parent = mural
local ordem = 0
local function noMural(msg: string, cor: Color3?)
	ordem += 1
	local t = texto(mural, UDim2.new(), UDim2.fromScale(1, 1 / MURAL_LINHAS - 0.02), cor or Color3.new(1, 1, 1))
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.LayoutOrder = ordem
	t.Text = msg
	local s = escala(t)
	pop(s, 0.4, 0.25)
	local linhas = {}
	for _, filho in mural:GetChildren() do
		if filho:IsA("TextLabel") then table.insert(linhas, filho) end
	end
	table.sort(linhas, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	for i = 1, #linhas - MURAL_LINHAS do linhas[i]:Destroy() end
	task.delay(7, function()
		if t.Parent then
			tween(t, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
			task.delay(0.45, t.Destroy, t)
		end
	end)
end

-- dicas do que comentar, rodando
-- larga e numa linha só: com 0.42 de largura ela quebrava em duas linhas minúsculas que ninguém lia
local dica = texto(area, UDim2.fromScale(0.03, 0.54), UDim2.fromScale(0.62, 0.03), OURO)
dica.TextXAlignment = Enum.TextXAlignment.Left
task.spawn(function()
	local i = 0
	while true do
		i = i % #Config.DICAS + 1
		dica.Text = Config.DICAS[i]
		dica.TextTransparency = 1
		tween(dica, 0.3, { TextTransparency = 0 })
		task.wait(7)
	end
end)

-- ===== tabelinha de presentes (rodapé, abaixo da roleta) =====
-- entra deslizando a cada TABELA_CADA s e fica TABELA_DUR s; valores lidos do Config pra nunca desatualizar
local TABELA_CADA, TABELA_DUR = 40, 8
local tabela = caixa(area, UDim2.fromScale(0.5, 1.2), UDim2.fromScale(0.92, 0.112))
tabela.AnchorPoint = Vector2.new(0.5, 1)
tabela.BackgroundTransparency = 0.12
tabela.ZIndex = 25
do
	local aro = Instance.new("UIStroke")
	aro.Color = OURO
	aro.Thickness = 2
	aro.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	aro.Parent = tabela
	local c = tabela:FindFirstChildOfClass("UICorner")
	if c then c.CornerRadius = UDim.new(0.12, 0) end
end
local titulo = texto(tabela, UDim2.fromScale(0.25, -0.16), UDim2.fromScale(0.5, 0.2), OURO)
titulo.Text = "⚡ EVENTOS DA LIVE ⚡" -- neutro: só a lista, sem pedir presente
titulo.ZIndex = 27
local itensTabela = {
	{ 1, "⏩", "FURA-FILA" },
	{ Config.PRESENTE_MALUCA, "🎡", "MALUCA" },
	{ Config.PRESENTE_DRONE, "🚁", "DRONE" },
	{ Config.PRESENTE_UFO, "🛸", "UFO" },
	{ Config.PRESENTE_TERREMOTO, "🌋", "TREME" },
	{ Config.PRESENTE_METEORO, "☄️", "METEORO" },
	{ Config.PRESENTE_GARANTIDO, "✅", "PASSA" },
	{ Config.PRESENTE_ROLO, "🚧", "ROLO" },
	{ Config.PRESENTE_CATAPULTA, "🎯", "CATAPULTA" },
	{ Config.PRESENTE_FOGUETE, "🚀", "FOGUETE" },
	{ Config.PRESENTE_CHUVA, "🌟", "CINEMA" },
	{ Config.LIKES_APAGAO, "❤️", "APAGÃO", true }, -- curtidas, não moedas
}
local nomesTabela: { TextLabel } = {}
-- todos os nomes no tamanho do que mais encolheu (CATAPULTA): antes cada um tinha um tamanho
local function igualarNomes()
	local menor = math.huge
	for _, n in nomesTabela do
		local c = n:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint
		c.MaxTextSize = 100
	end
	task.wait() -- deixa o TextScaled recalcular
	for _, n in nomesTabela do
		if n.TextBounds.Y > 1 then menor = math.min(menor, n.TextBounds.Y) end
	end
	if menor == math.huge then return end
	for _, n in nomesTabela do
		(n:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MaxTextSize = math.floor(menor)
	end
end
local COLS = 4
local linhasTabela = math.ceil(#itensTabela / COLS)
for i, it in itensTabela do
	local col, lin = (i - 1) % COLS, (i - 1) // COLS
	local cel = Instance.new("Frame")
	cel.BackgroundTransparency = 1
	cel.Position = UDim2.fromScale(0.015 + col * 0.2425, 0.1 + lin * (0.84 / linhasTabela))
	cel.Size = UDim2.fromScale(0.235, 0.84 / linhasTabela - 0.04)
	cel.ZIndex = 26
	cel.Parent = tabela
	-- selo amarelo com o valor
	local selo = Instance.new("TextLabel")
	selo.BackgroundColor3 = it[4] and ROSA or OURO
	selo.BorderSizePixel = 0
	selo.Size = UDim2.fromScale(0.3, 1)
	selo.Font = Enum.Font.GothamBlack
	selo.TextScaled = true
	selo.TextColor3 = FUNDO
	selo.Text = it[4] and ("❤" .. it[1]) or tostring(it[1])
	selo.ZIndex = 27
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0.35, 0)
	sc.Parent = selo
	selo.Parent = cel
	local nome = texto(cel, UDim2.fromScale(0.32, 0.05), UDim2.fromScale(0.68, 0.9), Color3.new(1, 1, 1))
	nome.TextXAlignment = Enum.TextXAlignment.Left
	nome.TextWrapped = false -- uma linha só; o tamanho é igualado em todos depois
	nome.Text = it[2] .. " " .. it[3]
	nome.ZIndex = 27
	local limite = Instance.new("UITextSizeConstraint")
	limite.Parent = nome
	table.insert(nomesTabela, nome)
end
local tabelaFora = UDim2.fromScale(0.5, 1.2)
-- na altura da roleta (que não está na tela quando ela entra), logo acima da caixa do laudo (0.68):
-- no rodapé os comentários do TikTok cobriam
local tabelaDentro = UDim2.fromScale(0.5, 0.672)
local cinematicaAte = 0 -- presente caro: a cinemática toma a tela, a tabela não entra
local roletaAte = 0 -- a roleta desce até perto do rodapé: a tabela sai enquanto ela gira
task.spawn(function()
	task.wait(12)
	while true do
		-- espera um momento livre (sem cinemática nem roleta) e fica TABELA_DUR, saindo antes se a roleta vier
		while os.clock() < cinematicaAte or os.clock() < roletaAte do task.wait(0.5) end
		tween(dica, 0.2, { TextTransparency = 1, TextStrokeTransparency = 1 }) -- a dica fica bem no título
		tabela.Position = UDim2.fromScale(0.5, 1.2)
		task.spawn(igualarNomes)
		tween(tabela, 0.45, { Position = tabelaDentro }, Enum.EasingStyle.Back)
		local fim = os.clock() + TABELA_DUR
		while os.clock() < fim and os.clock() >= roletaAte and os.clock() >= cinematicaAte do task.wait(0.2) end
		tween(tabela, 0.35, { Position = tabelaFora })
		tween(dica, 0.3, { TextTransparency = 0, TextStrokeTransparency = 0 })
		task.wait(TABELA_CADA)
	end
end)

-- ===== cor durante o evento =====
-- modelo de evento (atributo "Evento", posto pelo Modelos.clonar) no workspace: a visão noturna perde a força
-- e as cores do Blender aparecem; volta ao verde quando o último sai. Cada modelo conta no máximo COR_MAX s.
local COR_MAX = 12
local visao = game:GetService("Lighting"):WaitForChild("VisaoNoturna", 10) :: ColorCorrectionEffect?
if visao then
	local verde = { Saturation = visao.Saturation, TintColor = visao.TintColor, Contrast = visao.Contrast, Brightness = visao.Brightness }
	local neutro = { Saturation = 0, TintColor = Color3.new(1, 1, 1), Contrast = 0.1, Brightness = 0 }
	local ativos = 0
	local function soltar()
		ativos -= 1
		if ativos == 0 then tween(visao, 0.4, verde) end
	end
	workspace.DescendantAdded:Connect(function(d)
		if not (d:IsA("Model") and d:GetAttribute("Evento")) then return end
		ativos += 1
		if ativos == 1 then tween(visao, 0.3, neutro) end
		local feito = false
		local function fim()
			if feito then return end
			feito = true
			soltar()
		end
		d.AncestryChanged:Connect(function(_, pai) if not d:IsDescendantOf(workspace) or not pai then fim() end end)
		task.delay(COR_MAX, fim) -- segurança: nunca fica preso colorido
	end)
end

-- ===== faixa grande de presente (centro), uma de cada vez =====
local faixa = caixa(area, UDim2.fromScale(0.5, 0.475), UDim2.fromScale(0.84, 0.095)) -- abaixo da faixa de evento (0.355), sem encavalar
faixa.AnchorPoint = Vector2.new(0.5, 0.5)
faixa.BackgroundTransparency = 0.1
faixa.Visible = false
faixa.ZIndex = 30
local faixaAro = Instance.new("UIStroke")
faixaAro.Thickness = 3
faixaAro.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
faixaAro.Parent = faixa
local faixaNome = texto(faixa, UDim2.fromScale(0.04, 0.06), UDim2.fromScale(0.92, 0.52), Color3.new(1, 1, 1))
faixaNome.ZIndex = 31
local faixaMoedas = texto(faixa, UDim2.fromScale(0.1, 0.6), UDim2.fromScale(0.8, 0.34), OURO)
faixaMoedas.ZIndex = 31
local faixaEscala = escala(faixa)

local function confete(qtd: number)
	local cores = { OURO, ROSA, VERDE, Color3.new(1, 1, 1), Color3.fromRGB(80, 170, 255) }
	for _ = 1, qtd do
		local c = Instance.new("Frame")
		c.BorderSizePixel = 0
		c.BackgroundColor3 = cores[rng:NextInteger(1, #cores)]
		c.Size = UDim2.fromScale(0.02, 0.01)
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = rng:NextNumber(0.2, 0.8)
		c.Position = UDim2.fromScale(x, 0.44)
		c.Rotation = rng:NextNumber(0, 360)
		c.ZIndex = 29
		c.Parent = area
		local dur = rng:NextNumber(0.9, 1.7)
		tween(c, dur, {
			Position = UDim2.fromScale(x + rng:NextNumber(-0.35, 0.35), rng:NextNumber(0.6, 1.05)),
			Rotation = c.Rotation + rng:NextNumber(-540, 540),
			BackgroundTransparency = 1,
		})
		task.delay(dur, c.Destroy, c)
	end
end

local filaPresentes: { any } = {}
local mostrando = false
local function proximoPresente()
	if mostrando then return end
	mostrando = true
	while #filaPresentes > 0 do
		local d = table.remove(filaPresentes, 1)
		local m = d.moedas or 0
		local cor = m >= Config.PRESENTE_CHUVA and OURO or (m >= Config.PRESENTE_TERREMOTO and VERDE or ROSA)
		faixaAro.Color = cor
		faixaNome.Text = "🎁 " .. d.quem
		faixaMoedas.Text = m == 1 and "mandou 1 moeda!" or ("mandou " .. m .. " moedas!")
		faixaMoedas.TextColor3 = cor
		faixa.Visible = true
		faixa.Rotation = rng:NextNumber(-5, 5)
		pop(faixaEscala, 0.2, 0.35)
		confete(math.clamp(15 + m, 15, 80))
		-- o tamanho do presente aparece na tela: quanto mais moedas, mais tempo e mais tremido
		local dur = (#filaPresentes > 0 and 1.4 or 2.4) + math.min(m / 200, 1.5)
		local t0 = os.clock()
		while os.clock() - t0 < dur do
			faixa.Rotation = math.sin((os.clock() - t0) * 18) * math.min(2 + m / 20, 8)
			if m >= Config.PRESENTE_CHUVA then
				faixaAro.Color = Color3.fromHSV((os.clock() * 0.8) % 1, 0.8, 1) -- arco-íris
			end
			task.wait()
		end
		tween(faixaEscala, 0.15, { Scale = 0 }).Completed:Wait()
		faixa.Visible = false
	end
	mostrando = false
end

-- ===== efeitos rápidos =====
local function brilho(rig: Model)
	if not rig or not rig.Parent then return end
	local h = Instance.new("Highlight")
	h.FillColor = OURO
	h.OutlineColor = Color3.fromRGB(255, 245, 180)
	h.FillTransparency = 0.3
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = rig
	local raiz = rig:FindFirstChild("HumanoidRootPart")
	if raiz then
		local p = Instance.new("ParticleEmitter")
		p.Color = ColorSequence.new(OURO)
		p.LightEmission = 1
		p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		p.Lifetime = NumberRange.new(0.5, 1)
		p.Rate = 35
		p.Speed = NumberRange.new(3, 7)
		p.SpreadAngle = Vector2.new(180, 180)
		p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		p.Parent = raiz
		task.delay(3, p.Destroy, p)
	end
	task.delay(2.5, function() tween(h, 0.5, { FillTransparency = 1, OutlineTransparency = 1 }) end)
	task.delay(3.1, h.Destroy, h)
end

local tela = Instance.new("Frame") -- cor por cima de tudo (terremoto, festa)
tela.Size = UDim2.fromScale(1, 1)
tela.BorderSizePixel = 0
tela.BackgroundTransparency = 1
tela.Parent = gui

local function terremoto()
	camera:SetAttribute("Tremida", 0.6)
	tela.BackgroundColor3 = OURO
	tela.BackgroundTransparency = 0.6
	tween(tela, 0.6, { BackgroundTransparency = 1 })
	task.delay(1, function() camera:SetAttribute("Tremida", 0) end)
end

local festaVez = 0
local function festa(dur: number)
	festaVez += 1
	local minha = festaVez
	local mapa = workspace:FindFirstChild("Mapa")
	local lamp = mapa and mapa:FindFirstChild("Lampada", true)
	local luz = lamp and lamp:FindFirstChildOfClass("SpotLight")
	local corLuz = luz and luz.Color
	local t0 = os.clock()
	while os.clock() - t0 < dur and festaVez == minha do
		local cor = Color3.fromHSV(rng:NextNumber(), 0.9, 1)
		tela.BackgroundColor3 = cor
		tela.BackgroundTransparency = 0.82
		if luz then luz.Color = cor end
		task.wait(0.18)
	end
	if festaVez == minha then
		tween(tela, 0.3, { BackgroundTransparency = 1 })
		if luz and corLuz then luz.Color = corLuz end
	end
end

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

Fx.OnClientEvent:Connect(function(tipo: string, dados: any)
	if tipo == "roleta" then
		roletaAte = os.clock() + Config.TEMPO_ROLETA + Config.EXTRA_MALUCA + 2.5
	elseif tipo == "veredito" then
		roletaAte = os.clock() + 2 -- a roda ainda some uns 2 s depois do resultado
	end
	if tipo == "presente" then
		if (dados.moedas or 0) >= Config.CINEMATICA_NIVEIS[1].min then
			cinematicaAte = os.clock() + 15
			tween(tabela, 0.2, { Position = tabelaFora })
			return
		end -- presente caro tem cinemática própria (Cinematica.client)
		if #filaPresentes < 6 then table.insert(filaPresentes, dados) end -- chuva de rosas: não atrasa minutos
		task.spawn(proximoPresente)
	elseif tipo == "mural" then
		noMural(dados.texto, dados.texto:find("seguiu") and OURO or nil)
	elseif tipo == "brilho" then
		brilho(dados.rig)
	elseif tipo == "terremoto" then
		terremoto()
	elseif tipo == "festa" then
		task.spawn(festa, dados.dur or 4)
	elseif tipo == "medidores" then
		local c, mc = dados.curtidas or 0, math.max(dados.metaCurtidas or 1, 1)
		tween(likeCheio, 0.4, { Size = UDim2.fromScale(math.clamp(c / mc, 0, 1), 1) })
		likeRotulo.Text = "❤️ " .. (mc - c) .. " curtidas pro APAGÃO"
		local h, mh = dados.hype or 0, math.max(dados.metaHype or 1, 1)
		if (dados.caos or 0) > 0 then
			hypeRotulo.Text = "🔥 MODO CAOS ×" .. dados.caos
			hypeCheio.BackgroundColor3 = Color3.fromHSV((os.clock() * 0.5) % 1, 0.9, 1)
			hypeCheio.Size = UDim2.fromScale(1, 1)
		else
			hypeRotulo.Text = "🔥 HYPE " .. math.floor(h / mh * 100) .. "%"
			tween(hypeCheio, 0.4, { Size = UDim2.fromScale(math.clamp(h / mh, 0, 1), 1) })
			hypeCheio.BackgroundColor3 = OURO
			if h / mh > 0.75 then hypeEscala.Scale = 1 + math.sin(os.clock() * 12) * 0.05 else hypeEscala.Scale = 1 end
		end
	end
end)
