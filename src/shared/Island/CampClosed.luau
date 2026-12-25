--!strict
-- What changes at the shop camp while the shopkeeper is away in a storm: the tents are tied shut, the crates
-- are covered and the fire is out.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local colors, places = CampParts.colors, CampParts.places
local box, can, pole = CampParts.box, CampParts.can, CampParts.pole
local stake, triangle = CampParts.stake, CampParts.triangle

local BIG, SMALL, STALL = places.bigTent, places.smallTent, places.stall

-- Cloth over crates: { x, z, yaw, width, height, depth, has pegs }
local TARPS = {
	{ 11.6, 13.4, -20, 5, 2.5, 3, 1 },
	{ -19.4, 6, 34, 2.6, 2.6, 2.6, 0 },
	{ 19.45, 8.7, -38, 4, 4.8, 3, 1 },
}
local TARP_COLORS = {
	{ colors.TEAL, colors.DARK_TEAL },
	{ colors.RUST, colors.DARK_RUST },
	{ colors.DARK_CREAM, colors.CREAM },
}
-- Lids of the barrels: { x, z, height }
local LIDS = { { 16.2, 12.4, 2.7 }, { 17.9, 14, 2.4 } }

local function curtains(): Model
	local model: Model = {}
	-- Half the width of the tent, and its height.
	local wide, high = 7.4, 11.6
	for _, side in { -1, 1 } do
		local isLeft = side < 0
		local top, fold = { 0, high - 0.2, -0.05 }, { side * 3.7, 0.1, 0.07 }
		triangle(
			model,
			BIG,
			top,
			{ side * (wide - 0.05), 0.1, -0.05 },
			fold,
			if isLeft then colors.RED else colors.LIGHT_RED
		)
		triangle(
			model,
			BIG,
			top,
			fold,
			-- One side lies over the other.
			{ 0, 0.1, if isLeft then 0.05 else 0.17 },
			if isLeft then colors.DARK_RED else colors.RED
		)
		for _, y in { 2.2, 4, 5.8, 7.4 } do
			pole(
				model,
				BIG,
				{ -0.85 * side, y - 0.45, 0.37 },
				{ 0.85 * side, y + 0.45, 0.37 },
				0.16,
				colors.ROPE
			)
		end
		pole(
			model,
			BIG,
			{ side * (wide - 0.2), 1.4, 0.25 },
			{ -side * wide * 0.34, 7.4, 0.5 },
			0.14,
			colors.ROPE
		)
		stake(model, BIG, { side * 2.6, 3.6, 0.25 }, side * 4.4, 3.55)
		-- The ropes of the sign.
		pole(model, BIG, { side * 1.6, 6.3, 0.6 }, { 0, 8.3, 0.5 }, 0.1, colors.ROPE)
	end
	return model
end

local function cover(): Model
	local model: Model = {}
	-- Half the length of the tent, its height, and half its depth.
	local wide, high, deep = 4.4, 7.8, 4.2
	local rows = {}
	for index, point in CampParts.hanging({ -0.6, high + 0.55 }, { deep + 1.1, 1 }, 5, 0.15) do
		local z = point[1] + if index > 1 then 0.35 else 0
		table.insert(rows, { { 0.1 - wide, point[2], z }, { wide - 0.1, point[2], z } })
	end
	CampParts.cloth(model, SMALL, rows, { colors.DARK_RUST, colors.RUST })
	for _, x in { -2.2, 0, 2.2 } do
		pole(model, SMALL, { x, high + 0.7, -0.3 }, { x, 1.05, deep + 1.55 }, 0.14, colors.ROPE)
	end
	for _, side in { -1, 1 } do
		stake(
			model,
			SMALL,
			{ side * (wide - 1.2), high - 3.6, deep - 1.4 },
			side * (wide - 1),
			deep + 3.4
		)
	end
	-- The front poles lie on the ground, tied together.
	pole(
		model,
		SMALL,
		{ -wide - 0.6, 0.35, deep + 2.6 },
		{ wide - 1.4, 0.3, deep + 2.9 },
		0.45,
		colors.POLE
	)
	pole(
		model,
		SMALL,
		{ -wide - 0.2, 0.35, deep + 3.1 },
		{ wide - 1, 0.3, deep + 3.35 },
		0.45,
		colors.LIGHT_POLE
	)
	for _, x in { -2.8, 1.4 } do
		box(model, SMALL, { 0.4, 0.75, 1.25 }, colors.ROPE, { x, 0.38, deep + 3 })
	end
	return model
end

local function stallRopes(): Model
	local model: Model = {}
	for _, side in { -1, 1 } do
		local back, front = { side * 3.2, 11.8, -3.8 }, { side * 3.2, 8.5, 4.95 }
		pole(model, STALL, back, front, 0.13, colors.ROPE)
		stake(model, STALL, front, side * 3.6, 6.8)
		stake(model, STALL, back, side * 3.4, -5.4)
	end
	return model
end

local function tarps(): Model
	local model: Model = {}
	for index, tarp in TARPS do
		local frame = CampParts.frame(tarp[1], tarp[2], tarp[3])
		local wide, high, deep, hasPegs = tarp[4], tarp[5], tarp[6], tarp[7] == 1
		local color, edge = TARP_COLORS[index][1], TARP_COLORS[index][2]
		local middle = 0.55 + (high - 0.35) / 2
		box(model, frame, { wide + 0.5, high - 0.35, deep + 0.5 }, color, { 0, middle, 0 })
		box(model, frame, { wide + 0.9, 0.7, deep + 0.9 }, edge, { 0, 0.62, 0 })
		box(model, frame, { wide * 0.7, 0.3, deep * 0.7 }, edge, { 0, high + 0.28, 0 })
		for _, side in { -1, 1 } do
			local x = side * wide * 0.28
			local size = { 0.16, high - 0.1, deep + 0.68 }
			box(model, frame, size, colors.ROPE, { x, 0.55 + high / 2, 0 })
			if hasPegs then
				stake(model, frame, { x, high * 0.6, deep / 2 + 0.35 }, x * 1.1, deep / 2 + 1.7)
			end
		end
		local around = { wide + 0.68, high - 0.15, 0.16 }
		box(model, frame, around, colors.ROPE, { 0, 0.52 + high / 2, 0 })
	end
	for _, lid in LIDS do
		can(model, places.ground, 2.3, 0.55, colors.RUST, { lid[1], lid[3] - 0.35, lid[2] })
		can(model, places.ground, 2.4, 0.14, colors.ROPE, { lid[1], lid[3] - 0.3, lid[2] })
	end
	return model
end

return {
	curtains = curtains,
	cover = cover,
	stallRopes = stallRopes,
	tarps = tarps,
	-- Closes the front of the big tent.
	curtainSolids = { CampParts.solid(BIG, { 10.4, 4.5, 1 }, 0, -0.5) } :: { CampParts.Solid },
}
