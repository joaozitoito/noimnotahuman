-- Câmera do Porteiro com planos de live: base é o olhar de dentro da casa pela janela;
-- durante o ciclo ela corta/desliza pra planos no visitante (referência: lives de "avalio seu avatar").
-- O Juice mexe nela por atributos da câmera: "Zoom" (graus a menos de FOV) e "Tremida" (studs).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = ReplicatedStorage:WaitForChild("Fx")
local camera = workspace.CurrentCamera

local POSICAO = Vector3.new(0, 6, 4) -- logo atrás da janela (parede da frente em Z = 1.5)
local ALVO = Vector3.new(0, -6, -60) -- olha um pouco pra baixo: o visitante fica acima do laudo (zona 20–55%)
local FOV = 70
local rng = Random.new()

-- plano atual: "base" | "chegada" | "scan" | "laudo" | "roleta" | "heroi" | "voo"
-- cada plano tem variações (VARIAS); sorteia uma diferente da última vez, pra não filmar todo visitante igual
-- poucas e suaves: o usuário achou muita troca "too much" (10/12); roleta e voo ficam com o plano original
local VARIAS = { scan = 2, laudo = 2, heroi = 2 } -- chegada: a câmera baixa pegava a plaquinha enorme e perdia o visitante
local ultimaVar: { [string]: number } = {}
local plano, rig, inicio, corte, var = "base", nil :: Model?, 0, false, 1
local vez = 0
local ancora: Vector3? = nil
local fixoCF: CFrame?, fixoFov = nil, 70 -- plano "fixo": o servidor manda a câmera pronta (rolo compressor) -- onde o foguete saiu (plano "foguete")
local function mudar(novo: string, r: Model?, cortar: boolean, dura: number?)
	plano, rig, inicio, corte = novo, r or rig, os.clock(), cortar
	local n = VARIAS[novo] or 1
	var = rng:NextInteger(1, n)
	if n > 1 and var == ultimaVar[novo] then var = var % n + 1 end
	ultimaVar[novo] = var
	vez += 1
	local minha = vez
	if dura then
		task.delay(dura, function()
			if vez == minha then mudar("base", nil, false) end
		end)
	end
end

-- onde a câmera quer estar agora. O visitante olha pra janela (+Z), então "na frente" é +Z.
-- Os alvos ficam acima do quadril: o avatar desce na tela 9:16 e a cabeça não fica atrás da ficha do HUD.
local function desejado(): (CFrame, number)
	if plano == "fixo" and fixoCF then return fixoCF, fixoFov end
	if plano == "ufo" and ancora then
		-- de baixo, na frente: cabe o disco, o feixe e quem está subindo nele
		return CFrame.lookAt(ancora + Vector3.new(2.5, -1, 12), ancora + Vector3.new(0, 8, 0)), 78
	end
	local raiz = rig and rig.Parent and rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if plano == "base" or not raiz then
		return CFrame.lookAt(POSICAO, ALVO), FOV
	end
	local p = raiz.Position
	local t = os.clock() - inicio
	local olho = p + Vector3.new(0, 0.9, 0)
	-- a parede da casa fica em Z = 1.5: planos de fora ficam até ~10 studs na frente do visitante
	if plano == "chegada" then
		if var == 2 then -- câmera baixa na beira da trilha, vendo ele passar
			return CFrame.lookAt(Config.MARCA + Vector3.new(7, -1.5, -4), p + Vector3.new(0, 1.6, 0)), 60
		end
		return CFrame.lookAt(POSICAO, p + Vector3.new(0, 1.4, 0)), 40 -- teleobjetiva da janela
	elseif plano == "scan" then
		if var == 2 then -- zoom rápido que para num plano médio (não fecha no rosto)
			local d = math.max(13 - t * 10, 9.5)
			return CFrame.lookAt(p + Vector3.new(0, 1, d), olho), 76
		end
		local d = math.max(10.5 - t * 1.5, 9) -- de frente, empurrando devagar
		return CFrame.lookAt(p + Vector3.new(0, 1, d), olho), 78
	elseif plano == "laudo" then
		if var == 2 then -- câmera na mão, parada na frente, balançando de leve
			local b = Vector3.new(math.sin(t * 1.1) * 0.2, math.sin(t * 1.7) * 0.12, 0)
			return CFrame.lookAt(p + Vector3.new(1, 1, 9.5) + b, olho), 78
		end
		local a = math.rad(-40 + 80 * math.min(t / Config.TEMPO_INSPECAO, 1)) -- giro lento
		return CFrame.lookAt(p + Vector3.new(math.sin(a) * 9.5, 1, math.cos(a) * 9.5), olho), 78
	elseif plano == "roleta" then
		local d = math.max(9.5 - t * 0.8, 8.5)
		-- plano aberto com o avatar inteiro acima da roda (a roleta ocupa 58–82% da tela)
		return CFrame.lookAt(p + Vector3.new(0.6, 2, d), p + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(6)), 72
	elseif plano == "heroi" then
		if var == 2 then -- sobe devagar e abre um pouco
			local k = math.min(t, 3)
			return CFrame.lookAt(p + Vector3.new(0, 1 + k * 1.2, 9 + k * 0.5), p + Vector3.new(0, 1, 0)), 78
		end
		local a = math.rad(-30 + t * 20) -- de baixo pra cima, girando enquanto ele dança
		return CFrame.lookAt(p + Vector3.new(math.sin(a) * 9, -3, math.cos(a) * 9), p + Vector3.new(0, 1.5, 0)), 80
	elseif plano == "impacto" then
		-- plano médio de frente, um pouco de baixo: cabe a queda da bigorna e o visitante inteiro
		return CFrame.lookAt(p + Vector3.new(1.5, 0.5, 10), p + Vector3.new(0, 2.5, 0)), 66
	elseif plano == "foguete" then
		-- grua: fica na frente da plataforma e sobe atrás do foguete, ficando um pouco pra trás (o lerp dá o atraso)
		local base = ancora or p
		return CFrame.lookAt(Vector3.new(base.X + 2.5, math.max(p.Y + 0.5, base.Y + 1), base.Z + 9.5), p + Vector3.new(0, 1, 0)), 70
	else -- "voo"
		return CFrame.lookAt(POSICAO, p), 62 -- da janela, segue o reprovado voando
	end
