-- Avalia um avatar: preço dos itens, anomalias e chance de ser humano (seção 5 do documento).
-- O resultado é sorteado aqui; a roleta no cliente só anima até ele.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Evaluator = {}
local precoCache: { [number]: number } = {}
local rng = Random.new()

local ACESSORIOS = {
	"HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "BackAccessory",
	"WaistAccessory", "ShouldersAccessory", "FrontAccessory",
}

local function preco(id: number): number
	if id == 0 then return 0 end
	local c = precoCache[id]
	if c then return c end
	local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, Enum.InfoType.Asset)
	-- off-sale / grátis / erro = 0 (limited off-sale vira piada, seção 5.1)
	local valor = (ok and info and info.IsForSale and info.PriceInRobux) or 0
	precoCache[id] = valor
	return valor
end

local function idsDe(desc: HumanoidDescription): { number }
	local ids = { desc.Shirt, desc.Pants, desc.GraphicTShirt, desc.Face }
	for _, prop in ACESSORIOS do
		for s in string.gmatch((desc :: any)[prop], "%d+") do
			table.insert(ids, tonumber(s) :: number)
		end
	end
	return ids
end

local function classe(valor: number)
	for _, faixa in Config.FAIXAS_PRECO do
		if valor <= faixa.ate then return faixa end
	end
	return Config.FAIXAS_PRECO[#Config.FAIXAS_PRECO]
end

local function escuro(desc: HumanoidDescription): boolean
	local cores = { desc.HeadColor, desc.TorsoColor, desc.LeftArmColor, desc.RightArmColor, desc.LeftLegColor, desc.RightLegColor }
	local soma = 0
	for _, c in cores do
		soma += 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
	end
	return soma / #cores < Config.LIMITE_ESCURO
end

-- desc nil = avatar padrão
function Evaluator.avaliar(desc: HumanoidDescription?)
	local total = 0
	local anomalias = {}
	local chance

	if desc then
		for _, id in idsDe(desc) do
			total += preco(id)
		end
	end
	local faixa = classe(total)
	chance = faixa.chance

	if not desc then
		table.insert(anomalias, "PADRÃO DEMAIS")
	else
		if desc.Head == Config.ID_HEADLESS then table.insert(anomalias, "SEM CABEÇA") end
		if desc.RightLeg == Config.ID_KORBLOX then
			table.insert(anomalias, "PERNA SUSPEITA")
			chance -= 0.15
		end
		if desc.Face == 0 then
			table.insert(anomalias, "SEM ROSTO")
			chance -= 0.10
		end
		if escuro(desc) then
			table.insert(anomalias, "ESCURO DEMAIS")
			chance -= 0.10
		end
		if desc.Head == Config.ID_HEADLESS then chance = 0.10 end -- override: 90% reprovação
	end
	chance = math.clamp(chance, 0.02, 0.98)

	return {
		preco = total,
		classe = faixa.nome,
		anomalias = anomalias,
		chance = chance,
		aprovado = rng:NextNumber() < chance,
	}
end

return Evaluator
