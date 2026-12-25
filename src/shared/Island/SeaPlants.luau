--!strict
-- Corals, sea rocks and seaweed on the sea floor. Only for looks. Rocks always carry coral or weed, because
-- bare stone means Bato.

local NumberStream = require("./NumberStream")
local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")
local SeaPieces = require("./SeaPieces")

type Model = PlantShapes.Model
type Color = { number }

local piece = PlantShapes.piece
local round = PlantShapes.round
local branch = SeaPieces.branch
local away = SeaPieces.away

local ORANGE = { 238, 118, 52 }
local LIGHT_ORANGE = { 250, 166, 92 }
local RED = { 214, 66, 78 }
local PINK = { 244, 128, 130 }
local LILAC = { 172, 126, 200 }
local LIGHT_LILAC = { 210, 172, 226 }
local DEEP_PURPLE = { 74, 50, 104 }
local PURPLE = { 124, 78, 188 }
local BLUE = { 60, 124, 206 }
local LIGHT_BLUE = { 118, 184, 232 }
local TEAL = { 58, 176, 162 }
local LIGHT_TEAL = { 132, 220, 196 }
local YELLOW = { 240, 194, 66 }
local PALE = { 238, 220, 190 }
local RUST = { 176, 86, 58 }
local WEED = { 44, 128, 70 }
local LIGHT_WEED = { 134, 196, 62 }
local SAND_STONE = { 190, 168, 136 }
local SEA_STONE = { 96, 92, 116 }

local SeaPlants = {}

-- The highest point of each kind at size 1, so nothing sticks out of the water.
SeaPlants.heights = {
	StagCoral = 4.6,
	RoseCoral = 3.2,
	TubeCoral = 3,
	ChimneyCoral = 6.6,
	FanCoral = 3.6,
	BrainCoral = 2.8,
	FingerCoral = 2.6,
	ReefRock = 5,
	SeaRock = 8,
	Kelp = 9.6,
	SeaGrass = 2.8,
} :: { [string]: number }

-- A low, smooth stone that a coral grows on: warm on top, cool below.
local function base(model: Model, size: number)
	round(model, size, 0.4, SEA_STONE, size * 0.05, 0, 0)
	round(model, size * 0.8, 0.36, SAND_STONE, size * 0.13, 0, 18)
end

-- Stems that split in two, and get lighter at the tips.
local function branches(
	model: Model,
	seed: number,
	stems: number,
	height: number,
	lean: number,
	width: number,
	color: Color,
	tip: Color,
	place: { number }?
)
	local random = NumberStream.new(seed)
	for index = 1, stems do
		local yaw = index / stems * 360 + random() * 30
		local tilt = lean * (0.5 + 0.5 * random())
		local long = height * (0.8 + 0.2 * random())
		local from = away(place or { 0, 0, 0 }, yaw, 80, width * 0.7)
		local fork = away(from, yaw, tilt, long * 0.5)
		branch(model, from, fork, width, color)
		for _, side in { -1, 1 } do
			local turned = yaw + side * (38 + random() * 24)
			local middle = away(fork, turned, tilt + 6, long * 0.28)
			branch(model, fork, middle, width * 0.74, color)
			branch(model, middle, away(middle, turned, tilt - 14, long * 0.24), width * 0.54, tip)
		end
	end
end

-- An open pipe: a round stem with a dark hole in a light rim.
local function tube(
	model: Model,
	from: { number },
	to: { number },
	width: number,
	color: Color,
	rim: Color
)
	branch(model, from, to, width, color, true)
	local x, y, z = to[1] - from[1], to[2] - from[2], to[3] - from[3]
	local length = math.sqrt(x * x + y * y + z * z)
	local function past(gap: number): { number }
		return { to[1] + x / length * gap, to[2] + y / length * gap, to[3] + z / length * gap }
	end
	branch(model, past(-0.22), past(0.06), width * 1.16, rim, true)
	branch(model, past(-0.05), past(0.1), width * 0.76, DEEP_PURPLE, true)
end

local function stagCoral(): Model
	local model: Model = {}
	base(model, 2.6)
	branches(model, 101, 7, 4.6, 46, 0.52, ORANGE, LIGHT_ORANGE)
	return model
end

local function roseCoral(): Model
	local model: Model = {}
	base(model, 2)
	branches(model, 102, 8, 3.1, 58, 0.42, RED, PINK)
	return model
end

local function tubeCoral(): Model
	local model: Model = {}
	base(model, 3)
	local random = NumberStream.new(103)
	for index = 1, 7 do
		local yaw = index * 60 + random() * 16
		local lean = if index == 7 then 4 else 20 + random() * 22
		local out = if index == 7 then 0 else 0.75
		local from = away({ 0, 0.2, 0 }, yaw, 90, out)
		local long = if index == 7 then 2.5 else 1.5 + random() * 0.7
		tube(model, from, away(from, yaw, lean, long), 0.86, LILAC, LIGHT_LILAC)
	end
	return model
end

-- A tall one with pipes that point every way, and yellow fingers beside it.
local function chimneyCoral(): Model
	local model: Model = {}
	base(model, 3.2)
	local color, rim = RUST, LIGHT_ORANGE
	local bend = { 0.3, 2.9, 0.1 }
	branch(model, { 0, 0, 0 }, bend, 1.1, color, true)
	tube(model, bend, { -0.2, 6.2, -0.2 }, 0.9, color, rim)
	tube(model, { 0.1, 1.2, 0 }, { -1.7, 2.9, 0.5 }, 0.8, color, rim)
	tube(model, { 0.2, 2.4, 0 }, { 1.7, 4.1, -0.3 }, 0.76, color, rim)
	tube(model, { 0, 3.6, 0 }, { -1.2, 4.9, -0.7 }, 0.66, color, rim)
	branches(model, 104, 3, 3, 34, 0.32, YELLOW, YELLOW, { 1.5, 0.1, 0.9 })
	return model
