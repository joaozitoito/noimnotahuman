-- Câmera fixa: o olhar do Porteiro, de dentro da casa, pela janela, pra trilha.
-- O Juice mexe nela por atributos da câmera: "Zoom" (graus a menos de FOV) e "Tremida" (studs).
local RunService = game:GetService("RunService")
local camera = workspace.CurrentCamera

local POSICAO = Vector3.new(0, 6, 4) -- logo atrás da janela (parede da frente em Z = 1.5)
local ALVO = Vector3.new(0, -6, -60) -- olha um pouco pra baixo: o visitante fica acima do laudo (zona 20–55%)
local FOV = 70
local rng = Random.new()

-- o Roblox reseta a câmera quando o personagem nasce; reaplica todo frame (barato)
RunService:BindToRenderStep("CameraPorteiro", Enum.RenderPriority.Camera.Value + 1, function()
	local zoom = camera:GetAttribute("Zoom") or 0
	local tremida = camera:GetAttribute("Tremida") or 0
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV - zoom
	local cf = CFrame.lookAt(POSICAO, ALVO)
	if tremida > 0 then
		cf *= CFrame.new(rng:NextNumber(-tremida, tremida), rng:NextNumber(-tremida, tremida), 0)
	end
	camera.CFrame = cf
end)
