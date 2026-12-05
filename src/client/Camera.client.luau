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
local plano, rig, inicio, corte = "base", nil :: Model?, 0, false
local vez = 0
local function mudar(novo: string, r: Model?, cortar: boolean, dura: number?)
	plano, rig, inicio, corte = novo, r or rig, os.clock(), cortar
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
	local raiz = rig and rig.Parent and rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if plano == "base" or not raiz then
		return CFrame.lookAt(POSICAO, ALVO), FOV
	end
	local p = raiz.Position
	local t = os.clock() - inicio
	-- a parede da casa fica em Z = 1.5: planos de fora ficam até ~10 studs na frente do visitante
	if plano == "chegada" then -- teleobjetiva acompanhando quem sobe a trilha
		return CFrame.lookAt(POSICAO, p + Vector3.new(0, 1.4, 0)), 40
	elseif plano == "scan" then -- de frente, empurrando devagar
		local d = math.max(10.5 - t * 1.5, 9)
		return CFrame.lookAt(p + Vector3.new(0, 1, d), p + Vector3.new(0, 0.9, 0)), 78
	elseif plano == "laudo" then -- gira em volta enquanto os itens pipocam
		local a = math.rad(-40 + 80 * math.min(t / Config.TEMPO_INSPECAO, 1))
		return CFrame.lookAt(p + Vector3.new(math.sin(a) * 9.5, 1, math.cos(a) * 9.5), p + Vector3.new(0, 0.9, 0)), 78
	elseif plano == "roleta" then -- close, inclinado (suspense)
		local d = math.max(9.5 - t * 0.8, 8.5)
		-- plano aberto com o avatar inteiro acima da roda (a roleta ocupa 58–82% da tela)
		return CFrame.lookAt(p + Vector3.new(0.6, 2, d), p + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(6)), 72
	elseif plano == "heroi" then -- de baixo pra cima, girando enquanto ele dança
		local a = math.rad(-30 + t * 20)
		return CFrame.lookAt(p + Vector3.new(math.sin(a) * 9, -3, math.cos(a) * 9), p + Vector3.new(0, 1.5, 0)), 80
	else -- "voo": da janela, segue o reprovado voando
		return CFrame.lookAt(POSICAO, p), 62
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
	elseif tipo == "veredito" then
		if dados.aprovado then
			mudar("heroi", dados.rig, true, Config.TEMPO_VEREDITO * 2)
		else
			mudar("voo", dados.rig, true, Config.SUMIR_DEPOIS)
		end
	end
end)

local atual, fovAtual = CFrame.lookAt(POSICAO, ALVO), FOV
-- o Roblox reseta a câmera quando o personagem nasce; reaplica todo frame (barato)
RunService:BindToRenderStep("CameraPorteiro", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cf, fov = desejado()
	if corte then
		atual, fovAtual, corte = cf, fov, false
	else
		local k = 1 - math.exp(-dt * 5)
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
