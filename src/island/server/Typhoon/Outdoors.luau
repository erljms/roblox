--!strict
-- The weather at each player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Flood = require(ReplicatedStorage.Shared.Typhoon.Flood)
local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local Tide = require(ReplicatedStorage.Shared.Typhoon.Tide)
local Wind = require(ReplicatedStorage.Shared.Typhoon.Wind)

local Building = require(script.Parent.Parent.Building)
local Classes = require(script.Parent.Parent.Classes)
local Clock = require(script.Parent.Clock)
local Island = require(script.Parent.Parent.Island)
local Match = require(script.Parent.Parent.Match)
local Sigas = require(script.Parent.Sigas)
local Stumbles = require(script.Parent.Stumbles)

local Outdoors = {}

local UPDATE_SECONDS = 0.5
-- The iron cave is far above the flood, so points below this can't be in it.
local LOWEST_CAVE_Y = 80
local FEET_BELOW_MIDDLE = Vector3.new(0, 3, 0)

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

function Outdoors.seaY(position: Vector3): number
	local level = Clock.seaDrop()
	return Tide.seaY(if level then level.y else 0, position.X, position.Z)
end

function Outdoors.wind(position: Vector3): number
	local signal = Clock.windSignal()
	return if signal > 0 then Wind.strength(signal, Island.getArea(position)) else 0
end

-- The player's own device changes their speed, because it moves the character.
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
	if felt > 0 and root and root:IsA("BasePart") then
		local water = Outdoors.waterDepth(root.Position - FEET_BELOW_MIDDLE)
		Stumbles.check(player, root, felt, water, UPDATE_SECONDS)
	end
end

function Outdoors.start()
	Stumbles.start()
	task.spawn(function()
		while true do
			for _, player in Match.getPlayers() do
				showWind(player)
			end
			Sigas.update(UPDATE_SECONDS, Outdoors.waterDepth)
			task.wait(UPDATE_SECONDS)
		end
	end)
end

return Outdoors
