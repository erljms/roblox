--!strict
-- The colors and building blocks that plants, trees and rocks are made of.

local NumberStream = require("./NumberStream")

-- CutShapes says what a Cone, a Round and an Oval are.
-- A Wedge is highest at its +z side, like Roblox's own.
export type Shape = "Block" | "Ball" | "Cylinder" | "Wedge" | "Cone" | "Round" | "Oval"
-- A piece is placed by turning by `yaw`, going `out` from the middle and `y` up, then leaning by `tilt` and
-- `roll`. Angles are in degrees. The long side of a Cylinder is its x.
export type Piece = {
	shape: Shape,
	size: { number },
	yaw: number,
	out: number,
	y: number,
	tilt: number,
	roll: number,
	color: { number },
	-- Turns the piece around its own middle first, for petals and other crossed pieces.
	spin: number?,
	-- The name of a Roblox material. Smooth plastic without it.
	material: string?,
}
export type Model = { Piece }

local PlantShapes = {}

-- Leaves thinner than this get no pointed end, because nobody would see it.
local NARROW = 0.25

-- Leaves are light on top and blue-green in the shade, and stone is warm on top and cool below.
PlantShapes.colors = {
	GREEN = { 116, 160, 62 },
	LIME = { 164, 192, 70 },
	DARK_GREEN = { 58, 104, 62 },
	TEAL = { 46, 84, 74 },
	PINE_GREEN = { 48, 88, 56 },
	PINE_LIGHT = { 84, 124, 58 },
	BARK = { 108, 78, 58 },
	DARK_BARK = { 78, 56, 46 },
	STONE = { 176, 156, 130 },
	DARK_STONE = { 104, 96, 104 },
	MOSS = { 130, 156, 58 },
	WHITE = { 250, 247, 238 },
	YELLOW = { 246, 200, 58 },
	ORANGE = { 236, 124, 44 },
	RED = { 218, 44, 60 },
	BLUE = { 146, 168, 228 },
	PINK = { 236, 128, 172 },
	STRAW = { 214, 190, 104 },
}

local colors = PlantShapes.colors

