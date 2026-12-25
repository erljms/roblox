--!strict
-- The two tents of the shop camp: a big red one with a counter inside, and a small blue-green one with a
-- raised cover.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local colors = CampParts.colors
local box, can, cloth, pole = CampParts.box, CampParts.can, CampParts.cloth, CampParts.pole
local lash, stake, triangle = CampParts.lash, CampParts.stake, CampParts.triangle

local BIG, SMALL = CampParts.places.bigTent, CampParts.places.smallTent

-- Half the width of the big tent, and its height. Its front is at 0.
local WIDE, HIGH = 7.4, 11.6

local function bigTent(): Model
	local model: Model = {}
	local wide, high = WIDE, HIGH
	local back = -14
	local hem = { wide * 0.76, high * 0.24 }
	for _, side in { -1, 1 } do
		local rows = {}
		for index, point in CampParts.hanging({ 0.05, high }, hem, 4, 0.45) do
			-- Hangs in toward the inside too.
			local share = (index - 1) / 4
			local x = point[1] - 4 * share * (1 - share) * 0.3
			table.insert(rows, { { side * x, point[2], 0 }, { side * x, point[2], back } })
		end
		table.insert(rows, { { side * wide, 0.1, 0 }, { side * wide, 0.1, back } })
		cloth(
			model,
			BIG,
			rows,
			{ colors.LIGHT_RED, colors.RED, colors.RED, colors.DARK_RED, colors.CREAM }
		)

		for _, z in { 0.25, back - 0.25 } do
			local top = { -side * 1.1, high + 1.9, z + side * 0.18 }
			pole(model, BIG, { side * (wide + 0.35), 0, z }, top, 0.55, colors.POLE)
		end
		local rail = side * wide * 0.8
		pole(model, BIG, { rail, hem[2], 1 }, { rail, hem[2], back - 1 }, 0.38, colors.LIGHT_POLE)
		for _, z in { -1.6, back + 1.6 } do
			stake(model, BIG, { rail, hem[2], z }, side * (wide + 3.4), z)
		end
		lash(model, BIG, { side * wide * 0.77, hem[2], 0.3 }, 0.8)
	end
	triangle(
		model,
		BIG,
		{ -wide, 0.1, back },
		{ wide, 0.1, back },
		{ 0, high, back },
		colors.DARK_RED
	)
	triangle(
		model,
		BIG,
		{ -1.75, high - 2.75, 0.12 },
		{ 1.75, high - 2.75, 0.12 },
		{ 0, high - 0.1, 0.12 },
		colors.CREAM
	)
	pole(
		model,
		BIG,
		{ 0, high + 0.25, 1.6 },
		{ 0, high + 0.25, back - 1.4 },
		0.5,
		colors.LIGHT_POLE
	)
	lash(model, BIG, { 0, high + 0.3, 0.25 }, 1)
	return model
end

-- The curtains at the front, tied back.
local function openCurtains(): Model
	local model: Model = {}
	for _, side in { -1, 1 } do
		local edge = { side * WIDE * (1 - 4.3 / HIGH), 4.3, -0.05 }
		local tie, foot = { side * 3.75, 4.3, 0.4 }, { side * 3.5, 0.1, 0.05 }
		triangle(model, BIG, { 0, HIGH - 0.3, -0.05 }, edge, tie, colors.RED)
		triangle(model, BIG, edge, tie, foot, colors.DARK_RED)
		triangle(model, BIG, edge, foot, { side * WIDE * 0.99, 0.1, -0.05 }, colors.RED)
		box(model, BIG, { 1.7, 0.32, 0.6 }, colors.ROPE, { side * 4.2, 4.3, 0.15 })
	end
	return model
end

