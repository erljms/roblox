--!strict
-- Tells whether a burning house is close, and whether a balde of water thrown now would reach the fire.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Gathering = require(Shared:WaitForChild("Resources"):WaitForChild("Gathering"))
local Fire = require(Shared:WaitForChild("Typhoon"):WaitForChild("Fire"))
local Messages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))

local BagData = require(script.Parent:WaitForChild("BagData"))

export type Near = {
	isInReach: boolean,
	-- In reach, and in front of the player.
	isAimedAt: boolean,
}

local HouseFire = {
	-- The item that puts out a fire.
	FULL = "BaldeTubig",
}

-- Nil when nothing burns close by.
function HouseFire.near(): Near?
	local root = BagData.root()
	if root == nil then
		return nil
	end
	local look = root.CFrame.LookVector
	local found: Near?
	for _, model in CollectionService:GetTagged(Messages.burning) do
		if not model:IsA("Model") then
			continue
		end
		local away = model:GetBoundingBox().Position - root.Position
		if Fire.isInSplash(away.X, away.Y, away.Z, look.X, look.Z, Config.fire.buttonSpare) then
			if Gathering.isFacing(away.X, away.Z, look.X, look.Z) then
				return { isInReach = true, isAimedAt = true }
			end
			found = { isInReach = true, isAimedAt = false }
		elseif found == nil and away.Magnitude <= Config.fire.buttonReach then
			found = { isInReach = false, isAimedAt = false }
		end
	end
	return found
end

return HouseFire
