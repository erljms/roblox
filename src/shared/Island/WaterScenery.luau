--!strict
-- Decides which stones and grass stand in the river, and in the stream above the waterfall.

local Config = require("../Config/Island")
local Look = require("../Config/Scenery")
local Shape = require("./Shape")
local WaterPlants = require("./WaterPlants")

export type Plant = {
	kind: string,
	x: number,
	y: number,
	z: number,
	turn: number,
	scale: number,
	-- Lies on the water instead of the ground.
	floats: boolean?,
}

local WaterScenery = {}

-- Stones reach at least this far out of the water, or they would flicker in and out of its waves.
local STICKS_OUT = 0.8
-- Larger ones than this would look wrong, so in deep water a stone stays under the surface.
local LARGEST = 1.45
-- Water shallower than this is the edge, where most of the grass grows.
local EDGE_DEPTH = 1.6
-- Nothing stands this close to where the stream falls, or where it lands.
local FALL_GAP = 40
local LANDING_GAP = 18

-- The height of the river's or the stream's water at a point, or nil outside of both.
function WaterScenery.waterAt(x: number, z: number, height: number): number?
	local pool = Config.river.path[1]
	local fromPool = Shape.distance(x, z, pool.x, pool.z)
	local stream = Config.stream
	if
		Shape.distanceToStream(x, z) < 0
		and height > stream.waterY - 6
		and height < stream.waterY
		and fromPool > FALL_GAP
	then
		return stream.waterY
	end
	if
		height < Config.seaLevel
		and Shape.distanceToRiver(x, z) < Config.river.wallDistance
		and Shape.distanceInland(x, z) > 0
		and fromPool > LANDING_GAP
	then
		return Config.seaLevel
	end
	return nil
end

-- Adds what stands at one place in the water. `roll` is a random number from 0 to 1.
function WaterScenery.add(
	plants: { Plant },
	x: number,
	z: number,
	height: number,
	waterY: number,
	roll: number,
	turn: number,
	scale: number
)
	local shares = Look.waterPlants
	-- The stream is narrow, so without this it would get only a few stones.
	local more = if waterY > Config.seaLevel then shares.streamMore else 1
	local large, medium = shares.large * more, shares.medium * more
	local small = shares.small * more
	local depth = waterY - height
	local kind: string? = nil
	if roll < large then
		kind = "LargeStones"
	elseif roll < large + medium then
		kind = "MediumStones"
	elseif roll < large + medium + small then
		kind = "SmallStones"
	end

	if kind == nil then
		local grass = if depth < EDGE_DEPTH then shares.edgeGrass else shares.deepGrass
		if roll > 1 - grass then
			local isReed = depth < EDGE_DEPTH and roll > 1 - grass * shares.reeds
			table.insert(plants, {
				kind = if isReed then "Reeds" else "WaterGrass",
				x = x,
				y = height,
				z = z,
				turn = turn,
				scale = scale,
			})
		end
		return
	end

	local stone = WaterPlants.stones[kind]
	if kind ~= "SmallStones" then
		-- Grows until it sticks out, because it stands on the bed.
		scale = math.min(math.max(scale, (depth + STICKS_OUT) / stone.height), LARGEST)
	end
	table.insert(plants, { kind = kind, x = x, y = height, z = z, turn = turn, scale = scale })
	if stone.height * scale > depth + STICKS_OUT / 2 then
		table.insert(plants, {
			kind = "Foam",
			x = x,
			y = waterY + 0.05,
			z = z,
			turn = turn,
			scale = stone.foam * scale,
			floats = true,
		})
	end
end

return WaterScenery
