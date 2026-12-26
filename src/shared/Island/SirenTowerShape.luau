--!strict
-- How the siren tower looks: a steel mast like the ones that Philippine towns use for warnings, with a small
-- cabin, horns and a red light on top. Places are measured from the ground at its middle. The front is +z, south.
--
-- `loose` pieces become one part each, because their outline must stay sharp from far away. `joined` models
-- become one part per model.

local CampParts = require("./CampParts")
local PieceTurns = require("./PieceTurns")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Point = CampParts.Point
type Color = { number }

local box, pole = CampParts.box, CampParts.pole

local RED, WHITE = { 186, 48, 42 }, { 236, 232, 222 }
local STEEL, DARK_STEEL = { 146, 152, 156 }, { 92, 98, 104 }
local CONCRETE = { 168, 164, 156 }
local WALL, TRIM = { 226, 216, 190 }, { 44, 92, 140 }
local ROOF, DARK_ROOF = { 44, 92, 140 }, { 34, 70, 108 }
local HORN, HORN_INSIDE = { 240, 186, 56 }, { 58, 46, 40 }
local BLACK = { 40, 38, 42 }

local FRAME = CampParts.frame(0, 0, 0)
local SIDES = { -1, 1 }
-- The corners, in order around the tower.
local CORNERS = { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } }

-- Where the crossbars are. The legs change color there.
local LEVELS = { 1.6, 14, 26, 37, 47, 56 }
local FOOT_DEPTH = 7
-- From the middle to a leg, at the ground and under the platform.
local LEG_BOTTOM, LEG_TOP = 8.6, 4.4

local SirenTowerShape = {}

-- The top of the platform, where the watchman stands, and from its middle to its edge.
SirenTowerShape.FLOOR_Y = 57.4
SirenTowerShape.PLATFORM = 7.4
-- From the middle to the walls of the cabin. Its door is in the front.
SirenTowerShape.CABIN = 3.4
-- The middle of the hand siren's axle, which points to +x, and where the handle is attached to it.
SirenTowerShape.CRANK = { x = 0.75, y = SirenTowerShape.FLOOR_Y + 3.1, z = 6.55 }

local FLOOR_Y, PLATFORM, CABIN =
	SirenTowerShape.FLOOR_Y, SirenTowerShape.PLATFORM, SirenTowerShape.CABIN
local WALL_TOP = FLOOR_Y + 7
local ROOF_HEIGHT = 3
local MAST_TOP = FLOOR_Y + 20.5
local HORNS_Y = FLOOR_Y + 13.8

