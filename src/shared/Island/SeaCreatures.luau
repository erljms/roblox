--!strict
-- Fish and shellfish that players can catch, and which of them lives where. All of them give the item Fish.

local NumberStream = require("./NumberStream")
local PlantShapes = require("./PlantShapes")
local SeaPieces = require("./SeaPieces")

type Model = PlantShapes.Model
export type Creature = {
	-- What the Kunin button says.
	label: string,
	-- Swims around its spot. The rest sits on the sea floor.
	swims: boolean,
	model: Model,
}
export type Home = "River" | "Sea" | "SeaFloor"

local piece = PlantShapes.piece
local branch = SeaPieces.branch
local away = SeaPieces.away
local fish = SeaPieces.fish

local BLACK = { 26, 26, 32 }

-- A catfish: flat head, long body and whiskers.
local function hito(): Model
	local brown = { 92, 74, 62 }
	local model = fish({
		length = 3.6,
		height = 0.85,
		width = 0.8,
		back = brown,
		belly = { 176, 152, 124 },
		fin = { 70, 56, 50 },
		finSize = 0.8,
	})
	for _, side in { -1, 1 } do
		for index = 0, 1 do
			local from = { side * 0.24, -0.1, -1.6 }
			branch(
				model,
				from,
				{ side * (0.9 + index * 0.1), -0.3 + index * 0.4, -1.9 + index * 0.7 },
				0.07,
				BLACK
			)
		end
	end
	return model
end

-- A stingray: a flat diamond with a long tail.
local function pagi(): Model
	local top, light = { 134, 122, 104 }, { 96, 150, 196 }
	local body = piece("Block", { 2.1, 0.26, 2.1 }, top, 0)
	body.spin = 45
	local middle = piece("Block", { 1.3, 0.44, 1.3 }, { 112, 100, 88 }, 0.04, -0.1)
	middle.spin = 45
	local model: Model = { body, middle }
	branch(model, { 0, 0, 1.2 }, { 0, 0.12, 3.4 }, 0.13, { 92, 82, 74 })
	for index = 1, 6 do
		table.insert(model, piece("Block", { 0.22, 0.1, 0.22 }, light, 0.12, 0.98, index * 60 + 12))
	end
	for _, side in { -1, 1 } do
		branch(model, { side * 0.3, 0.2, -0.62 }, { side * 0.3, 0.34, -0.62 }, 0.2, BLACK)
	end
	return model
end

local function claw(model: Model, side: number, from: { number }, size: number, color: { number })
	local wrist = { from[1] + side * 0.55 * size, from[2] + 0.2 * size, from[3] - 0.6 * size }
	branch(model, from, wrist, 0.26 * size, color)
	branch(
		model,
		wrist,
		{ wrist[1] - side * 0.1 * size, wrist[2] + 0.06, wrist[3] - 0.62 * size },
		0.44 * size,
		color
	)
	for _, finger in { -1, 1 } do
		local start = {
			wrist[1] - side * 0.1 * size + finger * 0.13 * size,
			wrist[2] + 0.06,
			wrist[3] - 0.5 * size,
		}
		branch(
			model,
			start,
			{ start[1] + finger * 0.04 * size, start[2], start[3] - 0.5 * size },
			0.17 * size,
			{ 250, 170, 96 }
		)
	end
end

local function alimango(): Model
	local shell, leg = { 178, 70, 42 }, { 140, 54, 40 }
	local model: Model = {
		piece("Block", { 1.7, 0.5, 1.1 }, shell, 0.62, 0, 0),
		piece("Block", { 1.3, 0.66, 0.86 }, { 204, 92, 52 }, 0.64, 0, 0),
	}
	for _, side in { -1, 1 } do
		for index = -1, 1 do
			local from = { side * 0.75, 0.55, 0.1 + index * 0.32 }
			local knee = { side * 1.35, 0.8, 0.14 + index * 0.52 }
			branch(model, from, knee, 0.17, leg)
			branch(model, knee, { side * 1.7, 0, 0.16 + index * 0.68 }, 0.13, leg)
		end
		claw(model, side, { side * 0.6, 0.6, -0.4 }, 1, shell)
		branch(model, { side * 0.26, 0.8, -0.5 }, { side * 0.26, 1.12, -0.56 }, 0.14, BLACK)
	end
	return model
end

local function banagan(): Model
	local shell, light = { 190, 44, 46 }, { 226, 92, 70 }
	local model: Model = {}
	branch(model, { 0, 0.5, 0.2 }, { 0, 0.62, -1.1 }, 0.72, shell)
	-- The tail gets narrower in steps and bends down.
	for index = 0, 3 do
		local z = 0.2 + index * 0.36
		branch(
			model,
			{ 0, 0.52 - index * 0.05, z },
			{ 0, 0.47 - index * 0.06, z + 0.38 },
			0.64 - index * 0.09,
			if index % 2 == 0 then light else shell
		)
	end
	for index = -1, 1 do
		local tail = piece("Block", { 0.36, 0.08, 0.62 }, light, 0.2, -1.86, 0)
		tail.yaw = index * 24
		table.insert(model, tail)
	end
	for _, side in { -1, 1 } do
		claw(model, side, { side * 0.3, 0.45, -0.8 }, 1.05, shell)
		for index = 0, 2 do
			branch(
				model,
				{ side * 0.3, 0.4, -0.6 + index * 0.34 },
				{ side * 0.95, 0, -0.7 + index * 0.44 },
				0.11,
				shell
			)
		end
		branch(model, { side * 0.14, 0.8, -1.1 }, { side * 0.75, 1.5, -2.3 }, 0.07, light)
		branch(model, { side * 0.2, 0.86, -1.02 }, { side * 0.2, 1.04, -1.12 }, 0.14, BLACK)
	end
	return model
