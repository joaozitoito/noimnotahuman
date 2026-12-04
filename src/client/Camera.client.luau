-- Câmera fixa: o olhar do Porteiro, de dentro da casa, pela janela, pra trilha.
local RunService = game:GetService("RunService")
local camera = workspace.CurrentCamera

local POSICAO = Vector3.new(0, 6, 4) -- logo atrás da janela (parede da frente em Z = 1.5)
local ALVO = Vector3.new(0, -6, -60) -- olha um pouco pra baixo: o visitante fica acima do laudo (zona 20–55%)
local FOV = 70

-- o Roblox reseta a câmera quando o personagem nasce; reaplica todo frame (barato)
RunService:BindToRenderStep("CameraPorteiro", Enum.RenderPriority.Camera.Value + 1, function()
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV
	camera.CFrame = CFrame.lookAt(POSICAO, ALVO)
end)
