--!strict
--!native
-- The shape of the island: how high the ground is anywhere, before caves. Plain math, so the server,
-- the client and the tests all get the same answer.

local Config = require("../Config/Island")

type Profile = { { number } }

local Shape = {}

-- Hills lower than this beside the river are a bank, not a rock wall.
local LOWEST_WALL = 12

-- Reads a height between the listed points of a profile. Past either end it stays flat.
local function readProfile(profile: Profile, distance: number): number
	local previous = profile[1]
	if distance <= previous[1] then
		return previous[2]
	end
	for index = 2, #profile do
		local point = profile[index]
		if distance < point[1] then
			local share = (distance - previous[1]) / (point[1] - previous[1])
			return previous[2] + (point[2] - previous[2]) * share
		end
		previous = point
	end
	return previous[2]
end

local function smoothStep(value: number): number
	local t = math.clamp(value, 0, 1)
	return t * t * (3 - 2 * t)
end

-- The offsets keep noise off whole numbers, where it is always 0, and make each use look different.
local function noise(x: number, z: number, size: number, offset: number): number
	return math.noise(x / size + offset, z / size + offset, offset)
end

function Shape.distance(x1: number, z1: number, x2: number, z2: number): number
	return math.sqrt((x1 - x2) ^ 2 + (z1 - z2) ^ 2)
end

-- How far inland a point is. Negative in the sea.
function Shape.distanceInland(x: number, z: number): number
	local coast = Config.coast
	local shore = coast.radius + coast.wobble * noise(x, z, coast.wobbleSize, 0.7)
	return shore - math.sqrt(x * x + z * z)
end

-- Distance to the nearest point of a path.
function Shape.distanceToPath(path: { Config.Place }, x: number, z: number): number
	local nearest = math.huge
	for index = 1, #path - 1 do
		local from, to = path[index], path[index + 1]
		local alongX, alongZ = to.x - from.x, to.z - from.z
		local share = ((x - from.x) * alongX + (z - from.z) * alongZ)
			/ (alongX * alongX + alongZ * alongZ)
		share = math.clamp(share, 0, 1)
		local distance = Shape.distance(x, z, from.x + alongX * share, from.z + alongZ * share)
		nearest = math.min(nearest, distance)
	end
	return nearest
end

-- Distance to the middle of the river.
function Shape.distanceToRiver(x: number, z: number): number
	return Shape.distanceToPath(Config.river.path, x, z)
end

