-- Modelos dos eventos feitos no Blender (ReplicatedStorage > Eventos, importados no Studio).
-- O FBX não traz Neon nem transparência, então o acabamento é aplicado aqui pelo nome da peça.
-- Se o modelo faltar, clonar devolve nil e o evento usa a versão de peças simples.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NEON = {
	Lava = true, CrateraBrasa = true, Rachaduras = true, Luzes = true, Chama = true,
	Miolo = true, Vortice = true, Vortice2 = true, Vortice3 = true, Fagulhas = true, Saida = true,
}
local TRANSP = { Feixe = 0.55, Cupula = 0.35, Atmosfera = 0.75, Rastro = 0.2 }

-- o importador perdeu as cores dos materiais (tudo vinha cinza): cor do material de maior área de
-- cada peça no eventos.blend (Base Color convertida de linear pra sRGB). Peça com várias cores fica na principal.
local rgb = Color3.fromRGB
local CORES: { [string]: { [string]: Color3 } } = {
	Bigorna = { Bigorna = rgb(52, 53, 56) },
	Gaiola = { Corrente = rgb(81, 81, 85), Gaiola = rgb(81, 81, 85), Placa = rgb(238, 225, 186) },
	Canhao = { Base = rgb(65, 68, 74), Boca = rgb(65, 68, 74), Cano = rgb(255, 225, 148), Suporte = rgb(65, 68, 74) },
	Rosquinha = { Cobertura = rgb(255, 172, 205), Granulado = rgb(108, 230, 136), Massa = rgb(228, 177, 108) },
	CarroForte = { Carga = rgb(220, 202, 164), Corpo = rgb(71, 128, 101), PortaDir = rgb(71, 128, 101), PortaEsq = rgb(71, 128, 101), RodasFrente = rgb(43, 43, 43), RodasTras = rgb(43, 43, 43), Saida = rgb(255, 243, 123) },
	Corgi = { Coleira = rgb(224, 71, 65), Corgi = rgb(233, 160, 81) },
	Catapulta = { Base = rgb(196, 156, 114), Braco = rgb(164, 128, 93) },
	Pombo = { Pombo = rgb(141, 148, 168) },
	Portal = { Anel = rgb(101, 97, 111), Cristais = rgb(158, 65, 255), Escombros = rgb(101, 97, 111), Fagulhas = rgb(101, 97, 111), Miolo = rgb(237, 255, 255), Tubos = rgb(59, 56, 65), Vortice = rgb(128, 81, 217), Vortice2 = rgb(255, 108, 224), Vortice3 = rgb(194, 90, 249) },
	Rolo = { Corpo = rgb(249, 205, 52), Escape = rgb(237, 238, 241), Garfo = rgb(249, 205, 52), Rodas = rgb(43, 43, 43), Rolo = rgb(205, 207, 208) },
	Alcapao = { Buraco = rgb(133, 111, 90), Moldura = rgb(164, 125, 90), TampaDir = rgb(164, 125, 90), TampaEsq = rgb(164, 125, 90) },
	Planeta = { Aneis = rgb(238, 186, 233), Atmosfera = rgb(177, 168, 255), Detritos = rgb(148, 138, 160), Lua1 = rgb(205, 202, 214), Lua2 = rgb(205, 202, 214), Planeta = rgb(90, 65, 123), Rachaduras = rgb(255, 177, 65) },
	Meteoro = { Cratera = rgb(160, 136, 111), CrateraBrasa = rgb(255, 128, 0), Lava = rgb(255, 128, 0), Rastro = rgb(255, 117, 0), Rocha = rgb(76, 71, 71) },
	Leao = { Coroa = rgb(255, 224, 123), Leao = rgb(220, 148, 71) },
	Drone = { Camera = rgb(65, 68, 74), Corpo = rgb(234, 235, 239), Feixe = rgb(255, 65, 59), Helice1 = rgb(65, 68, 74), Helice2 = rgb(65, 68, 74), Helice3 = rgb(65, 68, 74), Helice4 = rgb(65, 68, 74), Luzes = rgb(255, 65, 59) },
	Foguete = { Chama = rgb(255, 158, 43), Cordas = rgb(220, 194, 148), Corpo = rgb(237, 76, 65), Pavio = rgb(136, 117, 97) },
	UFO = { Cupula = rgb(194, 230, 255), Feixe = rgb(65, 255, 108), Luzes = rgb(65, 255, 108), Prato = rgb(230, 232, 234) },
}

local Modelos = {}

function Modelos.clonar(nome: string): Model?
	local pasta = ReplicatedStorage:FindFirstChild("Eventos")
	local orig = pasta and pasta:FindFirstChild(nome)
	if not orig or not orig:IsA("Model") then return nil end
	local m = orig:Clone()
	local cores = CORES[nome] or {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local temTextura = p:FindFirstChildOfClass("SurfaceAppearance") or (p:IsA("MeshPart") and p.TextureID ~= "")
			if cores[p.Name] and not temTextura then p.Color = cores[p.Name] end -- reimportado com textura do Blender: não pinta por cima
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.CastShadow = false -- PC fraco
			if NEON[p.Name] then p.Material = Enum.Material.Neon end
			if TRANSP[p.Name] then p.Transparency = TRANSP[p.Name] end
			if p.Name == "RootPart" then p.Transparency = 1 end -- caixinha que o importador põe nos bichos
		end
	end
	-- sem PrimaryPart: o Model usa o WorldPivot, que vem reto do FBX (o pivot das peças vem girado 90° em X)
	m.PrimaryPart = nil
	return m
end

return Modelos
