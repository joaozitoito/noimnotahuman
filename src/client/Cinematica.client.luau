-- Cinemática dedicada pra presente caro (Config.CINEMATICA_NIVEIS): a câmera sai da casa, voa em volta
-- do cenário e volta, com tarjas de cinema, título, contador de moedas e efeitos do tema do presente.
-- Quanto mais caro, mais longa e mais exagerada (nível 1..4). Toma a câmera por cima do Camera.client
-- enquanto toca e devolve no fim. Tema pelo nome do presente (Galáxia, Leão...) ou pelo preço.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Fx = ReplicatedStorage:WaitForChild("Fx")
local camera = workspace.CurrentCamera
local rng = Random.new()

local BASE_POS, BASE_ALVO, BASE_FOV = Vector3.new(0, 6, 4), Vector3.new(0, -6, -60), 70 -- igual ao Camera.client
local CENTRO = Vector3.new(0, 3, -14) -- na frente da casa (parede em Z = 0,5..18,5, telhado a 13,5)
local ALVO = Vector3.new(0, 4, -10) -- o visitante na janela

local TEMAS = {
	espaco = { a = Color3.fromRGB(150, 80, 255), b = Color3.fromRGB(80, 210, 255), emoji = "🌌", frase = "VIAGEM PELO ESPAÇO", ceu = true },
	leao = { a = Color3.fromRGB(255, 190, 40), b = Color3.fromRGB(255, 110, 20), emoji = "🦁", frase = "O REI CHEGOU", rugido = true },
	foguete = { a = Color3.fromRGB(255, 90, 40), b = Color3.fromRGB(255, 220, 90), emoji = "🚀", frase = "DECOLAGEM", ceu = true },
	ouro = { a = Color3.fromRGB(255, 205, 60), b = Color3.fromRGB(255, 80, 160), emoji = "👑", frase = "PRESENTE DE RICO" },
}
-- nome do presente no TikTok (em inglês, minúsculo) -> nome na tela e tema; o nome cru nunca vai pra tela
local PRESENTES = {
	{ "galaxy", "GALÁXIA", "espaco" },
	{ "universe", "UNIVERSO", "espaco" },
	{ "planet", "PLANETA", "espaco" },
	{ "interstellar", "INTERESTELAR", "espaco" },
	{ "meteor", "CHUVA DE METEOROS", "espaco" },
	{ "lion", "LEÃO", "leao" },
	{ "dragon", "DRAGÃO", "leao" },
	{ "rocket", "FOGUETE", "foguete" },
	{ "jet", "JATINHO", "foguete" },
	{ "castle", "CASTELO", "ouro" },
	{ "yacht", "IATE", "ouro" },
	{ "car", "CARRÃO", "ouro" },
}
local ROTULOS = { "ÉPICO", "INSANO", "LENDÁRIO", "MÍTICO" }

local function nivelDe(moedas: number): number
	local n = 0
	for i, nv in Config.CINEMATICA_NIVEIS do
		if moedas >= nv.min then n = i end
	end
	return n
end

local function identificar(nome: string?, nivel: number): (string, string)
	local s = string.lower(nome or "")
	if s ~= "" then
		for _, p in PRESENTES do
			if string.find(s, p[1], 1, true) then return p[2], p[3] end
		end
	end
	-- sem nome conhecido: tema pelo tamanho
	return "PRESENTE " .. ROTULOS[nivel], (nivel >= 4 and "leao" or nivel >= 2 and "espaco" or "ouro")
end