function PlantShapes.piece(
	shape: Shape,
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

-- Needs about as many triangles as thirty blocks, so only for things there are few of.
function PlantShapes.ball(
	size: number,
	color: { number },
	y: number,
	out: number?,
	yaw: number?
): Piece
	return PlantShapes.piece("Ball", { size, size, size }, color, y, out, yaw)
end

-- A round pole that stands up, starting at height `from`.
function PlantShapes.pole(width: number, height: number, color: { number }, from: number): Piece
	return PlantShapes.piece(
		"Cylinder",
		{ height, width, width },
		color,
		from + height / 2,
		0,
		0,
		0,
		90
	)
end

-- Thin blades that lean outward.
function PlantShapes.blades(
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
			PlantShapes.piece(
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

-- Broad leaves that rise from the middle and hang down at the tip.
function PlantShapes.leaves(
	model: Model,
	seed: number,
	amount: number,
	length: number,
	width: number
)
	local random = NumberStream.new(seed)
	for index = 1, amount do
		local yaw = index / amount * 360 + random() * 25
		local long = length * (0.75 + 0.25 * random())
		local color = if index % 2 == 0 then colors.DARK_GREEN else colors.GREEN
		table.insert(
			model,
			PlantShapes.piece(
				"Block",
				{ width, 0.1, long },
				colors.TEAL,
				long * 0.32,
				long * 0.4,
				yaw,
				42
			)
		)
		table.insert(
			model,
			PlantShapes.piece(
				"Block",
				{ width * 0.8, 0.1, long },
				color,
				long * 0.5,
				long * 1.1,
				yaw,
				-18
			)
		)
	end
end

-- One pointed leaf that starts in the middle, rises at the angle `rise` and bends down by `bend` halfway.
function PlantShapes.leaf(
	model: Model,
	yaw: number,
	length: number,
	width: number,
	rise: number,
	bend: number,
	color: { number },
	tipColor: { number }
)
	local half = length / 2
	-- Not from the very middle, where all leaves would cut through each other and need more triangles.
	local out, y = 0.22, 0
	for part = 1, 2 do
		local angle = rise - (part - 1) * bend
		local across, up = math.cos(math.rad(angle)) * half, math.sin(math.rad(angle)) * half
		table.insert(
			model,
			PlantShapes.piece(
				"Block",
				{ if part == 1 then width * 0.7 else width, 0.08, half * 1.06 },
				if part == 1 then color else tipColor,
				y + up / 2,
				out + across / 2,
				yaw,
				angle
			)
		)
		out += across
		y += up
	end
	if width < NARROW then
		return
	end
	-- A square on its corner makes the end pointed.
	local tip = PlantShapes.piece(
		"Block",
		{ width * 0.7, 0.08, width * 0.7 },
		tipColor,
		y,
		out,
		yaw,
		rise - bend
	)
	tip.spin = 45
	table.insert(model, tip)
end

-- Tall stems with an open flower on top, made of crossed petals.
function PlantShapes.flowers(
	model: Model,
	seed: number,
	amount: number,
	petals: { { number } },
	middle: { number },
	width: number,
	height: number
)
	local random = NumberStream.new(seed)
	for index = 1, amount do
		local yaw = index / amount * 360 + random() * 40
		local out = if index == amount then 0.15 else 0.6 + random() * 0.7
		local tall = height * (0.7 + random() * 0.45)
		local color = petals[index % #petals + 1]
		table.insert(
			model,
			PlantShapes.piece("Block", { 0.12, tall, 0.12 }, colors.DARK_GREEN, tall / 2, out, yaw)
		)
		-- Three crossed strips look like six petals. They lean outward, so they show from the side.
		for strip = 0, 2 do
			local turned = PlantShapes.piece(
				"Block",
				{ width * 0.36, 0.1, width },
				color,
				tall + strip * 0.012,
				out,
				yaw
			)
			turned.spin = strip * 60
			turned.tilt = -28
			table.insert(model, turned)
		end
		-- Turned, because a ball needs as many triangles as thirty blocks.
		local center = PlantShapes.piece(
			"Block",
			{ width * 0.28, width * 0.24, width * 0.28 },
			middle,
			tall + 0.08,
			out,
			yaw
		)
		center.spin = 45
		center.tilt = -28
		table.insert(model, center)
	end
end

-- Thin stems with tiny blue flowers.
function PlantShapes.blueSprigs(model: Model, amount: number, height: number)
	for index = 1, amount do
		local yaw = index / amount * 360 + 25
		table.insert(
			model,
			PlantShapes.piece(
				"Block",
				{ 0.1, height, 0.1 },
				colors.GREEN,
				height / 2,
				1.1,
				yaw,
				-10
			)
		)
		for dot = 1, 4 do
			table.insert(
				model,
				PlantShapes.piece(
					"Block",
					{ 0.24, 0.24, 0.24 },
					colors.BLUE,
					height - 0.1 + dot % 2 * 0.25,
					1.2 + dot * 0.08,
					yaw + (dot - 2.5) * 9,
					dot * 30
				)
			)
		end
	end
end

-- A rough lump made of turned blocks. Used for leaves, moss and stones, because balls need many more
-- triangles.
function PlantShapes.lump(
	model: Model,
	size: number,
	flat: number,
	color: { number },
	y: number,
	out: number,
	yaw: number
)
	for turn = 0, 1 do
		local part = PlantShapes.piece(
			"Block",
			{ size * 0.8, size * 0.72 * flat, size * 0.8 },
			color,
			y,
			out,
			yaw,
			18 - turn * 36,
			14 + turn * 12
		)
		part.spin = turn * 45 + yaw
		table.insert(model, part)
	end
end

-- A smooth clump of leaves.
function PlantShapes.round(
	model: Model,
	width: number,
	flat: number,
	color: { number },
	y: number,
	out: number,
	yaw: number
)
	table.insert(
		model,
		PlantShapes.piece("Round", { width, width * flat, width }, color, y, out, yaw)
	)
end

-- A stone with a warm, sunny top on a cool, dark bottom.
function PlantShapes.stone(model: Model, size: number, out: number, yaw: number, top: { number })
	PlantShapes.lump(model, size, 0.8, colors.DARK_STONE, size * 0.14, out, yaw)
	PlantShapes.lump(model, size * 0.86, 0.72, top, size * 0.34, out, yaw + 8)
end

return PlantShapes
