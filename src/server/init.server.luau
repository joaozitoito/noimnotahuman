-- Loop principal: fila na trilha -> anda até a janela -> inspeção -> veredito -> próximo.
-- Por enquanto só andarilhos (a ponte do TikTok entra depois).
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local RagdollPhysics = require(ReplicatedStorage.Shared.RagdollPhysics)
local Evaluator = require(script.Evaluator)

-- servidor manda, cliente desenha (laudo, roleta, carimbo)
local Fx = Instance.new("RemoteEvent")
Fx.Name = "Fx"
Fx.Parent = ReplicatedStorage

local pasta = Instance.new("Folder")
pasta.Name = "Visitantes"
pasta.Parent = workspace

local rng = Random.new()

-- avatar real pelo UserId; qualquer erro = avatar padrão (o loop nunca para)
local function carregarAvatar(userId: number?): (Model, HumanoidDescription?)
	local desc
	if userId then
		local ok, d = pcall(Players.GetHumanoidDescriptionFromUserId, Players, userId)
		if ok then desc = d end
	end
	local ok, rig = pcall(Players.CreateHumanoidModelFromDescription, Players, desc or Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	if not ok then
		warn("falhou criar rig:", rig)
		rig = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		desc = nil
	end
	return rig, desc
end

local function plaquinha(rig: Model, texto: string)
	local b = Instance.new("BillboardGui")
	b.Name = "Plaquinha"
	b.Size = UDim2.fromScale(5, 1)
	b.StudsOffset = Vector3.new(0, 3.2, 0)
	b.AlwaysOnTop = false -- com profundidade: o nome de quem está atrás na fila nunca cobre o da frente
	b.LightInfluence = 0 -- não escurece com a noite...
	b.Brightness = 0.6 -- ...nem estoura no bloom
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Text = texto
	t.Parent = b
	b.Parent = rig:FindFirstChild("Head")
end

local function lugarDaFila(i: number): Vector3
	local lado = (i % 2 == 0) and 1.5 or -1.5 -- zigue-zague pra fila aparecer atrás de quem está na Marca
	return Vector3.new(lado, 3, Config.FILA_INICIO_Z - (i - 1) * Config.FILA_ESPACO)
end

-- anda até o ponto e espera chegar (ou desistir depois de um tempo)
local function andar(rig: Model, alvo: Vector3)
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	hum:MoveTo(alvo)
	local chegou = false
	local con = hum.MoveToFinished:Connect(function() chegou = true end)
	local limite = os.clock() + 8
	while not chegou and os.clock() < limite do task.wait(0.1) end
	con:Disconnect()
end

local function virarPara(rig: Model, alvo: Vector3)
	local raiz = rig.PrimaryPart
	if raiz then
		raiz.CFrame = CFrame.lookAt(raiz.Position, Vector3.new(alvo.X, raiz.Position.Y, alvo.Z))
	end
end

-- andarilhos: friendlist de Config.AMIGOS_DE (se der erro, fica a lista fixa)
local andarilhos = table.clone(Config.ANDARILHOS)
if Config.AMIGOS_DE then
	local ok, err = pcall(function()
		local dono = Players:GetUserIdFromNameAsync(Config.AMIGOS_DE)
		local paginas = Players:GetFriendsAsync(dono)
		local ids = {}
		while #ids < Config.MAX_AMIGOS do
			for _, amigo in paginas:GetCurrentPage() do
				table.insert(ids, amigo.Id)
			end
			if paginas.IsFinished then break end
			paginas:AdvanceToNextPageAsync()
		end
		if #ids > 0 then andarilhos = ids end
	end)
	print(ok and ("andarilhos: " .. #andarilhos .. " amigos de " .. Config.AMIGOS_DE) or ("friendlist falhou: " .. tostring(err)))
end

-- laudo de cada visitante, calculado enquanto ele espera na fila (GetProductInfo demora)
local laudos: { [Model]: any } = {}

-- cria um visitante lá no fundo da trilha
local function novoVisitante(): Model
	local id = andarilhos[rng:NextInteger(1, #andarilhos)]
	local rig, desc = carregarAvatar(id)
	task.spawn(function()
		local ok, nome = pcall(Players.GetNameFromUserIdAsync, Players, id)
		local laudo = Evaluator.avaliar(desc)
		laudo.sujeito = "@ANDARILHO"
		laudo.roblox = (desc and ok) and nome or "—"
		laudo.userId = desc and id or nil
		laudos[rig] = laudo
	end)
	rig.Name = "Andarilho"
	plaquinha(rig, "ANDARILHO")
	local hum = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.WalkSpeed = Config.VELOCIDADE
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	rig:PivotTo(CFrame.lookAt(Vector3.new(0, 4, Config.SURGE_Z), Config.MARCA))
	rig.Parent = pasta
	rig.PrimaryPart:SetNetworkOwner(nil)
	return rig
end

-- ragdoll reaproveitado do ragdoll-downhill-simulator (RagdollPhysics) + impulso pro quintal
local function arremessar(rig: Model)
	RagdollPhysics.Setup(rig).SetActive(true)
	local f = Config.FORCA_VOO
	rig.PrimaryPart.AssemblyLinearVelocity = Vector3.new(f.X * (rng:NextNumber() < 0.5 and -1 or 1), f.Y, f.Z)
	rig.PrimaryPart.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(-10, 10), rng:NextNumber(-10, 10))
	Debris:AddItem(rig, Config.SUMIR_DEPOIS)
end

-- animações padrão do Roblox (R15)
local function animar(rig: Model, id: string, dur: number?)
	local hum = rig:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, track = pcall(animator.LoadAnimation, animator, a)
	if ok then
		track:Play(0.15)
		if dur then task.delay(dur, function() track:Stop(0.2) end) end
	end
end

-- fila: os 4 primeiros ficam parados na trilha
local fila: { Model } = {}

local function completarFila()
	while #fila < Config.FILA_VISIVEL do
		local rig = novoVisitante()
		table.insert(fila, rig)
		local i = #fila
		task.spawn(andar, rig, lugarDaFila(i))
	end
end

local function avancarFila()
	for i, rig in fila do
		task.spawn(andar, rig, lugarDaFila(i))
	end
end

completarFila()
task.wait(4) -- primeiros chegarem nos lugares

while true do
	local rig = table.remove(fila, 1)
	avancarFila()
	completarFila()

	if rig and rig.Parent and rig.PrimaryPart then
		andar(rig, Config.MARCA)
		virarPara(rig, Vector3.new(0, 3, 10)) -- de frente pra janela (câmera)

		-- na janela o nome já está na ficha do HUD: some a plaquinha
		local placa = rig:FindFirstChild("Plaquinha", true)
		if placa then placa.Enabled = false end

		-- holograma azul na plataforma enquanto o laudo termina de chegar
		Fx:FireAllClients("scan", { rig = rig })
		local espera = os.clock() + math.max(Config.TEMPO_SCAN, 2)
		task.wait(Config.TEMPO_SCAN)
		while not laudos[rig] and os.clock() < espera do task.wait(0.1) end
		local laudo = laudos[rig] or Evaluator.avaliar(nil)
		laudos[rig] = nil
		local aprovado = laudo.aprovado

		Fx:FireAllClients("laudo", laudo)
		animar(rig, Config.ANIM_OLHAR, Config.TEMPO_INSPECAO) -- olha em volta enquanto é inspecionado
		task.wait(Config.TEMPO_INSPECAO)

		-- roleta: zona HUMANO = [0, chance]; o ponteiro para no resultado já decidido
		local c = laudo.chance
		local alvo
		local quase = rng:NextNumber() < Config.CHANCE_QUASE
		if aprovado then
			alvo = quase and c - 0.015 or c * rng:NextNumber(0.1, 0.85)
		else
			alvo = quase and c + 0.015 or c + (1 - c) * rng:NextNumber(0.15, 0.9)
		end
		Fx:FireAllClients("roleta", { chance = c, alvo = math.clamp(alvo, 0.01, 0.99), quase = quase })
		task.wait(Config.TEMPO_ROLETA)

		local ouro = aprovado and laudo.preco >= Config.OURO_MIN and rng:NextNumber() < Config.OURO_CHANCE
		Fx:FireAllClients("veredito", { aprovado = aprovado, ouro = ouro, rig = rig, preco = laudo.preco })
		print(aprovado and "HUMANO" or "VISITANTE", laudo.roblox, laudo.preco, laudo.classe, math.floor(c * 100) .. "%")

		if aprovado then
			task.spawn(function()
				animar(rig, ouro and Config.ANIM_DANCA or Config.ANIM_COMEMORAR, Config.TEMPO_VEREDITO) -- dança só no dourado
				task.wait(Config.TEMPO_VEREDITO)
				andar(rig, Config.PORTA)
				rig:Destroy()
			end)
		else
			task.wait(Config.FREEZE) -- freeze frame: segura um instante antes do impulso
			arremessar(rig)
		end
		task.wait(Config.TEMPO_VEREDITO)
	end
end
