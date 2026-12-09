-- Efeitos do julgamento (seção 3.4): luz piscando, zoom digital, flashes, tremida, zoom-punch, confete.
-- Escuta o mesmo RemoteEvent "Fx" do HUD.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Fx = ReplicatedStorage:WaitForChild("Fx")
local camera = workspace.CurrentCamera
local rng = Random.new()

local gui = Instance.new("ScreenGui")
gui.Name = "Juice"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 5

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BorderSizePixel = 0
flash.BackgroundTransparency = 1
flash.Parent = gui
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function tween(obj: Instance, t: number, props: { [string]: any }, estilo: Enum.EasingStyle?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function piscar(cor: Color3, forca: number, dur: number)
	flash.BackgroundColor3 = cor
	flash.BackgroundTransparency = 1 - forca
	tween(flash, dur, { BackgroundTransparency = 1 })
end

local function tremer(forca: number, dur: number)
	camera:SetAttribute("Tremida", forca)
	task.delay(dur, function() camera:SetAttribute("Tremida", 0) end)
end

-- zoom via atributo (a Camera lê "Zoom"); NumberValue só pra poder usar tween
local zoomValor = Instance.new("NumberValue")
zoomValor.Changed:Connect(function(v) camera:SetAttribute("Zoom", v) end)
local function zoom(graus: number, dur: number, estilo: Enum.EasingStyle?)
	return tween(zoomValor, dur, { Value = graus }, estilo)
end

-- luz da varanda piscando em cima do visitante
local function luz(): SpotLight?
	local l = workspace:FindFirstChild("Mapa") and workspace.Mapa:FindFirstChild("Lampada", true)
	return l and l:FindFirstChildOfClass("SpotLight")
end
local function piscarLuz()
	local s = luz()
	if not s then return end
	local normal = s.Brightness
	for _ = 1, rng:NextInteger(3, 5) do
		s.Brightness = normal * rng:NextNumber(0, 0.3)
		task.wait(rng:NextNumber(0.04, 0.12))
		s.Brightness = normal
		task.wait(rng:NextNumber(0.05, 0.15))
	end
end

local function confete()
	local cores = { Color3.fromRGB(255, 210, 60), Color3.fromRGB(255, 255, 255), Color3.fromRGB(60, 255, 120) }
	for _ = 1, 40 do
		local c = Instance.new("Frame")
		c.BorderSizePixel = 0
		c.BackgroundColor3 = cores[rng:NextInteger(1, #cores)]
		c.Size = UDim2.fromScale(0.012, 0.008)
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = rng:NextNumber(0.3, 0.7)
		c.Position = UDim2.fromScale(x, 0.35)
		c.Rotation = rng:NextNumber(0, 360)
		c.Parent = gui
		local dur = rng:NextNumber(0.9, 1.6)
		tween(c, dur, {
			Position = UDim2.fromScale(x + rng:NextNumber(-0.25, 0.25), rng:NextNumber(0.6, 1)),
			Rotation = c.Rotation + rng:NextNumber(-540, 540),
			BackgroundTransparency = 1,
		})
		task.delay(dur, c.Destroy, c)
	end
end


-- holograma do scan: plataforma azul brilhando + silhueta azul que "materializa" o avatar
local AZUL = Color3.fromRGB(70, 170, 255)
local OURO = Color3.fromRGB(255, 200, 50)
local efeitos: { Instance } = {}
local function limparEfeitos()
	for _, e in efeitos do
		if e:IsA("BasePart") then
			tween(e, 0.4, { Transparency = 1 })
			Debris:AddItem(e, 0.5)
		else
			e:Destroy()
		end
	end
	table.clear(efeitos)
end

local function silhueta(rig: Model, cor: Color3, preenchida: number): Highlight
	local h = Instance.new("Highlight")
	h.FillColor = cor
	h.OutlineColor = cor
	h.FillTransparency = preenchida
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = rig
	h.Parent = rig
	table.insert(efeitos, h)
	return h
end

local function scan(rig: Model)
	limparEfeitos()
	if not rig or not rig.Parent then return end
	local cf, tam = rig:GetBoundingBox()
	local pe = cf.Position - Vector3.new(0, tam.Y / 2, 0)

	local pad = Instance.new("Part")
	pad.Anchored = true
	pad.CanCollide = false
	pad.CastShadow = false
	pad.Material = Enum.Material.Neon
	pad.Color = AZUL
	pad.Size = Vector3.new(6, 0.15, 6)
	pad.CFrame = CFrame.new(pe + Vector3.new(0, 0.05, 0))
	pad.Transparency = 1
	local luzPad = Instance.new("PointLight")
	luzPad.Color = AZUL
	luzPad.Range = 10
	luzPad.Brightness = 1.2
	luzPad.Parent = pad
	pad.Parent = workspace
	table.insert(efeitos, pad)
	tween(pad, 0.3, { Transparency = 0.35 })

	-- anel de scan subindo do pé à cabeça
	local anel = Instance.new("Part")
	anel.Anchored = true
	anel.CanCollide = false
	anel.CastShadow = false
	anel.Material = Enum.Material.Neon
	anel.Color = AZUL
	anel.Transparency = 0.3
	anel.Size = Vector3.new(4.5, 0.12, 4.5)
	anel.CFrame = CFrame.new(pe)
	anel.Parent = workspace
	table.insert(efeitos, anel)
	for _ = 1, 2 do
		anel.CFrame = CFrame.new(pe)
		tween(anel, Config.TEMPO_SCAN / 2 - 0.05, { CFrame = CFrame.new(pe + Vector3.new(0, tam.Y, 0)) }, Enum.EasingStyle.Sine).Completed:Wait()
	end
	anel.Transparency = 1

	-- silhueta azul cheia que vai sumindo e revela o avatar
	local h = silhueta(rig, AZUL, 0)
	tween(h, 0.6, { FillTransparency = 1, OutlineTransparency = 0.4 })
end

-- chuva de dinheiro (igual ao Figma): notas verdes e moedas R$ caindo pela tela toda + estouro do meio
-- x/tamanho relativos à área 9:16 do meio (a tela de PC é mais larga)
local function ax(x: number): number
	local s = gui.AbsoluteSize
	return 0.5 + (x - 0.5) * math.min(s.Y * 9 / 16, s.X) / s.X
end

local function nota(x: number, y: number, alvoY: number, dur: number, tam: number)
	tam *= 9 / 16
	local moeda = rng:NextNumber() < 0.35
	local n = Instance.new(moeda and "TextLabel" or "Frame")
	n.AnchorPoint = Vector2.new(0.5, 0.5)
	n.SizeConstraint = Enum.SizeConstraint.RelativeYY
	n.Position = UDim2.fromScale(ax(x), y)
	n.Rotation = rng:NextNumber(-60, 60)
	n.BorderSizePixel = 0
	local canto = Instance.new("UICorner")
	local aro = Instance.new("UIStroke")
	aro.Thickness = 2
	aro.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if moeda then
		n.Size = UDim2.fromScale(tam * 0.6, tam * 0.6)
		n.BackgroundColor3 = Color3.fromRGB(255, 205, 60)
		n.Font = Enum.Font.GothamBlack
		n.Text = "R$"
		n.TextScaled = true
		n.TextColor3 = Color3.fromRGB(122, 76, 0)
		canto.CornerRadius = UDim.new(1, 0)
		aro.Color = Color3.fromRGB(138, 90, 0)
	else
		n.Size = UDim2.fromScale(tam, tam * 0.5)
		n.BackgroundColor3 = Color3.fromRGB(95, 191, 90)
		canto.CornerRadius = UDim.new(0.1, 0)
		aro.Color = Color3.fromRGB(46, 122, 43)
		local bola = Instance.new("Frame")
		bola.AnchorPoint = Vector2.new(0.5, 0.5)
		bola.Position = UDim2.fromScale(0.5, 0.5)
		bola.Size = UDim2.fromScale(0.3, 0.6)
		bola.BackgroundColor3 = Color3.fromRGB(191, 240, 181)
		local cb = Instance.new("UICorner")
		cb.CornerRadius = UDim.new(1, 0)
		cb.Parent = bola
		bola.Parent = n
	end
	canto.Parent = n
	aro.Parent = n
	n.Parent = gui
	tween(n, dur, {
		Position = UDim2.fromScale(ax(x + rng:NextNumber(-0.12, 0.12)), alvoY),
		Rotation = n.Rotation + rng:NextNumber(-200, 200),
	}, Enum.EasingStyle.Linear)
	task.delay(dur, n.Destroy, n)
end

local function chuvaDeDinheiro(preco: number)
	local qtd = math.clamp(20 + math.floor(preco / 25), 20, 70)
	-- estouro do centro (onde o visitante está)
	for _ = 1, math.floor(qtd / 3) do
		nota(0.5 + rng:NextNumber(-0.05, 0.05), 0.38, rng:NextNumber(-0.1, 1.1), rng:NextNumber(0.6, 1.1), rng:NextNumber(0.08, 0.13))
	end
	-- chuva
	for _ = 1, qtd do
		task.delay(rng:NextNumber(0, Config.TEMPO_VEREDITO), nota, rng:NextNumber(0.05, 0.95), -0.05, 1.1, rng:NextNumber(1.2, 2), rng:NextNumber(0.07, 0.12))
	end
end

-- avatar dourado com brilhos
local function dourado(rig: Model)
	if not rig or not rig.Parent then return end
	local h = silhueta(rig, OURO, 0.05)
	h.OutlineColor = Color3.fromRGB(255, 245, 180)
	task.delay(0.5, function() tween(h, 0.8, { FillTransparency = 0.45 }) end)
	local raiz = rig:FindFirstChild("HumanoidRootPart")
	if raiz then
		local p = Instance.new("ParticleEmitter")
		p.Color = ColorSequence.new(OURO)
		p.LightEmission = 1
		p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
		p.Lifetime = NumberRange.new(0.6, 1.2)
		p.Rate = 40
		p.Speed = NumberRange.new(4, 9)
		p.SpreadAngle = Vector2.new(180, 180)
		p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		p.Parent = raiz
		table.insert(efeitos, p)
		local brilho = Instance.new("PointLight")
		brilho.Color = OURO
		brilho.Range = 16
		brilho.Brightness = 4
		brilho.Parent = raiz
		table.insert(efeitos, brilho)
	end
end

-- "plim!" de desenho animado: estrelinha piscando no céu onde o reprovado sumiu
local function estrelinha()
	local e = Instance.new("Frame")
	e.AnchorPoint = Vector2.new(0.5, 0.5)
	e.SizeConstraint = Enum.SizeConstraint.RelativeYY
	e.Size = UDim2.fromScale(0.07, 0.07)
	e.Position = UDim2.fromScale(ax(rng:NextNumber(0.25, 0.75)), rng:NextNumber(0.06, 0.14))
	e.BackgroundTransparency = 1
	for i = 0, 1 do
		local barra = Instance.new("Frame")
		barra.AnchorPoint = Vector2.new(0.5, 0.5)
		barra.Position = UDim2.fromScale(0.5, 0.5)
		barra.Size = i == 0 and UDim2.fromScale(1, 0.16) or UDim2.fromScale(0.16, 1)
		barra.BackgroundColor3 = Color3.fromRGB(255, 255, 220)
		barra.BorderSizePixel = 0
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = barra
		barra.Parent = e
	end
	local esc = Instance.new("UIScale")
	esc.Scale = 0
	esc.Parent = e
	e.Parent = gui
	tween(esc, 0.15, { Scale = 1.3 }, Enum.EasingStyle.Back)
	tween(e, 0.6, { Rotation = 180 })
	task.delay(0.35, function() tween(esc, 0.25, { Scale = 0 }) end)
	task.delay(0.7, e.Destroy, e)
end

Fx.OnClientEvent:Connect(function(tipo: string, dados: any)
	if tipo == "chuva" then
		-- presente grande: chuva de ouro na hora, fora do ciclo
		piscar(Color3.fromRGB(255, 220, 90), 0.4, 0.6)
		chuvaDeDinheiro(math.max(dados.preco or 0, 1500))
		confete()
	elseif tipo == "scan" then
		task.spawn(scan, dados.rig)
	elseif tipo == "laudo" then
		-- inspeção: luz falha e a câmera aproxima devagar (zoom digital)
		task.spawn(piscarLuz)
		zoom(5, 2, Enum.EasingStyle.Sine)
	elseif tipo == "roleta" then
		zoom(9, 1.4, Enum.EasingStyle.Sine)
	elseif tipo == "veredito" then
		if dados.ouro then
			-- avatar caro e deu sorte: dourado + chuva de dinheiro
			piscar(Color3.fromRGB(255, 220, 90), 0.45, 0.6)
			dourado(dados.rig)
			chuvaDeDinheiro(dados.preco or 0)
			confete()
			zoom(8, 0.8)
		elseif dados.aprovado then
			piscar(Color3.fromRGB(80, 255, 140), 0.35, 0.6)
			confete()
			zoom(0, 0.8)
		else
			-- freeze (o servidor segura o arremesso 0,3 s) + flash vermelho + tremida + zoom-punch
			if dados.rig then silhueta(dados.rig, Color3.fromRGB(255, 40, 40), 0.3) end
			piscar(Color3.fromRGB(255, 30, 30), 0.6, 0.5)
			tremer(0.35, 0.45)
			zoom(30, 0.08)
			task.wait(0.3)
			zoom(0, 0.5, Enum.EasingStyle.Back)
			task.delay(1.1, estrelinha)
		end
		task.wait(Config.TEMPO_VEREDITO)
		limparEfeitos()
		zoom(0, 0.6)
	end
end)
