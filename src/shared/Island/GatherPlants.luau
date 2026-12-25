--!strict
-- Trees, rocks and plants that players will gather. The Inventory system puts them on the island.

local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model

local GREEN = PlantShapes.colors.GREEN
local LIME = PlantShapes.colors.LIME
local DARK_GREEN = PlantShapes.colors.DARK_GREEN
local TEAL = PlantShapes.colors.TEAL
local PINE_GREEN = PlantShapes.colors.PINE_GREEN
local PINE_LIGHT = PlantShapes.colors.PINE_LIGHT
local BARK = PlantShapes.colors.BARK
local DARK_BARK = PlantShapes.colors.DARK_BARK
local STONE = PlantShapes.colors.STONE
local DARK_STONE = PlantShapes.colors.DARK_STONE
local STRAW = PlantShapes.colors.STRAW

local piece = PlantShapes.piece
local ball = PlantShapes.ball
local pole = PlantShapes.pole
local blades = PlantShapes.blades
local lump = PlantShapes.lump
local stone = PlantShapes.stone

-- Roots that spread out from the bottom of a trunk.
local function roots(model: Model, amount: number, length: number)
	for index = 1, amount do
		table.insert(
			model,
			piece(
				"Block",
				{ 0.7, 0.7, length },
				if index % 2 == 0 then BARK else DARK_BARK,
				0.35,
				length * 0.45,
				index / amount * 360 + 15,
				-24
			)
		)
	end
end

local function pine(): Model
	local model: Model = { pole(1.4, 19, BARK, -1.5) }
	roots(model, 5, 2.2)
	local tiers = 8
	for tier = 1, tiers do
		local share = (tier - 1) / (tiers - 1)
		local reach = 5 - 3.8 * share
		-- The layers get closer together as they get smaller, so no gaps show between them.
		local y = 5 + 13.4 * (1.4 - 0.4 * share) * share
		for branch = 1, 9 do
			-- Turning each layer hides the gaps of the one below it. Uneven lengths make it jagged.
			local yaw = branch * 40 + tier * 23
			local long = reach * (0.86 + (branch * 5 + tier) % 4 * 0.07)
			table.insert(
				model,
				piece(
					"Block",
					{ reach * 0.42, 0.7, long },
					if (branch + tier) % 3 == 0 then PINE_LIGHT else PINE_GREEN,
					y,
					long * 0.46,
					yaw,
					-34
				)
			)
		end
	end
	table.insert(model, piece("Block", { 0.6, 2.6, 0.6 }, PINE_LIGHT, 19, 0, 20))
	return model
end

-- A wide old tree: thick trunk, big branches, and leaves that go from dark on one side to light on top.
local function leafyTree(): Model
	local model: Model = { pole(2.4, 8.5, BARK, -1) }
	roots(model, 7, 3)
	for index = 1, 5 do
		table.insert(
			model,
			piece(
				"Block",
				{ 0.9, 6.5, 0.9 },
				if index % 2 == 0 then BARK else DARK_BARK,
				8.4,
				2,
				index * 72,
				-44
			)
		)
	end
	for index = 1, 9 do
		local color = if index <= 4 then TEAL else DARK_GREEN
		lump(model, 5.2, 0.85, color, 10.4 + index % 3 * 0.9, 5.2, index * 40)
	end
	for index = 1, 7 do
		local color = if index <= 3 then DARK_GREEN elseif index % 2 == 0 then GREEN else LIME
		lump(model, 4.8, 0.85, color, 13.4 + index % 2 * 0.8, 3.4, index * 51 + 20)
	end
	for index = 1, 4 do
		lump(model, 4, 0.85, if index == 1 then GREEN else LIME, 16, 1.5, index * 90 + 40)
	end
	return model
end

-- What stays behind when a tree is cut.
local function stump(): Model
	local model: Model = { pole(2, 2.2, BARK, -0.6), pole(1.7, 0.12, STRAW, 1.55) }
	roots(model, 6, 2)
	return model
end

local function rock(top: { number }, spots: { number }): Model
	local model: Model = {}
	stone(model, 3.6, 0.2, 15, top)
	stone(model, 2.4, 1.9, 130, spots)
	stone(model, 1.9, 2, 250, top)
	return model
end

-- Gray rock with bright orange lumps on every side, easy to spot in a dark cave.
local function ironRock(): Model
	local gray, ore = { 116, 114, 120 }, { 232, 116, 34 }
	local model = rock(gray, gray)
	for index = 1, 5 do
		lump(model, 1.2 + index % 2 * 0.4, 0.9, ore, 0.9 + index % 3 * 0.3, 1.6, index * 72)
	end
	lump(model, 1.5, 0.9, ore, 2.3, 0.3, 40)
	return model
end

local function kogon(): Model
	local model: Model = {}
	blades(model, 51, 14, 4.4, 24, STRAW, 0.24)
	return model
end

local function strawberryPlant(): Model
	local model: Model = {
		ball(1.3, GREEN, 0.4, 0.5, 0),
		ball(1.4, DARK_GREEN, 0.4, 0.5, 120),
		ball(1.3, GREEN, 0.4, 0.5, 240),
	}
	for index = 1, 5 do
		table.insert(model, ball(0.5, { 214, 42, 54 }, 0.55, 1.05, index * 72))
	end
	return model
end

local function kamotePlant(): Model
	local model: Model = {}
	for index = 1, 8 do
		local color = if index % 2 == 0 then { 118, 74, 128 } else DARK_GREEN
		table.insert(
			model,
			piece("Block", { 0.8, 0.12, 0.9 }, color, 0.4 + index % 3 * 0.12, 0.85, index * 45, 16)
		)
	end
	table.insert(model, ball(0.9, { 156, 82, 110 }, 0.15))
	return model
end

local function fish(): Model
	return {
		piece("Block", { 0.5, 0.9, 1.8 }, { 110, 150, 190 }, 0),
		piece("Block", { 0.3, 0.8, 0.8 }, { 84, 122, 170 }, 0, -1.1, 0, 45),
	}
end

local GatherPlants = {
	Pine = pine(),
	LeafyTree = leafyTree(),
	Stump = stump(),
	Bato = rock(STONE, DARK_STONE),
	Iron = ironRock(),
	Kogon = kogon(),
	Strawberry = strawberryPlant(),
	Kamote = kamotePlant(),
	Fish = fish(),
} :: { [string]: Model }

return GatherPlants
