--!strict
-- Where the merchant's lost dog hides, and the way it ran from the camp. The server picks the place, and every
-- screen works out the same way for the paw prints.

local CampPaths = require("./CampPaths")
local Carnation = require("./Carnation")
local Config = require("../Config/Island")
local Landslides = require("./Landslides")
local LostDog = require("../Config/LostDog")
local NumberStream = require("./NumberStream")
local Shape = require("./Shape")
local Zones = require("./Zones")

type Path = CampPaths.Path
type Spot = CampPaths.Spot
type Square = { x: number, z: number, cost: number, before: Square?, isDone: boolean }

local LostDogWay = {}

local rule = LostDog.way
local shop = Config.shop
local TRIES = 4000
-- In front of the camp, where the trail begins too.
LostDogWay.START = { -9, 25 } :: Spot
local NEXT = { -1, 0, 1 }
local WATER_SIDES = { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local ROUNDINGS = 2

-- The camp's front points along the x of the island. See ShopCamp.
function LostDogWay.toCamp(x: number, z: number): Spot
	return { shop.z - z, x - shop.x }
end

function LostDogWay.toIsland(spot: Spot): (number, number)
	return shop.x + spot[2], shop.z - spot[1]
end

function LostDogWay.canHideAt(x: number, z: number): boolean
	local home = shop.trail[#shop.trail]
	if
		Shape.distance(x, z, shop.x, shop.z) > LostDog.farthest
		or Shape.distance(x, z, home.x, home.z) < LostDog.fromTrailEnd
		or Zones.areaAt(x, z) ~= "Hills"
		or Shape.terraceShare(x, z) > 0
	then
		return false
	end
	return Shape.slopeAt(x, z) <= LostDog.steepest
		and Zones.canBuildAt(x, Shape.heightAt(x, z), z)
		and not Landslides.isRiskAt(x, z)
end

-- `taken` holds the trees and rocks that players gather.
function LostDogWay.pickSpot(seed: number, taken: { Carnation.Spot }): Carnation.Spot?
	local random = NumberStream.new(seed)
	for _ = 1, TRIES do
		local x = shop.x + (random() * 2 - 1) * LostDog.farthest
		local z = shop.z + (random() * 2 - 1) * LostDog.farthest
		if LostDogWay.canHideAt(x, z) and Carnation.isFree(x, z, taken, LostDog.clearance) then
			return { x = x, y = Shape.heightAt(x, z), z = z }
		end
	end
	return nil
end

-- How much longer a stud feels here, or nil where a dog can't run.
local function effortAt(x: number, z: number): number?
	local home = shop.trail[#shop.trail]
	if
		Shape.distance(x, z, shop.x, shop.z) < rule.aroundCamp
		or Shape.distance(x, z, home.x, home.z) < rule.aroundCamp
	then
		return nil
	end
	for _, side in WATER_SIDES do
		local nearX, nearZ = x + side[1] * rule.fromWater, z + side[2] * rule.fromWater
		local height = Shape.heightAt(nearX, nearZ)
		if height < Shape.waterLevelAt(nearX, nearZ, height) then
			return nil
		end
	end
	local slope = Shape.slopeAt(x, z)
	if slope > rule.steepest then
		return nil
	end
	-- Slow waves over the land make some of it more tempting, so the way isn't a straight line.
	local tempting = 0.5 + 0.25 * (math.sin(x / 23 + z / 41) + math.sin(z / 19 - x / 37))
	return 1 + rule.wander * tempting + math.max(slope - rule.gentle, 0) / 8
end

-- Cuts the corners off.
local function rounded(path: Path): Path
	local result: Path = { path[1] }
	for index = 1, #path - 1 do
		local a, b = path[index], path[index + 1]
		if index > 1 then
			table.insert(result, { a[1] * 0.75 + b[1] * 0.25, a[2] * 0.75 + b[2] * 0.25 })
		end
		if index < #path - 1 then
			table.insert(result, { a[1] * 0.25 + b[1] * 0.75, a[2] * 0.25 + b[2] * 0.75 })
		end
	end
	table.insert(result, path[#path])
	return result
end

-- From the camp to the dog, in the places of the camp. Nil if there is no way, or only a very long one.
-- Slow, so call it once per place.
function LostDogWay.find(x: number, z: number): Path?
	local startX, startZ = LostDogWay.toIsland(LostDogWay.START)
	local size = rule.square
	local goalX, goalZ = math.round((x - startX) / size), math.round((z - startZ) / size)
	local squares: { [string]: Square } = {}
	local efforts: { [string]: number } = {}
	local first: Square = { x = 0, z = 0, cost = 0, before = nil, isDone = false }
	squares["0,0"] = first
	local open: { Square } = { first }
	local last: Square? = nil
	while #open > 0 do
		-- The most promising one: what it took to get here, and at least the straight way from here.
		local best, bestTotal = 1, math.huge
		for index, square in open do
			local total = square.cost + Shape.distance(square.x, square.z, goalX, goalZ)
			if total < bestTotal then
				best, bestTotal = index, total
			end
		end
		local current = open[best]
		open[best] = open[#open]
		table.remove(open)
		if current.x == goalX and current.z == goalZ then
			last = current
			break
		elseif bestTotal * size > rule.longest * (1 + rule.wander) then
			return nil
		end
		current.isDone = true
		for _, sideX in NEXT do
			for _, sideZ in NEXT do
				local nextX, nextZ = current.x + sideX, current.z + sideZ
				local key = `{nextX},{nextZ}`
				local square = squares[key]
				if square and square.isDone then
					continue
				end
				local effort = efforts[key]
				if effort == nil then
					effort = effortAt(startX + nextX * size, startZ + nextZ * size) or math.huge
					efforts[key] = effort
				end
				local cost = current.cost + Shape.distance(0, 0, sideX, sideZ) * effort
				if cost == math.huge then
					continue
				elseif square == nil then
					local new: Square =
						{ x = nextX, z = nextZ, cost = cost, before = current, isDone = false }
					squares[key] = new
					table.insert(open, new)
				elseif cost < square.cost then
					square.cost, square.before = cost, current
				end
			end
		end
	end
	if last == nil then
		return nil
	end

	local path: Path = { LostDogWay.toCamp(x, z) }
	-- The first and last squares are next to the camp and the dog, and would only make a kink.
	local square = last.before
	while square and square.before do
		table.insert(path, 1, LostDogWay.toCamp(startX + square.x * size, startZ + square.z * size))
		square = square.before
	end
	table.insert(path, 1, LostDogWay.START)
	for _ = 1, ROUNDINGS do
		path = rounded(path)
	end
	return if CampPaths.length(path) <= rule.longest then path else nil
end

return LostDogWay
