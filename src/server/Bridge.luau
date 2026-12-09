-- Busca os eventos da ponte (GDD §9.1) a cada Config.POLL segundos.
-- Segredo no atributo "PonteSegredo" do ServerStorage (fora do git); URL no atributo "PonteUrl" ou via "/ponte <url>" no chat.
-- Sem URL no Studio: simulador local de comentários/presentes (GDD §9.3).
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local TextChatService = game:GetService("TextChatService")
local Config = require(ReplicatedStorage.Shared.Config)

local Bridge = {}

type Evento = { id: number?, type: string, tiktokUser: string, text: string?, coins: number?, likeCount: number? }

local function simular(aoEvento: (Evento) -> ())
	local rng = Random.new()
	local textos = { "Roblox", "builderman", "Shedletsky", "@stickmasterluke", "rafaelcpret", "kkkkk entra eu", "nick_que_nao_existe_99", "oi gente" }
	print("ponte: sem PonteUrl — simulador local ligado (só no Studio)")
	while true do
		task.wait(rng:NextNumber(Config.SIM_INTERVALO.Min, Config.SIM_INTERVALO.Max))
		local url = ServerStorage:GetAttribute("PonteUrl")
		if type(url) == "string" and url ~= "" then
			print("ponte: endereço chegou, simulador desligado")
			return
		end
		local quem = "sim_" .. rng:NextInteger(1, 25)
		local r = rng:NextNumber()
		if r < 0.12 then
			local moedas = { 1, 1, 1, 5, 30, 99, 500 }
			aoEvento({ type = "gift", tiktokUser = quem, coins = moedas[rng:NextInteger(1, #moedas)] })
		elseif r < 0.3 then
			aoEvento({ type = "like", tiktokUser = quem, likeCount = rng:NextInteger(5, 60) })
		elseif r < 0.35 then
			aoEvento({ type = "follow", tiktokUser = quem })
		elseif r < 0.55 then
			-- comandos e votos (testa DANÇA/PULA e a VOTAÇÃO DO CHAT)
			local cmds = { "dança", "pula", "h", "v", "H", "humano" }
			aoEvento({ type = "chat", tiktokUser = quem, text = cmds[rng:NextInteger(1, #cmds)] })
		else
			aoEvento({ type = "chat", tiktokUser = quem, text = textos[rng:NextInteger(1, #textos)] })
		end
	end
end

-- URL da ponte: atributo PonteUrl do ServerStorage ou o último "/ponte <url>" salvo no DataStore.
-- O túnel grátis muda de endereço a cada vez que liga; assim não precisa republicar o jogo.
local loja = nil
if not RunService:IsStudio() then -- no Studio o DataStore costuma estar bloqueado e só gera aviso
	pcall(function() loja = DataStoreService:GetDataStore("Ponte") end)
end

local function urlAtual(): string?
	local url = ServerStorage:GetAttribute("PonteUrl")
	if type(url) == "string" and url ~= "" then return (url:gsub("/+$", "")) end
	return nil
end

local function lerSalva()
	if not loja then return end
	local ok, url = pcall(loja.GetAsync, loja, "url")
	if ok and type(url) == "string" and url ~= "" and url ~= ServerStorage:GetAttribute("PonteUrl") then
		ServerStorage:SetAttribute("PonteUrl", url)
		print("ponte: endereço salvo carregado: " .. url)
	end
end

-- dono do jogo digita no chat: /ponte https://xxxx.trycloudflare.com
local function comandoNoChat()
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "Ponte"
	cmd.PrimaryAlias = "/ponte"
	cmd.Triggered:Connect(function(origem: TextSource, texto: string)
		if origem.UserId ~= game.CreatorId and not RunService:IsStudio() then return end
		local url = texto:match("^/ponte%s+(https://%S+)")
		if not url then return end
		url = url:gsub("/+$", "")
		ServerStorage:SetAttribute("PonteUrl", url)
		if loja then pcall(loja.SetAsync, loja, "url", url) end
		print("ponte: novo endereço " .. url)
	end)
	cmd.Parent = TextChatService
end

local function buscar(aoEvento: (Evento) -> ())
	local after, boot = 0, nil
	local ultimaLeitura = 0
	while true do
		if os.clock() - ultimaLeitura > 30 then
			ultimaLeitura = os.clock()
			task.spawn(lerSalva)
		end
		local url = urlAtual()
		local segredo = ServerStorage:GetAttribute("PonteSegredo") or ""
		if url then
			local ok, res = pcall(HttpService.RequestAsync, HttpService, {
				Url = url .. "/events?after=" .. after,
				Method = "GET",
				Headers = { ["X-Secret"] = segredo },
			})
			if ok and res.Success then
				local okJson, dados = pcall(HttpService.JSONDecode, HttpService, res.Body)
				if okJson and dados then
					local primeira = boot == nil
					if dados.bootId ~= boot then
						-- ponte reiniciou: os ids voltaram pro 1
						boot, after = dados.bootId, 0
					end
					for _, e in dados.events or {} do
						after = math.max(after, e.id)
						-- servidor novo (ex.: voltou do anti-AFK): ignora o que já passou
						if not primeira then task.spawn(aoEvento, e) end
					end
				end
			elseif not ok then
				warn("ponte: falhou (" .. tostring(res) .. ")")
			else
				warn("ponte: HTTP " .. res.StatusCode)
			end
		end
		task.wait(Config.POLL)
	end
end

function Bridge.iniciar(aoEvento: (Evento) -> ())
	comandoNoChat()
	lerSalva()
	if not urlAtual() and RunService:IsStudio() and Config.SIMULAR_NO_STUDIO then
		task.spawn(simular, aoEvento)
	end
	print("ponte: buscando eventos em " .. tostring(urlAtual() or "(esperando /ponte <url> no chat)"))
	task.spawn(buscar, aoEvento)
end

return Bridge
