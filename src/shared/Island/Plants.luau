--!strict
-- What each plant looks like, as a list of simple pieces around the point where it stands. Plain data, so
-- it can be checked and drawn outside Roblox. PlantModels turns it into Roblox parts.

local NumberStream = require("./NumberStream")

-- A piece is placed by turning by `yaw`, going `out` from the middle and `y` up, then leaning by `tilt` and
-- `roll`. Angles are in degrees. The long side of a Cylinder is its x.
export type Piece = {
	shape: "Block" | "Ball" | "Cylinder",
	size: { number },
	yaw: number,
	out: number,
	y: number,
	tilt: number,
	roll: number,
	color: { number },
}
export type Model = { Piece }

local GREEN = { 104, 148, 66 }
local DARK_GREEN = { 62, 108, 56 }
local PINE_GREEN = { 46, 92, 58 }
local PINE_LIGHT = { 66, 116, 66 }
local BARK = { 104, 76, 54 }
local STONE = { 132, 130, 126 }
local DARK_STONE = { 108, 106, 104 }
local WHITE = { 246, 244, 236 }
local YELLOW = { 244, 200, 66 }
local ORANGE = { 238, 138, 48 }
local BLUE = { 126, 152, 226 }
local PINK = { 226, 150, 196 }
local STRAW = { 214, 190, 104 }

local Plants = {}

local function piece(
	shape: "Block" | "Ball" | "Cylinder",
	size: { number },
	color: { number },
	y: number,
	out: number?,
	yaw: number?,
	tilt: number?,
	roll: number?
): Piece
	return {
		shape = shape,
		size = size,
		color = color,
		y = y,
		out = out or 0,
		yaw = yaw or 0,
		tilt = tilt or 0,
		roll = roll or 0,
	}
end

local function ball(size: number, color: { number }, y: number, out: number?, yaw: number?): Piece
	return piece("Ball", { size, size, size }, color, y, out, yaw)
end

-- A round pole that stands up, starting at height `from`.
local function pole(width: number, height: number, color: { number }, from: number): Piece
	return piece("Cylinder", { height, width, width }, color, from + height / 2, 0, 0, 0, 90)
end

-- Thin blades that lean outward.
local function blades(
	model: Model,
	seed: number,
	amount: number,
	height: number,
	lean: number,
	color: { number },
	width: number
)
	local random = NumberStream.new(seed)
	for index = 1, amount do
		local tall = height * (0.65 + 0.35 * random())
		local tilt = lean * (0.4 + 0.6 * random())
		local reach = math.sin(math.rad(tilt)) * tall / 2
		table.insert(
			model,
			piece(
				"Block",
				{ width, tall, 0.1 },
				color,
				math.cos(math.rad(tilt)) * tall / 2 - 0.1,
				reach + 0.1,
				index / amount * 360 + random() * 30,
				-tilt
			)
		)
	end
end

-- Short stems with a flat flower on top.
local function flowers(
	model: Model,
	seed: number,
	amount: number,
	petals: { number },
	middle: { number },
	width: number
)
	local random = NumberStream.new(seed)
	for index = 1, amount do
		local yaw = index / amount * 360 + random() * 40
		local out = 0.3 + random() * 0.8
		local height = 0.9 + random() * 0.8
		table.insert(model, piece("Block", { 0.12, height, 0.12 }, GREEN, height / 2, out, yaw))
		table.insert(
			model,
			piece("Cylinder", { 0.14, width, width }, petals, height, out, yaw, 0, 90)
		)
		table.insert(
			model,
			piece("Cylinder", { 0.24, width * 0.4, width * 0.4 }, middle, height, out, yaw, 0, 90)
		)
	end
end

local function tuft(): Model
	local model: Model = {}
	blades(model, 11, 9, 1.8, 38, GREEN, 0.2)
	return model
end

local function fern(): Model
	local model: Model = {}
	for index = 1, 8 do
		local yaw = index * 45 + index % 2 * 12
		-- Each leaf goes up and out, then hangs down at the tip.
		table.insert(model, piece("Block", { 0.45, 0.1, 1.3 }, DARK_GREEN, 0.55, 0.55, yaw, 38))
		table.insert(model, piece("Block", { 0.34, 0.1, 1 }, GREEN, 0.86, 1.45, yaw, -14))
	end
	return model
end

local function daisies(): Model
	local model: Model = {}
	flowers(model, 21, 6, WHITE, YELLOW, 0.62)
	blades(model, 22, 5, 0.9, 45, GREEN, 0.18)
	return model
end

-- Baguio's strawflowers.
local function everlasting(): Model
	local model: Model = {}
	flowers(model, 31, 7, ORANGE, YELLOW, 0.55)
	blades(model, 32, 5, 1, 40, DARK_GREEN, 0.18)
	return model
end

