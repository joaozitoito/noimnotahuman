-- Loop principal: fila na trilha -> anda até a janela -> inspeção -> veredito -> próximo.
-- Quem comenta na live entra na fila (Queue/Bridge); sem ninguém, andarilhos da friendlist.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local RagdollPhysics = require(ReplicatedStorage.Shared.RagdollPhysics)
local TextService = game:GetService("TextService")
local Evaluator = require(script.Evaluator)
local Queue = require(script.Queue)
local Bridge = require(script.Bridge)
local Modelos = require(script.Modelos)

-- servidor manda, cliente desenha (laudo, roleta, carimbo)
local Fx = Instance.new("RemoteEvent")
Fx.Name = "Fx"
Fx.Parent = ReplicatedStorage

local pasta = Instance.new("Folder")
pasta.Name = "Visitantes"
pasta.Parent = workspace

local rng = Random.new()

-- visitantes atravessam uns aos outros: quem fura a fila passa pela trilha sem trombar
local PhysicsService = game:GetService("PhysicsService")
local InsertService = game:GetService("InsertService")
PhysicsService:RegisterCollisionGroup("Visitantes")
PhysicsService:CollisionGroupSetCollidable("Visitantes", "Visitantes", false)

-- avatar padrão: HumanoidDescription vazio vem todo preto, então usa as cores clássicas do Roblox
local function descPadrao(): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	d.HeadColor = Color3.fromRGB(245, 205, 48)
	d.LeftArmColor = d.HeadColor
	d.RightArmColor = d.HeadColor
	d.TorsoColor = Color3.fromRGB(13, 105, 172)
	d.LeftLegColor = Color3.fromRGB(164, 189, 71)
	d.RightLegColor = d.LeftLegColor
	return d
end

-- avatar real pelo UserId; qualquer erro = avatar padrão (o loop nunca para)
local function carregarAvatar(userId: number?): (Model, HumanoidDescription?)
	local desc
	if userId then
		local ok, d = pcall(Players.GetHumanoidDescriptionFromUserId, Players, userId)
		if ok then desc = d end
	end
	local ok, rig = pcall(Players.CreateHumanoidModelFromDescription, Players, desc or descPadrao(), Enum.HumanoidRigType.R15)
	if not ok then
		warn("falhou criar rig:", rig)
		rig = Players:CreateHumanoidModelFromDescription(descPadrao(), Enum.HumanoidRigType.R15)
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

-- balãozinho de fala branco em cima da cabeça, some sozinho
-- balão de fala: o cliente desenha na tela (preso dentro da área 9:16 em qualquer plano de câmera)
local function balao(rig: Model, texto: string, dur: number)
	Fx:FireAllClients("balao", { rig = rig, texto = texto, dur = dur })
end

local function sortear(lista: { any }): any
	return lista[rng:NextInteger(1, #lista)]
end

local function lugarDaFila(i: number): Vector3
	local lado = (i % 2 == 0) and 1.5 or -1.5 -- zigue-zague pra fila aparecer atrás de quem está na Marca
	return Vector3.new(lado, 3, Config.FILA_INICIO_Z - (i - 1) * Config.FILA_ESPACO)
end

-- anda até o ponto e espera chegar. MoveTo desiste sozinho depois de 8s, então repete o pedido
-- até chegar; se outro andar() mandar o rig pra outro lugar (fila reordenou), este para.
local destino: { [Model]: Vector3 } = {}
local function andar(rig: Model, alvo: Vector3)
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	destino[rig] = alvo
	local limite = os.clock() + 20
	while rig.Parent and destino[rig] == alvo and os.clock() < limite do
		local raiz = rig.PrimaryPart
		if not raiz then break end
		local d = raiz.Position - alvo
		local dist = Vector2.new(d.X, d.Z).Magnitude
		if dist < 1.5 then break end
		-- longe do lugar: corre (a trilha é comprida); perto: volta pro passo normal
		hum.WalkSpeed = dist > Config.LONGE and Config.VELOCIDADE_LONGE or Config.VELOCIDADE
		hum:MoveTo(alvo)
		task.wait(0.25)
	end
	if destino[rig] == alvo then destino[rig] = nil end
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

-- texto de fora do Roblox (o @ do TikTok) passa pelo filtro antes de aparecer (GDD §4)
local function filtrar(texto: string): string
	local p = Players:GetPlayers()[1]
	if not p then return texto end -- shortcut: sem jogador no servidor não dá pra filtrar; na live o streamer está lá
	local ok, r = pcall(function()
		return TextService:FilterStringAsync(texto, p.UserId):GetNonChatStringForBroadcastAsync()
	end)
	return ok and r or "########"
end

-- o Animate do rig é LocalScript e não roda num NPC do servidor: sem isso ele desliza parado.
-- Aqui faz o básico dele no servidor (parado / andar+correr misturados / pulo / queda),
-- com as animações do próprio avatar (pacote de animação dele, se tiver).
local function locomover(rig: Model, hum: Humanoid)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local animate = rig:FindFirstChild("Animate")
	local function carregar(nome: string, prio: Enum.AnimationPriority): AnimationTrack?
		local v = animate and animate:FindFirstChild(nome)
		local a = v and v:FindFirstChildOfClass("Animation")
		if not a then return nil end
		local ok, t = pcall(animator.LoadAnimation, animator, a)
		if not ok then return nil end
		t.Priority = prio
		return t
	end
	local parado = carregar("idle", Enum.AnimationPriority.Idle)
	local anda = carregar("walk", Enum.AnimationPriority.Movement)
	local corre = carregar("run", Enum.AnimationPriority.Movement)
	local pulo = carregar("jump", Enum.AnimationPriority.Movement)
	local queda = carregar("fall", Enum.AnimationPriority.Movement)

	-- mesma conta do Animate R15: velocidade normalizada -> peso andar/correr e ritmo.
	-- shortcut: lê a velocidade num loop (o evento Running não é confiável em NPC do servidor)
	task.spawn(function()
		local andava = false
		while not rig.Parent do task.wait(0.1) end -- tocar antes de entrar no workspace não replica
		if parado then parado.Looped = true parado:Play() end
		while rig.Parent do
			local raiz = rig.PrimaryPart
			local vel = raiz and raiz.AssemblyLinearVelocity or Vector3.zero
			local v = Vector3.new(vel.X, 0, vel.Z).Magnitude
			local estado = hum:GetState()
			if estado ~= Enum.HumanoidStateType.Running and estado ~= Enum.HumanoidStateType.RunningNoPhysics then v = 0 end
			if v < 0.75 then
				if andava then
					if anda then anda:Stop(0.2) end
					if corre then corre:Stop(0.2) end
					andava = false
				end
			else
				local r = v * 1.25 / 16
				local pesoAnda, ritmo
				if r <= 0.5 then
					pesoAnda, ritmo = 1, r / 0.5
				elseif r < 1 then
					pesoAnda, ritmo = (1 - r) / 0.5, 1
				else
					pesoAnda, ritmo = 0, r
				end
				for _, par in { { anda, pesoAnda }, { corre, 1 - pesoAnda } } do
					local t = par[1]
					if t then
						if not t.IsPlaying then t:Play(0.2) end
						t:AdjustWeight(math.max(par[2], 0.001), 0.2)
						t:AdjustSpeed(ritmo)
					end
				end
				andava = true
			end
			task.wait(0.1)
		end
	end)
	hum.StateChanged:Connect(function(_, novo)
		if novo == Enum.HumanoidStateType.Jumping then
			if pulo then pulo:Play(0.1) end
		elseif novo == Enum.HumanoidStateType.Freefall then
			if queda then queda:Play(0.2) end
		elseif novo == Enum.HumanoidStateType.Landed or novo == Enum.HumanoidStateType.Running then
			if pulo then pulo:Stop(0.1) end
			if queda then queda:Stop(0.1) end
		end
	end)
end

-- laudo de cada visitante, calculado enquanto ele espera na fila (GetProductInfo demora)
local laudos: { [Model]: any } = {}
local entradas: { [Model]: Queue.Entrada } = {} -- quem veio da live (andarilho não tem)

-- cria um visitante lá no fundo da trilha: alguém da live ou, sem ninguém, um andarilho
local function novoVisitante(entrada: Queue.Entrada?, nascerEm: Vector3?): Model
	local id
	if entrada then
		id = entrada.userId -- nil = nick não achado: avatar padrão
	else
		id = andarilhos[rng:NextInteger(1, #andarilhos)]
	end
	local rig, desc = carregarAvatar(id)
	local nomeTela = entrada and ("@" .. filtrar(entrada.tiktokUser)) or "ANDARILHO"
	task.spawn(function()
		local nome = entrada and entrada.nick
		if not nome and id then
			local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, id)
			nome = ok and n or nil
		end
		local laudo = Evaluator.avaliar(desc)
		laudo.sujeito = entrada and nomeTela or "@ANDARILHO"
		laudo.roblox = (desc and nome) or "—"
		laudo.userId = desc and id or nil
		-- liga cada item ao acessório no rig (mesmo nome do asset) pro HUD mostrar ele em 3D
		local porNome = {}
		for _, a in rig:GetChildren() do
			if a:IsA("Accessory") then porNome[a.Name] = a end
		end
		for _, item in laudo.itens do
			local ok, modelo = pcall(InsertService.LoadAsset, InsertService, item.id)
			if ok and modelo then
				local a = modelo:FindFirstChildWhichIsA("Accessory")
				item.acc = a and porNome[a.Name] or nil
				modelo:Destroy()
			end
		end
		laudos[rig] = laudo
	end)
	entradas[rig] = entrada
	rig.Name = entrada and "Visitante" or "Andarilho"
	plaquinha(rig, nomeTela)
	local hum = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.WalkSpeed = Config.VELOCIDADE
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then p.CollisionGroup = "Visitantes" end
	end
	locomover(rig, hum)
	local onde = nascerEm or Vector3.new(0, 3, Config.SURGE_Z)
	rig:PivotTo(CFrame.lookAt(onde + Vector3.new(0, 1, 0), Config.MARCA))
	rig.Parent = pasta
	rig.PrimaryPart:SetNetworkOwner(nil)
	return rig
end

-- ragdoll reaproveitado do ragdoll-downhill-simulator (RagdollPhysics) + impulso pro quintal
local function arremessar(rig: Model, forca: number?)
	RagdollPhysics.Setup(rig).SetActive(true)
	local f = Config.FORCA_VOO * (forca or 1)
	rig.PrimaryPart.AssemblyLinearVelocity = Vector3.new(f.X * (rng:NextNumber() < 0.5 and -1 or 1), f.Y, f.Z)
	-- gira feito hélice (goofy)
	rig.PrimaryPart.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-30, 30), rng:NextNumber(-20, 20), rng:NextNumber(-30, 30))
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
		track.Priority = Enum.AnimationPriority.Action -- por cima do andar/parado
		track:Play(0.15)
		if dur then task.delay(dur, function() track:Stop(0.2) end) end
	end
end

-- fila: os 4 primeiros ficam parados na trilha
local fila: { Model } = {}

local function avancarFila()
	for i, rig in fila do
		-- quem está mais atrás tem a plaquinha mais alta: os nomes viram uma escadinha e não se cobrem
		local placa = rig:FindFirstChild("Plaquinha", true)
		if placa then placa.StudsOffset = Vector3.new(0, 3.2 + (i - 1) * 2.4, 0) end
		task.spawn(andar, rig, lugarDaFila(i))
	end
end

-- a trilha mostra os 4 próximos: andarilho (amigo da friendlist) só tapa buraco; quem comenta passa sempre na frente dele.
-- No máximo 1 andarilho por vez, só pra janela não ficar parada.
local sincronizando = false
local criandoHumano = 0 -- avatar de alguém da live carregando: ainda não está na fila, mas já tem prioridade

local function humanoEsperando(): boolean
	if Queue.espiar() or criandoHumano > 0 then return true end
	for _, r in fila do
		if entradas[r] then return true end
	end
	return false
end
local function sincronizarFila()
	if sincronizando then return end
	sincronizando = true
	while true do
		local prox = Queue.espiar()
		local temAndarilho, temNormal = false, false
		for _, r in fila do
			local e = entradas[r]
			if not e then temAndarilho = true elseif not e.vip then temNormal = true end
		end
		if prox and (#fila < Config.FILA_VISIVEL or temAndarilho or (prox.vip and temNormal)) then
			local e = Queue.proximo() :: Queue.Entrada
			criandoHumano += 1
			local rig = novoVisitante(e)
			criandoHumano -= 1
			-- VIP vai depois dos outros VIPs; normal vai depois da gente da live, sempre na frente de andarilho
			local pos = 1
			while fila[pos] and entradas[fila[pos]] and (entradas[fila[pos]].vip or not e.vip) do pos += 1 end
			table.insert(fila, pos, rig)
			-- passou de 4: sai o último andarilho; se não tiver, o último normal volta pra fila de espera
			while #fila > Config.FILA_VISIVEL do
				local sai
				for i = #fila, 1, -1 do
					if not entradas[fila[i]] then sai = i break end
				end
				if not sai then
					for i = #fila, 1, -1 do
						if not entradas[fila[i]].vip then sai = i break end
					end
				end
				sai = sai or #fila
				local r = table.remove(fila, sai)
				if entradas[r] then Queue.devolver(entradas[r]) end
				-- não some do nada: volta andando pro fundo da trilha e só então sai
				laudos[r], entradas[r] = nil, nil
				local placa = r:FindFirstChild("Plaquinha", true)
				if placa then placa.Enabled = false end
				task.spawn(function()
					andar(r, Vector3.new(0, 3, Config.SURGE_Z))
					r:Destroy()
				end)
			end
		elseif not prox and not temAndarilho and #fila < Config.FILA_VISIVEL then
			table.insert(fila, novoVisitante(nil))
		else
			break
		end
		avancarFila()
	end
	sincronizando = false
end

-- ao abrir, a fila já nasce pronta nos lugares (sem esperar todo mundo vir lá do fundo).
-- Antes do simulador e do loop de sincronizar, senão os dois enchem a fila ao mesmo tempo.
table.insert(fila, novoVisitante(nil, lugarDaFila(1)))
avancarFila()

-- ===== eventos de presente (ideia das lives de "dig"): UFO e ROLO COMPRESSOR =====
local function peca(forma: Enum.PartType, tam: Vector3, cor: Color3, material: Enum.Material, transp: number?): Part
	local p = Instance.new("Part")
	p.Shape = forma
	p.Size = tam
	p.Color = cor
	p.Material = material
	p.Transparency = transp or 0
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Parent = workspace
	return p
end

local function suave(t: number): number
	return t * t * (3 - 2 * t)
end

-- altura do chão embaixo de um ponto (terreno ou plataforma), ignorando os visitantes
local function chaoEm(pos: Vector3): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { pasta }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local r = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), params)
	return r and r.Position.Y or Config.MARCA.Y - 3
