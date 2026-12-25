--!strict
-- The weather at each player, and at campfires.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Flood = require(ReplicatedStorage.Shared.Typhoon.Flood)
local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local Wind = require(ReplicatedStorage.Shared.Typhoon.Wind)

local Building = require(script.Parent.Parent.Building)
local Classes = require(script.Parent.Parent.Classes)
local Clock = require(script.Parent.Clock)
local Inventory = require(script.Parent.Parent.Inventory)
local Island = require(script.Parent.Parent.Island)
local Match = require(script.Parent.Parent.Match)

local Outdoors = {}

local UPDATE_SECONDS = 0.5
-- The iron cave is far above the flood, so points below this can't be in it.
local LOWEST_CAVE_Y = 80

function Outdoors.waterDepth(position: Vector3): number
	if position.Y > LOWEST_CAVE_Y then
		local level = Clock.caveWater()
		if level == nil or not Island.isInCave(position) then
			return 0
		end
		return Flood.depth(level, position.Y)
	end
	return Flood.depth(Clock.flood(), position.Y)
end

function Outdoors.wind(position: Vector3): number
	local signal = Clock.windSignal()
	return if signal > 0 then Wind.strength(signal, Island.getArea(position)) else 0
end

-- The player's own device does the pushing, because it moves the character.
local function showWind(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local felt = 0
	if Clock.windSignal() > 0 and root and root:IsA("BasePart") then
		local position = root.Position
		if not Building.isIndoors(position) and not Island.isInCave(position) then
			felt = Outdoors.wind(position) * Classes.getBonus(player.UserId, "WindResist")
		end
	end
	player:SetAttribute(Messages.windFelt, felt)
end

local function drownFires()
	if Clock.flood() == nil then
		return
	end
	for _, fire in Inventory.getFires() do
		if Outdoors.waterDepth(fire:GetPivot().Position) > 0 then
			fire:Destroy()
		end
	end
end

function Outdoors.start()
	task.spawn(function()
		while true do
			for _, player in Match.getPlayers() do
				showWind(player)
			end
			drownFires()
			task.wait(UPDATE_SECONDS)
		end
	end)
end

return Outdoors