-- Distance to the water of the stream above the waterfall. 0 or less is in the water.
function Shape.distanceToStream(x: number, z: number): number
	local stream = Config.stream
	local pond = stream.path[#stream.path]
	return math.min(
		Shape.distanceToPath(stream.path, x, z) - stream.width,
		Shape.distance(x, z, pond.x, pond.z) - stream.pondRadius
	)
end

-- Distance from the peak. The wobble makes everything that goes around the mountain curve in and out.
local function mountainDistance(x: number, z: number): number
	local mountain = Config.mountain
	return Shape.distance(x, z, mountain.x, mountain.z)
		+ mountain.wobble * noise(x, z, mountain.wobbleSize, 0.5)
end

local function mountainHeight(x: number, z: number): number
	local mountain = Config.mountain
	local distance = mountainDistance(x, z)
	local bumpShare = math.clamp((mountain.bumpsEnd - distance) / mountain.bumpsFade, 0, 1)
	return readProfile(mountain.profile, distance)
		+ mountain.bumps * bumpShare * noise(x, z, mountain.bumpSize, 0.3)
		+ Config.lowGroundBumps * noise(x, z, Config.lowGroundBumpSize, 0.1)
end

-- Direction from the peak in degrees. 0 is south and negative is west.
local function angleAt(x: number, z: number): number
	return math.deg(math.atan2(x - Config.mountain.x, z - Config.mountain.z))
end

-- How much of the terraces shows at a point: 1 inside, fading to 0 at the edges.
function Shape.terraceShare(x: number, z: number): number
	local terraces = Config.terraces
	-- How far outside the terraces the point is, up or down the hill and past the ends.
	local distance = mountainDistance(x, z)
	local outside = math.max(terraces.top - distance, distance - terraces.bottom)
	if outside >= terraces.fade then
		return 0
	end
	local angle = angleAt(x, z)
	local pastEnd = math.max(terraces.fromAngle - angle, angle - terraces.toAngle)
	return 1
		- smoothStep(
			math.max(outside / terraces.fade, math.rad(pastEnd) * distance / terraces.endFade)
		)
end

-- How much of a path through the terraces shows at a point: 1 on it, fading to 0 beside it.
function Shape.terracePathShare(x: number, z: number): number
	if Shape.terraceShare(x, z) <= 0 then
		return 0
	end
	local terraces = Config.terraces
	local angle = angleAt(x, z)
	local fromPeak = Shape.distance(x, z, Config.mountain.x, Config.mountain.z)
	local nearest = math.huge
	for _, pathAngle in terraces.pathAngles do
		nearest = math.min(nearest, math.rad(math.abs(angle - pathAngle)) * fromPeak)
	end
	return 1 - smoothStep((nearest - terraces.pathWidth / 2) / terraces.pathFade)
end

-- Replaces the hillside with flat steps that curve around the mountain.
local function withTerraces(x: number, z: number, height: number): number
	local share = Shape.terraceShare(x, z)
	if share <= 0 then
		return height
	end
	local terraces = Config.terraces
	local slopeHeight = readProfile(terraces.profile, mountainDistance(x, z))
	local stepHeight = (math.floor(slopeHeight / terraces.step) + 0.5) * terraces.step
	stepHeight += (slopeHeight - stepHeight) * Shape.terracePathShare(x, z)
	return height + (stepHeight - height) * share
end

-- Digs the stream and the yard of the cave.
local function digHeight(x: number, z: number): number
	local stream = Config.stream
	local pond = stream.path[#stream.path]
	local yard = Config.cave.yard
	return math.min(
		readProfile(stream.profile, Shape.distanceToPath(stream.path, x, z)),
		readProfile(stream.pondProfile, Shape.distance(x, z, pond.x, pond.z)),
		readProfile(yard.profile, Shape.distanceToPath(yard.path, x, z))
	)
end

-- Ground height as if the river wasn't there.
function Shape.hillHeightAt(x: number, z: number): number
	local inland = Shape.distanceInland(x, z)
	local coastProfile = Config.coast.profile
	-- Only a shortcut: almost half of the map is open sea, and its bed is flat.
	if inland <= coastProfile[1][1] then
		return coastProfile[1][2]
	end

	local height = withTerraces(x, z, mountainHeight(x, z))
	local pool = Config.river.path[1]
	local fromPool = Shape.distance(x, z, pool.x, pool.z)
	height = math.max(height, readProfile(Config.waterfall.outcrop, fromPool))

	if inland < coastProfile[#coastProfile][1] then
		height = math.min(height, readProfile(coastProfile, inland))
	end

	return math.min(height, digHeight(x, z))
end

-- Height of the river's bed and banks. Only means something between the river's walls.
function Shape.riverFloorAt(x: number, z: number): number
	local pool = Config.river.path[1]
	local river = Config.river
	local bed = readProfile(river.profile, Shape.distanceToRiver(x, z))
	if bed < 0 then
		local fromShore = math.clamp(Shape.distanceInland(x, z) / river.mouthLength, 0, 1)
		bed *= river.mouthDepth + (1 - river.mouthDepth) * fromShore
	end
	return math.min(bed, readProfile(Config.poolProfile, Shape.distance(x, z, pool.x, pool.z)))
end

-- Distance from the middle of the river to its walls. They get closer higher up.
function Shape.riverWallDistance(y: number): number
	local river = Config.river
	return river.wallDistance - math.max(y - river.wallBaseY, 0) * river.wallLean
end

-- True between the river's rock walls, also under the parts that stick out.
function Shape.isInGorge(x: number, y: number, z: number): boolean
	local distance = Shape.distanceToRiver(x, z)
	if distance >= Shape.riverWallDistance(y) then
		return false
	end
	-- The margin is for players on the edge above, where the ground is a bit rounded off.
	local wallTop = Shape.hillHeightAt(x, z) - 4
	return y < wallTop and wallTop > LOWEST_WALL
end

-- Height of the highest ground at a point. Below 0 is under the sea or river.
function Shape.heightAt(x: number, z: number): number
	local hill = Shape.hillHeightAt(x, z)
	if Shape.distanceToRiver(x, z) < Shape.riverWallDistance(hill) then
		return math.min(hill, Shape.riverFloorAt(x, z))
	end
	return hill
end

-- Height of the calm-day water surface at a point: the stream's, or the sea's everywhere else.
function Shape.waterLevelAt(x: number, z: number, groundHeight: number): number
	local waterY = Config.stream.waterY
	-- The second check ends the water where the cliff starts.
	if Shape.distanceToStream(x, z) <= 0 and groundHeight > waterY - 6 then
		return waterY
	end
	return Config.seaLevel
end

-- How steep a surface is, in degrees.
local function slopeOf(height: (x: number, z: number) -> number, x: number, z: number): number
	local riseX = (height(x + 2, z) - height(x - 2, z)) / 4
	local riseZ = (height(x, z + 2) - height(x, z - 2)) / 4
	return math.deg(math.atan(math.sqrt(riseX * riseX + riseZ * riseZ)))
end

function Shape.slopeAt(x: number, z: number): number
	return slopeOf(Shape.heightAt, x, z)
end

-- Measures how deep points are inside the ground of one column, before caves. The result is positive
-- inside and negative in the air, and is measured to the nearest surface: the ground or a river wall.
-- Takes the ground's height and slope there, because the caller already has them and they are slow.
function Shape.depthMeter(
	x: number,
	z: number,
	height: number,
	slope: number
): (y: number) -> number
	-- On a slope the ground is nearer than it is straight down. Using that keeps slopes smooth.
	local toRiver = Shape.distanceToRiver(x, z)
	if toRiver > Config.river.wallDistance + 8 then
		local tilt = math.cos(math.rad(slope))
		return function(y)
			return (height - y) * tilt
		end
	end

	local hill = Shape.hillHeightAt(x, z)
	local hillTilt = math.cos(math.rad(slopeOf(Shape.hillHeightAt, x, z)))
	local floor = Shape.riverFloorAt(x, z)
	local floorTilt = math.cos(math.rad(slopeOf(Shape.riverFloorAt, x, z)))
	return function(y)
		local insideFloorOrWall =
			math.max((floor - y) * floorTilt, toRiver - Shape.riverWallDistance(y))
		return math.min((hill - y) * hillTilt, insideFloorOrWall)
	end
end

return Shape