end

-- UFO: desce em cima de quem está na janela, puxa ele no feixe e vai embora (ele perde a vez)
-- @ de quem mandou, em ordem; o ciclo abduz o próximo que chegar na janela (dois presentes juntos = dois UFOs)
local ufoFila: { string } = {}
-- presentes que mudam o próximo da janela (drone) ou a saída de quem está nela (catapulta/foguete), em ordem
local dronePedidos: { string } = {}
local saidaPedidas: { { saida: string, quem: string } } = {}
local meteoro: (Model, string?) -> () -- definido mais abaixo; o presente de 50 chama antes
local function abduzir(rig: Model, quem: string)
	local raiz = rig.PrimaryPart
	if not raiz then return end
	Fx:FireAllClients("evento", { nome = "🛸 ABDUÇÃO!", texto = "@" .. filtrar(quem) .. " roubou a vez" })
	local base = raiz.Position
	local deitado = CFrame.Angles(0, 0, math.rad(90)) -- cilindro do Roblox deita no X; em pé vira disco
	local altura = 16
	local partes: { Instance } = {}
	local feixe: BasePart
	local por: (Vector3, number) -> ()
	local modelo = Modelos.clonar("UFO") -- disco do Blender; sem ele, o de peças simples
	local feixeModelo = modelo and modelo:FindFirstChild("Feixe") :: BasePart?
	if modelo and feixeModelo then
		feixe = feixeModelo
		modelo.Parent = workspace
		partes = { modelo }
		-- o feixe do modelo tem 16 de altura logo abaixo do prato: cabe na altura em que ele para
		por = function(centro: Vector3, ang: number)
			modelo:PivotTo(CFrame.new(centro) * CFrame.Angles(0, ang, 0))
		end
	else
		local prato = peca(Enum.PartType.Cylinder, Vector3.new(1.2, 12, 12), Color3.fromRGB(150, 155, 165), Enum.Material.Metal)
		local aro = peca(Enum.PartType.Cylinder, Vector3.new(0.5, 12.8, 12.8), Color3.fromRGB(80, 255, 120), Enum.Material.Neon)
		local cupula = peca(Enum.PartType.Ball, Vector3.new(6, 6, 6), Color3.fromRGB(120, 230, 255), Enum.Material.Glass, 0.3)
		feixe = peca(Enum.PartType.Cylinder, Vector3.new(altura + 3, 7, 7), Color3.fromRGB(80, 255, 120), Enum.Material.Neon, 1)
		partes = { prato, aro, cupula, feixe }
		por = function(centro: Vector3, ang: number)
			local cf = CFrame.new(centro) * CFrame.Angles(0, ang, 0)
			prato.CFrame = cf * deitado
			aro.CFrame = cf * CFrame.new(0, -0.4, 0) * deitado
			cupula.CFrame = cf * CFrame.new(0, 1, 0)
			feixe.CFrame = CFrame.new(centro - Vector3.new(0, (altura + 3) / 2, 0)) * deitado
		end
	end
	feixe.Transparency = 1
	local alto, parado = base + Vector3.new(0, 70, 0), base + Vector3.new(0, altura, 0)
	local function mover(de: Vector3, ate: Vector3, dur: number, cada: ((number) -> ())?)
		local t0 = os.clock()
		while true do
			local t = math.min((os.clock() - t0) / dur, 1)
			por(de:Lerp(ate, suave(t)), os.clock() * 4)
			if cada then cada(t) end
			if t >= 1 then break end
			task.wait()
		end
	end
	Fx:FireAllClients("ufo", { pos = base, dur = 4.2 }) -- câmera de baixo: disco, feixe e ele subindo
	mover(alto, parado, 1.2)
	feixe.Transparency = 0.55
	balao(rig, "ME SOLTAAA", 2)
	raiz.Anchored = true
	local pe = rig:GetPivot()
	mover(parado, parado, 1.8, function(t)
		if rig.Parent then rig:PivotTo(CFrame.new(pe.Position:Lerp(parado - Vector3.new(0, 2, 0), suave(t))) * CFrame.Angles(t * 6, t * 9, 0)) end
	end)
	rig:Destroy()
	feixe.Transparency = 1
	mover(parado, parado + Vector3.new(90, 50, -80), 0.8)
	for _, p in partes do p:Destroy() end
