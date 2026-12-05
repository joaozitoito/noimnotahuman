-- O Roblox derruba quem fica 20 min sem mexer. Na live ninguém mexe, então perto disso
-- o jogo se reconecta sozinho num servidor novo (uns segundos de tela de carregamento).
-- No Studio não tem expulsão por AFK e o teleporte não funciona: não faz nada.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

if RunService:IsStudio() then return end

local REENTRAR_EM = 17 * 60 -- Idled dispara a cada ~2 min com o tempo parado total

Players.LocalPlayer.Idled:Connect(function(parado: number)
	if parado >= REENTRAR_EM then
		pcall(TeleportService.Teleport, TeleportService, game.PlaceId)
	end
end)