end

-- Two shells with ribs, a little open.
local function halaan(): Model
	local cream, line = { 226, 204, 150 }, { 176, 142, 92 }
	local model: Model = {}
	for half = 0, 1 do
		local tilt = if half == 0 then 0 else 26
		for ring = 0, 3 do
			local shell = piece(
				"Cylinder",
				{ 0.2, 1.7 - ring * 0.36, 1.7 - ring * 0.36 },
				if ring % 2 == 0 then cream else line,
				0.18 + half * (0.42 + ring * 0.1) - (1 - half) * ring * 0.03,
				ring * 0.05,
				180,
				tilt * 0.6,
				90
			)
			table.insert(model, shell)
		end
	end
	table.insert(model, piece("Block", { 0.9, 0.3, 0.5 }, { 240, 168, 150 }, 0.4, 0.45, 0))
	return model
end

-- A clump of mussels that stand on their points.
local function tahong(): Model
	local model: Model = {}
	local random = NumberStream.new(121)
	for index = 1, 7 do
		local yaw = index * 60 + random() * 20
		local out = if index == 7 then 0 else 0.55
		local from = away({ 0, 0, 0 }, yaw, 90, out)
		local to = away(from, yaw, if index == 7 then 0 else 26, 1 + random() * 0.4)
		branch(model, from, to, 0.42, { 40, 46, 74 })
		branch(model, away(from, yaw, 26, 0.5), to, 0.47, { 34, 112, 108 })
		branch(model, to, { to[1], to[2] + 0.08, to[3] }, 0.3, { 224, 142, 70 })
	end
	return model
end

local SeaCreatures = {}

SeaCreatures.kinds = {
	Tilapia = {
		label = "Tilapia",
		swims = true,
		model = fish({
			length = 2.6,
			height = 1.3,
			width = 0.5,
			back = { 98, 122, 92 },
			belly = { 186, 196, 160 },
			fin = { 206, 112, 70 },
			stripes = { 66, 88, 74 },
		}),
	},
	Karpa = {
		label = "Karpa",
		swims = true,
		model = fish({
			length = 3,
			height = 1.15,
			width = 0.62,
			back = { 214, 150, 52 },
			belly = { 246, 208, 124 },
			fin = { 220, 96, 44 },
			spots = { 166, 98, 36 },
		}),
	},
	Hito = { label = "Hito", swims = true, model = hito() },
	Bangus = {
		label = "Bangus",
		swims = true,
		model = fish({
			length = 3.2,
			height = 1,
			width = 0.46,
			back = { 74, 112, 160 },
			belly = { 222, 232, 238 },
			fin = { 126, 152, 184 },
			finSize = 1.25,
		}),
	},
	LapuLapu = {
		label = "Lapu-lapu",
		swims = true,
		model = fish({
			length = 3,
			height = 1.35,
			width = 0.72,
			back = { 206, 74, 46 },
			belly = { 244, 158, 104 },
			fin = { 160, 48, 42 },
			spots = { 96, 188, 226 },
		}),
	},
	MayaMaya = {
		label = "Maya-maya",
		swims = true,
		model = fish({
			length = 2.8,
			height = 1.25,
			width = 0.52,
			back = { 226, 92, 104 },
			belly = { 252, 200, 186 },
			fin = { 246, 190, 70 },
		}),
	},
	Loro = {
		label = "Loro",
		swims = true,
		model = fish({
			length = 2.7,
			height = 1.3,
			width = 0.6,
			back = { 38, 158, 148 },
			belly = { 126, 220, 176 },
			fin = { 246, 134, 66 },
			stripes = { 238, 120, 150 },
		}),
	},
	Pagi = { label = "Pagi", swims = true, model = pagi() },
	Alimango = { label = "Alimango", swims = false, model = alimango() },
	Banagan = { label = "Banagan", swims = false, model = banagan() },
	Halaan = { label = "Halaan", swims = false, model = halaan() },
	Tahong = { label = "Tahong", swims = false, model = tahong() },
} :: { [string]: Creature }

SeaCreatures.homes = {
	River = { "Tilapia", "Karpa", "Hito" },
	Sea = { "Bangus", "LapuLapu", "MayaMaya", "Loro", "Pagi" },
	SeaFloor = { "Alimango", "Banagan", "Halaan", "Tahong" },
} :: { [Home]: { string } }

-- Which creature a spot gets. The same spot always gets the same one, for as long as it stays in one home.
function SeaCreatures.pick(home: Home, id: number): string
	local kinds = SeaCreatures.homes[home]
	-- A different number than the one for sizes, or every kind would come in one size only.
	return kinds[math.floor(id * 0.7548777 % 1 * #kinds) + 1]
end

return SeaCreatures
