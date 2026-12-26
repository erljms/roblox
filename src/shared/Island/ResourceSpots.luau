--!strict
-- Picks where resources grow in a match. The same seed always gives the same spots. Each list is
-- already shuffled, so using only the first part of it still spreads them out.

local Config = require("../Config/Island")
local Cave = require("./Cave")
local CaveStones = require("./CaveStones")
local NumberStream = require("./NumberStream")
local SeaFloor = require("./SeaFloor")
local Shape = require("./Shape")
local Shipwreck = require("./Shipwreck")
local Spawns = require("./Spawns")
local Zones = require("./Zones")

export type Kind = "Kahoy" | "Bato" | "Iron" | "Kogon" | "Strawberry" | "Kamote" | "Fish"
export type Spot = { x: number, y: number, z: number, turn: number }
type NextRandom = NumberStream.NextRandom
type HeightAt = (x: number, z: number) -> number?

local ResourceSpots = {}

ResourceSpots.kinds =
	{ "Kahoy", "Bato", "Iron", "Kogon", "Strawberry", "Kamote", "Fish" } :: { Kind }

local TRIES_PER_SPOT = 400
local CAVE_WALL_GAP = 3

local function isClear(x: number, z: number): boolean
	local gap = Config.spots.clearOfLandmarks
	for _, center in Spawns.groupCenters() do
		if Shape.distance(x, z, center.x, center.z) < gap then
			return false
		end
	end
	for _, place in Config.ruins do
		if Shape.distance(x, z, place.x, place.z) < gap then
			return false
		end
	end
	local cave = Config.cave
	if
		Shape.distanceToPath(cave.trail, x, z) < Config.spots.clearOfTrail
		or Shape.distanceToPath(Config.shop.trail, x, z) < Config.spots.clearOfTrail
		or Shape.distanceToPath(cave.yard.path, x, z) < gap
		or Shape.distanceToStream(x, z) < 5
		or Shape.terracePathShare(x, z) > 0
		or Shipwreck.isNear(x, z)
	then
		return false
	end
	for _, rock in Config.shop.hideRocks do
		if Shape.distance(x, z, rock.x, rock.z) < Config.spots.clearOfTrail then
			return false
		end
	end
	local shop, entrance = Config.shop, cave.points[1]
	return Shape.distance(x, z, shop.x, shop.z) >= gap
		and Shape.distance(x, z, entrance.x, entrance.z) >= gap
		and Shape.distanceToRiver(x, z) >= Config.spots.clearOfRiver
end

local function onGround(x: number, z: number, area: string): number?
	if Zones.areaAt(x, z) ~= area or not isClear(x, z) then
		return nil
	end
	if Shape.slopeAt(x, z) > Config.spots.maxSlope then
		return nil
	end
	return Shape.heightAt(x, z)
end

local function inField(x: number, z: number): boolean
	local field = Config.strawberryField
	return Shape.distance(x, z, field.x, field.z) < field.radius
end

local function onLowGround(x: number, z: number): number?
	local height = onGround(x, z, "Low")
	-- Beach sand is too bare for plants, and the field is only for strawberries.
	if height == nil or height < 5 or inField(x, z) then
		return nil
	end
	return height
end

local function inForest(x: number, z: number): number?
	local forest = Config.pineForest
	if Shape.distance(x, z, forest.x, forest.z) > forest.radius then
		return nil
	end
	return onGround(x, z, "Hills")
end

local function inHills(x: number, z: number): number?
	return onGround(x, z, "Hills")
end

local function inStrawberryField(x: number, z: number): number?
	return if inField(x, z) then onGround(x, z, "Low") else nil
end

local function inRiver(x: number, z: number): number?
	if Shape.distanceToRiver(x, z) > 10 or Shape.distanceInland(x, z) < 0 then
		return nil
	end
	return -2
end

-- Shellfish are never deeper than players at the surface can reach.
local DEEPEST_CATCH = -7.5

-- And never so close to the edge that they would stick out of the water.
local SHALLOWEST_CATCH = -1.5

-- Nearer to the banks than the fish, because the middle is too deep.
local function onRiverFloor(x: number, z: number): number?
	if Shape.distanceToRiver(x, z) > 20 or Shape.distanceInland(x, z) < 0 then
		return nil
	end
	local bed = Shape.heightAt(x, z)
	return if bed > DEEPEST_CATCH and bed < SHALLOWEST_CATCH then bed else nil
end

local function onSeaFloor(x: number, z: number): number?
	local inland = Shape.distanceInland(x, z)
	if inland > -9 or inland < -23 or Shipwreck.isNear(x, z) then
		return nil
	end
	return Shape.heightAt(x, z)
end

local function inShallowSea(x: number, z: number): number?
	local inland = Shape.distanceInland(x, z)
	if inland > -15 or inland < -75 or Shipwreck.isNear(x, z) then
		return nil
	end
	-- Deeper over the reefs, where players look for them, but still within reach from the surface.
	return math.clamp(Shape.heightAt(x, z) / 3, -7, -2)
end

