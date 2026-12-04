-- Força a imagem em 9:16 vertical.
-- No celular o StarterGui.ScreenOrientation = Portrait (default.project.json) já trava em pé.
-- Em tela mais larga (PC/Studio/OBS), tarjas pretas cobrem as laterais e sobra só o meio 9:16.
local Players = game:GetService("Players")
local RATIO = 9 / 16

local gui = Instance.new("ScreenGui")
gui.Name = "Tela916"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000 -- por cima de tudo

local function tarja(): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.Parent = gui
	return f
end
local esq, dir = tarja(), tarja()

local function ajustar()
	local tam = gui.AbsoluteSize
	if tam.Y == 0 then return end
	local largura = math.min(tam.X, tam.Y * RATIO)
	local lado = (tam.X - largura) / 2
	esq.Size = UDim2.fromOffset(lado, tam.Y)
	dir.Size = UDim2.fromOffset(lado, tam.Y)
	dir.Position = UDim2.fromOffset(tam.X - lado, 0)
	-- tela mais alta que 9:16 (raro): tarjas em cima/embaixo não precisam, o jogo só mostra mais céu/chão
end

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
ajustar()
