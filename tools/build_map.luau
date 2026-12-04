--!strict
-- Monta o mapa "visão de dentro pra fora" no Workspace (recriado do cenario.blend).
-- Rodar uma vez no Studio (barra de comando ou MCP). Apaga e refaz Workspace.Mapa.
-- Escala: 1 metro do Blender = 3 studs. Blender (x, y frente, z cima) -> Roblox (X, Y, -Z).

local S = 3
local rng = Random.new(7)
local Workspace = game:GetService("Workspace")
local terrain = Workspace.Terrain

local old = Workspace:FindFirstChild("Mapa")
if old then old:Destroy() end
local baseplate = Workspace:FindFirstChild("Baseplate")
if baseplate then baseplate:Destroy() end
local oldSpawn = Workspace:FindFirstChild("SpawnLocation") -- o do template Baseplate
if oldSpawn then oldSpawn:Destroy() end

local mapa = Instance.new("Folder")
mapa.Name = "Mapa"
mapa.Parent = Workspace

local function v(x: number, y: number, z: number): Vector3 -- metros do Blender -> studs
	return Vector3.new(x * S, z * S, -y * S)
end

local function part(props: { [string]: any }, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, val in props do
		(p :: any)[k] = val
	end
	p.Parent = parent
	return p
end

local function folder(name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	return f -- parent depois de preencher, para não travar o Studio
end

-- terreno: grama + trilha de terra + chão sob a casa
-- Decoration fica desligada: a grama animada atravessa as Parts (aparecia dentro da casa) e pesa no celular.
terrain:Clear()
terrain.Decoration = false
terrain:FillBlock(CFrame.new(0, -4, -200), Vector3.new(700, 8, 600), Enum.Material.Grass)
terrain:FillBlock(CFrame.new(0, -4, -66), Vector3.new(10, 8, 120), Enum.Material.Mud)
terrain:FillBlock(CFrame.new(0, -4, 10), Vector3.new(48, 8, 40), Enum.Material.Ground)
terrain:FillBlock(CFrame.new(0, 8, 10), Vector3.new(48, 16, 40), Enum.Material.Air)
terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(45, 60, 35))
terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(120, 105, 85)) -- trilha mais clara que a grama
task.wait()

-- casa: quarto escuro com janela de frente para a trilha, parapeito de madeira
local casa = folder("Casa")
local wood = BrickColor.new("Dark taupe").Color
local wall = Color3.fromRGB(40, 38, 35)
part({ Name = "Piso", Size = Vector3.new(20, 1, 16), Position = Vector3.new(0, 0.5, 10), Color = wood, Material = Enum.Material.WoodPlanks }, casa)
part({ Name = "Teto", Size = Vector3.new(20, 1, 16), Position = Vector3.new(0, 13.5, 10), Color = wall }, casa)
part({ Name = "ParedeFundo", Size = Vector3.new(20, 13, 1), Position = Vector3.new(0, 7, 18.5), Color = wall }, casa)
part({ Name = "ParedeEsq", Size = Vector3.new(1, 13, 16), Position = Vector3.new(-10.5, 7, 10), Color = wall }, casa)
part({ Name = "ParedeDir", Size = Vector3.new(1, 13, 16), Position = Vector3.new(10.5, 7, 10), Color = wall }, casa)
-- parede da frente com abertura (janela 8 x 4 studs, base a 3.5 de altura)
part({ Name = "FrenteBaixo", Size = Vector3.new(20, 3.5, 1), Position = Vector3.new(0, 2.75, 1.5), Color = wall }, casa)
part({ Name = "FrenteCima", Size = Vector3.new(20, 5, 1), Position = Vector3.new(0, 11, 1.5), Color = wall }, casa)
part({ Name = "FrenteEsq", Size = Vector3.new(6, 4.5, 1), Position = Vector3.new(-7, 6.25, 1.5), Color = wall }, casa)
part({ Name = "FrenteDir", Size = Vector3.new(6, 4.5, 1), Position = Vector3.new(7, 6.25, 1.5), Color = wall }, casa)
part({ Name = "Parapeito", Size = Vector3.new(9, 0.4, 2.2), Position = Vector3.new(0, 4.2, 1.5), Color = wood, Material = Enum.Material.WoodPlanks }, casa)
local spawn = Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(4, 1, 4)
spawn.Position = Vector3.new(0, 1.1, 8)
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Parent = casa
-- luz fria da varanda em cima da Marca (pisca na inspeção, Juice.client)
local lampada = part({ Name = "Lampada", Size = Vector3.new(1, 0.6, 1), CanCollide = false, Material = Enum.Material.Neon,
	Color = Color3.fromRGB(255, 245, 220), CFrame = CFrame.lookAt(Vector3.new(0, 12.5, 0.5), Vector3.new(0, 0, -9)) }, casa)
local spot = Instance.new("SpotLight")
spot.Face = Enum.NormalId.Front
spot.Angle = 55
spot.Range = 34
spot.Brightness = 2.2
spot.Shadows = true
spot.Color = Color3.fromRGB(230, 240, 255)
spot.Parent = lampada
casa.Parent = mapa
task.wait()

