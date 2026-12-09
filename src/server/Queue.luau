-- Fila de quem comentou na live (GDD §4): nick do Roblox no comentário -> avatar; @ do TikTok = identidade.
-- Estado só em memória: zera a cada live.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

export type Entrada = { tiktokUser: string, userId: number?, nick: string?, vip: boolean, moedas: number }

local Queue = {}

local pendentes: { Entrada } = {}
local presentes: { [string]: boolean } = {} -- na fila pendente, na trilha ou na janela
local ativos: { [string]: Entrada } = {} -- mesma coisa, com a entrada (pra somar presente de quem já está na trilha)
local cooldown: { [string]: number } = {}
-- comentou durante o cooldown: só entra com a fila vazia, mas sempre antes de andarilho
local reserva: { Entrada } = {}
local vinculo: { [string]: { userId: number, nick: string } } = {}
local nickCache: { [string]: any } = {} -- nick minúsculo -> {userId, nick} | false

-- uma palavra, 3–20 letras/números/_, no máximo um _, sem _ nas pontas
function Queue.pareceNick(s: string): boolean
	if #s < 3 or #s > 20 then return false end
	if s:find("[^%w_]") then return false end
	if s:sub(1, 1) == "_" or s:sub(-1) == "_" then return false end
	local _, n = s:gsub("_", "")
	return n <= 1
end

local function resolver(nick: string)
	local chave = nick:lower()
	local c = nickCache[chave]
	if c ~= nil then return c end
	local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, nick)
	if ok and id then
		local okNome, nome = pcall(Players.GetNameFromUserIdAsync, Players, id)
		c = { userId = id, nick = okNome and nome or nick }
	else
		c = false
	end
	nickCache[chave] = c
	return c
end

local function nova(user: string, vip: boolean): Entrada
	local v = vinculo[user]
	return { tiktokUser = user, userId = v and v.userId, nick = v and v.nick, vip = vip, moedas = 0 }
end

-- VIP entra depois dos outros VIPs; normal entra no fim. Cheia: sai o não-VIP mais antigo.
local function inserir(e: Entrada): number?
	if #pendentes >= Config.FILA_MAX then
		for i, p in pendentes do
			if not p.vip then
				table.remove(pendentes, i)
				presentes[p.tiktokUser] = nil
				ativos[p.tiktokUser] = nil
				break
			end
		end
		if #pendentes >= Config.FILA_MAX then return nil end -- só VIPs: espera
	end
	local pos = #pendentes + 1
	if e.vip then
		pos = 1
		while pendentes[pos] and pendentes[pos].vip do pos += 1 end
	end
	table.insert(pendentes, pos, e)
	presentes[e.tiktokUser] = true
	ativos[e.tiktokUser] = e
	return pos
end

local function tirarDaReserva(user: string): boolean
	for i, p in reserva do
		if p.tiktokUser == user then
			table.remove(reserva, i)
			return true
		end
	end
	return false
end

-- palavras do chat que são comando/voto, não nick (não vira avatar de um "danca" qualquer do Roblox)
local RESERVADAS = { danca = true, ["dança"] = true, pula = true, h = true, v = true, humano = true, visitante = true }

-- comentário: tenta o nick, vincula e entra (uma vez só, respeitando o cooldown).
-- Devolve o lugar na fila quando a pessoa acabou de entrar (pro mural "entrou na fila").
function Queue.comentar(user: string, texto: string): number?
	if user == "" then return nil end
	local t = (texto or ""):match("^%s*(.-)%s*$"):gsub("^@", "")
	if Queue.pareceNick(t) and not RESERVADAS[t:lower()] then
		local r = resolver(t)
		if r then
			vinculo[user] = r
			-- já está esperando: só atualiza o avatar
			for _, lista in { pendentes, reserva } do
				for _, p in lista do
					if p.tiktokUser == user then
						p.userId, p.nick = r.userId, r.nick
					end
				end
			end
		end
	end
	if presentes[user] then return nil end
	if cooldown[user] and os.clock() < cooldown[user] then
		for _, p in reserva do
			if p.tiktokUser == user then return nil end -- já está na reserva: mantém o lugar
		end
		if #reserva >= Config.FILA_MAX then table.remove(reserva, 1) end
		table.insert(reserva, nova(user, false))
		return nil
	end
	tirarDaReserva(user)
	return inserir(nova(user, false))
end

-- presente: fura a fila e soma as moedas (os efeitos por valor ficam no ciclo, Config.PRESENTE_*)
function Queue.presente(user: string, moedas: number)
	if user == "" then return end
	local ativo = ativos[user]
	if ativo then ativo.moedas += moedas end
	for i, p in pendentes do
		if p.tiktokUser == user then
			table.remove(pendentes, i)
			p.vip = true
			inserir(p)
			return
		end
	end
	if presentes[user] then return end -- já está na trilha ou na janela (moedas já somadas)
	tirarDaReserva(user)
	local e = nova(user, true)
	e.moedas = moedas
	inserir(e)
end

function Queue.proximo(): Entrada?
	local e = table.remove(pendentes, 1)
	if e then return e end
	e = table.remove(reserva, 1)
	if e then
		presentes[e.tiktokUser] = true
		ativos[e.tiktokUser] = e
	end
	return e
end

function Queue.espiar(): Entrada?
	return pendentes[1] or reserva[1]
end

-- volta pra frente (saiu da trilha pra dar lugar a um VIP)
function Queue.devolver(e: Entrada)
	table.insert(pendentes, 1, e)
	presentes[e.tiktokUser] = true
	ativos[e.tiktokUser] = e
end

-- foi julgado: libera e começa o cooldown
function Queue.saiu(user: string)
	presentes[user] = nil
	ativos[user] = nil
	cooldown[user] = os.clock() + Config.COOLDOWN
end

function Queue.tamanho(): number
	return #pendentes
end

return Queue