-- Milflores, the round blue and pink flowers that grow all over Baguio.
local function milflores(): Model
	local model: Model = {
		ball(1.7, DARK_GREEN, 0.7, 0.55, 0),
		ball(1.8, DARK_GREEN, 0.7, 0.6, 125),
		ball(1.6, GREEN, 0.7, 0.6, 240),
	}
	for index = 1, 7 do
		local color = if index % 3 == 0 then PINK else BLUE
		local out = if index == 7 then 0.1 else 0.95
		local y = if index == 7 then 1.8 else 1.15 + index % 2 * 0.4
		table.insert(model, ball(0.75, color, y, out, index * 60))
	end
	return model
end

local function pebbles(): Model
	return {
		piece("Block", { 0.8, 0.45, 0.6 }, STONE, 0.12, 0, 20, 8, 6),
		piece("Block", { 0.5, 0.35, 0.45 }, DARK_STONE, 0.08, 0.75, 130, -10, 5),
		piece("Block", { 0.35, 0.25, 0.4 }, STONE, 0.06, 0.8, 270, 6, -12),
	}
end

local function reeds(): Model
	local model: Model = {}
	blades(model, 41, 10, 4.2, 18, GREEN, 0.22)
	for index = 1, 3 do
		table.insert(model, piece("Block", { 0.12, 3.8, 0.12 }, GREEN, 1.9, 0.4, index * 120))
		table.insert(model, piece("Block", { 0.3, 0.9, 0.3 }, BARK, 4, 0.4, index * 120))
	end
	return model
end

local function shells(): Model
	return {
		piece("Block", { 0.5, 0.16, 0.45 }, WHITE, 0.08, 0.2, 0, 12, 0),
		piece("Block", { 0.36, 0.14, 0.3 }, PINK, 0.06, 0.7, 140, -8, 10),
		piece("Block", { 0.3, 0.14, 0.34 }, WHITE, 0.06, 0.6, 250, 0, 14),
	}
end

local function pine(): Model
	local model: Model = { pole(1.5, 18, BARK, -1.5) }
	local tiers = 6
	for tier = 1, tiers do
		local share = (tier - 1) / (tiers - 1)
		local reach = 5.2 - 3.9 * share
		-- The layers get closer together as they get smaller, so no gaps show between them.
		local y = 6 + 10.4 * (1.5 - 0.5 * share) * share
		for branch = 1, 7 do
			-- Turning each layer hides the gaps of the one below it.
			local yaw = branch / 7 * 360 + tier * 26
			table.insert(
				model,
				piece(
					"Block",
					{ reach * 0.75, 1, reach },
					if (branch + tier) % 3 == 0 then PINE_LIGHT else PINE_GREEN,
					y,
					reach * 0.42,
					yaw,
					-30
				)
			)
		end
	end
	table.insert(model, piece("Block", { 0.7, 2.6, 0.7 }, PINE_LIGHT, 17.6, 0, 20))
	return model
end

local function leafyTree(): Model
	return {
		pole(1.7, 9, BARK, -1.5),
		piece("Block", { 0.8, 5, 0.8 }, BARK, 7, 1.4, 60, -38),
		piece("Block", { 0.8, 5, 0.8 }, BARK, 7, 1.4, 230, -38),
		ball(7, DARK_GREEN, 10, 3.2, 20),
		ball(7.5, DARK_GREEN, 9.6, 3.4, 140),
		ball(6.8, DARK_GREEN, 10, 3.3, 260),
		ball(7.2, GREEN, 13, 1, 80),
		ball(4.6, GREEN, 12.6, 3.6, 200),
		ball(4.4, GREEN, 12, 4, 320),
	}
end

local function rock(main: { number }, spots: { number }): Model
	return {
		piece("Block", { 3, 2.2, 2.6 }, main, 0.8, 0, 15, 12, 8),
		piece("Block", { 2.2, 1.8, 2.4 }, spots, 0.6, 1.2, 100, -14, 20),
		piece("Block", { 1.6, 1.4, 1.5 }, main, 0.4, 1.6, 235, 20, -10),
	}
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

-- Scenery that players can't gather. Nothing here may look like something they can.
Plants.scenery = {
	Tuft = tuft(),
	Fern = fern(),
	Daisies = daisies(),
	Everlasting = everlasting(),
	Milflores = milflores(),
	Pebbles = pebbles(),
	Reeds = reeds(),
	Shells = shells(),
} :: { [string]: Model }

-- Stand-ins for things players will gather, shown only in Studio until Phase 3 makes the real ones.
Plants.markers = {
	Pine = pine(),
	LeafyTree = leafyTree(),
	Bato = rock(STONE, DARK_STONE),
	Iron = rock(DARK_STONE, { 176, 98, 62 }),
	Kogon = kogon(),
	Strawberry = strawberryPlant(),
	Kamote = kamotePlant(),
	Fish = fish(),
} :: { [string]: Model }

return Plants