-- What stands inside the big tent. The place in front of the tent stays free for Phase 7.
local function counter(): Model
	local model: Model = {}
	box(model, BIG, { 6.6, 0.35, 2.2 }, colors.PALE_WOOD, { 0, 3.1, -3.2 })
	box(model, BIG, { 6, 2.6, 0.3 }, colors.WOOD, { 0, 1.6, -2.5 })
	for _, y in { 0.9, 2.2 } do
		box(model, BIG, { 6.2, 0.22, 0.4 }, colors.OLD_WOOD, { 0, y, -2.45 })
	end
	for _, y in { 1.4, 3.4 } do
		box(model, BIG, { 5, 0.25, 1.3 }, colors.PALE_WOOD, { 0, y, -11 })
	end
	for _, side in { -1, 1 } do
		box(model, BIG, { 0.4, 3, 1.8 }, colors.OLD_WOOD, { side * 2.9, 1.5, -3.2 })
		box(model, BIG, { 0.3, 4.6, 1.2 }, colors.OLD_WOOD, { side * 2.5, 2.3, -11 })
	end

	box(model, BIG, { 1.5, 1, 1 }, colors.GREEN, { -2, 3.8, -3.1 }, 12)
	box(model, BIG, { 0.7, 0.2, 0.06 }, colors.WHITE, { -1.88, 3.8, -2.58 }, 12)
	box(model, BIG, { 0.2, 0.7, 0.06 }, colors.WHITE, { -1.88, 3.8, -2.58 }, 12)
	can(model, BIG, 0.55, 1, colors.GLASS, { 0.4, 3.3, -3.1 })
	box(model, BIG, { 0.7, 0.2, 0.7 }, colors.IRON, { 0.4, 4.35, -3.1 })
	can(model, BIG, 0.4, 0.9, colors.TEAL, { 1.6, 3.3, -3.3 })
	can(model, BIG, 0.4, 0.7, colors.RUST, { 2.2, 3.3, -3 })
	box(model, BIG, { 1.2, 1.2, 1 }, colors.WOOD, { -1.5, 2.1, -11 })
	box(model, BIG, { 1.1, 1.1, 1 }, colors.YELLOW, { 1.5, 2.1, -11 })
	box(model, BIG, { 1.4, 0.9, 1 }, colors.CREAM, { 0.2, 4, -11 })
	return model
end

-- Half the length of the small tent along its top, its height, and half its depth.
local LONG, TALL, DEEP = 4.4, 7.8, 4.2

local function smallTent(): Model
	local model: Model = {}
	local wide, high, deep = LONG, TALL, DEEP
	local rows = {}
	for _, point in CampParts.hanging({ 0, high - 0.25 }, { deep, 0.1 }, 3, 0.25) do
		table.insert(
			rows,
			{ { wide - 0.4, point[2], -point[1] }, { 0.4 - wide, point[2], -point[1] } }
		)
	end
	cloth(model, SMALL, rows, { colors.LIGHT_TEAL, colors.TEAL, colors.DARK_TEAL })

	for _, side in { -1, 1 } do
		local edge = side * (wide - 0.4)
		local top = { edge, high - 0.3, 0 }
		for _, face in { -1, 1 } do
			pole(
				model,
				SMALL,
				{ side * wide, 0, face * (deep + 0.3) },
				{ side * wide, high + 1.3, -face * 0.75 },
				0.48,
				colors.POLE
			)
		end
		triangle(model, SMALL, { edge, 0.1, -deep }, { edge, 0.1, deep }, top, colors.DARK_TEAL)
		-- The front, open in the middle.
		local gap = { side * 1.3, 0.1, deep }
		triangle(model, SMALL, gap, { edge, 0.1, deep }, top, colors.TEAL)
		triangle(model, SMALL, gap, { side * 0.35, high - 0.3, 0 }, top, colors.LIGHT_TEAL)
		lash(model, SMALL, { side * wide, high, 0 }, 0.95)
		stake(model, SMALL, { side * wide, high, 0 }, side * (wide + 3.3), -1)
		CampParts.mossyStone(model, SMALL, side * (wide + 0.9), deep + 0.4, 1.5, side * 30)
	end
	pole(
		model,
		SMALL,
		{ -wide - 1, high + 0.1, 0 },
		{ wide + 1, high + 0.1, 0 },
		0.42,
		colors.LIGHT_POLE
	)
	box(model, SMALL, { 3, 0.1, 6 }, colors.DARK_CREAM, { 0, 0.1, 1.6 })
	return model