local function inCaveRooms(x: number, z: number): number?
	for _, point in Config.cave.points do
		local reach = point.radius - CAVE_WALL_GAP
		-- The narrow tunnel stays clear so players can walk through.
		if
			point.radius >= Config.cave.roomRadius
			and Shape.distance(x, z, point.x, point.z) < reach
		then
			-- The floor slopes a little between rooms, so look for its real height here.
			return if CaveStones.isNear(x, z) then nil else Cave.floorAt(x, z, point.floor)
		end
	end
	return nil
end

-- Adds up to `amount` spots inside a square, keeping only places where heightAt returns a height.
local function scatter(
	spots: { Spot },
	random: NextRandom,
	rule: Config.SpotRule,
	amount: number,
	center: Config.Place,
	halfSize: number,
	heightAt: HeightAt
)
	local goal = #spots + amount
	for _ = 1, amount * TRIES_PER_SPOT do
		if #spots >= goal then
			return
		end
		local x = center.x + (random() * 2 - 1) * halfSize
		local z = center.z + (random() * 2 - 1) * halfSize

		local tooClose = false
		for _, spot in spots do
			if Shape.distance(x, z, spot.x, spot.z) < rule.spacing then
				tooClose = true
				break
			end
		end

		local y = if tooClose then nil else heightAt(x, z)
		if y then
			table.insert(spots, { x = x, y = y, z = z, turn = random() * 2 * math.pi })
		end
	end
end

local function shuffle(spots: { Spot }, random: NextRandom)
	for index = #spots, 2, -1 do
		local other = math.floor(random() * index) + 1
		spots[index], spots[other] = spots[other], spots[index]
	end
end

function ResourceSpots.pick(kind: Kind, seed: number): { Spot }
	-- Each kind gets its own numbers, or trees and stones would land on the same places.
	local random =
		NumberStream.new(seed * 7 + (table.find(ResourceSpots.kinds, kind) or 0) * 1000003)
	-- The first few numbers of nearby seeds look alike.
	for _ = 1, 10 do
		random()
	end

	local spots: { Spot } = {}
	local whole: Config.Place = { x = 0, z = 0 }
	local islandSize = Config.coast.radius + Config.coast.wobble
	local rule: Config.SpotRule = Config.spots.rules[kind]
	local alwaysUsed: { Spot } = {}

	if kind == "Kahoy" then
		local inForestAmount = math.round(rule.amount * Config.spots.forestShare)
		local forest = Config.pineForest
		scatter(spots, random, rule, inForestAmount, forest, forest.radius, inForest)
		local inHillsAmount = math.round(rule.amount * Config.spots.hillsShare)
		scatter(spots, random, rule, inHillsAmount, whole, islandSize, inHills)
		scatter(spots, random, rule, rule.amount - #spots, whole, islandSize, onLowGround)
	elseif kind == "Bato" then
		scatter(spots, random, rule, rule.amount, whole, islandSize, inHills)
	elseif kind == "Iron" then
		local points = Config.cave.points
		local first, last = points[1], points[#points]
		local middle = { x = (first.x + last.x) / 2, z = (first.z + last.z) / 2 }
		local halfLength = Shape.distance(first.x, first.z, last.x, last.z) / 2
		scatter(spots, random, rule, rule.amount, middle, halfLength + last.radius, inCaveRooms)
	elseif kind == "Strawberry" then
		local field = Config.strawberryField
		scatter(spots, random, rule, rule.amount, field, field.radius, inStrawberryField)
	elseif kind == "Fish" then
		local onFloorShare = Config.spots.onFloorShare
		local inRiverAmount = math.round(rule.amount * Config.spots.riverShare)
		local onRiverFloorAmount = math.round(inRiverAmount * onFloorShare)
		local wreck = Shipwreck.place()
		local reefX, reefZ = SeaFloor.findReef(wreck.x, wreck.z)
		local reef = Config.spots.reefFish
		scatter(spots, random, rule, onRiverFloorAmount, whole, islandSize, onRiverFloor)
		scatter(spots, random, rule, inRiverAmount - #spots, whole, islandSize, inRiver)
		local beforeReef = #spots
		local reefMiddle = { x = reefX, z = reefZ }
		scatter(spots, random, rule, reef.amount, reefMiddle, reef.radius, inShallowSea)
		table.move(spots, beforeReef + 1, #spots, 1, alwaysUsed)
		local onSeaFloorAmount = math.round((rule.amount - #spots) * onFloorShare)
		scatter(spots, random, rule, onSeaFloorAmount, whole, islandSize + 75, onSeaFloor)
		scatter(spots, random, rule, rule.amount - #spots, whole, islandSize + 75, inShallowSea)
	else
		scatter(spots, random, rule, rule.amount, whole, islandSize, onLowGround)
	end

	shuffle(spots, random)
	-- A match uses the first spots of the list, so these go to the front.
	for place, spot in alwaysUsed do
		local index = table.find(spots, spot) :: number
		spots[place], spots[index] = spots[index], spots[place]
	end
	return spots
end

return ResourceSpots