end

-- Ribs side by side that open like a hand fan.
local function fanCoral(): Model
	local model: Model = {}
	base(model, 2.8)
	for index = -5, 5 do
		local lean = index * 15
		local long = 3.4 - math.abs(index) * 0.13
		local from = { 0, 0.15, 0 }
		-- Every second rib stands a bit back, which makes folds.
		local to = away(from, 90, lean, long)
		to[3] = if index % 2 == 0 then 0.24 else -0.24
		local color = if index % 2 == 0 then BLUE else LIGHT_BLUE
		branch(model, from, to, 0.56, color)
	end
	return model
end

local function brainCoral(): Model
	local model: Model = {}
	base(model, 3.4)
	round(model, 2.9, 0.8, TEAL, 1.5, 0.3, 40)
	round(model, 1.9, 0.8, PURPLE, 0.95, 1.7, 170)
	round(model, 1.5, 0.8, LIGHT_TEAL, 0.8, 1.7, 285)
	-- Ridges that run over the top.
	for index = -1, 1 do
		local ridge =
			piece("Block", { 0.14, 0.24, 1.1 - math.abs(index) * 0.2 }, LIGHT_TEAL, 2.62, 0.3, 40)
		ridge.spin = index * 22
		table.insert(model, ridge)
	end
	return model
end

-- A dome of thick, short fingers.
local function fingerCoral(): Model
	local model: Model = {}
	base(model, 3.2)
	for ring = 0, 2 do
		local amount = ({ 1, 6, 10 })[ring + 1]
		for index = 1, amount do
			local yaw = index / amount * 360 + ring * 17
			local from = away({ 0, 0.3, 0 }, yaw, 90, ring * 0.45)
			local long = 2.1 - ring * 0.35
			local color = if (index + ring) % 3 == 0 then LILAC else { 190, 72, 128 }
			branch(model, from, away(from, yaw, ring * 27, long), 0.56, color)
		end
	end
	return model
end

-- A rock with three small corals on it.
local function reefRock(): Model
	local model: Model = {}
	round(model, 5, 0.6, SEA_STONE, 0.9, 0, 0)
	round(model, 3.9, 0.5, SAND_STONE, 1.9, 0.2, 40)
	round(model, 2.9, 0.62, SEA_STONE, 0.5, 2.4, 200)
	branches(model, 105, 4, 2.4, 46, 0.36, ORANGE, LIGHT_ORANGE, { 0.4, 2.5, 0.2 })
	branches(model, 106, 3, 1.7, 44, 0.32, BLUE, LIGHT_BLUE, { -0.8, 1.2, 2.2 })
	round(model, 1.5, 0.6, TEAL, 2.4, 1.4, 120)
	return model
end

-- A big one, for hiding fish behind.
local function seaRock(): Model
	local model: Model = {}
	round(model, 8.4, 0.62, SEA_STONE, 1.6, 0, 0)
	round(model, 6.4, 0.7, SEA_STONE, 4, 0.7, 60)
	round(model, 5, 0.42, SAND_STONE, 5.8, 0.7, 75)
	round(model, 4.8, 0.7, SEA_STONE, 1, 4, 210)
	round(model, 3.8, 0.4, SAND_STONE, 2.3, 4, 215)
	round(model, 2.6, 0.4, WEED, 6.6, 1, 30)
	round(model, 1.9, 0.6, TEAL, 6, 2.4, 190)
	branches(model, 107, 4, 2.6, 50, 0.4, RED, PINK, { 2, 2.8, 3.4 })
	branches(model, 108, 3, 1.9, 44, 0.34, PALE, YELLOW, { -1.3, 6.4, -0.4 })
	return model
end

-- Long ribbons that wind up toward the light.
local function kelp(): Model
	local model: Model = {}
	for index = 1, 6 do
		local yaw = index * 60
		local from = away({ 0, -0.1, 0 }, yaw, 90, 0.35 + index % 3 * 0.35)
		for part = 1, 3 + index % 3 + index % 2 do
			local lean = if (part + index) % 2 == 0 then 24 else -20
			local to = away(from, yaw + 50, lean, 1.7)
			local middle = {
				(from[1] + to[1]) / 2,
				(from[2] + to[2]) / 2,
				(from[3] + to[3]) / 2,
			}
			table.insert(
				model,
				PieceTurns.piece(
					"Block",
					{ 0.5 - part * 0.045, 1.86, 0.08 },
					if part % 2 == 0 then WEED else LIGHT_WEED,
					middle,
					PieceTurns.times(PieceTurns.turnY(yaw + 50), PieceTurns.turnX(-lean))
				)
			)
			from = to
		end
	end
	return model
end

local function seaGrass(): Model
	local model: Model = {}
	PlantShapes.blades(model, 110, 9, 2.7, 26, WEED, 0.2)
	PlantShapes.blades(model, 111, 5, 2, 34, LIGHT_WEED, 0.18)
	return model
end

SeaPlants.models = {
	StagCoral = stagCoral(),
	RoseCoral = roseCoral(),
	TubeCoral = tubeCoral(),
	ChimneyCoral = chimneyCoral(),
	FanCoral = fanCoral(),
	BrainCoral = brainCoral(),
	FingerCoral = fingerCoral(),
	ReefRock = reefRock(),
	SeaRock = seaRock(),
	Kelp = kelp(),
	SeaGrass = seaGrass(),
} :: { [string]: Model }

return SeaPlants