end

-- ROLO COMPRESSOR: passa pela trilha e arremessa a fila inteira; quem veio da live volta pra fila (na mesma ordem)
local rolando = false
local function roloCompressor(quem: string)
	if rolando then return end
	rolando = true
	Fx:FireAllClients("evento", { nome = "🚧 ROLO COMPRESSOR!", texto = "@" .. filtrar(quem) .. " passou o rolo na fila" })
	-- câmera do lado da trilha acompanhando o rolo: da janela ele passava escondido atrás do visitante
	local proxCam = 0
	Fx:FireAllClients("terremoto", {})
	-- modelo do Blender (rolo na frente, -Z, que é pra onde ele anda); sem ele, o de peças simples
	local modelo = Modelos.clonar("Rolo")
	local tambor = modelo and modelo:FindFirstChild("Rolo") :: BasePart?
	local rolo, cabine
	local relTambor, chao
	if modelo and tambor then
		chao = chaoEm(Vector3.new(0, 3, Config.MARCA.Z))
		relTambor = modelo:GetPivot():ToObjectSpace(tambor.CFrame)
		modelo.Parent = workspace
	else
		rolo = peca(Enum.PartType.Cylinder, Vector3.new(8, 5, 5), Color3.fromRGB(85, 85, 92), Enum.Material.Metal)
		cabine = peca(Enum.PartType.Block, Vector3.new(6, 4.5, 5), Color3.fromRGB(255, 190, 0), Enum.Material.SmoothPlastic)
	end
	local alvos = table.clone(fila) -- só quem estava na fila; quem nasce depois não é atropelado em loop
	local atingidos, voltam = {}, {}
	local z0, z1, dur = Config.MARCA.Z - 6, Config.SURGE_Z + 30, 3.2
	local t0 = os.clock()
	while true do
		local t = math.min((os.clock() - t0) / dur, 1)
		local z = z0 + (z1 - z0) * t
		if os.clock() >= proxCam then
			proxCam = os.clock() + 0.25
			Fx:FireAllClients("fixo", {
				cf = CFrame.lookAt(Vector3.new(8, 5, z + 9), Vector3.new(0, 2, z - 2)),
				fov = 70, dur = 3.6,
			})
		end
		if modelo and tambor then
			-- o tambor (z -2,4 no modelo) fica no z do atropelo e gira conforme anda (raio 2,5)
			local pivo = CFrame.new(0, chao, z + 2.4)
			modelo:PivotTo(pivo)
			local c = pivo * relTambor
			tambor.CFrame = CFrame.new(c.Position) * CFrame.Angles((z - z0) / 2.5, 0, 0) * c.Rotation
		else
			rolo.CFrame = CFrame.new(0, 2.5, z) * CFrame.Angles((z0 - z) / 2.5, 0, 0) -- gira conforme anda (raio 2,5)
			cabine.CFrame = CFrame.new(0, 5, z + 4.5)
		end
		for _, r in alvos do
			local raiz = r.PrimaryPart
			if not atingidos[r] and r.Parent and raiz and raiz.Position.Z + 3 >= z then
				atingidos[r] = true
				local i = table.find(fila, r)
				if i then table.remove(fila, i) end
				local e = entradas[r]
				entradas[r], laudos[r] = nil, nil
				if e then table.insert(voltam, e) end
				local placa = r:FindFirstChild("Plaquinha", true)
				if placa then placa.Enabled = false end
				arremessar(r)
			end
		end
		if t >= 1 then break end
		task.wait()
	end
	for i = #voltam, 1, -1 do Queue.devolver(voltam[i]) end
	if modelo then modelo:Destroy() end
	if rolo then rolo:Destroy() end
	if cabine then cabine:Destroy() end
	rolando = false
end

-- eventos da live (ou do simulador do Studio)
local curtidas, apagaoPorLikes = 0, false
local hype, caos = 0, 0 -- barra de HYPE (moedas) e quantos visitantes ainda vêm com evento garantido

-- o avatar de quem é esse @ do TikTok, se já está andando na trilha
local function rigDe(user: string): Model?
	for _, r in fila do
		local e = entradas[r]
		if e and e.tiktokUser == user then return r end
	end
	return nil
end

-- a fila inteira: "danca" ou "pula" (presente grande, MODO CAOS, FESTA)
local function filaFaz(acao: string)
	for _, r in fila do
		if not r.Parent then continue end
		if acao == "danca" then
			animar(r, sortear(Config.ANIM_DANCAS), 3)
		else
			local hum = r:FindFirstChildOfClass("Humanoid")
			if hum then hum.Jump = true end
		end
	end
end

-- mural na tela (cliente): @ passa pelo filtro antes
local function mural(user: string, resto: string)
	task.spawn(function()
		Fx:FireAllClients("mural", { texto = "@" .. filtrar(user) .. resto })
	end)
end

