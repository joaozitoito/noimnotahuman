-- Modelos dos eventos feitos no Blender (ReplicatedStorage > Eventos, importados no Studio).
-- O FBX não traz Neon nem transparência, então o acabamento é aplicado aqui pelo nome da peça.
-- Se o modelo faltar, clonar devolve nil e o evento usa a versão de peças simples.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NEON = {
	Lava = true, CrateraBrasa = true, Rachaduras = true, Luzes = true, Chama = true,
	Miolo = true, Vortice = true, Vortice2 = true, Vortice3 = true, Fagulhas = true, Saida = true,
}
local TRANSP = { Feixe = 0.55, Cupula = 0.35, Atmosfera = 0.75, Rastro = 0.2 }

local Modelos = {}

function Modelos.clonar(nome: string): Model?
	local pasta = ReplicatedStorage:FindFirstChild("Eventos")
	local orig = pasta and pasta:FindFirstChild(nome)
	if not orig or not orig:IsA("Model") then return nil end
	local m = orig:Clone()
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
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
