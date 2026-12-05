-- Busca os eventos da ponte (GDD §9.1) a cada Config.POLL segundos.
-- URL e segredo ficam em atributos do ServerStorage ("PonteUrl", "PonteSegredo"), fora do git.
-- Sem URL no Studio: simulador local de comentários/presentes (GDD §9.3).
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Bridge = {}

type Evento = { id: number?, type: string, tiktokUser: string, text: string?, coins: number?, likeCount: number? }

local function simular(aoEvento: (Evento) -> ())
	local rng = Random.new()
	local textos = { "Roblox", "builderman", "Shedletsky", "@stickmasterluke", "rafaelcpret", "kkkkk entra eu", "nick_que_nao_existe_99", "oi gente" }
	print("ponte: sem PonteUrl — simulador local ligado (só no Studio)")
	while true do
		task.wait(rng:NextNumber(Config.SIM_INTERVALO.Min, Config.SIM_INTERVALO.Max))
		local quem = "sim_" .. rng:NextInteger(1, 25)
		if rng:NextNumber() < 0.12 then
			aoEvento({ type = "gift", tiktokUser = quem, coins = 1 })
		else
			aoEvento({ type = "chat", tiktokUser = quem, text = textos[rng:NextInteger(1, #textos)] })
		end
	end
end

local function buscar(url: string, segredo: string, aoEvento: (Evento) -> ())
	local after, boot = 0, nil
	print("ponte: buscando eventos em " .. url)
	while true do
		local ok, res = pcall(HttpService.RequestAsync, HttpService, {
			Url = url .. "/events?after=" .. after,
			Method = "GET",
			Headers = { ["X-Secret"] = segredo },
		})
		if ok and res.Success then
			local okJson, dados = pcall(HttpService.JSONDecode, HttpService, res.Body)
			if okJson and dados then
				if dados.bootId ~= boot then
					-- ponte reiniciou: os ids voltaram pro 1
					boot, after = dados.bootId, 0
				end
				for _, e in dados.events or {} do
					after = math.max(after, e.id)
					task.spawn(aoEvento, e)
				end
			end
		elseif not ok then
			warn("ponte: falhou (" .. tostring(res) .. ")")
		else
			warn("ponte: HTTP " .. res.StatusCode)
		end
		task.wait(Config.POLL)
	end
end

function Bridge.iniciar(aoEvento: (Evento) -> ())
	local url = ServerStorage:GetAttribute("PonteUrl")
	local segredo = ServerStorage:GetAttribute("PonteSegredo") or ""
	if type(url) == "string" and url ~= "" then
		task.spawn(buscar, (url:gsub("/+$", "")), segredo, aoEvento)
	elseif RunService:IsStudio() and Config.SIMULAR_NO_STUDIO then
		task.spawn(simular, aoEvento)
	else
		warn("ponte: sem PonteUrl no ServerStorage — só andarilhos")
	end
end

return Bridge