end

-- The cover of the small tent, held up over its front, and what lies under it.
local function openCover(): Model
	local model: Model = {}
	local wide, high, deep = LONG, TALL, DEEP
	for _, side in { -1, 1 } do
		-- The poles that hold the cover up lean outward.
		pole(
			model,
			SMALL,
			{ side * (wide - 0.1), 0, deep + 1.6 },
			{ side * (wide + 0.5), 7.4, deep + 4.6 },
			0.45,
			colors.POLE
		)
		lash(model, SMALL, { side * (wide + 0.38), 6.5, deep + 4.25 }, 0.75)
		stake(model, SMALL, { side * (wide + 0.5), 7, deep + 4.5 }, side * (wide + 2.8), deep + 5.5)
	end
	local cover = {}
	for _, point in CampParts.hanging({ -0.6, high + 0.4 }, { deep + 4.4, 6.75 }, 4, 0.75) do
		table.insert(
			cover,
			{ { 0.1 - wide, point[2], point[1] }, { wide - 0.1, point[2], point[1] } }
		)
	end
	cloth(model, SMALL, cover, { colors.DARK_RUST, colors.RUST })
	local rolled = deep + 4.4
	pole(
		model,
		SMALL,
		{ -wide - 1, 6.6, rolled },
		{ wide + 1, 6.6, rolled },
		0.36,
		colors.LIGHT_POLE
	)
	pole(
		model,
		SMALL,
		{ 0.3 - wide, 6.15, rolled },
		{ wide - 0.3, 6.15, rolled },
		0.85,
		colors.LIGHT_RUST
	)
	for _, x in { -3, 0, 3 } do
		box(model, SMALL, { 0.22, 1.15, 1.15 }, colors.ROPE, { x, 6.2, rolled })
	end

	pole(model, SMALL, { 3.1, 5.8, rolled }, { 3.1, 4.9, rolled }, 0.08, colors.IRON)
	box(model, SMALL, { 0.55, 0.8, 0.55 }, colors.GLASS, { 3.1, 4.4, rolled })
	for _, y in { 3.95, 4.85 } do
		box(model, SMALL, { 0.75, 0.18, 0.75 }, colors.IRON, { 3.1, y, rolled })
	end
	pole(model, SMALL, { -3.6, 0.6, deep + 1.6 }, { -1.2, 0.6, deep + 1.9 }, 1.05, colors.TEAL)
	box(model, SMALL, { 0.2, 1.12, 1.12 }, colors.ROPE, { -2.4, 0.62, deep + 1.75 })
	return model
end

return {
	bigTent = bigTent,
	openCurtains = openCurtains,
	counter = counter,
	smallTent = smallTent,
	openCover = openCover,
	-- Low walls along the cloth, so players enter through the front. The cloth above them isn't solid, because
	-- players could walk up it and stand above the flood. The small tent is too narrow to walk around in.
	bigTentSolids = {
		CampParts.solid(BIG, { 1.6, 4.5, 14 }, -5.9, -7),
		CampParts.solid(BIG, { 1.6, 4.5, 14 }, 5.9, -7),
		CampParts.solid(BIG, { 10.4, 4.5, 3.7 }, 0, -12.2),
	} :: { CampParts.Solid },
	counterSolids = { CampParts.solid(BIG, { 6.6, 3.3, 2.2 }, 0, -3.2) } :: { CampParts.Solid },
	smallTentSolids = {
		CampParts.solid(SMALL, { 8.4, 4.5, 8.4 }, 0, 0),
		-- The mossy stones beside its front.
		CampParts.solid(SMALL, { 1.4, 1.1, 1.4 }, -5.3, 4.6),
		CampParts.solid(SMALL, { 1.4, 1.1, 1.4 }, 5.3, 4.6),
	} :: { CampParts.Solid },
}
