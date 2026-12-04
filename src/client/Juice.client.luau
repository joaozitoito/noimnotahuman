-- Efeitos do julgamento (seção 3.4): luz piscando, zoom digital, flashes, tremida, zoom-punch, confete.
-- Escuta o mesmo RemoteEvent "Fx" do HUD.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Fx = ReplicatedStorage:WaitForChild("Fx")
local camera = workspace.CurrentCamera
local rng = Random.new()

local gui = Instance.new("ScreenGui")
gui.Name = "Juice"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 5

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BorderSizePixel = 0
flash.BackgroundTransparency = 1
flash.Parent = gui
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function tween(obj: Instance, t: number, props: { [string]: any }, estilo: Enum.EasingStyle?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function piscar(cor: Color3, forca: number, dur: number)
	flash.BackgroundColor3 = cor
	flash.BackgroundTransparency = 1 - forca
	tween(flash, dur, { BackgroundTransparency = 1 })
end

local function tremer(forca: number, dur: number)
	camera:SetAttribute("Tremida", forca)
	task.delay(dur, function() camera:SetAttribute("Tremida", 0) end)
end

-- zoom via atributo (a Camera lê "Zoom"); NumberValue só pra poder usar tween
local zoomValor = Instance.new("NumberValue")
zoomValor.Changed:Connect(function(v) camera:SetAttribute("Zoom", v) end)
local function zoom(graus: number, dur: number, estilo: Enum.EasingStyle?)
	return tween(zoomValor, dur, { Value = graus }, estilo)
end

-- luz da varanda piscando em cima do visitante
local function luz(): SpotLight?
	local l = workspace:FindFirstChild("Mapa") and workspace.Mapa:FindFirstChild("Lampada", true)
	return l and l:FindFirstChildOfClass("SpotLight")
end
local function piscarLuz()
	local s = luz()
	if not s then return end
	local normal = s.Brightness
	for _ = 1, rng:NextInteger(3, 5) do
		s.Brightness = normal * rng:NextNumber(0, 0.3)
		task.wait(rng:NextNumber(0.04, 0.12))
		s.Brightness = normal
		task.wait(rng:NextNumber(0.05, 0.15))
	end
end

local function confete()
	local cores = { Color3.fromRGB(60, 255, 120), Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 255, 180) }
	for _ = 1, 40 do
		local c = Instance.new("Frame")
		c.BorderSizePixel = 0
		c.BackgroundColor3 = cores[rng:NextInteger(1, #cores)]
		c.Size = UDim2.fromScale(0.012, 0.008)
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = rng:NextNumber(0.3, 0.7)
		c.Position = UDim2.fromScale(x, 0.35)
		c.Rotation = rng:NextNumber(0, 360)
		c.Parent = gui
		local dur = rng:NextNumber(0.9, 1.6)
		tween(c, dur, {
			Position = UDim2.fromScale(x + rng:NextNumber(-0.25, 0.25), rng:NextNumber(0.6, 1)),
			Rotation = c.Rotation + rng:NextNumber(-540, 540),
			BackgroundTransparency = 1,
		})
		task.delay(dur, c.Destroy, c)
	end
end

Fx.OnClientEvent:Connect(function(tipo: string, dados: any)
	if tipo == "laudo" then
		-- inspeção: luz falha e a câmera aproxima devagar (zoom digital)
		task.spawn(piscarLuz)
		zoom(14, 2, Enum.EasingStyle.Sine)
	elseif tipo == "roleta" then
		zoom(20, 1.4, Enum.EasingStyle.Sine)
	elseif tipo == "veredito" then
		if dados.aprovado then
			piscar(Color3.fromRGB(80, 255, 140), 0.35, 0.6)
			confete()
			zoom(0, 0.8)
		else
			-- freeze (o servidor segura o arremesso 0,3 s) + flash vermelho + tremida + zoom-punch
			piscar(Color3.fromRGB(255, 30, 30), 0.6, 0.5)
			tremer(0.35, 0.45)
			zoom(30, 0.08)
			task.wait(0.3)
			zoom(0, 0.5, Enum.EasingStyle.Back)
		end
	end
end)
