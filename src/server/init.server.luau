-- Loop principal: fila na trilha -> anda até a janela -> inspeção -> veredito -> próximo.
-- Por enquanto só andarilhos (a ponte do TikTok entra depois em Fila.adicionar).
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local pasta = Instance.new("Folder")
pasta.Name = "Visitantes"
pasta.Parent = workspace

local rng = Random.new()

-- avatar real pelo UserId; qualquer erro = avatar padrão (o loop nunca para)
local function carregarAvatar(userId: number?): Model
	local desc
	if userId then
		local ok, d = pcall(Players.GetHumanoidDescriptionFromUserId, Players, userId)
		if ok then desc = d end
	end
	local ok, rig = pcall(Players.CreateHumanoidModelFromDescription, Players, desc or Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	if not ok then
		warn("falhou criar rig:", rig)
		rig = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end
	return rig
end

local function plaquinha(rig: Model, texto: string)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromScale(6, 1.2)
	b.StudsOffset = Vector3.new(0, 3.2, 0)
	b.AlwaysOnTop = true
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

-- cria um visitante lá no fundo da trilha
local function novoVisitante(): Model
	local id = Config.ANDARILHOS[rng:NextInteger(1, #Config.ANDARILHOS)]
	local rig = carregarAvatar(id)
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

-- shortcut: "ragdoll" é só um arremesso com PlatformStand; trocar pelo módulo Ragdoll do ragdoll-downhill-simulator quando o João mandar
local function arremessar(rig: Model)
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = true
	end
	local f = Config.FORCA_VOO
	rig.PrimaryPart.AssemblyLinearVelocity = Vector3.new(f.X * (rng:NextNumber() < 0.5 and -1 or 1), f.Y, f.Z)
	rig.PrimaryPart.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(-10, 10), rng:NextNumber(-10, 10))
	Debris:AddItem(rig, Config.SUMIR_DEPOIS)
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

		task.wait(Config.TEMPO_INSPECAO + Config.TEMPO_ROLETA)
		local aprovado = rng:NextNumber() < Config.CHANCE_BASE
		print(aprovado and "HUMANO" or "VISITANTE", rig.Name)

		if aprovado then
			task.spawn(function()
				andar(rig, Config.PORTA)
				rig:Destroy()
			end)
		else
			arremessar(rig)
		end
		task.wait(Config.TEMPO_VEREDITO)
	end
end
