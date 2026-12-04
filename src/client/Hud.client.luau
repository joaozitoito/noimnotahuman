-- HUD do julgamento: laudo (linha a linha), roleta do veredito e carimbo.
-- Fica na zona 55–75% da altura da área 9:16 e longe da lateral direita (botões do TikTok).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Fx = ReplicatedStorage:WaitForChild("Fx")

local VERDE = Color3.fromRGB(60, 255, 120)
local VERMELHO = Color3.fromRGB(255, 50, 50)
local BRANCO = Color3.fromRGB(230, 255, 235)

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false

local area = Instance.new("Frame")
area.BackgroundTransparency = 1
area.AnchorPoint = Vector2.new(0.5, 0.5)
area.Position = UDim2.fromScale(0.5, 0.5)
area.Size = UDim2.fromScale(1, 1)
local ar = Instance.new("UIAspectRatioConstraint")
ar.AspectRatio = 9 / 16
ar.Parent = area
area.Parent = gui

local function label(parent: Instance, pos: UDim2, size: UDim2, cor: Color3, fonte: Enum.Font): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = pos
	t.Size = size
	t.Font = fonte
	t.TextScaled = true
	t.TextColor3 = cor
	t.TextStrokeTransparency = 0
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = ""
	t.Parent = parent
	return t
end

-- laudo: ficha policial/VHS
local laudo = Instance.new("Frame")
laudo.Position = UDim2.fromScale(0.05, 0.555)
laudo.Size = UDim2.fromScale(0.83, 0.125)
laudo.BackgroundColor3 = Color3.new(0, 0, 0)
laudo.BackgroundTransparency = 0.35
laudo.BorderSizePixel = 0
laudo.Visible = false
local borda = Instance.new("UIStroke")
borda.Color = BRANCO
borda.Thickness = 2
borda.Parent = laudo
laudo.Parent = area

local linhas = {}
for i = 1, 5 do
	linhas[i] = label(laudo, UDim2.fromScale(0.04, 0.04 + (i - 1) * 0.19), UDim2.fromScale(0.92, 0.17), BRANCO, Enum.Font.Code)
end

-- roleta: HUMANO ◄──┼──► VISITANTE
local roleta = Instance.new("Frame")
roleta.Position = UDim2.fromScale(0.05, 0.69)
roleta.Size = UDim2.fromScale(0.83, 0.035)
roleta.BackgroundColor3 = Color3.fromRGB(120, 20, 20)
roleta.BorderSizePixel = 0
roleta.Visible = false
local bordaR = Instance.new("UIStroke")
bordaR.Color = BRANCO
bordaR.Thickness = 2
bordaR.Parent = roleta
roleta.Parent = area

local zona = Instance.new("Frame")
zona.BackgroundColor3 = Color3.fromRGB(30, 170, 70)
zona.BorderSizePixel = 0
zona.Size = UDim2.fromScale(0.5, 1)
zona.Parent = roleta

local tH = label(roleta, UDim2.fromScale(0.02, 0.1), UDim2.fromScale(0.4, 0.8), BRANCO, Enum.Font.GothamBlack)
tH.Text = "HUMANO"
tH.ZIndex = 3
local tV = label(roleta, UDim2.fromScale(0.58, 0.1), UDim2.fromScale(0.4, 0.8), BRANCO, Enum.Font.GothamBlack)
tV.Text = "VISITANTE"
tV.TextXAlignment = Enum.TextXAlignment.Right
tV.ZIndex = 3

local ponteiro = Instance.new("Frame")
ponteiro.AnchorPoint = Vector2.new(0.5, 0.5)
ponteiro.Position = UDim2.fromScale(0, 0.5)
ponteiro.Size = UDim2.new(0, 6, 1.8, 0)
ponteiro.BackgroundColor3 = Color3.new(1, 1, 1)
ponteiro.BorderSizePixel = 0
ponteiro.ZIndex = 4
ponteiro.Parent = roleta

-- "POR UM FIO!" e carimbo
local aviso = label(area, UDim2.fromScale(0.05, 0.735), UDim2.fromScale(0.83, 0.04), Color3.fromRGB(255, 220, 60), Enum.Font.GothamBlack)
aviso.TextXAlignment = Enum.TextXAlignment.Center

local carimbo = label(area, UDim2.fromScale(0.08, 0.57), UDim2.fromScale(0.77, 0.09), VERDE, Enum.Font.GothamBlack)
carimbo.TextXAlignment = Enum.TextXAlignment.Center
carimbo.TextStrokeColor3 = Color3.new(0, 0, 0)
carimbo.ZIndex = 10
carimbo.Visible = false
local escala = Instance.new("UIScale")
escala.Parent = carimbo

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function formatar(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
end

local giro = 0 -- cancela animações antigas quando chega um evento novo

Fx.OnClientEvent:Connect(function(tipo: string, dados: any)
	giro += 1
	local meu = giro

	if tipo == "laudo" then
		carimbo.Visible = false
		roleta.Visible = false
		aviso.Text = ""
		laudo.Visible = true
		local anom = #dados.anomalias > 0 and table.concat(dados.anomalias, " · ") or "NENHUMA"
		local textos = {
			"SUJEITO: " .. dados.sujeito .. "  (roblox: " .. dados.roblox .. ")",
			"VALOR DO AVATAR: " .. formatar(dados.preco) .. " R$",
			"CLASSIFICAÇÃO: " .. dados.classe,
			"ANOMALIAS: " .. anom,
			"CHANCE DE SER HUMANO: " .. math.floor(dados.chance * 100) .. "%",
		}
		for _, l in linhas do l.Text = "" end
		-- máquina de escrever, linha a linha
		for i, texto in textos do
			for n = 1, #texto, 2 do
				if giro ~= meu then return end
				linhas[i].Text = string.sub(texto, 1, n + 1)
				task.wait(0.012)
			end
			linhas[i].Text = texto
		end
	elseif tipo == "roleta" then
		roleta.Visible = true
		zona.Size = UDim2.fromScale(dados.chance, 1)
		-- ponteiro vai e volta, desacelerando, e para no alvo: 2 idas e voltas + alvo
		local T = Config.TEMPO_ROLETA - 0.1
		local D = 4 + dados.alvo
		local t0 = os.clock()
		while giro == meu do
			local t = math.min((os.clock() - t0) / T, 1)
			local x = D * (1 - (1 - t) ^ 3) % 2
			ponteiro.Position = UDim2.fromScale(x <= 1 and x or 2 - x, 0.5)
			if t >= 1 then break end
			RunService.RenderStepped:Wait()
		end
		if giro == meu and dados.quase then
			aviso.Text = "POR UM FIO!"
		end
	elseif tipo == "veredito" then
		carimbo.Text = dados.aprovado and "HUMANO" or "VISITANTE"
		carimbo.TextColor3 = dados.aprovado and VERDE or VERMELHO
		carimbo.Rotation = dados.aprovado and -4 or 8
		carimbo.Visible = true
		escala.Scale = 3
		TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.wait(Config.TEMPO_VEREDITO - 0.2)
		if giro == meu then
			laudo.Visible = false
			roleta.Visible = false
			carimbo.Visible = false
			aviso.Text = ""
		end
	end
end)
