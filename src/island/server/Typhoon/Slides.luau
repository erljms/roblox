--!strict
-- Landslides in long rain: in the marked areas, and under houses on the slope below the hills.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Typhoon)
local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Signal = require(ReplicatedStorage.Shared.Signal)

local Building = require(script.Parent.Parent.Building)
local Clock = require(script.Parent.Clock)
local Island = require(script.Parent.Parent.Island)
local Match = require(script.Parent.Parent.Match)

-- One place where the ground may come down. Houses are looked up when it starts to rumble.
type Slide = { at: number, box: BasePart? }

local Slides = {
	-- With the user id.
	hit = Signal.new() :: Signal.Signal<number>,
}

local rule = Config.landslides
-- More than any piece has.
local ALL_HEALTH = 1000000
-- A house on the slope is one place. Its rocks cover about this many studs to each side.
local HOUSE_REACH = 20

local random = Random.new()
local coming: { Slide } = {}
local remote: RemoteEvent? = nil

local function isInBox(box: BasePart, position: Vector3): boolean
	local at = box.CFrame:PointToObjectSpace(position)
	local half = box.Size / 2
	return math.abs(at.X) <= half.X and math.abs(at.Y) <= half.Y and math.abs(at.Z) <= half.Z
end

local function isInAnyBox(position: Vector3): boolean
	for _, box in Island.getLandslideAreas() do
		if isInBox(box, position) then
			return true
		end
	end
	return false
end

local function positionOf(model: Model): Vector3
	return model:GetBoundingBox().Position
end

local function catchPlayers(isCaught: (position: Vector3) -> boolean)
	for _, player in Match.getPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and isCaught(root.Position) then
			Slides.hit:fire(player.UserId)
		end
	end
end

-- Screens show the rumble and the falling rocks.
local function warnPlayers(middle: Vector3, reach: number)
	if remote then
		remote:FireAllClients(middle, reach, rule.rumbleSeconds)
	end
end

local function slideArea(box: BasePart)
	warnPlayers(box.Position, box.Size.X / 2)
	task.wait(rule.rumbleSeconds)
	catchPlayers(function(position)
		return isInBox(box, position)
	end)
	for _, model in Building.getPieces() do
		if isInBox(box, positionOf(model)) then
			Building.damage(model, ALL_HEALTH, "Landslide")
		end
	end
end

-- The pieces that stand over the slope below the hills, by house.
local function onSlope(): { [number]: { Model } }
	local houses: { [number]: { Model } } = {}
	for _, model in Building.getPieces() do
		local position = positionOf(model)
		if Island.isLandslideRisk(position) and not isInAnyBox(position) then
			local houseId = model:GetAttribute("HouseId") :: number
			houses[houseId] = houses[houseId] or {}
			table.insert(houses[houseId], model)
		end
	end
	return houses
end

local function slideHouse(houseId: number, pieces: { Model })
	local middle = Vector3.zero
	for _, model in pieces do
		middle += positionOf(model) / #pieces
	end
	warnPlayers(middle, HOUSE_REACH)
	task.wait(rule.rumbleSeconds)
	-- People may have built more meanwhile, or taken it down.
	local standing = onSlope()[houseId] or {}
	catchPlayers(function(position)
		for _, model in standing do
			if (positionOf(model) - position).Magnitude <= rule.reach then
				return true
			end
		end
		return false
	end)
	for _, model in standing do
		Building.damage(model, ALL_HEALTH, "Landslide")
	end
end

local function slideHouses()
	for houseId, pieces in onSlope() do
		if random:NextNumber() < rule.chance then
			task.spawn(slideHouse, houseId, pieces)
		end
	end
end

local function begin(slide: Slide)
	if slide.box then
		task.spawn(slideArea, slide.box)
	else
		slideHouses()
	end
end

local function planFor(startsAt: number, seconds: number)
	local function when(): number
		return startsAt + seconds * random:NextNumber(rule.earliest, rule.latest)
	end
	coming = { { at = when() } }
	for _, box in Island.getLandslideAreas() do
		if random:NextNumber() < rule.chance then
			table.insert(coming, { at = when(), box = box })
		end
	end
end

-- For the test buttons: everything that can slide does, right now. Returns what to tell the player, because mud
-- is only shown close by, and the slope below the hills only slides under houses.
function Slides.test(player: Player): string
	local character = player.Character
	local at = if character then character:GetPivot().Position else Vector3.zero
	local nearest = math.huge
	for _, box in Island.getLandslideAreas() do
		nearest = math.min(nearest, (box.Position - at).Magnitude)
		task.spawn(slideArea, box)
	end
	local houses = 0
	for houseId, pieces in onSlope() do
		houses += 1
		task.spawn(slideHouse, houseId, pieces)
	end
	local place = if nearest < Config.look.mud.showDistance
		then `The nearest is {math.round(nearest)} studs away`
		else `The nearest is {math.round(nearest)} studs away, too far to see. Press T, then Landslide`
	return `Every landslide area slides in {rule.rumbleSeconds} seconds. {place}. Houses on the slope: {houses}`
end

function Slides.start()
	remote = Remotes.create(Messages.landslide)
	Clock.event:connect(function(event)
		if event.kind == "Started" then
			local typhoon = Clock.typhoon()
			if typhoon and typhoon.rain == "Long" then
				planFor(typhoon.startsAt, typhoon.endsAt - typhoon.startsAt)
			end
		elseif event.kind == "Ended" then
			coming = {}
		end
	end)
	task.spawn(function()
		while true do
			local now = Clock.now()
			for index = #coming, 1, -1 do
				if now >= coming[index].at then
					begin(table.remove(coming, index) :: Slide)
				end
			end
			task.wait(1)
		end
	end)
end

return Slides
