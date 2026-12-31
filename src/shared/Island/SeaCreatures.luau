--!strict
-- Fish and shellfish that players can catch. Each is an item with the same name, see Config/Fish.

local PlantShapes = require("./PlantShapes")
local SeaPieces = require("./SeaPieces")
local Shape = require("./Shape")

type Model = PlantShapes.Model
export type Creature = {
	-- What the Kunin button says.
	label: string,
	-- Swims around its spot. The rest sits on the sea floor.
	swims: boolean,
	model: Model,
}
export type Home = "River" | "RiverFloor" | "Sea" | "SeaFloor"

local piece = PlantShapes.piece
local branch = SeaPieces.branch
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

-- A freshwater eel, in the shape of a wave.
local function igat(): Model
	local model: Model = {}
	local function at(step: number): { number }
		return { math.sin(step * 0.95) * 0.42, 0, step * 0.52 - 2.1 }
	end
	for step = 0, 7 do
		local width = if step == 0 then 0.5 else 0.54 - step * 0.045
		branch(model, at(step), at(step + 1.12), width, { 92, 86, 54 }, true)
		local low, next_ = at(step), at(step + 1.05)
		low[2], next_[2] = -0.09, -0.09
		branch(model, low, next_, width * 0.86, { 196, 178, 112 }, true)
	end
	for _, side in { -1, 1 } do
		branch(model, { side * 0.2, 0.12, -1.92 }, { side * 0.27, 0.12, -1.92 }, 0.14, BLACK)
	end
	-- One long fin over the whole back.
	for step = 2, 7 do
		local from, to = at(step), at(step + 1.05)
		from[2], to[2] = 0.27 - step * 0.02, 0.25 - step * 0.02
		branch(model, from, to, 0.09, { 66, 62, 42 })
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

