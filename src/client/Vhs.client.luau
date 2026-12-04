-- Overlay de câmera de segurança: vinheta oval escura, scanlines e "CAM 01" com hora piscando.
-- Tudo dentro de uma área 9:16 centralizada.
local Players = game:GetService("Players")

local gui = Instance.new("ScreenGui")
gui.Name = "Vhs"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = -1 -- fica atrás do HUD do jogo

-- área 9:16 no centro da tela (as tarjas pretas do Tela916 cobrem o resto no PC)
local area = Instance.new("Frame")
area.BackgroundTransparency = 1
area.AnchorPoint = Vector2.new(0.5, 0.5)
area.Position = UDim2.fromScale(0.5, 0.5)
area.Size = UDim2.fromScale(1, 1)
local ar = Instance.new("UIAspectRatioConstraint")
ar.AspectRatio = 9 / 16
ar.Parent = area
area.Parent = gui

-- vinheta: 4 bordas com degradê do preto pro transparente
local function borda(pos: UDim2, size: UDim2, rot: number)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.Position = pos
	f.Size = size
	local g = Instance.new("UIGradient")
	g.Rotation = rot
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.45, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = f
	f.Parent = area
end
borda(UDim2.fromScale(0, 0), UDim2.fromScale(0.25, 1), 0) -- esquerda
borda(UDim2.fromScale(0.75, 0), UDim2.fromScale(0.25, 1), 180) -- direita
borda(UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.18), 90) -- topo
borda(UDim2.fromScale(0, 0.82), UDim2.fromScale(1, 0.18), 270) -- baixo

-- scanlines: listras finas semitransparentes
local linhas = Instance.new("Frame")
linhas.BackgroundTransparency = 1
linhas.Size = UDim2.fromScale(1, 1)
local layout = Instance.new("UIListLayout")
layout.Parent = linhas
local N = 160
for _ = 1, N do
	local l = Instance.new("Frame")
	l.BackgroundColor3 = Color3.new(0, 0, 0)
	l.BackgroundTransparency = 0.9
	l.BorderSizePixel = 0
	l.Size = UDim2.new(1, 0, 0.5 / N, 0)
	local gap = Instance.new("Frame")
	gap.BackgroundTransparency = 1
	gap.Size = UDim2.new(1, 0, 0.5 / N, 0)
	l.Parent = linhas
	gap.Parent = linhas
end
linhas.Parent = area

-- texto da câmera (canto superior esquerdo, abaixo da barra do TikTok: zona 8–20%)
local function texto(pos: UDim2, s: string): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = pos
	t.Size = UDim2.fromScale(0.6, 0.035)
	t.Font = Enum.Font.Code
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextColor3 = Color3.fromRGB(200, 255, 210)
	t.TextStrokeTransparency = 0.4
	t.Text = s
	t.Parent = area
	return t
end
local cam = texto(UDim2.fromScale(0.05, 0.09), "● REC  CAM 01 — JANELA")
local hora = texto(UDim2.fromScale(0.05, 0.13), "03:17:00")

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- relógio falso começando 03:17 e o REC piscando
local inicio = os.clock()
while true do
	local s = math.floor(os.clock() - inicio) + 3 * 3600 + 17 * 60
	hora.Text = string.format("%02d:%02d:%02d", (s // 3600) % 24, (s // 60) % 60, s % 60)
	cam.TextTransparency = (s % 2 == 0) and 0 or 0.6
	task.wait(1)
end