end

Fx.OnClientEvent:Connect(function(tipo: string, dados: any)
	if tipo == "chegada" then
		mudar("chegada", dados.rig, false)
	elseif tipo == "scan" then
		mudar("scan", dados.rig, true)
	elseif tipo == "laudo" then
		mudar("laudo", nil, false)
	elseif tipo == "roleta" then
		mudar("roleta", nil, true)
	elseif tipo == "foco" then
		mudar("impacto", dados.rig, true, dados.dur)
	elseif tipo == "fixo" then
		fixoCF, fixoFov = dados.cf, dados.fov or 70
		-- já no plano fixo (rolo andando): só atualiza a mira e a câmera desliza até ela
		if plano ~= "fixo" then mudar("fixo", nil, true, dados.dur) end
	elseif tipo == "ufo" then
		ancora = dados.pos
		mudar("ufo", nil, true, dados.dur)
	elseif tipo == "foguete" then
		mudar("foguete", dados.rig, false, 4)
		local raiz = dados.rig and dados.rig:FindFirstChild("HumanoidRootPart")
		ancora = raiz and raiz.Position or nil
	elseif tipo == "veredito" then
		if dados.aprovado then
			mudar("heroi", dados.rig, true, Config.TEMPO_VEREDITO * 2)
		else
			mudar("voo", dados.rig, true, Config.SUMIR_DEPOIS)
		end
	end
end)

-- gigante/mini: os planos foram feitos pra um avatar de tamanho 1. Escala a distância e a mira em volta do
-- visitante; se a câmera fosse passar da parede da casa (Z 1.5), fica na parede e abre o FOV pra compensar.
local function ajustarEscala(cf: CFrame, fov: number): (CFrame, number)
	local raiz = rig and rig.Parent and rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz or plano == "base" or plano == "voo" or plano == "foguete" or plano == "ufo" or plano == "fixo" then return cf, fov end
	local s = (rig :: Model):GetScale()
	-- mini: só chega um pouco mais perto (se enquadrar igual, ele parece do tamanho normal e perde a graça)
	if s < 1 then s = 0.8 end
	if math.abs(s - 1) < 0.05 then return cf, fov end
	local p = raiz.Position
	local dist = (cf.Position - p).Magnitude
	local mira = p + (cf.Position + cf.LookVector * dist - p) * s
	local pos = p + (cf.Position - p) * s
	if pos.Z > 1.2 then
		local antes = (pos - mira).Magnitude
		pos = Vector3.new(pos.X, pos.Y, 1.2)
		local k = antes / math.max((pos - mira).Magnitude, 0.1)
		fov = math.min(math.deg(2 * math.atan(math.tan(math.rad(fov / 2)) * k)), 95)
	end
	return CFrame.lookAt(pos, mira), fov
end

local atual, fovAtual = CFrame.lookAt(POSICAO, ALVO), FOV
-- o Roblox reseta a câmera quando o personagem nasce; reaplica todo frame (barato)
RunService:BindToRenderStep("CameraPorteiro", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cf, fov = ajustarEscala(desejado())
	if corte then
		atual, fovAtual, corte = cf, fov, false
	else
		local k = 1 - math.exp(-dt * (plano == "foguete" and 14 or 5)) -- a grua do foguete acompanha firme até a explosão
		atual = atual:Lerp(cf, k)
		fovAtual += (fov - fovAtual) * k
	end
	local zoom = camera:GetAttribute("Zoom") or 0
	local tremida = camera:GetAttribute("Tremida") or 0
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = math.max(fovAtual - zoom, 15)
	local final = atual
	if tremida > 0 then
		final *= CFrame.new(rng:NextNumber(-tremida, tremida), rng:NextNumber(-tremida, tremida), 0)
	end
	camera.CFrame = final
end)
