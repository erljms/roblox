--!strict
-- Whether a piece may go somewhere: what's already there, support, the ground, other houses and things in
-- the way. The server decides with this, and the preview uses it to turn green or red.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Building"))
local Island = Shared:WaitForChild("Island")
local Landslides = require(Island:WaitForChild("Landslides"))
local Zones = require(Island:WaitForChild("Zones"))
local Grid = require(script.Parent:WaitForChild("Grid"))
local PieceModels = require(script.Parent:WaitForChild("PieceModels"))
local Support = require(script.Parent:WaitForChild("Support"))

export type HouseState = {
	place: Grid.HousePlace,
	-- By Grid.key.
	slots: Support.Pieces,
	-- Every key that a piece takes up.
	claimed: { [string]: boolean },
	onGround: { [string]: boolean },
}
export type Answer = {
	-- Nil when the piece may go there.
	problem: string?,
	-- The ground holds it up.
	isOnGround: boolean,
	-- From the bottom of the first floor to the ground, for posts and ladders.
	length: number?,
}

local Site = {}

-- The server puts all houses in this folder, each in a folder of its own.
Site.HOUSES = "Houses"
-- Each client puts its plants and decorative rocks in this folder. The server doesn't have them, and they hide
-- under a house, so they are never in the way.
Site.SCENERY = "Scenery"

local GROUND_FROM = 150
local GROUND_REACH = 400
-- The ground may stick this far through a floor before it counts.
local GROUND_SLACK = 0.2
-- Pieces that touch things exactly at their edge aren't in the way.
local SHRINK = Vector3.new(0.4, 0.4, 0.4)
local SMALLEST = Vector3.new(0.2, 0.2, 0.2)
-- These may go where someone stands, because they only lift or cover them.
local OVER_PLAYERS = { Floor = true, Roof = true }

local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.IgnoreWater = true
onlyTerrain.FilterDescendantsInstances = { Workspace.Terrain }

function Site.groundAt(x: number, y: number, z: number): number?
	local from = Vector3.new(x, y + GROUND_FROM, z)
	local hit = Workspace:Raycast(from, Vector3.new(0, -GROUND_REACH, 0), onlyTerrain)
	return if hit then hit.Position.Y else nil
end

-- The places on the ground plan that a piece reaches: its middle, then its corners or ends.
local function footprint(house: Grid.HousePlace, slot: Grid.Slot): { { number } }
	local at = Grid.toWorld(house, slot)
	local points = { { at.x, at.z } }
	local offsets: { { number } } = {}
	local half = Config.square / 2
	if
		slot.kind == "Floor"
		or slot.kind == "Roof"
		or (slot.kind == "Stairs" and slot.storey > 0)
	then
		offsets = { { -half, -half }, { half, -half }, { -half, half }, { half, half } }
	elseif Grid.isWall(slot.kind) then
		offsets = { { -half, 0 }, { half, 0 } }
	end
	for _, offset in offsets do
		local x, z = Grid.pointToWorld(at, offset[1], offset[2])
		table.insert(points, { x, z })
	end
	return points
end

-- Where a new house goes when its first piece is a floor or post at this spot. Nil without ground there.
function Site.firstPlace(
	kind: string,
	x: number,
	y: number,
	z: number,
	lift: number,
	turn: number
): (Grid.HousePlace?, Grid.Slot?)
	if kind == "Post" then
		local ground = Site.groundAt(x, y, z)
		if ground == nil then
			return nil, nil
		end
		-- The post is a corner of the first square.
		local half = Config.square / 2
		local middleX, middleZ = Grid.pointToWorld({ x = x, y = 0, z = z, turn = turn }, half, half)
		return { x = middleX, y = ground + lift, z = middleZ, turn = turn }, {
			kind = "Post",
			x = 0,
			z = 0,
			storey = 0,
		}
	end

	local place: Grid.HousePlace = { x = x, y = y, z = z, turn = turn }
	local slot: Grid.Slot = { kind = "Floor", x = 0, z = 0, storey = 1 }
	local highest = -math.huge
	for _, point in footprint(place, slot) do
		local ground = Site.groundAt(point[1], y, point[2])
		if ground == nil then
			return nil, nil
		end
		highest = math.max(highest, ground)
	end
	place.y = highest + Config.floorThickness
	return place, slot
end

