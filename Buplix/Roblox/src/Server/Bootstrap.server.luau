--!strict
-- Place settings that the Rojo project cannot express reliably.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local StarterPlayer = game:GetService("StarterPlayer")

Players.CharacterAutoLoads = true
StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
StarterPlayer.CharacterWalkSpeed = 12
StarterPlayer.CharacterJumpPower = 0
StarterPlayer.EnableMouseLockOption = false

Lighting.Ambient = Color3.fromRGB(107, 112, 110)
Lighting.OutdoorAmbient = Color3.fromRGB(128, 133, 128)
Lighting.EnvironmentDiffuseScale = 0.4
Lighting.EnvironmentSpecularScale = 0.45

-- MaxPlayers is a place setting. Studio publishes and local servers should stay at 2.
if Players.MaxPlayers ~= 2 then
	warn("Set this place's max players to 2 for Buplix co-op.")
end
