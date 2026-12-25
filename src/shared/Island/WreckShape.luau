--!strict
-- How the wrecked boat looks: a bangka with a hole in its side and snapped outriggers, and the things that
-- washed up with it. The bow points to -z.

local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Turn = PieceTurns.Turn
type Point = { number }

local times, turnX, turnY, turnZ =
	PieceTurns.times, PieceTurns.turnX, PieceTurns.turnY, PieceTurns.turnZ

local WOOD = { 126, 92, 64 }
local OLD_WOOD = { 104, 78, 58 }
local PALE_WOOD = { 164, 132, 96 }
local DARK = { 62, 46, 38 }
local PAINT = { 62, 138, 140 }
local FADED_PAINT = { 104, 160, 156 }
local BAMBOO = { 196, 172, 106 }
local SAIL = { 232, 222, 196 }
local SAIL_SHADE = { 208, 194, 164 }
local RUST = { 142, 84, 56 }

-- The hull from stern to bow: { z, half its width, height of the bottom }
local STATIONS = {
	{ 9, 2.1, 0.5 },
	{ 5, 2.8, 0.1 },
	{ 0, 3, 0 },
	{ -5, 2.4, 0.2 },
	{ -9, 1.1, 0.9 },
	{ -11.5, 0.15, 2 },
}
-- Planks from the keel up: { height, share of the width there }
local PLANKS = { { 0.45, 0.62 }, { 1.45, 0.86 }, { 2.45, 1 }, { 3.35, 1.06 } }
local HULL_HEIGHT = 3.9
-- The right side has lost these planks: [station][plank]
local HOLE: { [number]: { [number]: boolean } } =
	{ [2] = { [3] = true, [4] = true }, [3] = { [2] = true, [3] = true, [4] = true } }

-- The boat lies on its side a little, with its bow up the beach.
local LEAN = times(turnZ(-13), turnX(4))

local function move(turn: Turn, point: Point): Point
	local moved = {}
	for row = 1, 3 do
		moved[row] = turn[row][1] * point[1] + turn[row][2] * point[2] + turn[row][3] * point[3]
	end
	return moved
end