-- mato alto: tufos de lâminas finas dos dois lados da trilha
local mato = folder("Mato")
local grassColor = Color3.fromRGB(80, 105, 60)
for i = 1, 260 do
	local side = rng:NextNumber() < 0.5 and -1 or 1
	local x = side * rng:NextNumber(1.9, 14)
	local y = rng:NextNumber(2, 40)
	local base = v(x, y, 0)
	for _ = 1, 3 do
		local h = rng:NextNumber(2.5, 5)
		part({
			Name = "Lamina",
			Size = Vector3.new(0.3, h, 0.05),
			CFrame = CFrame.new(base + Vector3.new(rng:NextNumber(-0.7, 0.7), h / 2, rng:NextNumber(-0.7, 0.7)))
				* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6.28), rng:NextNumber(-0.3, 0.3)),
			Color = grassColor,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			CastShadow = false,
		}, mato)
	end
end
mato.Parent = mapa
task.wait()

-- árvores: mais à esquerda, longe da trilha
local arvores = folder("Arvores")
local leaf = Color3.fromRGB(35, 50, 30)
local trunkC = Color3.fromRGB(35, 30, 25)
local placed = 0
while placed < 45 do
	local side = rng:NextNumber() < 0.65 and -1 or 1
	local x, y = side * rng:NextNumber(4, 35), rng:NextNumber(8, 60)
	if not ((math.abs(x) < 9 and y < 30) or (x > 0 and y < 20)) then
		placed += 1
		local m = Instance.new("Model")
		m.Name = "Arvore"
		local s = rng:NextNumber(0.8, 1.5)
		local h = rng:NextNumber(4, 7) * s
		local base = v(x, y, 0)
		part({ Name = "Tronco", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h * S, 0.6 * S * s, 0.6 * S * s),
			CFrame = CFrame.new(base + Vector3.new(0, h * S / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = trunkC }, m)
		for _ = 1, 4 do
			local r = rng:NextNumber(1.2, 2.2) * s * S
			part({ Name = "Copa", Shape = Enum.PartType.Ball, Size = Vector3.new(r * 2, r * 2, r * 2),
				Position = base + Vector3.new(rng:NextNumber(-1.3, 1.3) * S, h * S + rng:NextNumber(-1.5, 1.2) * S, rng:NextNumber(-1.3, 1.3) * S),
				Color = leaf, Material = Enum.Material.SmoothPlastic, CastShadow = false }, m)
		end
		m.Parent = arvores
	end
end
arvores.Parent = mapa
task.wait()

-- prédios com janelas (algumas acesas)
local predios = folder("Predios")
local lit = Color3.fromRGB(255, 240, 200)
local function predio(x: number, y: number, w: number, d: number, h: number)
	local m = Instance.new("Model")
	m.Name = "Predio"
	part({ Name = "Corpo", Size = Vector3.new(w * S, h * S, d * S), Position = v(x, y, h / 2), Color = Color3.fromRGB(45, 45, 45), Material = Enum.Material.SmoothPlastic }, m)
	local face = -(y - d / 2) * S + 0.2 -- face virada para a casa
	for fz = 0, math.floor(h / 3) - 1 do
		for fx = 0, math.floor(w / 2.5) - 1 do
			local on = rng:NextNumber() < 0.15
			part({
				Name = on and "JanelaAcesa" or "Janela",
				Size = Vector3.new(1 * S, 1.3 * S, 0.3),
				Position = Vector3.new((x - w / 2 + 1.25 + fx * 2.5) * S, (2 + fz * 3) * S, face),
				Color = on and lit or Color3.fromRGB(10, 10, 10),
				Material = on and Enum.Material.Neon or Enum.Material.Glass,
				CanCollide = false,
				CastShadow = false,
			}, m)
		end
	end
	m.Parent = predios
end
predio(-28, 75, 30, 12, 30)
predio(-6, 80, 14, 12, 42)
predio(-50, 90, 20, 12, 24)
predios.Parent = mapa
task.wait()

-- luzes da cidade ao longe, à direita
local cidade = folder("LuzesCidade")
for i = 1, 120 do
	part({ Name = "Luz", Size = Vector3.new(2.5, 2.5, 0.3), Position = v(rng:NextNumber(10, 120), rng:NextNumber(140, 220), rng:NextNumber(2, 18)),
		Color = lit, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }, cidade)
end
cidade.Parent = mapa

-- a luz estranha no mato à direita da trilha
local luz = part({ Name = "LuzEstranha", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Position = v(2.6, 14, 1.0),
	Color = Color3.new(1, 1, 0.9), Material = Enum.Material.Neon, CanCollide = false }, mapa)
local pl = Instance.new("PointLight")
pl.Range = 10
pl.Brightness = 2
pl.Parent = luz

print("mapa ok", #mapa:GetDescendants())