-- A blue swimming crab, with a wide shell.
local function alimasag(): Model
	local shell, leg = { 58, 108, 150 }, { 74, 132, 190 }
	local model: Model = {
		piece("Oval", { 2.3, 0.72, 1.3 }, shell, 0.62),
		piece("Oval", { 1.5, 0.6, 0.8 }, { 112, 150, 158 }, 0.76),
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
	table.insert(model, piece("Oval", { 0.86, 0.84, 1.8 }, shell, 0.56, 0.42, 0, 4))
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

-- A river prawn: a curved body, a beak, and very long thin blue claws.
local function ulang(): Model
	local shell, light, blue = { 132, 146, 120 }, { 190, 190, 150 }, { 52, 104, 178 }
	local model: Model = {}
	branch(model, { 0, 0.62, 0.3 }, { 0, 0.72, -0.8 }, 0.56, shell)
	branch(model, { 0, 0.9, -0.6 }, { 0, 1.14, -1.5 }, 0.12, light)
	local points = {
		{ 0, 0.64, 0.24 },
		{ 0, 0.72, 0.66 },
		{ 0, 0.62, 1.06 },
		{ 0, 0.38, 1.36 },
		{ 0, 0.16, 1.56 },
	}
	for index = 1, 4 do
		branch(
			model,
			points[index],
			points[index + 1],
			0.56 - index * 0.07,
			if index % 2 == 0 then shell else light
		)
	end
	for index = -1, 1 do
		local tail = piece("Block", { 0.24, 0.07, 0.5 }, blue, 0.12, -1.74, 0)
		tail.yaw = index * 20
		table.insert(model, tail)
	end
	for _, side in { -1, 1 } do
		local elbow = { side * 0.75, 0.74, -1.2 }
		local wrist = { side * 0.62, 0.42, -2.2 }
		branch(model, { side * 0.2, 0.52, -0.5 }, elbow, 0.12, blue)
		branch(model, elbow, wrist, 0.17, blue)
		for _, finger in { -1, 1 } do
			branch(
				model,
				{ wrist[1] + finger * 0.05, wrist[2], wrist[3] },
				{ wrist[1] + finger * 0.1, wrist[2], wrist[3] - 0.6 },
				0.09,
				{ 236, 146, 70 }
			)
		end
		for index = 0, 2 do
			branch(
				model,
				{ side * 0.2, 0.46, -0.4 + index * 0.32 },
				{ side * 0.72, 0, -0.5 + index * 0.44 },
				0.08,
				light
			)
		end
		branch(model, { side * 0.1, 0.86, -0.8 }, { side * 0.8, 1.5, -1.9 }, 0.05, { 214, 120, 84 })
		branch(model, { side * 0.2, 0.9, -0.74 }, { side * 0.27, 1, -0.84 }, 0.13, BLACK)
	end
	return model
end

-- Two smooth shells, a little open.
local function halaan(): Model
	local line = { 176, 142, 92 }
	return {
		piece("Oval", { 1.9, 0.62, 1.6 }, { 214, 190, 138 }, 0.26),
		piece("Oval", { 1.5, 0.4, 1.2 }, { 240, 168, 150 }, 0.5, 0.12),
		piece("Oval", { 1.9, 0.62, 1.6 }, { 232, 212, 160 }, 0.78, 0, 0, 16),
		piece("Oval", { 1.36, 0.3, 1.12 }, line, 1, -0.05, 0, 16),
		piece("Oval", { 0.84, 0.24, 0.7 }, { 240, 224, 180 }, 1.13, -0.1, 0, 16),
	}
end

-- A clump of mussels that stand on their points.
local function tahong(): Model
	local model: Model = {}
	for index = 1, 5 do
		local yaw, lean = index * 90 + 20, if index == 5 then 4 else -24
		local out = if index == 5 then 0 else 0.5
		local color = if index % 2 == 0 then { 34, 112, 108 } else { 44, 62, 98 }
		table.insert(model, piece("Oval", { 0.86, 1.6, 0.5 }, color, 0.68, out, yaw, lean))
	end
	for index = 1, 4 do
		table.insert(
			model,
			piece("Block", { 0.3, 0.12, 0.2 }, { 224, 142, 70 }, 1.42, 0.8, index * 90 + 20, -24)
		)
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
			height = 1.35,
			width = 0.5,
			back = { 98, 122, 92 },
			belly = { 186, 196, 160 },
			fin = { 206, 112, 70 },
			stripes = { 66, 88, 74 },
		}),
	},
	-- Not in any home: it takes the place of a tilapia once in a while.
	GoldenTilapia = {
		label = "Golden tilapia",
		swims = true,
		model = fish({
			length = 2.6,
			height = 1.35,
			width = 0.5,
			back = { 255, 190, 30 },
			belly = { 255, 236, 140 },
			fin = { 255, 150, 20 },
			stripes = { 255, 214, 74 },
		}),
	},
	Dalag = {
		label = "Dalag",
		swims = true,
		model = fish({
			length = 3.6,
			height = 0.9,
			width = 0.74,
			back = { 74, 72, 52 },
			belly = { 178, 166, 122 },
			fin = { 58, 56, 44 },
			stripes = { 44, 42, 34 },
			finSize = 0.85,
		}),
	},
	Hito = { label = "Hito", swims = true, model = hito() },
	Ayungin = {
		label = "Ayungin",
		swims = true,
		model = fish({
			length = 2.2,
			height = 0.95,
			width = 0.42,
			back = { 150, 164, 172 },
			belly = { 228, 234, 232 },
			fin = { 226, 200, 120 },
		}),
	},
	Biya = {
		label = "Biya",
		swims = true,
		model = fish({
			length = 2,
			height = 0.62,
			width = 0.56,
			back = { 172, 142, 92 },
			belly = { 226, 206, 160 },
			fin = { 206, 170, 104 },
			spots = { 104, 78, 52 },
			finSize = 1.2,
		}),
	},
	Martiniko = {
		label = "Martiniko",
		swims = true,
		model = fish({
			length = 2.3,
			height = 1,
			width = 0.54,
			back = { 92, 104, 58 },
			belly = { 190, 170, 98 },
			fin = { 146, 84, 50 },
			spots = { 48, 56, 38 },
		}),
	},
	Igat = { label = "Igat", swims = true, model = igat() },
	Ulang = { label = "Ulang", swims = false, model = ulang() },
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
	Tuna = {
		label = "Tuna",
		swims = true,
		model = fish({
			length = 4,
			height = 1.3,
			width = 0.86,
			back = { 42, 62, 112 },
			belly = { 214, 222, 230 },
			fin = { 240, 200, 72 },
			finSize = 0.95,
		}),
	},
	Clownfish = {
		label = "Clownfish",
		swims = true,
		model = fish({
			length = 1.9,
			height = 0.95,
			width = 0.46,
			back = { 240, 112, 34 },
			belly = { 250, 146, 60 },
			fin = { 236, 96, 30 },
			stripes = { 250, 248, 240 },
			finSize = 0.9,
		}),
	},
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
	Alimasag = { label = "Alimasag", swims = false, model = alimasag() },
	Banagan = { label = "Banagan", swims = false, model = banagan() },
	Halaan = { label = "Halaan", swims = false, model = halaan() },
	Tahong = { label = "Tahong", swims = false, model = tahong() },
} :: { [string]: Creature }

-- Each kind lives where it does in real life, and in one place only.
SeaCreatures.homes = {
	River = { "Tilapia", "Dalag", "Hito", "Ayungin", "Biya", "Martiniko", "Igat" },
	RiverFloor = { "Ulang" },
	Sea = { "LapuLapu", "MayaMaya", "Loro", "Tuna", "Clownfish", "Bangus" },
	SeaFloor = { "Alimasag", "Banagan", "Halaan", "Tahong" },
} :: { [Home]: { string } }

-- Where a spot is. Spots on the bottom are right on the ground.
function SeaCreatures.homeAt(x: number, y: number, z: number): Home
	local onFloor = y - Shape.heightAt(x, z) < 0.5
	if Shape.distanceInland(x, z) >= 0 then
		return if onFloor then "RiverFloor" else "River"
	end
	return if onFloor then "SeaFloor" else "Sea"
end

-- Which creature a spot gets. The same spot always gets the same one, as long as it stays in one home.
function SeaCreatures.pick(id: number, x: number, y: number, z: number): string
	local kinds = SeaCreatures.homes[SeaCreatures.homeAt(x, y, z)]
	-- Another number than the one for sizes, or every kind would come in only one size.
	return kinds[math.floor(id * 0.7548777 % 1 * #kinds) + 1]
end

return SeaCreatures