-- A straight beam between two points. `width` lies across it and `height` stands up.
local function beam(
	model: Model,
	from: Point,
	to: Point,
	width: number,
	height: number,
	color: { number },
	lean: Turn?
)
	local a, b = from, to
	if lean then
		a, b = move(lean, from), move(lean, to)
	end
	local x, y, z = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local flat = math.sqrt(x * x + z * z)
	local turn = times(turnY(math.deg(math.atan2(-x, -z))), turnX(math.deg(math.atan2(y, flat))))
	table.insert(
		model,
		PieceTurns.piece(
			"Block",
			{ width, height, math.sqrt(flat * flat + y * y) },
			color,
			{ (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2 },
			turn
		)
	)
end

local function addSides(model: Model)
	for station = 1, #STATIONS - 1 do
		local back, front = STATIONS[station], STATIONS[station + 1]
		for side = -1, 1, 2 do
			for index, plank in PLANKS do
				if side == 1 and HOLE[station] and HOLE[station][index] then
					continue
				end
				local color = if index == 4
					then (if station % 2 == 0 then PAINT else FADED_PAINT)
					elseif (station + index) % 2 == 0 then WOOD
					else OLD_WOOD
				beam(
					model,
					{ side * back[2] * plank[2], back[3] + plank[1], back[1] + 0.1 },
					{ side * front[2] * plank[2], front[3] + plank[1], front[1] - 0.1 },
					0.32,
					1.08,
					color,
					LEAN
				)
			end
		end
		-- The dark bottom, which also hides the sand inside.
		beam(
			model,
			{ 0, back[3] + 0.25, back[1] },
			{ 0, front[3] + 0.25, front[1] },
			math.max(back[2], front[2]) * 1.35,
			0.5,
			DARK,
			LEAN
		)
	end
end

local function addInside(model: Model)
	-- Ribs, which show through the hole.
	for index, z in { 6.5, 3.5, 1.5, -1, -3.5, -6 } do
		local half = 2.75 - math.abs(z - 1) * 0.13
		for side = -1, 1, 2 do
			local top = if side == 1 and index == 3 then 2.2 else HULL_HEIGHT
			beam(
				model,
				{ side * half * 0.6, 0.3, z },
				{ side * half, top, z },
				0.35,
				0.35,
				DARK,
				LEAN
			)
		end
	end
	-- What is left of the deck and the benches.
	for index, z in { 8, 7.1, 6.2, 5.3, 1.2, -2.2, -3.1, -5, -5.9, -6.8, -7.7 } do
		local half = 2.7 - math.abs(z - 1) * 0.16
		local color = if index % 3 == 0 then PALE_WOOD else WOOD
		beam(model, { -half, 2.5, z }, { half, 2.5 + index % 2 * 0.1, z }, 0.8, 0.22, color, LEAN)
	end
	-- The flat back, and the curved piece at the bow.
	beam(model, { -2.1, 2.1, 9 }, { 2.1, 2.1, 9 }, 0.35, 3.3, OLD_WOOD, LEAN)
	beam(model, { 0, 1.6, -10.6 }, { 0, 6, -12.9 }, 0.5, 0.7, PAINT, LEAN)
	-- The mast broke off.
	beam(model, { 0, 0.4, -1 }, { 0.3, 6.4, -1.3 }, 0.55, 0.55, PALE_WOOD, LEAN)
	beam(model, { 0.3, 6.2, -1.3 }, { 0.5, 7.3, -1.2 }, 0.2, 0.25, PALE_WOOD, LEAN)
end

-- Bamboo arms with a float, whole on one side and snapped on the other.
local function addOutriggers(model: Model)
	for _, z in { 5, -4 } do
		beam(model, { -7.6, 2.6, z }, { 2.6, 4.2, z }, 0.32, 0.32, BAMBOO, LEAN)
		beam(model, { 2.6, 4.2, z }, { 4.2 + z * 0.1, 3.6, z + 0.5 }, 0.32, 0.32, BAMBOO, LEAN)
	end
	beam(model, { -7.6, 2.4, 9 }, { -7.6, 2.4, -7 }, 0.45, 0.45, BAMBOO, LEAN)
	beam(model, { -7.6, 2.4, -7 }, { -7.4, 3, -9 }, 0.38, 0.38, BAMBOO, LEAN)
end

-- A torn sail that still hangs from the broken mast, over the side of the boat.
local function addSail(model: Model)
	local tails = { 2.2, 3.4, 1.6, 2.8, 1.2 }
	for index, tail in tails do
		local z = -0.8 + index * 1.15
		local color = if index % 2 == 0 then SAIL_SHADE else SAIL
		-- Strips fan out from the top of the mast to the edge of the hull, and hang down outside it.
		beam(model, { 0.2, 6.2, -1.1 + index * 0.12 }, { -2.9, 4.3, z }, 1.3, 0.1, color, LEAN)
		beam(model, { -2.9, 4.35, z }, { -3.5, 4.3 - tail, z + 0.3 }, 1.15, 0.1, color, LEAN)
	end
end

local function boat(): Model
	local model: Model = {}
	addSides(model)
	addInside(model)
	addOutriggers(model)
	addSail(model)
	return model
end

local function crate(model: Model, x: number, z: number, size: number, turn: Turn)
	local place = { x, size * 0.36, z }
	table.insert(model, PieceTurns.piece("Block", { size, size, size }, WOOD, place, turn))
	for _, flat in { -1, 1 } do
		-- Pale boards around the edges.
		for _, bar in
			{
				{ size * 1.06, size * 0.16, size * 1.06, 0, flat * size * 0.42, 0 },
				{ size * 0.16, size * 1.04, size * 1.06, flat * size * 0.43, 0, 0 },
			}
		do
			local offset = move(turn, { bar[4], bar[5], bar[6] })
			table.insert(
				model,
				PieceTurns.piece(
					"Block",
					{ bar[1], bar[2], bar[3] },
					PALE_WOOD,
					{ place[1] + offset[1], place[2] + offset[2], place[3] + offset[3] },
					turn
				)
			)
		end
	end
end

local function barrel(model: Model, x: number, z: number, yaw: number)
	local turn = times(turnY(yaw), turnZ(8))
	for _, ring in
		{ { 2.4, 1.7, 0, OLD_WOOD }, { 0.2, 1.8, -0.75, RUST }, { 0.2, 1.8, 0.75, RUST } }
	do
		local offset = move(turn, { ring[3] :: number, 0, 0 })
		table.insert(
			model,
			PieceTurns.piece(
				"Cylinder",
				{ ring[1], ring[2], ring[2] } :: { number },
				ring[4] :: { number },
				{ x + offset[1], 0.6 + offset[2], z + offset[3] },
				turn
			)
		)
	end
end

-- Planks, crates and a barrel on the sand between the boat and the water.
local function debris(): Model
	local model: Model = {}
	crate(model, 5.4, 6.6, 1.9, times(turnY(28), turnX(9)))
	crate(model, 7, 9, 1.4, times(turnY(-15), turnZ(24)))
	barrel(model, 4.4, 10.5, 40)
	-- { x, z, turn, length }
	for index, plank in
		{
			{ 6.6, 1.5, 20, 4.5 },
			{ 7.8, 3.4, 75, 3 },
			{ 2, 12.6, 100, 4 },
			{ -3.4, 12.2, 35, 3.2 },
			{ 9, 6, -30, 2.4 },
		}
	do
		local x, z = plank[1], plank[2]
		local out = move(turnY(plank[3]), { 0, 0, plank[4] / 2 })
		beam(
			model,
			{ x - out[1], 0.12, z - out[3] },
			{ x + out[1], 0.12 + index % 2 * 0.5, z + out[3] },
			0.75,
			0.2,
			if index % 2 == 0 then PALE_WOOD else OLD_WOOD
		)
	end
	-- The float that snapped off.
	beam(model, { 8.6, 0.2, -6 }, { 7.2, 0.25, -0.5 }, 0.45, 0.45, BAMBOO)
	return model
end

local boatModel = boat()
for _, piece in debris() do
	table.insert(boatModel, piece)
end

return {
	model = boatModel,
	-- Invisible blocks that players bump into: { width, height, length, z }. They fill the hull up to the
	-- deck, so nobody can fall into it.
	solid = { { 5, 3, 13.5, 2.5 }, { 2.8, 3.2, 6.5, -7.5 } },
	-- Half the width and length of the hull, for keeping it away from players.
	halfWidth = 3.2,
	halfLength = 12,
}
