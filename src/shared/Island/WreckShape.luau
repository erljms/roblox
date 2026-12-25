--!strict
-- How the shipwreck looks: a wooden sailing ship that broke in two on the beach. The bow points to -z, up
-- the beach. The middle is on the waterline, so z above 0 is in the sea, and y is the height above the sea.

local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")
local WreckParts = require("./WreckParts")

type Model = PlantShapes.Model
type Frame = WreckParts.Frame
-- { z, half its width, height of the bottom }
type Station = { number }
-- An invisible block that players bump into.
export type Solid = { size: { number }, place: { number }, turn: PieceTurns.Turn }

local times, turnX, turnY, turnZ =
	PieceTurns.times, PieceTurns.turnX, PieceTurns.turnY, PieceTurns.turnZ
local beam, colors = WreckParts.beam, WreckParts.colors

-- The two halves of the hull lean to different sides.
local STERN: Frame = { place = { 0, -4.6, 21 }, turn = times(turnY(-5), times(turnZ(9), turnX(5))) }
local BOW: Frame =
	{ place = { 4, -0.4, -17 }, turn = times(turnY(13), times(turnZ(-12), turnX(4))) }
local SAND: Frame = { place = { 0, 0, 0 }, turn = turnY(0) }

local STERN_STATIONS: { Station } =
	{ { 19, 6.6, 3 }, { 12, 9, 1 }, { 4, 10, 0.3 }, { -5, 10.4, 0 }, { -13, 10.2, 0 } }
local BOW_STATIONS: { Station } =
	{ { 13, 10.2, 0 }, { 5, 9.8, 0.2 }, { -4, 8.2, 1 }, { -12, 4.8, 2.6 }, { -18, 0.5, 5 } }

-- Planks from the keel up: { height, share of the width there }
local PLANKS = {
	{ 0.9, 0.46 },
	{ 2.5, 0.7 },
	{ 4.1, 0.85 },
	{ 5.7, 0.94 },
	{ 7.3, 0.99 },
	{ 8.9, 1 },
	{ 10.5, 0.99 },
	{ 12.1, 0.97 },
}
local PLANK_HEIGHT = 1.72
local DECK = 11
-- How much further each plank reaches past the break, which makes it jagged.
local JAGS = { 3.4, 0.6, 2.2, 4.4, 1.2, 3, 0.2, 2.4 }

local function plankColor(row: number, segment: number): { number }
	if row == 8 then
		return if segment % 2 == 0 then colors.PAINT else colors.FADED_PAINT
	elseif row == 6 then
		return colors.DARK
	end
	return if (row + segment) % 2 == 0 then colors.WOOD else colors.OLD_WOOD
end

