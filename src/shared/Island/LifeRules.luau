--!strict
-- Where the small animals and the waves can be, and how they move. Plain math, so tests can check it.

local Config = require("../Config/Life")
local Island = require("../Config/Island")
local RiverFlow = require("./RiverFlow")
local Shape = require("./Shape")
local Surface = require("./Surface")

local LifeRules = {}

local SHORE_STEPS = 4
-- Waves keep away from the river's mouth, where they would roll into the river.
local MOUTH_GAP = 40
-- When a wave gets to the shore, as a share of its time.
local LANDS_AT = 0.62

local waves = Config.waves

-- Grass on dry ground, for birds and fireflies.
function LifeRules.isMeadow(x: number, z: number): boolean
	local height = Shape.heightAt(x, z)
	if height < Shape.waterLevelAt(x, z, height) + 0.5 then
		return false
	end
	local material = Surface.materialAt(x, z, height, Shape.slopeAt(x, z))
	return material == "Grass" or material == "LeafyGrass"
end

-- Dry sand near the sea, for crabs.
function LifeRules.isBeach(x: number, z: number): boolean
	local inland = Shape.distanceInland(x, z)
	if inland < Config.crabs.from or inland > Config.crabs.to then
		return false
	end
	local height = Shape.heightAt(x, z)
	return height > Island.seaLevel + 0.3
		and Surface.materialAt(x, z, height, Shape.slopeAt(x, z)) == "Sand"
end

-- Deep enough for a fish that jumps, and not inside the falling water.
function LifeRules.canJump(x: number, z: number): boolean
	local pool = Island.river.path[1]
	return Shape.heightAt(x, z) < Island.seaLevel - Config.jumpers.deepest
		and Shape.distance(x, z, pool.x, pool.z) > 30
end

-- How high a jumping fish is, and how steep it looks up in degrees. `share` is how much of the jump is over.
function LifeRules.jump(share: number): (number, number)
	local rule = Config.jumpers
	local height = 4 * share * (1 - share) * rule.height
	local climb = 4 * (1 - 2 * share) * rule.height
	return height, math.deg(math.atan2(climb, rule.length))
end

-- The point in this direction from the middle of the island that is this far inland. The angle is in radians.
function LifeRules.shoreAt(angle: number, inland: number): (number, number)
	local x, z = math.cos(angle), math.sin(angle)
	local distance = Island.coast.radius
	for _ = 1, SHORE_STEPS do
		distance += Shape.distanceInland(x * distance, z * distance) - inland
	end
	return x * distance, z * distance
end

function LifeRules.hasWaves(x: number, z: number): boolean
	return Shape.distanceToRiver(x, z) > MOUTH_GAP
end

-- How far inland a wave is, and how see-through, `share` of the way through its time. It slows down on the sand and
-- slides back a little.
function LifeRules.wave(share: number): (number, number)
	local inland: number
	if share < LANDS_AT then
		inland = waves.from * (1 - share / LANDS_AT)
	else
		local up = (share - LANDS_AT) / (1 - LANDS_AT)
		inland = waves.to * math.sin(up * math.pi * 0.72)
	end
	local fadeIn = math.clamp(share / 0.25, 0, 1)
	local fadeOut = math.clamp((1 - share) / 0.3, 0, 1)
	return inland, 1 - 0.8 * math.min(fadeIn, fadeOut)
end

-- Whether the wave got to the shore between two moments of its time.
function LifeRules.landed(before: number, now: number): boolean
	return before < LANDS_AT and now >= LANDS_AT
end

-- A place above the river near the camera for a dragonfly, or nil when the river is too far away. Takes three random
-- numbers from 0 to 1.
function LifeRules.overRiver(
	x: number,
	z: number,
	a: number,
	b: number,
	c: number
): (number?, number, number)
	local rule = Config.dragonflies
	if Shape.distanceToRiver(x, z) > rule.reach then
		return nil, 0, 0
	end
	local path = RiverFlow.river
	-- Not in the spray of the waterfall, or over the sea.
	local first, last = 60, RiverFlow.length(path) - 60
	local along = RiverFlow.nearest(path, x, z) + (a * 2 - 1) * rule.reach
	local atX, atZ =
		RiverFlow.pointAt(path, math.clamp(along, first, last), (b * 2 - 1) * rule.side)
	local up = rule.height[1] + (rule.height[2] - rule.height[1]) * c
	return atX, Island.seaLevel + up, atZ
end

export type Room = { x: number, z: number, floor: number, ceiling: number }

-- The rooms of the iron cave. Each is listed as two points.
function LifeRules.rooms(): { Room }
	local cave = Island.cave
	local rooms: { Room } = {}
	local first: Island.CavePoint? = nil
	for _, point in cave.points do
		if point.radius < cave.roomRadius then
			first = nil
		elseif first == nil then
			first = point
		else
			table.insert(rooms, {
				x = (first.x + point.x) / 2,
				z = (first.z + point.z) / 2,
				floor = point.floor,
				ceiling = point.floor + cave.centerHeight + point.radius,
			})
		end
	end
	return rooms
end

-- How bright a firefly is at a moment, from 0 to 1. Each has its own offset.
function LifeRules.blink(now: number, offset: number): number
	local wave = math.sin((now / Config.fireflies.blinkSeconds + offset) * 2 * math.pi)
	return math.clamp(wave * 1.6 + 0.3, 0, 1)
end

return LifeRules
