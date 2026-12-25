--!strict
-- Makes pieces that lost their support fall down, then cleans them up.

local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config.Building)

local Falling = {}

local fallingNow = 0

-- The model must no longer belong to a house.
function Falling.drop(model: Model)
	if fallingNow >= Config.maxFalling then
		model:Destroy()
		return
	end
	fallingNow += 1
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			-- Nothing collides with it, so it can't throw players around. Survival decides who gets hurt.
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Anchored = false
		elseif part:IsA("ProximityPrompt") then
			part.Enabled = false
		end
	end
	model.Parent = Workspace
	task.delay(Config.fallSeconds, function()
		fallingNow -= 1
		model:Destroy()
	end)
end

return Falling
