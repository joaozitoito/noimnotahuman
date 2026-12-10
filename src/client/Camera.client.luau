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
local VARIAS = { chegada = 3, scan = 3, laudo = 4, roleta = 2, heroi = 2, voo = 2 }
local ultimaVar: { [string]: number } = {}
local plano, rig, inicio, corte, var = "base", nil :: Model?, 0, false, 1
local vez = 0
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
		elseif var == 3 then -- drone de cima descendo atrás dele
			local h = math.max(16 - t * 3, 7)
			return CFrame.lookAt(p + Vector3.new(0, h, 9), olho), 70
		end
		return CFrame.lookAt(POSICAO, p + Vector3.new(0, 1.4, 0)), 40 -- teleobjetiva da janela
	elseif plano == "scan" then
		if var == 2 then -- crash zoom no rosto
			local d = math.max(14 - t * 25, 6.5)
			return CFrame.lookAt(p + Vector3.new(0, 1.6, d), p + Vector3.new(0, 1.6, 0)), 70
		elseif var == 3 then -- giro de 360° em volta
			local a = t * 1.6
			return CFrame.lookAt(p + Vector3.new(math.sin(a) * 9.5, 1.2, math.cos(a) * 9.5), olho), 78
		end
		local d = math.max(10.5 - t * 1.5, 9) -- de frente, empurrando devagar
		return CFrame.lookAt(p + Vector3.new(0, 1, d), olho), 78
	elseif plano == "laudo" then
		if var == 2 then -- por cima do ombro, da janela
			return CFrame.lookAt(Vector3.new(3.5, 5, 0.5), olho), 46
		elseif var == 3 then -- câmera na mão balançando de leve
			local b = Vector3.new(math.sin(t * 1.3) * 0.35, math.sin(t * 2.1) * 0.25, 0)
			return CFrame.lookAt(p + Vector3.new(1.5, 1.2, 9.5) + b, olho), 76
		elseif var == 4 then -- contra-plongée (de baixo)
			local d = 9 - math.min(t, 3) * 0.3
			return CFrame.lookAt(p + Vector3.new(-1, -2.5, d), p + Vector3.new(0, 1.5, 0)), 80
		end
		local a = math.rad(-40 + 80 * math.min(t / Config.TEMPO_INSPECAO, 1)) -- giro lento
		return CFrame.lookAt(p + Vector3.new(math.sin(a) * 9.5, 1, math.cos(a) * 9.5), olho), 78
	elseif plano == "roleta" then
		local d = math.max(9.5 - t * 0.8, 8.5)
		if var == 2 then -- suspense: FOV fechando devagar no rosto
			return CFrame.lookAt(p + Vector3.new(0, 2, d), p + Vector3.new(0, 1.8, 0)), math.max(72 - t * 5, 52)
		end
		-- plano aberto com o avatar inteiro acima da roda (a roleta ocupa 58–82% da tela)
		return CFrame.lookAt(p + Vector3.new(0.6, 2, d), p + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(6)), 72
	elseif plano == "heroi" then
		if var == 2 then -- drone subindo e abrindo
			return CFrame.lookAt(p + Vector3.new(0, 1 + t * 2.2, 9 + t), p + Vector3.new(0, 1, 0)), 78
		end
		local a = math.rad(-30 + t * 20) -- de baixo pra cima, girando enquanto ele dança
		return CFrame.lookAt(p + Vector3.new(math.sin(a) * 9, -3, math.cos(a) * 9), p + Vector3.new(0, 1.5, 0)), 80
	else -- "voo"
		if var == 2 and t > 0.5 then -- câmera atrás dele, vendo o mundo ficar pra trás
			return CFrame.lookAt(Vector3.new(p.X, p.Y + 6, math.min(p.Z + 16, -1)), p), 75 -- nunca atrás da parede (Z 1.5)
		end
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
