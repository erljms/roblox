--!strict
-- What is left at the shop spot in a heavy flood, and after the water is gone.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local colors = CampParts.colors
local box, can, pole = CampParts.box, CampParts.can, CampParts.pole

local GROUND = CampParts.places.ground

-- Pegs of the tents, and the direction their loose rope points in: { x, z, degrees }
local PEGS = {
	{ -10.8, -2.6, 130 },
	{ 10.8, -2.6, 310 },
	{ -10.8, -13.4, 300 },
	{ -15.3, 10.5, 265 },
	{ 4.4, 2.6, 60 },
}
-- Pieces of the campfire's ring: { x, z, yaw }
local FIRE_RING = {
	{ -3.6, 11, 0 },
	{ -2.8, 13, 40 },
	{ -1, 13.6, 85 },
	{ 1.4, 11.4, 10 },
	{ 0.9, 9.2, -50 },
	{ 3.6, 14.4, 25 },
}
-- Where things float, each { x, z, turn in degrees, length }. The seats are the logs around the campfire.
local SEATS = { { -10, 14.5, 25, 5.4 }, { 8.5, 17, -35, 5.4 } }
local BRANCHES = {
	{ -5.5, 4.5, -20, 7 },
	{ 14.5, 8.5, 60, 8 },
	{ -17, 10, 75, 6 },
	{ 2, 20, 8, 5 },
	{ 17, -1, 20, 5.5 },
	{ -1, -8, 35, 7 },
}
-- { x, z, size }
local LEAVES = {
	{ -6.6, 5.6, 1.5 },
	{ 13.4, 10, 1.7 },
	{ -15.8, 11.6, 1.3 },
	{ 16, -2, 1.4 },
	{ 1, -7, 1.3 },
}
-- { x, z, width, height }
local MOUNDS = {
	{ 0, -9, 11, 0.6 },
	{ -13, 4, 8, 0.52 },
	{ 13, 1, 8.5, 0.55 },
	{ 4, 14, 7, 0.48 },
	{ -7, 17, 5, 0.5 },
}
-- { x, z, width }. The height differs a little for each one, so none flicker where they touch.
local PUDDLES = {
	{ 5, 8.2, 4 },
	{ -8, 9.5, 3.4 },
	{ 9.5, 13.5, 3.6 },
	{ -1, 3, 3.2 },
	{ -2, 17.5, 3 },
	{ 13, 6, 3 },
}

local function barePoles(): Model
	local model: Model = {}
	-- The back of the big tent.
	pole(model, GROUND, { -7.4, 0, -15.2 }, { 1.4, 13.2, -15.6 }, 0.55, colors.POLE)
	pole(model, GROUND, { 7.6, 0, -15.4 }, { -0.7, 13, -15.1 }, 0.55, colors.DARK_POLE)
	CampParts.lash(model, GROUND, { 0.15, 11.5, -15.35 }, 1)
	-- One side of the small tent.
	pole(model, GROUND, { -23, 0, -1.5 }, { -19.6, 8.8, 2.8 }, 0.48, colors.POLE)
	pole(model, GROUND, { -16.8, 0, 5 }, { -20.6, 8.6, 1.4 }, 0.48, colors.DARK_POLE)
	CampParts.lash(model, GROUND, { -20, 7.6, 2 }, 0.95)
	-- Corners of the stall.
	pole(model, GROUND, { 12.6, 0, -6.5 }, { 12, 10.6, -7.2 }, 0.5, colors.POLE)
	pole(model, GROUND, { 22.2, 0, 0.2 }, { 23, 8.4, -0.6 }, 0.5, colors.DARK_POLE)
	pole(model, GROUND, { 19.2, 0, 5 }, { 19, 3.4, 5.3 }, 0.48, colors.POLE)
	-- The post of the sign.
	pole(model, GROUND, { 5.2, -0.5, -2 }, { 5.4, 9.4, -2.1 }, 0.6, colors.POLE)
	for _, peg in PEGS do
		pole(
			model,
			GROUND,
			{ peg[1], -0.3, peg[2] },
			{ peg[1] + 0.15, 0.8, peg[2] },
			0.42,
			colors.LIGHT_POLE
		)
	end
	for _, block in FIRE_RING do
		local at = { block[1], 0.3, block[2] }
		box(model, GROUND, { 1.1, 0.55, 0.75 }, colors.DARK_POLE, at, block[3], 0, 4)
	end
	return model
end

-- A log that floats at height 0. `rise` lifts its far end.
local function float(
	model: Model,
	spot: { number },
	length: number,
	width: number,
	color: { number },
	rise: number?
)
	local turn = math.rad(spot[3])
	local x, z = math.cos(turn) * length / 2, math.sin(turn) * length / 2
	pole(
		model,
		GROUND,
		{ spot[1] - x, 0, spot[2] - z },
		{ spot[1] + x, rise or 0, spot[2] + z },
		width,
		color
	)
end

-- Height 0 is the surface of the water.
local function driftwood(): Model
	local model: Model = {}
	for _, seat in SEATS do
		float(model, seat, seat[4], 1.5, colors.OLD_WOOD)
		float(model, seat, seat[4] + 0.1, 1.15, colors.LIGHT_POLE)
	end
	for _, branch in BRANCHES do
		local x, z, turn, long = branch[1], branch[2], branch[3], branch[4]
		float(model, branch, long, 0.6, colors.DRIFT)
		float(model, { x + 0.6, z + 0.5, turn + 48 }, long * 0.42, 0.36, colors.DARK_DRIFT, 0.7)
		float(model, { x - 0.9, z - 0.2, turn - 40 }, long * 0.3, 0.3, colors.DRIFT, 0.5)
	end
	for _, leaves in LEAVES do
		local x, z, size = leaves[1], leaves[2], leaves[3]
		box(
			model,
			GROUND,
			{ size, size * 0.3, size * 0.8 },
			colors.LEAF,
			{ x, 0.05, z },
			x * 20,
			10,
			8
		)
		box(
			model,
			GROUND,
			{ size * 0.8, size * 0.28, size },
			colors.DARK_LEAF,
			{ x + 0.6, 0.1, z + 0.4 },
			z * 30,
			-8,
			-6
		)
	end
	return model
end

local function mud(): Model
	local model: Model = {}
	-- Low enough that bumps in the ground poke through, so it has no sharp edge.
	can(model, GROUND, 36, 0.6, colors.MUD, { 0, -0.46, 2 })
	for index, mound in MOUNDS do
		local x, z, wide, high = mound[1], mound[2], mound[3], mound[4]
		can(model, GROUND, wide, high, colors.MUD, { x, -0.02 - index * 0.001, z })
		can(model, GROUND, wide * 0.62, high + 0.15, colors.DARK_MUD, { x + 0.7, -0.02, z - 0.5 })
	end
	for index, puddle in PUDDLES do
		can(
			model,
			GROUND,
			puddle[3],
			0.4,
			colors.PUDDLE,
			{ puddle[1], -0.17 + index * 0.005, puddle[2] }
		)
	end
	-- Loose ropes on the pegs.
	for _, peg in PEGS do
		local x, z = math.cos(math.rad(peg[3])) * 1.9, math.sin(math.rad(peg[3])) * 1.9
		pole(
			model,
			GROUND,
			{ peg[1], 0.5, peg[2] },
			{ peg[1] + x, 0.3, peg[2] + z },
			0.1,
			colors.ROPE
		)
	end
	return model
end

return { barePoles = barePoles, driftwood = driftwood, mud = mud }