local function tween(obj: Instance, t: number, props: { [string]: any }, estilo: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function suave(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- ===== tela =====
local gui = Instance.new("ScreenGui")
gui.Name = "Cinematica"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 7 -- acima do Live, abaixo das tarjas 9:16
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function novo(classe: string, props: { [string]: any }, pai: Instance): any
	local o = Instance.new(classe)
	for k, v in props do o[k] = v end
	o.Parent = pai
	return o
end
local function rotulo(pai: Instance, pos: UDim2, size: UDim2, cor: Color3, z: number): TextLabel
	return novo("TextLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = size,
		Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = cor, TextStrokeTransparency = 0,
		Text = "", ZIndex = z,
	}, pai)
end

-- ===== mundo =====
local function fogos(cores: { Color3 }, qtd: number)
	for _ = 1, qtd do
		local p = novo("Part", {
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one,
			Position = CENTRO + Vector3.new(rng:NextNumber(-30, 30), rng:NextNumber(18, 38), rng:NextNumber(-25, 10)),
		}, workspace)
		local e = novo("ParticleEmitter", {
			Color = ColorSequence.new(cores[rng:NextInteger(1, #cores)]), LightEmission = 1, Rate = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(18, 30), Drag = 3,
			Acceleration = Vector3.new(0, -8, 0), SpreadAngle = Vector2.new(180, 180),
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
		}, p)
		e:Emit(70)
		task.delay(2.6, p.Destroy, p)
		task.wait(rng:NextNumber(0.05, 0.2))
	end
end

-- ===== a cinemática =====
local tocando = false
local fila: { any } = {}

local function tocar(d: any)
	local moedas = d.moedas or 0
	local nivel = nivelDe(moedas)
	if nivel == 0 then return end
	local nome, temaId = identificar(d.nome, nivel)
	local tema = TEMAS[temaId]
	local dur = Config.CINEMATICA_NIVEIS[nivel].dur
	local tc = dur * 0.3 -- clímax
	local lixo: { Instance } = {}
	local function guardar<T>(o: T): T
		table.insert(lixo, o :: any)
		return o
	end

	-- cor do mundo
	local cc = guardar(novo("ColorCorrectionEffect", { Name = "CinematicaCor", TintColor = Color3.new(1, 1, 1), Saturation = 0, Contrast = 0 }, Lighting))
	tween(cc, tc, { TintColor = Color3.new(1, 1, 1):Lerp(tema.a, 0.1 + 0.04 * nivel), Saturation = 0.1 + 0.05 * nivel, Contrast = 0.1 })

	-- área 9:16
	local area = guardar(novo("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, gui))
	novo("UIAspectRatioConstraint", { AspectRatio = 9 / 16 }, area)
	local tinta = novo("Frame", { BackgroundColor3 = tema.a, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, area)
	local flash = novo("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, area)
	-- tarjas de cinema
	local cima = novo("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.11), Position = UDim2.fromScale(0, -0.11), ZIndex = 10 }, area)
	local baixo = novo("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.11), Position = UDim2.fromScale(0, 1), ZIndex = 10 }, area)
	tween(cima, 0.5, { Position = UDim2.fromScale(0, 0) })
	tween(baixo, 0.5, { Position = UDim2.fromScale(0, 0.89) })
	local selo = rotulo(cima, UDim2.fromScale(0.5, 0.55), UDim2.fromScale(0.8, 0.5), tema.b, 11)
	selo.Text = "★ PRESENTE " .. ROTULOS[nivel] .. " ★"
	local frase = rotulo(baixo, UDim2.fromScale(0.5, 0.45), UDim2.fromScale(0.85, 0.45), Color3.new(1, 1, 1), 11)
	frase.Text = tema.frase

	-- estrelas (tema de céu): pontinhos piscando que derivam devagar
	if tema.ceu then
		for _ = 1, 30 + 15 * nivel do
			local s = novo("Frame", {
				BackgroundColor3 = rng:NextNumber() < 0.7 and Color3.new(1, 1, 1) or tema.b, BorderSizePixel = 0, BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber(0.08, 0.92)),
				Size = (function() local k = rng:NextNumber(0.6, 1.8) return UDim2.fromScale(0.006 * k, 0.0034 * k) end)(), Rotation = 45, ZIndex = 2,
			}, area)
			tween(s, rng:NextNumber(0.4, 1.5), { BackgroundTransparency = rng:NextNumber(0, 0.4) })
			tween(s, dur, { Position = s.Position + UDim2.fromScale(rng:NextNumber(-0.15, 0.15), 0.12) }, Enum.EasingStyle.Linear)
		end
	end

	-- esconde o HUD e a faixa do Live enquanto toca (a chuva de ouro do Juice fica)
	local escondidos = {}
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	for _, n in { "Hud", "Live" } do
		local g = pg and pg:FindFirstChild(n)
		if g and g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
			table.insert(escondidos, g)
		end
	end

	-- câmera: empurra pra janela, corta (flash) pra cima do telhado, orbita a frente da casa e corta de volta
	local base = CFrame.lookAt(BASE_POS, BASE_ALVO)
	local function piscada()
		flash.BackgroundTransparency = 0.2
		tween(flash, 0.3, { BackgroundTransparency = 1 })
	end
	local giro = math.rad(80 + 50 * nivel) * (rng:NextNumber() < 0.5 and -1 or 1)
	local subida = (tema.ceu and 10 or 5) + 5 * nivel
	local olharCeu = tema.ceu and 18 or 4
	local function orbita(v: number): CFrame
		local a = giro * suave(v)
		local raio = 22 + 5 * math.sin(v * math.pi)
		local p = CENTRO + Vector3.new(math.sin(a) * raio, 13 + subida * math.sin(v * math.pi * 0.8), math.cos(a) * raio)
		return CFrame.lookAt(p, ALVO + Vector3.new(0, olharCeu * math.sin(v * math.pi), 0))
	end
	local t0 = os.clock()
	local tremor = 0
	local fase = 0
	RunService:BindToRenderStep("Cinematica", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local u = (os.clock() - t0) / dur
		local cf, fov
		if u < 0.12 then
			local k = suave(u / 0.12)
			cf, fov = base * CFrame.new(0, 0, -2.5 * k), BASE_FOV - 20 * k
		elseif u < 0.92 then
			if fase == 0 then fase = 1 piscada() end
			local v = (u - 0.12) / 0.8
			cf, fov = orbita(v), 58 + 10 * math.sin(v * math.pi)
		else
			if fase == 1 then fase = 2 piscada() end
			cf, fov = base, BASE_FOV
		end
		local tc0 = os.clock() - t0 - tc
		if tc0 > 0 then fov -= 14 * math.exp(-tc0 * 5) end -- soco de zoom no clímax
		tremor = math.max(tremor - dt * 1.5, 0)
		if tremor > 0 then
			cf *= CFrame.new(rng:NextNumber(-tremor, tremor), rng:NextNumber(-tremor, tremor), 0) * CFrame.Angles(0, 0, rng:NextNumber(-tremor, tremor) * 0.03)
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = math.clamp(fov, 20, 100)
		camera.CFrame = cf
	end)

	-- antes do clímax: a tela escurece com a cor do tema
	tween(tinta, tc, { BackgroundTransparency = 0.75 })
	task.wait(tc)

	-- CLÍMAX: flash, onda, emoji gigante, quem mandou, nome e contador
	flash.BackgroundTransparency = 0
	tween(flash, 0.5, { BackgroundTransparency = 1 })
	tremor = (tema.rugido and 1.6 or 0.8) * (0.6 + 0.2 * nivel)
	for i = 1, nivel do
		task.delay(0.12 * i, function()
			local onda = novo("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.1, 0.1), ZIndex = 5 }, area)
			novo("UIAspectRatioConstraint", { AspectRatio = 1 }, onda)
			novo("UICorner", { CornerRadius = UDim.new(0.5, 0) }, onda)
			local aro = novo("UIStroke", { Color = i % 2 == 1 and tema.a or tema.b, Thickness = 10 }, onda)
			tween(onda, 0.9, { Size = UDim2.fromScale(2.2, 2.2) })
			tween(aro, 0.9, { Transparency = 1, Thickness = 2 })
			task.delay(0.95, onda.Destroy, onda)
		end)
	end
	local emoji = rotulo(area, UDim2.fromScale(0.5, 0.34), UDim2.fromScale(0.5, 0.2), Color3.new(1, 1, 1), 6)
	emoji.Text = tema.emoji
	emoji.TextStrokeTransparency = 1
	local emEsc = novo("UIScale", { Scale = 4 }, emoji)
	emoji.Rotation = rng:NextNumber(-25, 25)
	tween(emEsc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(emoji, 0.45, { Rotation = 0 }, Enum.EasingStyle.Back)
	local quem = rotulo(area, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.07), Color3.new(1, 1, 1), 6)
	quem.Text = d.quem or ""
	local qEsc = novo("UIScale", { Scale = 0 }, quem)
	task.delay(0.15, function() tween(qEsc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end)
	local nomeTxt = rotulo(area, UDim2.fromScale(0.5, 0.575), UDim2.fromScale(0.86, 0.075), tema.a, 6)
	nomeTxt.Text = "mandou " .. nome .. "!"
	local nEsc = novo("UIScale", { Scale = 0 }, nomeTxt)
	task.delay(0.3, function() tween(nEsc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end)
	local valor = rotulo(area, UDim2.fromScale(0.5, 0.65), UDim2.fromScale(0.6, 0.05), tema.b, 6)
	if tema.rugido then -- rugido: tremidas extras em pulsos
		task.spawn(function()
			for _ = 1, 2 + nivel do
				task.wait(0.35)
				tremor = math.max(tremor, 0.9)
				tween(emEsc, 0.08, { Scale = 1.25 }).Completed:Wait()
				tween(emEsc, 0.2, { Scale = 1 })
			end
		end)
	end
	if nivel >= 3 then
		local cores = { tema.a, tema.b, Color3.new(1, 1, 1) }
		task.spawn(fogos, cores, 6 * nivel)
	end

	-- contador de moedas + aro arco-íris no nível alto
	local tConta = 1.2
	local c0 = os.clock()
	while os.clock() - t0 < dur * 0.82 do
		local k = math.clamp((os.clock() - c0) / tConta, 0, 1)
		valor.Text = math.floor(moedas * suave(k)) .. " MOEDAS"
		if nivel >= 4 then
			local hue = (os.clock() * 0.7) % 1
			selo.TextColor3 = Color3.fromHSV(hue, 0.7, 1)
			nomeTxt.TextColor3 = Color3.fromHSV((hue + 0.5) % 1, 0.6, 1)
		end
		emoji.Rotation = math.sin(os.clock() * 3) * 6
		task.wait()
	end

	-- saída
	for _, o in { emoji, quem, nomeTxt, valor } do
		tween(o, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end
	tween(tinta, 0.6, { BackgroundTransparency = 1 })
	tween(cc, 0.8, { TintColor = Color3.new(1, 1, 1), Saturation = 0, Contrast = 0 })
	tween(cima, 0.6, { Position = UDim2.fromScale(0, -0.11) }, nil, Enum.EasingDirection.In)
	tween(baixo, 0.6, { Position = UDim2.fromScale(0, 1) }, nil, Enum.EasingDirection.In)
	task.wait(math.max(dur - (os.clock() - t0), 0.6))
	RunService:UnbindFromRenderStep("Cinematica")
	for _, o in lixo do o:Destroy() end
	for _, g in escondidos do g.Enabled = true end
end

local function proxima()
	if tocando then return end
	tocando = true
	while #fila > 0 do
		local ok, erro = pcall(tocar, table.remove(fila, 1))
		if not ok then
			warn("cinematica: " .. tostring(erro))
			pcall(RunService.UnbindFromRenderStep, RunService, "Cinematica")
			gui:ClearAllChildren()
			for _, n in { "Hud", "Live" } do
				local g = Players.LocalPlayer.PlayerGui:FindFirstChild(n)
				if g then g.Enabled = true end
			end
			local cor = Lighting:FindFirstChild("CinematicaCor")
			if cor then cor:Destroy() end
		end
	end
	tocando = false
end

Fx.OnClientEvent:Connect(function(tipo: string, dados: any)
	if tipo == "presente" and (dados.moedas or 0) >= Config.CINEMATICA_NIVEIS[1].min then
		if #fila < 3 then table.insert(fila, dados) end
		task.spawn(proxima)
	end
end)
