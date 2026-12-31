--!strict
-- Everything that can be gathered: which places are in use, what is left there, and growing back.
--
-- One loop does a few milliseconds of work at a time, so a full island never freezes the server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Resources)
local Fish = require(ReplicatedStorage.Shared.Config.Fish)
local Messages = require(ReplicatedStorage.Shared.Resources.Messages)
local RegrowQueue = require(ReplicatedStorage.Shared.Resources.RegrowQueue)
local SpotShare = require(ReplicatedStorage.Shared.Resources.SpotShare)

local Island = require(script.Parent.Parent.Island)
local Match = require(script.Parent.Parent.Match)
local Fires = require(script.Parent.Fires)
local SpotModels = require(script.Parent.SpotModels)

export type Spot = {
	id: number,
	kind: string,
	-- Which model it has now, like Pine or Tilapia.
	look: string,
	place: CFrame,
	left: number,
	-- How far the notch in a tree is turned, in radians. Nil until the first hit.
	facing: number?,
	-- What is in the world for it. Nil until it has grown for the first time.
	root: BasePart?,
}

local Spots = {}

-- What a grown tree and everything else needs to be free around it.
local TREE_ROOM = Vector3.new(8, 20, 8)
local PLANT_ROOM = Vector3.new(4, 4, 4)
-- Folders that players fill. Nothing grows into these.
local PLAYER_MADE = { "Houses", "LooseBauls" }
-- Between a siga and anything that grows.
local FIRE_GAP = 6

local folder = Instance.new("Folder")
folder.Name = "ResourceSpots"

local spots: { Spot } = {}
-- Kind -> places that no spot uses.
local unused: { [string]: { CFrame } } = {}
-- Kind -> how many spots exist.
local amounts: { [string]: number } = {}
local totals: { [string]: number } = {}
local queue = RegrowQueue.new()
local mostPlayers = 0
local isFast = false
local random = Random.new()

local function growAfter(seconds: number): number
	return os.clock() + (if isFast then math.min(seconds, Config.growing.testSeconds) else seconds)
end

local function scaleOf(spot: Spot): number
	return SpotShare.size(spot.kind, spot.id)
end

local function isFree(kind: string, place: CFrame): boolean
	-- Searching for parts doesn't find a siga, because its parts are only there to look at.
	if Fires.isWithin(place.Position, FIRE_GAP) then
		return false
	end
	local inTheWay: { Instance } = {}
	for _, name in PLAYER_MADE do
		local made = Workspace:FindFirstChild(name)
		if made then
			table.insert(inTheWay, made)
		end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(inTheWay, player.Character)
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = inTheWay
	params.MaxParts = 1
	local room = if kind == "Kahoy" then TREE_ROOM else PLANT_ROOM
	local middle = place * CFrame.new(0, room.Y / 2, 0)
	return #Workspace:GetPartBoundsInBox(middle, room, params) == 0
end