local function isNearOthers(middle: Vector3, slot: Grid.Slot, own: Instance?): boolean
	local houses = Workspace:FindFirstChild(Site.HOUSES)
	if houses == nil then
		return false
	end
	local onlyHouses = OverlapParams.new()
	onlyHouses.FilterType = Enum.RaycastFilterType.Include
	onlyHouses.FilterDescendantsInstances = { houses }
	local size = PieceModels.size(slot)
	local radius = Config.gapToOthers + math.max(size.X, size.Z) / 2
	for _, part in Workspace:GetPartBoundsInRadius(middle, radius, onlyHouses) do
		if own == nil or not part:IsDescendantOf(own) then
			return true
		end
	end
	return false
end

local function isBlocked(
	cframe: CFrame,
	size: Vector3,
	slot: Grid.Slot,
	ignore: { Instance }
): boolean
	local others = OverlapParams.new()
	others.FilterType = Enum.RaycastFilterType.Exclude
	others.FilterDescendantsInstances = ignore
	for _, part in Workspace:GetPartBoundsInBox(cframe, (size - SHRINK):Max(SMALLEST), others) do
		if part == Workspace.Terrain then
			continue
		end
		local model = part:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			if not OVER_PLAYERS[slot.kind] then
				return true
			end
		elseif part.CanCollide then
			return true
		end
	end
	return false
end

-- True where the piece may stand, but a landslide could take it.
function Site.isRisky(house: Grid.HousePlace, slot: Grid.Slot): boolean
	local at = Grid.toWorld(house, slot)
	return Landslides.isRiskAt(at.x, at.z)
end

-- `own` is the house's folder. `ignore` has more things that aren't in the way, like the preview itself.
function Site.check(
	house: HouseState,
	slot: Grid.Slot,
	own: Instance?,
	ignore: { Instance }?
): Answer
	local place = house.place
	local answer: Answer = { problem = nil, isOnGround = false, length = nil }
	local function refuse(problem: string): Answer
		answer.problem = problem
		return answer
	end

	for _, key in Grid.claims(slot) do
		if house.claimed[key] then
			return refuse("Something is already there")
		end
	end

	local points = footprint(place, slot)
	local grounds: { number } = {}
	for index, point in points do
		local ground = Site.groundAt(point[1], place.y, point[2])
		if ground == nil then
			return refuse("You can't build here")
		end
		grounds[index] = ground
	end

	local underside = place.y - Config.floorThickness
	if slot.storey == 0 then
		answer.length = underside - grounds[1]
		answer.isOnGround = slot.kind == "Post"
	elseif slot.kind == "Floor" and slot.storey == 1 then
		answer.isOnGround = underside - grounds[1] <= Config.floorGap
	end

	local key = Grid.key(slot)
	local slots = table.clone(house.slots)
	slots[key] = slot
	local onGround = house.onGround
	if answer.isOnGround then
		onGround = table.clone(onGround)
		onGround[key] = true
	end
	if not Support.standing(slots, onGround)[key] then
		-- Says what to do, because a floor beside a raised post looks like it should hold.
		local isCover = slot.kind == "Floor" or slot.kind == "Roof"
		return refuse(if isCover then "Needs 2 posts or walls under it" else "Needs support")
	end

	local length = if answer.length then math.max(answer.length, Config.shortestPost) else nil
	local cframe = PieceModels.cframe(place, slot, length)
	for index, point in points do
		local canBuild = Zones.canBuildAt(point[1], cframe.Position.Y, point[2])
			and Zones.canBuildAt(point[1], grounds[index], point[2])
		if not canBuild then
			return refuse("You can't build here")
		end
	end
	if isNearOthers(cframe.Position, slot, own) then
		return refuse("Too close to another house")
	end

	if answer.length then
		if answer.length < Config.shortestPost then
			return refuse("The ground is in the way")
		elseif answer.length > Config.longestPost then
			return refuse("Too high above the ground")
		end
	else
		local floorTop = place.y + (slot.storey - 1) * Config.storey
		for _, ground in grounds do
			if ground > floorTop + GROUND_SLACK then
				return refuse("The ground is in the way")
			end
		end
	end

	local notInTheWay: { Instance } = if ignore then table.clone(ignore) else {}
	if own then
		table.insert(notInTheWay, own)
	end
	local scenery = Workspace:FindFirstChild(Site.SCENERY)
	if scenery then
		table.insert(notInTheWay, scenery)
	end
	if isBlocked(cframe, PieceModels.size(slot, length), slot, notInTheWay) then
		return refuse("Something is in the way")
	end
	return answer
end

return Site