local function legAt(y: number): number
	return LEG_BOTTOM + (LEG_TOP - LEG_BOTTOM) * (y - LEVELS[1]) / (LEVELS[#LEVELS] - LEVELS[1])
end

local function onLeg(corner: { number }, y: number): Point
	return { corner[1] * legAt(y), y, corner[2] * legAt(y) }
end

local function feet(): Model
	local model: Model = {}
	for _, corner in CORNERS do
		local high = LEVELS[1] + FOOT_DEPTH
		local at = { corner[1] * LEG_BOTTOM, LEVELS[1] - high / 2, corner[2] * LEG_BOTTOM }
		box(model, FRAME, { 3.2, high, 3.2 }, CONCRETE, at)
	end
	return model
end

local function legs(): Model
	local model: Model = {}
	for _, corner in CORNERS do
		for level = 1, #LEVELS - 1 do
			local color = if level % 2 == 1 then RED else WHITE
			-- A leg starts inside its foot, so no gap shows.
			local from = if level == 1 then LEVELS[1] - 0.6 else LEVELS[level]
			pole(model, FRAME, onLeg(corner, from), onLeg(corner, LEVELS[level + 1]), 1.15, color)
		end
	end
	return model
end

-- A cross on every side between two levels, and a bar around the tower at each level.
local function braces(): Model
	local model: Model = {}
	for index, corner in CORNERS do
		local following = CORNERS[index % #CORNERS + 1]
		for level = 1, #LEVELS - 1 do
			local low, high = LEVELS[level], LEVELS[level + 1]
			local color = if level % 2 == 1 then RED else WHITE
			pole(model, FRAME, onLeg(corner, low), onLeg(following, high), 0.42, color)
			pole(model, FRAME, onLeg(following, low), onLeg(corner, high), 0.42, color)
			if level > 1 then
				pole(model, FRAME, onLeg(corner, low), onLeg(following, low), 0.6, STEEL)
			end
		end
	end
	return model
end

local function platform(): Model
	local model: Model = {}
	box(model, FRAME, { 2 * PLATFORM, 0.5, 2 * PLATFORM }, DARK_STEEL, { 0, FLOOR_Y - 0.25, 0 })
	for _, side in SIDES do
		local out = side * (PLATFORM - 0.2)
		box(model, FRAME, { 2 * PLATFORM, 1, 0.5 }, WHITE, { 0, FLOOR_Y - 0.7, out })
		box(model, FRAME, { 0.5, 1, 2 * PLATFORM - 1 }, WHITE, { out, FLOOR_Y - 0.7, 0 })
	end
	for _, corner in CORNERS do
		local edge = PLATFORM - 0.5
		pole(
			model,
			FRAME,
			onLeg(corner, 49),
			{ corner[1] * edge, FLOOR_Y - 1, corner[2] * edge },
			0.6,
			STEEL
		)
	end
	return model
end

-- Two wedges back to back, with the ridge from west to east.
local function roof(): Model
	local model: Model = {}
	local reach = CABIN + 1.3
	for _, side in SIDES do
		table.insert(
			model,
			PieceTurns.piece(
				"Wedge",
				{ 2 * reach, ROOF_HEIGHT, reach },
				ROOF,
				{ 0, WALL_TOP + ROOF_HEIGHT / 2, side * reach / 2 },
				PieceTurns.turnY(if side < 0 then 0 else 180)
			)
		)
	end
	local ridge = { 0, WALL_TOP + ROOF_HEIGHT, 0 }
	box(model, FRAME, { 2 * reach + 0.3, 0.4, 0.8 }, DARK_ROOF, ridge)
	return model
end

-- The mast on the roof, with a horn for every direction. The light on its top is a model of its own.
local function horns(): Model
	local model: Model = {}
	pole(model, FRAME, { 0, WALL_TOP + 1, 0 }, { 0, MAST_TOP, 0 }, 0.8, STEEL)
	box(model, FRAME, { 1.9, 1.9, 1.9 }, DARK_STEEL, { 0, HORNS_Y, 0 })
	for _, way in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		-- { from, to, width }: wider and wider, like a trumpet.
		for _, ring in { { 0.9, 2.4, 1.1 }, { 2.4, 3.6, 2.1 }, { 3.6, 4.6, 3.3 } } do
			pole(
				model,
				FRAME,
				{ way[1] * ring[1], HORNS_Y, way[2] * ring[1] },
				{ way[1] * ring[2], HORNS_Y, way[2] * ring[2] },
				ring[3],
				HORN
			)
		end
		pole(
			model,
			FRAME,
			{ way[1] * 4.55, HORNS_Y, way[2] * 4.55 },
			{ way[1] * 4.68, HORNS_Y, way[2] * 4.68 },
			2.7,
			HORN_INSIDE
		)
	end
	return model
end

local function light(): Model
	local model: Model = {}
	table.insert(model, PlantShapes.ball(2.2, { 255, 60, 44 }, MAST_TOP + 0.6))
	return model
end

local function cabin(): Model
	local model: Model = {}
	local low, high = 3, 1.3
	local wide = 2 * CABIN
	for _, corner in CORNERS do
		local at = { corner[1] * CABIN, (FLOOR_Y + WALL_TOP) / 2, corner[2] * CABIN }
		box(model, FRAME, { 0.5, WALL_TOP - FLOOR_Y, 0.5 }, TRIM, at)
	end
	for _, side in SIDES do
		local at = side * CABIN
		-- Low walls with open windows above them, and the door in the middle of the front.
		box(model, FRAME, { 0.3, low, wide - 0.5 }, WALL, { at, FLOOR_Y + low / 2, 0 })
		box(model, FRAME, { 0.44, 0.25, wide - 0.5 }, TRIM, { at, FLOOR_Y + low, 0 })
		box(model, FRAME, { 0.3, high, wide - 0.5 }, WALL, { at, WALL_TOP - high / 2, 0 })
		box(model, FRAME, { wide - 0.5, high, 0.3 }, WALL, { 0, WALL_TOP - high / 2, at })
		local x = side * (CABIN + 1.35) / 2
		local half = CABIN - 1.6
		box(model, FRAME, { half, low, 0.3 }, WALL, { x, FLOOR_Y + low / 2, CABIN })
		box(model, FRAME, { half, 0.25, 0.44 }, TRIM, { x, FLOOR_Y + low, CABIN })
	end
	box(model, FRAME, { wide - 0.5, low, 0.3 }, WALL, { 0, FLOOR_Y + low / 2, -CABIN })
	box(model, FRAME, { wide - 0.5, 0.25, 0.44 }, TRIM, { 0, FLOOR_Y + low, -CABIN })
	return model
end

local function railing(): Model
	local model: Model = {}
	local edge = PLATFORM - 0.25
	for _, side in SIDES do
		for _, y in { 1.3, 2.7 } do
			box(model, FRAME, { 2 * edge, 0.2, 0.2 }, RED, { 0, FLOOR_Y + y, side * edge })
			box(model, FRAME, { 0.2, 0.2, 2 * edge - 0.2 }, RED, { side * edge, FLOOR_Y + y, 0 })
		end
		for _, along in { -edge, -edge / 3, edge / 3 } do
			local y = FLOOR_Y + 1.4
			box(model, FRAME, { 0.3, 2.8, 0.3 }, WHITE, { side * along, y, side * edge })
			box(model, FRAME, { 0.3, 2.8, 0.3 }, WHITE, { side * edge, y, -side * along })
		end
	end
	return model
end

-- Only for looks: nobody can get to it.
local function ladder(): Model
	local model: Model = {}
	local bottom, top = -2, FLOOR_Y - 0.4
	for _, side in SIDES do
		pole(model, FRAME, { side * 0.8, bottom, -1 }, { side * 0.8, top, -1 }, 0.24, STEEL)
	end
	for y = 1, top, 1.25 do
		box(model, FRAME, { 1.4, 0.16, 0.16 }, STEEL, { 0, y, -1 })
	end
	return model
end

-- The machine that the watchman cranks. The handle is with the watchman's own parts, because it turns.
local function handSiren(): Model
	local model: Model = {}
	local x, y, z = SirenTowerShape.CRANK.x, SirenTowerShape.CRANK.y, SirenTowerShape.CRANK.z
	local middle = x - 1.25
	box(model, FRAME, { 0.5, y - FLOOR_Y, 0.4 }, DARK_STEEL, { middle, (y + FLOOR_Y) / 2, z })
	box(model, FRAME, { 1.5, 0.2, 0.9 }, DARK_STEEL, { middle, FLOOR_Y + 0.1, z })
	pole(model, FRAME, { middle - 0.6, y, z }, { middle + 0.6, y, z }, 1.1, RED)
	pole(model, FRAME, { middle - 1.1, y, z }, { middle - 0.6, y, z }, 1.35, HORN)
	pole(model, FRAME, { middle - 1.16, y, z }, { middle - 1.1, y, z }, 1, HORN_INSIDE)
	pole(model, FRAME, { middle + 0.6, y, z }, { x, y, z }, 0.3, BLACK)
	return model
end

local function withMaterial(model: Model, material: string): Model
	for _, piece in model do
		piece.material = material
	end
	return model
end

SirenTowerShape.loose = {
	Feet = withMaterial(feet(), "Concrete"),
	Legs = withMaterial(legs(), "Metal"),
	Braces = withMaterial(braces(), "Metal"),
	Platform = withMaterial(platform(), "Metal"),
	Roof = withMaterial(roof(), "Metal"),
	Horns = withMaterial(horns(), "Metal"),
	Light = withMaterial(light(), "Neon"),
} :: { [string]: Model }

SirenTowerShape.joined = {
	Cabin = withMaterial(cabin(), "SmoothPlastic"),
	Railing = withMaterial(railing(), "Metal"),
	Ladder = withMaterial(ladder(), "Metal"),
	HandSiren = withMaterial(handSiren(), "Metal"),
} :: { [string]: Model }

return SirenTowerShape