-- The spot's own place if it's free, or else an unused one. Nil when all of them are taken.
local function findPlace(spot: Spot): CFrame?
	if isFree(spot.kind, spot.place) then
		return spot.place
	end
	local others = unused[spot.kind]
	for _ = 1, math.min(Config.growing.triesElsewhere, #others) do
		local place = table.remove(others, 1) :: CFrame
		if isFree(spot.kind, place) then
			table.insert(others, spot.place)
			return place
		end
		table.insert(others, place)
	end
	return nil
end

local function grow(spot: Spot)
	local place = findPlace(spot)
	if place == nil then
		queue:add(spot.id, growAfter(Config.growing.retrySeconds))
		return
	end
	if spot.root then
		spot.root:Destroy()
	end
	spot.place = place
	spot.left = SpotShare.pieces(spot.kind, spot.id)
	spot.facing = nil
	spot.look = SpotModels.lookOf(spot.kind, spot.id, place, scaleOf(spot))
	local golden = Fish.golden
	if
		spot.look == golden.insteadOf
		and random:NextNumber() < (if isFast then golden.testChance else golden.chance)
	then
		spot.look = golden.look
		-- Never more than one, however large it is.
		spot.left = 1
	end
	local root = SpotModels.make(spot.kind, spot.look, place, scaleOf(spot))
	root:SetAttribute(Messages.spotLook, spot.look)
	root:SetAttribute(Messages.spotId, spot.id)
	root:SetAttribute(Messages.spotKind, spot.kind)
	root:SetAttribute(Messages.spotLeft, spot.left)
	CollectionService:AddTag(root, Messages.spotTag)
	root.Parent = folder
	spot.root = root
end

-- More players, more spots. None go away when someone leaves.
local function addForPlayers()
	local players = #Match.getPlayers()
	if players <= mostPlayers then
		return
	end
	mostPlayers = players
	for kind in Config.spots do
		local goal = SpotShare.amount(kind, players, totals[kind])
		while amounts[kind] < goal and #unused[kind] > 0 do
			local spot: Spot = {
				id = #spots + 1,
				kind = kind,
				look = kind,
				place = table.remove(unused[kind], 1) :: CFrame,
				left = 0,
				facing = nil,
				root = nil,
			}
			spots[spot.id] = spot
			amounts[kind] += 1
			queue:add(spot.id, os.clock())
		end
	end
end

-- A spot that has something left, or nil. `id` comes from a client.
function Spots.get(id: any): Spot?
	local spot = if type(id) == "number" then spots[id] else nil
	return if spot and spot.left > 0 then spot else nil
end

-- Takes one piece out of a spot, for a player who stands at `from`.
function Spots.takeOne(spot: Spot, from: Vector3)
	spot.left -= 1
	local root = spot.root
	if root == nil then
		return
	end
	root:SetAttribute(Messages.spotLeft, spot.left)
	local side = spot.place:PointToObjectSpace(from)
	local facing = spot.facing or math.atan2(-side.X, -side.Z)
	spot.facing = facing
	local left, look, place, scale = spot.left, spot.look, spot.place, scaleOf(spot)
	-- The piece comes off when the tool hits, not when the swing starts.
	task.delay(Config.swing.hitSeconds, function()
		if spot.root ~= root then
			return
		elseif left > 0 then
			local total = SpotShare.pieces(spot.kind, spot.id)
			SpotModels.chip(root, look, place, scale, left, total, facing)
		else
			SpotModels.useUp(root, look, place, scale)
		end
	end)
	if left <= 0 then
		queue:add(spot.id, growAfter(Config.spots[spot.kind].growSeconds))
	end
end

-- For testing: the nearest one of a kind that is further than `awayFrom` from a point.
function Spots.nextOf(kind: string, from: Vector3, awayFrom: number): Vector3?
	local best: Vector3?
	local bestDistance = math.huge
	for _, spot in spots do
		local distance = (spot.place.Position - from).Magnitude
		if
			spot.kind == kind
			and spot.root
			and spot.left > 0
			and distance > awayFrom
			and distance < bestDistance
		then
			best = spot.place.Position
			bestDistance = distance
		end
	end
	return best
end

-- For testing: everything grows back within a few seconds.
function Spots.setFast(fast: boolean)
	isFast = fast
	if fast then
		queue:hurry(growAfter(0))
	end
end

function Spots.start()
	folder.Parent = Workspace
	SpotModels.start()
	for kind in Config.spots do
		unused[kind] = Island.getResourceSpots(kind)
		totals[kind] = #unused[kind]
		amounts[kind] = 0
	end
	Match.playerJoined:connect(addForPlayers)

	task.spawn(function()
		while true do
			task.wait(Config.growing.updateSeconds)
			local startedAt = os.clock()
			while os.clock() - startedAt < Config.growing.updateBudget do
				local id = queue:pop(startedAt)
				if id == nil then
					break
				end
				grow(spots[id])
			end
		end
	end)
end

return Spots
