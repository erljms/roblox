--!strict
-- Mountain fog: the air gets thicker as the camera goes up.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Island"))

local fog = Config.fog

-- Studio's templates may already have one, and only one works at a time.
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Haze = fog.haze
atmosphere.Parent = Lighting

while true do
	local camera = Workspace.CurrentCamera
	if camera then
		local height = camera.CFrame.Position.Y
		local share = math.clamp((height - fog.startY) / (fog.fullY - fog.startY), 0, 1)
		atmosphere.Density = fog.lowDensity + (fog.highDensity - fog.lowDensity) * share
	end
	task.wait(fog.updateSeconds)
end
