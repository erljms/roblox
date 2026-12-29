--!strict
-- The sea that pulls back before a typhoon: fish that stay behind on the sand, and people who are still there when
-- the water returns. Screens lower the water themselves.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Beach)
local Loot = require(ReplicatedStorage.Shared.Typhoon.Loot)
local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local PlantCopy = require(ReplicatedStorage.Shared.Island.PlantCopy)
local Resources = require(ReplicatedStorage.Shared.Config.Resources)
local SeaCreatures = require(ReplicatedStorage.Shared.Island.SeaCreatures)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local Tide = require(ReplicatedStorage.Shared.Typhoon.Tide)

local BeachFinds = require(script.Parent.BeachFinds)
local Clock = require(script.Parent.Clock)
local Inventory = require(script.Parent.Parent.Inventory)
local Match = require(script.Parent.Parent.Match)
local Notices = require(script.Parent.Notices)
local PlantModels = require(script.Parent.Parent.Island.PlantModels)
local Stumbles = require(script.Parent.Stumbles)

-- A fish that will lie at this place while the sand there is bare.
type Fish = { place: CFrame, kind: string, remove: (() -> ())? }

local Sea = {}

local rule = Config.sea
local KINDS = { "Bangus", "MayaMaya", "LapuLapu" }
local FEET_BELOW_MIDDLE = 3
-- Further below the bare sand than this, they already swam in the sea.
local SWIMMING_BELOW = 1.5
local LYING_HEIGHT = 0.35

local random = Random.new()
local models: Folder? = nil
local fish: { Fish } = {}
local swept: { [number]: boolean } = {}

local function planFish()
	local positions = BeachFinds.positions()
	if #positions == 0 then
		return
	end
	for index = 1, Loot.fishCount(#positions) do
		local near = positions[(index - 1) % #positions + 1]
		local place = BeachFinds.placeNear(near, Config.fish.spread, Config.fish.inland)
		if place then
			table.insert(fish, { place = place, kind = KINDS[random:NextInteger(1, #KINDS)] })
		end
	end
end

local function takeFish(player: Player, kind: string): boolean
	-- Until each kind of fish is an item of its own, all of them are the same Isda.
	local item = if Resources.items[kind] then kind else "Fish"
	local got = Inventory.give(player.UserId, item, Config.fish.gives)
	Notices.send(
		player,
		if got > 0 then `+{got} {Resources.items[item].label}` else "Your bag is full"
	)
	return got > 0
end

local function showFish(one: Fish)
	local template = models and models:FindFirstChild(one.kind)
	if template == nil then
		return
	end
	local scale = random:NextNumber(Config.fish.scale[1], Config.fish.scale[2])
	local lying = one.place * CFrame.new(0, LYING_HEIGHT, 0) * CFrame.Angles(0, 0, math.rad(85))
	local model = PlantCopy.make(template :: PVInstance, lying, scale)
	CollectionService:AddTag(model, Messages.strandedFish)
	one.remove = BeachFinds.add({
		name = Resources.items.Fish.label,
		action = "Kunin",
		holdSeconds = Config.fish.holdSeconds,
		model = model,
		place = one.place,
		take = function(player)
			return takeFish(player, one.kind)
		end,
	})
end

-- Fish appear where the water has just left, and are gone when it is back.
local function updateFish(drop: number)
	for _, one in fish do
		local at = one.place.Position
		local isBare = Tide.seaY(drop, at.X, at.Z) < at.Y
		if isBare and one.remove == nil then
			showFish(one)
		elseif not isBare and one.remove then
			one.remove()
		end
	end
end

local function clear()
	for _, one in fish do
		if one.remove then
			one.remove()
		end
	end
	table.clear(fish)
	table.clear(swept)
end

-- True for someone who stood on the bare sand and has the water around them now.
local function isCaught(position: Vector3, drop: number): boolean
	if Shape.distanceInland(position.X, position.Z) >= 0 then
		return false
	end
	local feet = position.Y - FEET_BELOW_MIDDLE
	return feet > -rule.drop - SWIMMING_BELOW
		and Tide.seaY(drop, position.X, position.Z) - feet >= rule.sweepDepth
end

local function sweep(drop: number)
	for _, player in Match.getPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if
			swept[player.UserId]
			or not Match.canAct(player.UserId)
			or root == nil
			or not root:IsA("BasePart")
			or not isCaught(root.Position, drop)
		then
			continue
		end
		swept[player.UserId] = true
		Stumbles.stumble(player)
		player:SetAttribute(Messages.sweptAt, Workspace:GetServerTimeNow())
		Notices.send(player, "The sea came back and swept you away! Swim to the beach")
	end
end

function Sea.start()
	task.spawn(function()
		local shapes = {}
		for _, kind in KINDS do
			shapes[kind] = SeaCreatures.kinds[kind].model
		end
		models = PlantModels.build(shapes)
	end)
	task.spawn(function()
		local isLow = false
		while true do
			local level = Clock.seaDrop()
			if level and not isLow then
				planFish()
			elseif level == nil and isLow then
				clear()
			end
			isLow = level ~= nil
			if level then
				updateFish(level.y)
				if level.speed < 0 then
					sweep(level.y)
				end
			end
			task.wait(rule.checkSeconds)
		end
	end)
end

return Sea