Bridge.iniciar(function(e)
	local user = e.tiktokUser or ""
	if e.type == "chat" then
		local pos = Queue.comentar(user, e.text or "")
		if pos then mural(user, " entrou na fila (#" .. (#fila + pos) .. ")") end
	elseif e.type == "gift" then
		local moedas = e.coins or 0
		Queue.presente(user, moedas)
		hype += moedas
		task.spawn(function()
			Fx:FireAllClients("presente", { quem = "@" .. filtrar(user), moedas = moedas, nome = e.giftName })
		end)
		-- quem mandou já está na trilha: dança o passinho e brilha
		local r = rigDe(user)
		if r then
			animar(r, Config.ANIM_APROVADO, 3)
			Fx:FireAllClients("brilho", { rig = r })
		end
		if moedas >= Config.PRESENTE_TERREMOTO then
			Fx:FireAllClients("terremoto", {})
			filaFaz("pula")
		end
		if moedas >= Config.PRESENTE_CHUVA then Fx:FireAllClients("chuva", { preco = moedas }) end
		-- degrau do presente: vale o maior que couber
		local nome = "@" .. filtrar(user)
		if moedas >= Config.PRESENTE_FOGUETE then
			table.insert(saidaPedidas, { saida = "foguete", quem = user })
			Fx:FireAllClients("evento", { nome = "🚀 FOGUETE PEDIDO!", texto = nome .. " vai mandar o da janela pra lua" })
		elseif moedas >= Config.PRESENTE_CATAPULTA then
			table.insert(saidaPedidas, { saida = "catapulta", quem = user })
			Fx:FireAllClients("evento", { nome = "CATAPULTA PEDIDA!", texto = nome .. " mandou catapultar o da janela" })
		elseif moedas >= Config.PRESENTE_ROLO then
			task.spawn(roloCompressor, user)
		elseif moedas >= Config.PRESENTE_METEORO then
			local alvo = fila[1]
			if alvo then task.spawn(meteoro, alvo, user) end
		elseif moedas >= Config.PRESENTE_UFO then
			table.insert(ufoFila, user)
		elseif moedas >= Config.PRESENTE_DRONE then
			table.insert(dronePedidos, user)
		end
	elseif e.type == "like" then
		local antes = curtidas
		curtidas += e.likeCount or 0
		if curtidas // Config.LIKES_APAGAO > antes // Config.LIKES_APAGAO then apagaoPorLikes = true end
	elseif e.type == "follow" then
		mural(user, " seguiu! ⭐")
	end
end)

-- medidores na tela (curtidas até o apagão, HYPE); manda sempre: quem entra no meio (anti-AFK) já recebe
task.spawn(function()
	while true do
		task.wait(0.5)
		hype = math.max(hype - Config.HYPE_CAI * 0.5, 0)
		if hype >= Config.HYPE_META then
			hype = 0
			caos = Config.CAOS_VISITANTES
			Fx:FireAllClients("evento", { nome = "🔥 MODO CAOS! 🔥", texto = "o hype estourou: evento em todo mundo" })
			Fx:FireAllClients("terremoto", {})
			filaFaz("danca")
		end
		Fx:FireAllClients("medidores", {
			curtidas = curtidas % Config.LIKES_APAGAO,
			metaCurtidas = Config.LIKES_APAGAO,
			hype = hype,
			metaHype = Config.HYPE_META,
			caos = caos,
		})
	end
end)

-- quem espera na fila não fica parado: de vez em quando alguém acena, aponta, ri ou dança
local ZOEIRA = { Config.ANIM_TCHAU, Config.ANIM_APONTAR, Config.ANIM_RIR, Config.ANIM_DANCAS[1] }
task.spawn(function()
	while true do
		task.wait(rng:NextNumber(Config.ZOEIRA_FILA[1], Config.ZOEIRA_FILA[2]))
		local r = fila[rng:NextInteger(1, math.max(#fila, 1))]
		local hum = r and r.Parent and r:FindFirstChildOfClass("Humanoid")
		if hum and hum.MoveDirection.Magnitude < 0.1 then
			animar(r, sortear(ZOEIRA), 2)
		end
	end
end)

-- quem comenta aparece logo na trilha, sem esperar o ciclo
task.spawn(function()
	while true do
		sincronizarFila()
		task.wait(0.5)
	end
end)

sincronizarFila()
task.wait(1)

-- eventos aleatórios do ciclo (Config.EVENTO_CHANCE); o cliente mostra a faixa e os efeitos
-- diretor de eventos: sorteio por peso (Config.EVENTOS_PESO), sem repetir nos últimos 3 visitantes
-- nem a mesma família (Config.FAMILIA) em seguida
local recentes: { string } = {}
local function sortearPeso(pesos: { [string]: number }, pode: (string) -> boolean): string?
	local total = 0
	for nome, peso in pesos do
		if pode(nome) then total += peso end
	end
	if total <= 0 then return nil end
	local r = rng:NextNumber() * total
	for nome, peso in pesos do
		if pode(nome) then
			r -= peso
			if r <= 0 then return nome end
		end
	end
	return nil
end

local function sortearEvento(): string?
	local emCaos = caos > 0
	if emCaos then caos -= 1 end
	if not emCaos and rng:NextNumber() >= Config.EVENTO_CHANCE then return nil end
	local ultimo = recentes[#recentes]
	local famUltimo = ultimo and Config.FAMILIA[ultimo]
	local e = sortearPeso(Config.EVENTOS_PESO, function(nome)
		return not table.find(recentes, nome) and not (famUltimo and Config.FAMILIA[nome] == famUltimo)
	end)
	if e then
		table.insert(recentes, e)
		if #recentes > 3 then table.remove(recentes, 1) end
	end
	return e
end

-- jeito de sair do reprovado: o mesmo jeito especial não sai duas vezes seguidas
local ultimaSaida = "voo"
local function sortearSaida(): string
	local s = sortearPeso(Config.SAIDAS, function(nome)
		return nome == "voo" or nome ~= ultimaSaida
	end) or "voo"
	ultimaSaida = s
	return s
end

-- distância do pivot até a base (o pivot do FBX pode não estar no pé do modelo)
local function baseDe(obj: PVInstance): number
	local bb, tam
	if obj:IsA("Model") then bb, tam = obj:GetBoundingBox() else bb, tam = (obj :: BasePart).CFrame, (obj :: BasePart).Size end
	return obj:GetPivot().Y - (bb.Y - tam.Y / 2)
end

-- BIGORNA: cai do céu na cabeça, o visitante vira panqueca (achata e alarga), fica um instante esmagado,
-- volta ao normal num pulo e sai voando. A câmera faz um plano médio de frente pra ver a queda inteira.
local function bigorna(rig: Model, copia: boolean?)
	local obj: PVInstance = Modelos.clonar("Bigorna")
		or peca(Enum.PartType.Block, Vector3.new(3, 2.2, 1.8), Color3.fromRGB(45, 45, 52), Enum.Material.Metal)
	local base = baseDe(obj)
	local giro = CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)
	local hrp = rig.PrimaryPart :: BasePart
	local function topoDoRig(): number
		local cf, sz = rig:GetBoundingBox()
		return cf.Y + sz.Y / 2
	end
	local function acima(altura: number): CFrame
		-- segue a cabeça durante a queda (o visitante ainda mexe com o emote)
		local p = hrp.Position
		return CFrame.new(p.X, topoDoRig() + base + altura, p.Z) * giro
	end
	obj:PivotTo(acima(14))
	obj.Parent = workspace
	if not copia then
		Fx:FireAllClients("foco", { rig = rig, dur = 2.6 })
		Fx:FireAllClients("evento", { nome = "BIGORNA!", texto = "direto do céu na cabeça" })
	end
	local t0 = os.clock()
	-- nasce perto e cai acelerando em 0,7 s pra dar tempo de ver
	while rig.Parent do
		local k = math.min((os.clock() - t0) / 0.7, 1)
		obj:PivotTo(acima(14 * (1 - k * k)))
		if k >= 1 then break end
		task.wait()
	end
	if not copia then Fx:FireAllClients("terremoto", {}) end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	local escalas = {}
	if rig.Parent and hum then
		-- panqueca: as escalas do R15 mudam o corpo na hora (a cabeça fica do mesmo tamanho, que é o engraçado)
		for nome, v in { BodyHeightScale = 0.3, BodyWidthScale = 1.6, BodyDepthScale = 1.6 } do
			local val = hum:FindFirstChild(nome) :: NumberValue?
			if val then
				escalas[val] = val.Value
				val.Value *= v
			end
		end
		task.wait() -- deixa o Humanoid reescalar antes de medir
		hrp.Anchored = true
		local _, sz = rig:GetBoundingBox()
		local cf = rig:GetBoundingBox()
		-- pés no chão: o corpo encolheu pro centro, desce até encostar
		local chao = chaoEm(hrp.Position)
		rig:PivotTo(rig:GetPivot() - Vector3.new(0, (cf.Y - sz.Y / 2) - chao, 0))
		obj:PivotTo(acima(0))
	end
	-- esmagado: a bigorna quica de leve em cima dele
	t0 = os.clock()
	while rig.Parent and os.clock() - t0 < 0.9 do
		local t = os.clock() - t0
		obj:PivotTo(acima(math.abs(math.sin(t * 9)) * 0.6 * math.max(1 - t / 0.9, 0)))
		task.wait()
	end
	-- volta ao normal num pulo (a bigorna sobe junto e cai pro lado) e sai voando
	for val, v in escalas do val.Value = v end
	if rig.Parent then
		task.wait()
		hrp.Anchored = false
		arremessar(rig, 1.2)
	end
	t0 = os.clock()
	local de = obj:GetPivot()
	while os.clock() - t0 < 0.6 do
		local t = os.clock() - t0
		obj:PivotTo(de * CFrame.new(t * 6, 4 * t - 14 * t * t, 0) * CFrame.Angles(0, 0, -t * 4))
		task.wait()
	end
	Debris:AddItem(obj, 1.5)
end

-- gira uma peça em volta de uma dobradiça no mundo (o pivot das peças do FBX vem girado, então usa o CFrame)
local function girarEm(peca: BasePart, cf0: CFrame, dobradica: Vector3, giro: CFrame)
	peca.CFrame = CFrame.new(dobradica) * giro * CFrame.new(-dobradica) * cf0
end

-- ALÇAPÃO: surge no chão embaixo dele, as tampas abrem pra dentro e ele despenca. Um fundo preto dentro da
-- moldura faz o buraco (o chão do mapa não muda) e o chão esconde ele caindo.
local function alcapao(rig: Model, copia: boolean?)
	local hrp = rig.PrimaryPart :: BasePart
	local obj = Modelos.clonar("Alcapao")
	local y = chaoEm(hrp.Position) + 0.06
	local centro = CFrame.new(hrp.Position.X, y, hrp.Position.Z) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0)
	local tampas = {}
	local fundo = peca(Enum.PartType.Block, Vector3.new(6.2, 0.05, 6.2), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
	fundo.CFrame = centro * CFrame.new(0, -0.02, 0)
	fundo.Transparency = 1
	if obj then
		obj:PivotTo(centro)
		local buraco = obj:FindFirstChild("Buraco") :: BasePart?
		if buraco then buraco.Transparency = 1 end -- fica embaixo da terra; o fundo preto faz o papel
		for nome, lado in { TampaDir = -1, TampaEsq = 1 } do
			local t = obj:FindFirstChild(nome) :: BasePart?
			if t then table.insert(tampas, { t, t.CFrame, (centro * CFrame.new(3 * lado, 0, 0)).Position, lado }) end
		end
		obj.Parent = workspace
	end
	fundo.Parent = workspace
	if not copia then
		Fx:FireAllClients("foco", { rig = rig, dur = 2 })
		Fx:FireAllClients("evento", { nome = "ALÇAPÃO!", texto = "cuidado onde pisa" })
	end
	balao(rig, "ué, que barulho é esse?", 1.5)
	task.wait(0.5)
	-- abre as tampas pra baixo (cada uma gira na borda de fora)
	fundo.Transparency = 0
	local eixo = centro.Rotation
	local t0 = os.clock()
	while os.clock() - t0 < 0.22 do
		local k = (os.clock() - t0) / 0.22
		for _, tp in tampas do
			girarEm(tp[1] :: BasePart, tp[2] :: CFrame, tp[3] :: Vector3, eixo * CFrame.Angles(0, 0, -(tp[4] :: number) * k * math.rad(100)) * eixo:Inverse())
		end
		task.wait()
	end
	for _, tp in tampas do
		girarEm(tp[1] :: BasePart, tp[2] :: CFrame, tp[3] :: Vector3, eixo * CFrame.Angles(0, 0, -(tp[4] :: number) * math.rad(100)) * eixo:Inverse())
	end
	-- um instante parado no ar (desenho animado), olha pra baixo e despenca
	if rig.Parent then
		hrp.Anchored = true
		animar(rig, Config.ANIM_RIR, 1)
		task.wait(0.35)
		local de = rig:GetPivot()
		t0 = os.clock()
		while rig.Parent and os.clock() - t0 < 0.55 do
			local t = os.clock() - t0
			rig:PivotTo(de - Vector3.new(0, 26 * t * t + 2 * t, 0))
			task.wait()
		end
		rig:Destroy()
	end
	if not copia then Fx:FireAllClients("terremoto", {}) end
	task.wait(0.4)
	-- fecha e some
	for _, tp in tampas do (tp[1] :: BasePart).CFrame = tp[2] :: CFrame end
	fundo:Destroy()
	if obj then Debris:AddItem(obj, 0.8) end
end

-- CATAPULTA: surge atrás dele, ele vai parar na concha, o braço gira e lança ele pro quintal
local function catapulta(rig: Model, copia: boolean?, quem: string?)
	local hrp = rig.PrimaryPart :: BasePart
	local obj = Modelos.clonar("Catapulta")
	local p = hrp.Position
	local chao = chaoEm(p)
	-- virada 180°: a concha (fica no -Z do modelo) aponta pro visitante e o braço joga pro quintal (-Z)
	local base = CFrame.new(p.X, chao, p.Z - 4.2) * CFrame.Angles(0, math.pi, 0)
	local braco: BasePart? = obj and obj:FindFirstChild("Braco") :: BasePart?
	if not obj or not braco then
		arremessar(rig) -- sem o modelo: sai voando do jeito de sempre
		return
	end
	obj:PivotTo(base * CFrame.new(0, -6, 0))
	obj.Parent = workspace
	if not copia then
		Fx:FireAllClients("foco", { rig = rig, dur = 2.6 })
		Fx:FireAllClients("evento", { nome = "CATAPULTA!", texto = quem and ("@" .. filtrar(quem) .. " mandou catapultar!") or "voo só de ida pro quintal" })
	end
	-- sobe do chão atrás dele
	local t0 = os.clock()
	while os.clock() - t0 < 0.35 do
		obj:PivotTo(base * CFrame.new(0, -6 * (1 - suave((os.clock() - t0) / 0.35)), 0))
		task.wait()
	end
	obj:PivotTo(base)
	-- ele pula pra concha (ponta do braço) e fica preso no braço até soltar
	local cf0 = braco.CFrame
	local dobradica = (base * CFrame.new(0, 3, 1.5)).Position
	local concha = base * CFrame.new(0, 3.6, -4)
	local rel
	if rig.Parent then
		hrp.Anchored = true
		local de = rig:GetPivot()
		local ate = CFrame.new(concha.Position + Vector3.new(0, 3.2 * rig:GetScale(), 0)) * de.Rotation
		t0 = os.clock()
		while os.clock() - t0 < 0.3 do
			local k = (os.clock() - t0) / 0.3
			rig:PivotTo(de:Lerp(ate, k) + Vector3.new(0, math.sin(k * math.pi) * 2.5, 0))
			task.wait()
		end
		rig:PivotTo(ate)
		rel = cf0:ToObjectSpace(ate)
		balao(rig, "NÃO NÃO NÃO", 1.2)
		animar(rig, Config.ANIM_RIR, 1.2)
	end
	-- tensão: o braço desce um pouquinho e treme
	local eixo = base.Rotation
	local function bracoEm(ang: number)
		girarEm(braco, cf0, dobradica, eixo * CFrame.Angles(ang, 0, 0) * eixo:Inverse())
		if rel and rig.Parent then rig:PivotTo(braco.CFrame * rel) end
	end
	t0 = os.clock()
	while os.clock() - t0 < 0.6 do
		local t = os.clock() - t0
		bracoEm(-0.12 * (t / 0.6) + math.sin(t * 60) * 0.02)
		task.wait()
	end
	-- dispara: gira até 110° em 0,22 s e solta ele lá em cima
	t0 = os.clock()
	while os.clock() - t0 < 0.22 do
		local k = (os.clock() - t0) / 0.22
		bracoEm(-0.12 + k * k * math.rad(122))
		task.wait()
	end
	bracoEm(math.rad(110))
	if not copia then Fx:FireAllClients("terremoto", {}) end
	if rig.Parent then
		hrp.Anchored = false
		arremessar(rig)
		-- por cima da catapulta, pra trás e bem alto
		hrp.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-8, 8), 110, -85)
	end
	-- braço volta e a catapulta afunda de novo
	task.wait(0.6)
	t0 = os.clock()
	while os.clock() - t0 < 0.4 do
		local k = (os.clock() - t0) / 0.4
		obj:PivotTo(base * CFrame.new(0, -6 * suave(k), 0))
		task.wait()
	end
	obj:Destroy()
end

-- FOGUETE: o foguete surge atrás do visitante, ele é puxado pra cima e amarrado pelas Cordas (costas no Corpo,
-- de frente pra câmera), se debate enquanto o pavio queima e sobe girando até explodir.
-- Sem rig (turbo com aprovado), o foguete sobe vazio. O gêmeo ganha o foguete dele.
-- Medidas do FBX com o pivot na origem: Cordas em y 3.57 e do lado -Z; raio do Corpo ali = 1.3.
local CORDAS_Y, RAIO_CORPO = 3.57, 1.3
local VIRA = CFrame.Angles(0, math.pi, 0) -- o lado das Cordas (-Z do modelo) fica virado pra câmera (+Z)
local function foguete(rig: Model?, gemeo: Model?, copia: boolean?)
	if gemeo and gemeo.Parent then task.spawn(foguete, gemeo, nil, true) end -- a cópia não mexe na câmera nem repete a faixa
	local obj: PVInstance = Modelos.clonar("Foguete")
		or peca(Enum.PartType.Cylinder, Vector3.new(10, 2.4, 2.4), Color3.fromRGB(220, 40, 40), Enum.Material.SmoothPlastic)
	if obj:IsA("BasePart") then obj.CFrame = CFrame.Angles(0, 0, math.rad(90)) end -- cilindro em pé
	local chama = obj:FindFirstChild("Chama", true) :: BasePart?
	local transpChama = chama and chama.Transparency or 0
	if chama then chama.Transparency = 1 end
	local giroBase = obj:GetPivot().Rotation * VIRA

	local preso = rig and rig.Parent and rig.PrimaryPart and rig or nil
	local s = preso and preso:GetScale() or 1
	-- onde o visitante fica preso, no espaço do foguete: HumanoidRootPart 0.25 abaixo do peito, costas no Corpo
	local amarra = CFrame.new(0, CORDAS_Y - 0.25 * s, -(RAIO_CORPO + 0.5 * s)) -- olhando pra fora do foguete
	local chao, alvoXZ
	if preso then
		local cf, sz = preso:GetBoundingBox()
		chao = cf.Y - sz.Y / 2
		alvoXZ = preso.PrimaryPart.Position
	else
		alvoXZ = Config.MARCA + Vector3.new(-6, 0, -3)
		chao = chaoEm(alvoXZ) -- vazio: sobe do lado, sem atravessar o aprovado que dança
	end
	-- eixo do foguete atrás do visitante (o visitante olha pra +Z)
	local inicio = Vector3.new(alvoXZ.X, chao + baseDe(obj), alvoXZ.Z - (RAIO_CORPO + 0.5 * s))
	local base0 = inicio.Y - chao
	local function cfFoguete(extra: Vector3?, escala: number?): CFrame
		-- escalando em volta do pivot (meio do foguete): desce junto pra base ficar no chão
		local y = (escala or 1) - 1
		return CFrame.new(inicio + Vector3.new(0, base0 * y, 0) + (extra or Vector3.zero)) * giroBase
	end

	-- surge do chão num pulo (escala 0.2 -> 1)
	local ehModelo = obj:IsA("Model")
	if ehModelo then (obj :: Model):ScaleTo(0.2) end
	obj:PivotTo(cfFoguete(nil, ehModelo and 0.2 or 1))
	obj.Parent = workspace
	if preso and not copia then Fx:FireAllClients("foguete", { rig = preso }) end -- câmera de grua acompanha o amarrado e a subida
	if not copia then Fx:FireAllClients("evento", { nome = "🚀 FOGUETE!", texto = preso and "passagem só de ida pra lua" or "ufa... subiu vazio" }) end
	local t0 = os.clock()
	while ehModelo do
		local k = math.min((os.clock() - t0) / 0.3, 1)
		local e = 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2 -- easeOutBack: passa um pouco e volta
		local esc = math.max(0.2 + 0.8 * e, 0.05)
		;(obj :: Model):ScaleTo(esc)
		obj:PivotTo(cfFoguete(nil, esc))
		if k >= 1 then break end
		task.wait()
	end

	-- puxado pra cima e amarrado: só o HumanoidRootPart fica ancorado, os membros continuam animando
	local trilha: AnimationTrack? = nil
	if preso then
		local hrp = preso.PrimaryPart :: BasePart
		hrp.Anchored = true
		hrp.AssemblyLinearVelocity = Vector3.zero
		local de = preso:GetPivot()
		t0 = os.clock()
		while preso.Parent do
			local k = math.min((os.clock() - t0) / 0.25, 1)
			preso:PivotTo(de:Lerp(obj:GetPivot() * amarra, 1 - (1 - k) ^ 3))
			if k >= 1 then break end
			task.wait()
		end
		-- braços pro alto em loop: pânico
		local hum = preso:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local a = Instance.new("Animation")
			a.AnimationId = Config.ANIM_COMEMORAR
			local ok, tr = pcall(animator.LoadAnimation, animator, a)
			if ok then
				tr.Priority = Enum.AnimationPriority.Action4
				tr.Looped = true
				tr:Play(0.1, 1, 1.8)
				trilha = tr
			end
		end
	end
	local function segue()
		if preso and preso.Parent then preso:PivotTo(obj:GetPivot() * amarra) end
	end

	-- pavio: tudo treme antes de acender
	t0 = os.clock()
	while os.clock() - t0 < 0.9 do
		local f = 0.04 + 0.12 * (os.clock() - t0)
		obj:PivotTo(cfFoguete(Vector3.new(rng:NextNumber(-f, f), 0, rng:NextNumber(-f, f))))
		segue()
		task.wait()
	end
	if chama then chama.Transparency = transpChama end
	if not copia then Fx:FireAllClients("terremoto", {}) end
	t0 = os.clock()
	while true do
		local t = os.clock() - t0
		if t > 2.6 then break end
		local cfAgora = CFrame.new(inicio + Vector3.new(0, 6 * t + 22 * t * t, 0)) * CFrame.Angles(0, t * t * 9, 0) * giroBase
		obj:PivotTo(cfAgora)
		segue()
		task.wait()
	end
	if trilha then trilha:Stop() end
	local boom = Instance.new("Explosion")
	boom.Position = obj:GetPivot().Position
	boom.BlastPressure = 0
	boom.DestroyJointRadiusPercent = 0
	boom.Parent = workspace
	obj:Destroy()
	if preso then preso:Destroy() end
end

-- FURA-FILA: um andarilho passa correndo pela fila e é arremessado antes de chegar na janela
local function furaFila()
	Fx:FireAllClients("evento", { nome = "FURA-FILA!", texto = "volta pro fim da fila", voz = "furafila" })
	local f = novoVisitante(nil, Vector3.new(-5, 3, Config.MARCA.Z - 45))
	local placa = f:FindFirstChild("Plaquinha", true)
	if placa then placa.Enabled = false end
	andar(f, Config.MARCA + Vector3.new(-5, 0, -3))
	if f.Parent then arremessar(f) end
	task.delay(Config.SUMIR_DEPOIS + 5, function() laudos[f], entradas[f] = nil, nil end)
end

-- GIGANTE / TAMANHO DE BOLSO: cresce ou encolhe na frente da janela (os pés ficam no chão)
local function mudarTamanho(rig: Model, alvo: number)
	local antes = 1
	for i = 1, 12 do
		if not rig.Parent then return end
		local s = 1 + (alvo - 1) * i / 12
		rig:ScaleTo(s)
		rig:PivotTo(rig:GetPivot() + Vector3.new(0, (s - antes) * 3, 0)) -- quadril fica ~3 studs acima do chão
		antes = s
		task.wait(0.04)
	end
end

-- CHOVEU BOLA: bolas coloridas caem quicando em cima do visitante (somem sozinhas)
local function chuvaDeBolas(rig: Model)
	local base = rig.PrimaryPart and rig.PrimaryPart.Position or Config.MARCA
	for _ = 1, Config.BOLAS do
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		b.Size = Vector3.one * rng:NextNumber(0.8, 1.6)
		b.Color = Color3.fromHSV(rng:NextNumber(), 0.8, 1)
		b.Material = Enum.Material.SmoothPlastic
		b.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.3, 0.8)
		b.Position = base + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(14, 22), rng:NextNumber(-3, 3))
		b.Parent = workspace
		Debris:AddItem(b, 5)
		task.wait(0.06)
	end
end

-- GAIOLA: cai do céu em volta dele quando chega na janela; devolve a função que suspende e tira a gaiola
local function gaiola(rig: Model): () -> ()
	local obj = Modelos.clonar("Gaiola")
	local hrp = rig.PrimaryPart :: BasePart
	if not obj or not hrp then return function() end end
	local s = rig:GetScale()
	obj:ScaleTo(math.max(s, 0.6))
	local p = hrp.Position
	local pousada = CFrame.new(p.X, chaoEm(p), p.Z) * CFrame.Angles(0, math.pi, 0) -- placa de frente pra câmera
	obj:PivotTo(pousada + Vector3.new(0, 30, 0))
	obj.Parent = workspace
	Fx:FireAllClients("evento", { nome = "PRESO NA GAIOLA!", texto = "suspeito demais pra andar solto" })
	local t0 = os.clock()
	while os.clock() - t0 < 0.45 do
		local k = (os.clock() - t0) / 0.45
		obj:PivotTo(pousada + Vector3.new(0, 30 * (1 - k * k), 0))
		task.wait()
	end
	obj:PivotTo(pousada)
	Fx:FireAllClients("terremoto", {})
	-- quica de leve no chão
	t0 = os.clock()
	while os.clock() - t0 < 0.3 do
		obj:PivotTo(pousada + Vector3.new(0, math.sin((os.clock() - t0) / 0.3 * math.pi) * 0.6, 0))
		task.wait()
	end
	obj:PivotTo(pousada)
	balao(rig, "ME TIRA DAQUI", 1.6)
	return function()
		task.spawn(function()
			local de = obj:GetPivot()
			local t1 = os.clock()
			while os.clock() - t1 < 0.5 do
				local k = (os.clock() - t1) / 0.5
				obj:PivotTo(de + Vector3.new(0, 40 * k * k, 0))
				task.wait()
			end
			obj:Destroy()
		end)
	end
end

-- METEORO: risca o céu, cai do lado dele, abre cratera com brasa, terremoto e ele pula de susto
function meteoro(rig: Model, quem: string?)
	local obj = Modelos.clonar("Meteoro")
	local hrp = rig.PrimaryPart :: BasePart
	if not obj or not hrp then return end
	local lado = -1 -- lado esquerdo da tela: no direito a grade de itens tampava a cratera
	-- atrás e um pouco do lado: a tela 9:16 é estreita, mais pro lado ficava fora do quadro
	local p = hrp.Position + Vector3.new(lado * 3.5, 0, -8)
	local centro = CFrame.new(p.X, chaoEm(p) + 0.1, p.Z)
	obj:ScaleTo(0.6) -- cratera de 14 cobria a trilha inteira
	obj:PivotTo(centro)
	-- a pedra (com rastro e lava) desce na diagonal; a cratera só aparece no impacto
	local pedra, cratera = {}, {}
	for _, peca in obj:GetChildren() do
		if peca:IsA("BasePart") then
			if peca.Name == "Cratera" or peca.Name == "CrateraBrasa" then
				cratera[peca] = peca.Transparency
				peca.Transparency = 1
			else
				pedra[peca] = peca.CFrame
			end
		end
	end
	-- quase na vertical: o rastro do modelo é reto pra cima
	local de = Vector3.new(-lado * 8, 70, -10)
	local ate = Vector3.new(0, -5.1, 0) -- a pedra fica a ~5,4 do chão no modelo (escala 0,6): afunda até encostar
	obj.Parent = workspace
	Fx:FireAllClients("evento", { nome = "☄️ METEORO!", texto = quem and ("@" .. filtrar(quem) .. " jogou um meteoro") or "passou raspando" })
	if quem then
		filaFaz("pula") -- presente: a fila inteira pula de susto
		-- fora do ciclo o alvo está na fila, longe da janela: câmera do lado mostrando a queda
		Fx:FireAllClients("fixo", {
			cf = CFrame.lookAt(centro.Position + Vector3.new(9, 6, 9), centro.Position + Vector3.new(0, 2, 0)),
			fov = 70, dur = 2.8,
		})
	end
	local t0 = os.clock()
	while os.clock() - t0 < 0.7 do
		local k = (os.clock() - t0) / 0.7
		local off = de:Lerp(ate, k * k)
		for peca, cf0 in pedra do peca.CFrame = cf0 + off end
		task.wait()
	end
	-- impacto
	for peca, cf0 in pedra do
		peca.CFrame = cf0 + ate
		if peca.Name == "Rastro" then peca.Transparency = 1 end
	end
	for peca, tr in cratera do peca.Transparency = tr end
	Fx:FireAllClients("terremoto", {})
	local fogo = Instance.new("Explosion")
	fogo.Position = centro.Position
	fogo.BlastPressure = 0
	fogo.DestroyJointRadiusPercent = 0
	fogo.BlastRadius = 0
	fogo.Parent = workspace
	-- pulo de susto (ancorado pra não sair andando) e encara a cratera
	if rig.Parent then
		balao(rig, "QUASE MORRI", 1.5)
		hrp.Anchored = true
		local pe = rig:GetPivot()
		t0 = os.clock()
		while rig.Parent and os.clock() - t0 < 0.45 do
			local k = (os.clock() - t0) / 0.45
			rig:PivotTo(pe + Vector3.new(0, math.sin(k * math.pi) * 2.5, 0))
			task.wait()
		end
		if rig.Parent then
			rig:PivotTo(pe)
			hrp.Anchored = false
		end
	end
	-- a brasa vai apagando e tudo some
	task.wait(2.5)
	for _ = 1, 10 do
		for _, peca in obj:GetChildren() do
			if peca:IsA("BasePart") and peca.Transparency < 1 then peca.Transparency = math.min(peca.Transparency + 0.1, 1) end
		end
		task.wait(0.05)
	end
	obj:Destroy()
end

-- DRONE: desce do lado da cabeça dele, liga o feixe de scan e varre durante a inspeção, depois vai embora
local function drone(rig: Model, dur: number, quem: string?)
	local obj = Modelos.clonar("Drone")
	local hrp = rig.PrimaryPart :: BasePart
	if not obj or not hrp then return end
	local feixe = obj:FindFirstChild("Feixe") :: BasePart?
	if feixe then feixe.Transparency = 1 end
	local helices = {}
	for _, peca in obj:GetChildren() do
		if peca:IsA("BasePart") and peca.Name:sub(1, 6) == "Helice" then helices[peca] = obj:GetPivot():ToObjectSpace(peca.CFrame) end
	end
	local s = rig:GetScale()
	local function cabeca(): Vector3
		local cf, sz = rig:GetBoundingBox()
		return cf.Position + Vector3.new(0, sz.Y / 2 - 0.8 * s, 0)
	end
	local lado = rng:NextNumber() < 0.5 and -1 or 1
	-- do lado e um pouco atrás da cabeça: na frente ficava colado na câmera e saía do quadro
	obj:ScaleTo(0.6)
	local parado = cabeca() + Vector3.new(lado * 2.3 * s, 1.6 * s, -1.2 * s)
	local function por(pos: Vector3, mira: Vector3, giro: number)
		-- inclina só um pouco: o feixe do modelo já sai pra baixo (olhando direto ele ficava quase em pé)
		local cf = CFrame.lookAt(pos, Vector3.new(mira.X, pos.Y - (pos.Y - mira.Y) * 0.35, mira.Z))
		obj:PivotTo(cf)
		for peca, rel in helices do
			-- hélice gira no próprio centro, no eixo de cima do drone
			local c = cf * rel
			peca.CFrame = CFrame.new(c.Position) * cf.Rotation * CFrame.Angles(0, giro, 0) * cf.Rotation:Inverse() * c.Rotation
		end
	end
	obj.Parent = workspace
	Fx:FireAllClients("evento", { nome = "🚁 DRONE DE SEGURANÇA", texto = quem and ("@" .. filtrar(quem) .. " mandou escanear") or "escaneando de pertinho" })
	local t0 = os.clock()
	-- chega de cima
	while os.clock() - t0 < 0.6 do
		local k = suave((os.clock() - t0) / 0.6)
		por(parado + Vector3.new(0, 25 * (1 - k), 0), cabeca(), os.clock() * 40)
		task.wait()
	end
	-- varre da cabeça aos pés
	if feixe then feixe.Transparency = 0.55 end
	t0 = os.clock()
	while rig.Parent and os.clock() - t0 < dur do
		local t = os.clock() - t0
		local alvo = cabeca() - Vector3.new(0, (math.sin(t * 3) * 0.5 + 0.5) * 3.5 * s, 0)
		por(parado + Vector3.new(0, math.sin(t * 5) * 0.15, 0), alvo, os.clock() * 40)
		task.wait()
	end
	if feixe then feixe.Transparency = 1 end
	-- vai embora pro alto
	local de = obj:GetPivot().Position
	t0 = os.clock()
	while os.clock() - t0 < 0.6 do
		local k = (os.clock() - t0) / 0.6
		por(de + Vector3.new(lado * 10 * k, 30 * k * k, -10 * k), de + Vector3.new(lado * 20, 10, -20), os.clock() * 40)
		task.wait()
	end
	obj:Destroy()
end

-- CADÊ O VISITANTE?: some por um instante e volta
local function sumir(rig: Model, dur: number)
	local antes = {}
	for _, p in rig:GetDescendants() do
		if (p:IsA("BasePart") or p:IsA("Decal")) and p.Transparency < 1 then
			antes[p] = p.Transparency
			p.Transparency = 1
		end
	end
	task.wait(dur)
	for p, t in antes do
		if p.Parent then p.Transparency = t end
	end
end

-- andarilho desiste e volta pro fundo (tem gente da live esperando)
local function dispensar(rig: Model)
	laudos[rig] = nil
	local placa = rig:FindFirstChild("Plaquinha", true)
	if placa then placa.Enabled = false end
	task.spawn(function()
		andar(rig, Vector3.new(0, 3, Config.SURGE_Z))
		rig:Destroy()
	end)
end

while true do
	-- andarilho nunca passa na frente de humano: se tem alguém da live a caminho, ele espera a vez
	if fila[1] and not entradas[fila[1]] and humanoEsperando() then
		task.spawn(sincronizarFila)
		task.wait(0.3)
		continue
	end
	local rig = table.remove(fila, 1)
	avancarFila()
	task.spawn(sincronizarFila)
	if not rig then task.wait(0.3) end

	if rig and rig.Parent and rig.PrimaryPart then
		local moedas = (entradas[rig] and entradas[rig].moedas) or 0
		local evento = sortearEvento()
		if evento then print("evento:", evento) end -- pra conferir no Output se o diretor está sorteando
		if moedas >= Config.PRESENTE_MALUCA then evento = "maluca" end -- presente: a roleta dele endoida
		if apagaoPorLikes then evento, apagaoPorLikes = "apagao", false end
		local droneDe = table.remove(dronePedidos, 1)
		if droneDe and evento == "drone" then evento = nil end -- não sobe dois drones
		local saidaForcada = table.remove(saidaPedidas, 1)
		Fx:FireAllClients("chegada", { rig = rig })
		andar(rig, Config.MARCA)
		if not entradas[rig] and humanoEsperando() then
			dispensar(rig) -- alguém comentou enquanto o andarilho andava até a janela
			continue
		end

		virarPara(rig, Vector3.new(0, 3, 10)) -- de frente pra janela (câmera)
		local soltarGaiola: (() -> ())? = nil
		if evento == "gigante" then
			Fx:FireAllClients("evento", { nome = "VISITANTE GIGANTE!", texto = "humano desse tamanho? sei não" })
			mudarTamanho(rig, Config.ESCALA_GIGANTE)
		elseif evento == "mini" then
			Fx:FireAllClients("evento", { nome = "TAMANHO DE BOLSO!", texto = "alguém encolheu o visitante" })
			mudarTamanho(rig, Config.ESCALA_MINI)
		end
		-- GÊMEO SUSPEITO: uma cópia aparece do lado e tem o mesmo destino
		local gemeo: Model? = nil
		if evento == "gemeo" then
			Fx:FireAllClients("evento", { nome = "GÊMEO SUSPEITO!", texto = "dois iguais? humano não faz isso" })
			local g = rig:Clone()
			local pl = g:FindFirstChild("Plaquinha", true)
			if pl then pl:Destroy() end
			g:PivotTo(rig:GetPivot() * CFrame.new(2.6, 0, 0))
			g.Parent = pasta
			g.PrimaryPart:SetNetworkOwner(nil)
			gemeo = g
		end
		if evento == "gaiola" then soltarGaiola = gaiola(rig) end
		if evento == "pergunta" then
			-- PERGUNTA DE SEGURANÇA: a faixa pergunta, o visitante responde besteira
			local q = sortear(Config.PERGUNTAS)
			Fx:FireAllClients("evento", { nome = "PERGUNTA DE SEGURANÇA", texto = q.p, voz = "pergunta" })
			task.wait(1.2)
			balao(rig, sortear(q.r), Config.TEMPO_SCAN + 1.6)
		else
			balao(rig, sortear(Config.FALAS_CHEGADA), Config.TEMPO_SCAN + 1.6)
		end
		-- chega fazendo uma pose/emote aleatório pra câmera (o gêmeo imita)
		local pose = sortear(Config.ANIM_CHEGADA)
		animar(rig, pose, Config.TEMPO_SCAN + 1)
		if gemeo then animar(gemeo, pose, Config.TEMPO_SCAN + 1) end

		-- na janela o nome já está na ficha do HUD: some a plaquinha
		local placa = rig:FindFirstChild("Plaquinha", true)
		if placa then placa.Enabled = false end

		-- holograma azul na plataforma enquanto o laudo termina de chegar
		Fx:FireAllClients("scan", { rig = rig })
		if evento == "drone" or droneDe then task.spawn(drone, rig, Config.TEMPO_SCAN + Config.TEMPO_INSPECAO, droneDe) end
		local espera = os.clock() + math.max(Config.TEMPO_SCAN, 2)
		task.wait(Config.TEMPO_SCAN)
		while not laudos[rig] and os.clock() < espera do task.wait(0.1) end
		local laudo = laudos[rig] or Evaluator.avaliar(nil)
		laudos[rig] = nil
		local aprovado = laudo.aprovado
		-- presente pesa no julgamento (tabelinha): +chance a partir de BONUS, garantido a partir de GARANTIDO
		if moedas >= Config.PRESENTE_GARANTIDO then
			aprovado = true
		elseif moedas >= Config.PRESENTE_BONUS then
			laudo.chance = math.min(laudo.chance + Config.BONUS_CHANCE, 0.98)
			aprovado = rng:NextNumber() < laudo.chance
		end

		Fx:FireAllClients("laudo", laudo)
		if evento == "furafila" then task.spawn(furaFila) end
		if evento == "festa" then
			-- FESTA NA FILA: luz de balada e todo mundo dança junto
			Fx:FireAllClients("evento", { nome = "FESTA NA FILA!", texto = "solta o som, porteiro" })
			Fx:FireAllClients("festa", { dur = Config.TEMPO_INSPECAO + 1 })
			filaFaz("danca")
		elseif evento == "invisivel" then
			Fx:FireAllClients("evento", { nome = "CADÊ O VISITANTE?", texto = "sumiu na frente da câmera" })
			task.spawn(sumir, rig, 1.6)
		elseif evento == "bolas" then
			Fx:FireAllClients("evento", { nome = "CHOVEU BOLA!", texto = "quem jogou isso?" })
			task.spawn(chuvaDeBolas, rig)
		elseif evento == "meteoro" then
			task.spawn(function()
				task.wait(0.8) -- deixa a grade de itens aparecer antes
				meteoro(rig)
			end)
		end
		-- enquanto é inspecionado: olha em volta (mais comum), acena, aponta ou ri de nervoso
		-- na festa ele dança junto com a fila (antes ficava parado olhando enquanto todo mundo dançava)
		local inspecao = evento == "festa" and sortear(Config.ANIM_DANCAS)
			or sortear({ Config.ANIM_OLHAR, Config.ANIM_OLHAR, Config.ANIM_TCHAU, Config.ANIM_APONTAR, Config.ANIM_RIR })
		animar(rig, inspecao, Config.TEMPO_INSPECAO)
		if gemeo then animar(gemeo, inspecao, Config.TEMPO_INSPECAO) end
		task.wait(Config.TEMPO_INSPECAO)

		-- roleta: zona HUMANO = [0, chance]; o ponteiro para no resultado já decidido
		local c = laudo.chance
		if evento == "turbo" then
			Fx:FireAllClients("evento", { nome = "LANÇAMENTO TURBO!", texto = "se reprovar, vai de foguete pra lua" })
		end
		local alvo
		local quase = rng:NextNumber() < Config.CHANCE_QUASE
		if aprovado then
			alvo = quase and c - 0.015 or c * rng:NextNumber(0.1, 0.85)
		else
			alvo = quase and c + 0.015 or c + (1 - c) * rng:NextNumber(0.15, 0.9)
		end
		local maluca = evento == "maluca"
		if maluca then Fx:FireAllClients("evento", { nome = "ROLETA MALUCA!", texto = "segura que ela endoidou", voz = "maluca" }) end
		Fx:FireAllClients("roleta", { chance = c, alvo = math.clamp(alvo, 0.01, 0.99), quase = quase, maluca = maluca })
		task.wait(Config.TEMPO_ROLETA + (maluca and Config.EXTRA_MALUCA or 0))
		if evento == "apagao" then
			-- APAGÃO: a luz cai bem na hora do resultado
			Fx:FireAllClients("evento", { nome = "APAGÃO!", texto = "", apagao = Config.TEMPO_APAGAO, voz = "apagao" })
			task.wait(Config.TEMPO_APAGAO)
		end

		local iUfo = nil
		for i, u in ufoFila do
			if not (entradas[rig] and entradas[rig].tiktokUser == u) then iUfo = i break end
		end
		if iUfo then
			-- presente de UFO: bem na hora do veredito, quem está na janela é abduzido e perde a vez
			-- (quem mandou já furou a fila com o presente; se for ele na janela, o UFO espera o próximo)
			local quem = table.remove(ufoFila, iUfo) :: string
			local entrada = entradas[rig]
			entradas[rig] = nil
			if entrada then Queue.saiu(entrada.tiktokUser) end
			if soltarGaiola then soltarGaiola() end
			Fx:FireAllClients("scan", {}) -- esconde a roleta e o HUD do julgamento (a câmera de baixo vem no abduzir)
			abduzir(rig, quem)
			task.wait(1)
			continue
		end

		if soltarGaiola then soltarGaiola() end
		local ouro = aprovado and ((laudo.preco >= Config.OURO_MIN and rng:NextNumber() < Config.OURO_CHANCE) or moedas >= Config.PRESENTE_OURO)
		Fx:FireAllClients("veredito", { aprovado = aprovado, ouro = ouro, rig = rig, preco = laudo.preco })
		local entrada = entradas[rig]
		entradas[rig] = nil
		if entrada then Queue.saiu(entrada.tiktokUser) end
		print(aprovado and "HUMANO" or "VISITANTE", laudo.roblox, laudo.preco, laudo.classe, math.floor(c * 100) .. "%")

		if saidaForcada then
			-- presente de catapulta/foguete: sai assim mesmo aprovado (quem mandou manda)
			print("saida pedida:", saidaForcada.saida)
			balao(rig, aprovado and "MAS EU PASSEI!!" or "NÃÃÃO", 2)
			task.wait(Config.FREEZE + 0.4)
			if saidaForcada.saida == "foguete" then
				foguete(rig, gemeo)
			else
				if gemeo then task.spawn(catapulta, gemeo, true) end
				catapulta(rig, false, saidaForcada.quem)
			end
		elseif aprovado then
			if evento == "turbo" then task.spawn(foguete, nil, nil) end
			balao(rig, sortear(Config.FALAS_APROVADO), Config.TEMPO_VEREDITO)
			task.spawn(function()
				-- passinho do Jamal: dança ali e sai de cena ainda dançando (a dança fica por cima do andar)
				animar(rig, Config.ANIM_APROVADO)
				if gemeo then animar(gemeo, Config.ANIM_APROVADO) end
				task.wait(Config.TEMPO_VEREDITO)
				if gemeo then
					task.spawn(function()
						andar(gemeo, Config.PORTA + Vector3.new(0, 0, -3))
						gemeo:Destroy()
					end)
				end
				andar(rig, Config.PORTA)
				rig:Destroy()
			end)
		else
			balao(rig, sortear(Config.FALAS_REPROVADO), Config.SUMIR_DEPOIS)
			-- o próximo da fila ri da cara dele
			if fila[1] then animar(fila[1], Config.ANIM_RIR, 2) end
			task.wait(Config.FREEZE) -- freeze frame: segura um instante antes do impulso
			-- gancho do veredito: o turbo já foi anunciado, então ele sempre sai voando
			-- o turbo anunciou "se reprovar, vai pra lua": aí é sempre de foguete
			local saida = evento == "turbo" and "foguete" or sortearSaida()
			if saida == "foguete" then
				print("saida: foguete")
				foguete(rig, gemeo)
			elseif saida == "bigorna" then
				print("saida: bigorna")
				if gemeo then task.spawn(bigorna, gemeo, true) end
				bigorna(rig)
			elseif saida == "alcapao" then
				print("saida: alcapao")
				if gemeo then task.spawn(alcapao, gemeo, true) end
				alcapao(rig)
			elseif saida == "catapulta" then
				print("saida: catapulta")
				if gemeo then task.spawn(catapulta, gemeo, true) end
				catapulta(rig)
			else
				arremessar(rig, evento == "turbo" and Config.TURBO_VOO or nil)
				if gemeo then arremessar(gemeo, evento == "turbo" and Config.TURBO_VOO or nil) end
			end
		end
		task.wait(Config.TEMPO_VEREDITO)
	end
end