-- Both sides of half a hull. `breakAt` is the station at the broken end, and `outward` the way it points.
local function addSides(
	model: Model,
	frame: Frame,
	stations: { Station },
	breakAt: number,
	outward: number
)
	for segment = 1, #stations - 1 do
		local back, front = stations[segment], stations[segment + 1]
		for row, plank in PLANKS do
			for side = -1, 1, 2 do
				local jag = JAGS[(row + (if side == 1 then 3 else 0)) % #JAGS + 1] * outward
				local backZ = back[1] + (if segment == breakAt then jag else 0.15)
				local frontZ = front[1] + (if segment + 1 == breakAt then jag else -0.15)
				beam(
					model,
					frame,
					{ side * back[2] * plank[2], back[3] + plank[1], backZ },
					{ side * front[2] * plank[2], front[3] + plank[1], frontZ },
					0.7,
					PLANK_HEIGHT,
					plankColor(row, segment)
				)
			end
		end
		-- The bottom, and the deck that hides the inside.
		local width = math.max(back[2], front[2])
		beam(
			model,
			frame,
			{ 0, back[3] + 0.4, back[1] },
			{ 0, front[3] + 0.4, front[1] },
			width,
			0.9,
			colors.DARK
		)
	end
end

local function addDeck(
	model: Model,
	frame: Frame,
	from: number,
	to: number,
	halfAt: (z: number) -> number
)
	local index = 0
	for z = from, to, -2.1 do
		index += 1
		-- A few planks are missing.
		if index % 5 ~= 4 then
			local half = halfAt(z)
			beam(
				model,
				frame,
				{ -half, DECK + index % 2 * 0.12, z },
				{ half, DECK, z },
				1.95,
				0.4,
				if index % 3 == 0 then colors.PALE_WOOD else colors.WOOD
			)
		end
	end
end

-- Ribs that stick out of the broken end, in front of the dark inside.
local function addBrokenEnd(model: Model, frame: Frame, at: number, outward: number)
	for index, out in { -2.5, 1, 4 } do
		local z = at + out * outward
		for side = -1, 1, 2 do
			local top = if (index + side) % 2 == 0 then 12 else 8.5
			beam(model, frame, { 0, 0.6, z }, { side * 6.8, 2.4, z }, 0.7, 0.7, colors.DARK)
			beam(
				model,
				frame,
				{ side * 6.8, 2.4, z },
				{ side * 9.5, top, z },
				0.7,
				0.7,
				colors.OLD_WOOD
			)
		end
	end
	local inside = at - 4 * outward
	beam(model, frame, { -8.8, 6, inside }, { 8.8, 6, inside }, 0.6, DECK - 1.4, { 40, 32, 30 })
end

-- Torn strips of sail under a crossbeam.
local function addSail(model: Model, frame: Frame, y: number, half: number, lengths: { number })
	beam(
		model,
		frame,
		{ -half, y - 1.2, -0.8 },
		{ half, y + 1.2, -0.8 },
		0.8,
		0.8,
		colors.PALE_WOOD
	)
	local width = (half * 2 - 2) / #lengths
	for index, length in lengths do
		if length > 0 then
			local x = -half + 1 + (index - 0.5) * width
			local top = y + x / half * 1.2
			beam(
				model,
				frame,
				{ x, top, -1.3 },
				{ x, top - length, -3.2 },
				width * 1.02,
				0.18,
				if index % 2 == 0 then colors.SAIL_SHADE else colors.SAIL
			)
		end
	end
end

local function stern(): Model
	local model: Model = {}
	addSides(model, STERN, STERN_STATIONS, 5, -1)
	addDeck(model, STERN, 18, -12, function(z)
		return if z > 12 then 6.4 + (19 - z) * 0.35 else 9.4
	end)
	addBrokenEnd(model, STERN, -13, -1)

	-- The raised cabin at the back, with a row of windows.
	for row = 0, 2 do
		for side = -1, 1, 2 do
			beam(
				model,
				STERN,
				{ side * (6.5 + row * 0.1), 16.6 + row * 1.6, 19.4 },
				{ side * (9 - row * 0.1), 14.6 + row * 1.6, 9 + row * 1.5 },
				0.7,
				PLANK_HEIGHT,
				if row == 2 then colors.PAINT else colors.WOOD
			)
		end
	end
	for row = 0, 9 do
		local half = if row < 2 then 4.6 + row else 6.6
		beam(
			model,
			STERN,
			{ -half, 4.6 + row * 1.65, 19.2 },
			{ half, 4.6 + row * 1.65, 19.2 },
			0.8,
			1.75,
			if row == 9 then colors.PAINT elseif row % 2 == 0 then colors.WOOD else colors.OLD_WOOD
		)
	end
	for index = -1, 1 do
		beam(
			model,
			STERN,
			{ index * 4 - 1.1, 14, 19.7 },
			{ index * 4 + 1.1, 14, 19.7 },
			0.4,
			2.4,
			{ 44, 52, 58 }
		)
		beam(
			model,
			STERN,
			{ index * 4, 12.7, 19.9 },
			{ index * 4, 15.3, 19.8 },
			0.25,
			0.25,
			colors.PALE_WOOD
		)
	end
	-- The rudder.
	beam(model, STERN, { 0, 0.5, 20.6 }, { 0, 9, 19.9 }, 0.7, 2.6, colors.DARK)

	-- The main mast still stands, so the wreck can be seen from far away.
	beam(model, STERN, { 0, 2, 1 }, { 0, 34, 0.4 }, 1.8, 1.8, colors.PALE_WOOD)
	beam(model, STERN, { 0, 33, 0.4 }, { 0, 56, 0 }, 1.2, 1.2, colors.WOOD)
	beam(model, STERN, { -2.2, 35, 0.4 }, { 2.2, 35, 0.4 }, 4.4, 0.6, colors.OLD_WOOD)
	for side = -1, 1, 2 do
		beam(model, STERN, { side * 2.1, 36, -1.8 }, { side * 2.1, 36, 2.6 }, 0.3, 1.6, colors.WOOD)
	end
	addSail(model, STERN, 31, 14, { 13, 16, 9, 0, 17, 12, 6, 14 })
	addSail(model, STERN, 49, 9.5, { 7, 11, 0, 9, 12, 4 })
	-- Ropes.
	for side = -1, 1, 2 do
		beam(model, STERN, { side * 9.6, 12, 3 }, { side * 0.6, 34, 0.6 }, 0.2, 0.2, colors.DARK)
		beam(model, STERN, { side * 9.6, 12, 7 }, { side * 0.6, 34, 0.6 }, 0.2, 0.2, colors.DARK)
	end
	return model
end

local function bow(): Model
	local model: Model = {}
	addSides(model, BOW, BOW_STATIONS, 1, 1)
	addDeck(model, BOW, 12, -10, function(z)
		return if z < -4 then 8 - (-4 - z) * 0.5 else 9
	end)
	addBrokenEnd(model, BOW, 13, 1)
	-- The pointed front and the long pole on it.
	beam(model, BOW, { 0, 2, -14 }, { 0, 18.6, -20 }, 1.2, 1.6, colors.DARK)
	beam(model, BOW, { 0, 14, -13 }, { 0, 23, -34 }, 1, 1, colors.PALE_WOOD)
	-- The front mast snapped.
	beam(model, BOW, { 0, 3, 1 }, { 0, 21, 0.4 }, 1.6, 1.6, colors.PALE_WOOD)
	beam(model, BOW, { 0.3, 20, 0.4 }, { 0.6, 23.5, 0.2 }, 0.7, 0.9, colors.WOOD)
	-- An anchor hangs from the side.
	beam(model, BOW, { 7.6, 12, -7 }, { 7.9, 6, -7 }, 0.25, 0.25, colors.DARK)
	beam(model, BOW, { 7.9, 7, -7 }, { 8, 2.6, -7 }, 0.6, 0.6, colors.RUST)
	for side = -1, 1, 2 do
		beam(model, BOW, { 8, 2.6, -7 }, { 8.1, 4, -7 + side * 2 }, 0.6, 0.6, colors.RUST)
	end
	return model
end

-- Cargo and broken wood on the sand around the bow. The beach rises about 1 stud in 8.
local function debris(): Model
	local model: Model = {}
	local function onSand(x: number, z: number, above: number, turn: PieceTurns.Turn): Frame
		return { place = { x, math.max(-z, 0) * 0.12 + above, z }, turn = turn }
	end
	WreckParts.crate(model, onSand(-15, -16, 1, times(turnY(24), turnX(8))), 3)
	WreckParts.crate(model, onSand(-19, -13, 0.7, times(turnY(-12), turnZ(20))), 2.3)
	WreckParts.crate(model, onSand(22, -22, 0.9, times(turnY(50), turnZ(-12))), 2.7)
	WreckParts.barrel(model, onSand(-14, -23, 0.9, times(turnY(40), turnZ(5))), 2.2)
	WreckParts.barrel(model, onSand(-17, -26, 0.9, times(turnY(110), turnZ(0))), 2.2)
	WreckParts.barrel(model, onSand(24, -13, 0.8, times(turnY(-25), turnZ(10))), 2.2)
	-- { x, z, turn, length }
	local planks = {
		{ -21, -20, 35, 7 },
		{ -12, -33, 100, 6 },
		{ 19, -32, -20, 8 },
		{ 28, -18, 70, 5 },
		{ -26, -10, 80, 6 },
		{ 20, -7, 15, 6 },
		{ -13, -6, -40, 7 },
	}
	for index, plank in planks do
		local radians = math.rad(plank[3])
		local x, z = math.sin(radians) * plank[4] / 2, math.cos(radians) * plank[4] / 2
		local function height(atZ: number): number
			return math.max(-atZ, 0) * 0.12 + 0.2
		end
		beam(
			model,
			SAND,
			{ plank[1] - x, height(plank[2] - z), plank[2] - z },
			{ plank[1] + x, height(plank[2] + z) + index % 2 * 0.7, plank[2] + z },
			1.3,
			0.35,
			if index % 2 == 0 then colors.PALE_WOOD else colors.OLD_WOOD
		)
	end
	-- The top of the front mast, with its sail still on it.
	beam(model, SAND, { 17, 2, -12 }, { 34, 5, -34 }, 1.2, 1.2, colors.PALE_WOOD)
	for index = 1, 4 do
		local x, z = 18 + index * 3, -13.5 - index * 3.9
		beam(
			model,
			SAND,
			{ x, -z * 0.12 + 1.2, z },
			{ x + 5 - index % 2 * 2, -z * 0.12 + 0.3, z + 4 },
			3.6,
			0.2,
			if index % 2 == 0 then colors.SAIL else colors.SAIL_SHADE
		)
	end
	return model
end

-- Fills a half of the hull up to its deck, so nobody can get trapped or shelter in it.
local function solid(frame: Frame, size: { number }, z: number): Solid
	return {
		size = size,
		place = WreckParts.move(frame, { 0, 0.3 + size[2] / 2, z }),
		turn = frame.turn,
	}
end

return {
	-- Three models with the same middle, because one with everything would have too many pieces to join.
	models = { ShipStern = stern(), ShipBow = bow(), ShipDebris = debris() } :: { [string]: Model },
	solids = {
		solid(STERN, { 18.5, DECK, 31 }, 2.5),
		solid(BOW, { 18, DECK, 16 }, 4),
		solid(BOW, { 11, DECK, 9 }, -8),
	} :: { Solid },
}
