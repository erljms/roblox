--!strict
-- The fence around the siren tower, and the signs on it that say "Bawal Pumasok": no entry. Places are measured
-- from the ground at the middle of the tower.

local CampParts = require("./CampParts")
local Config = require("../Config/Island")
local PlantShapes = require("./PlantShapes")
local Shape = require("./Shape")
local SirenTower = require("./SirenTower")

type Model = PlantShapes.Model
-- The front, which is +z, faces away from the tower. `yaw` is in degrees.
export type Placed = { model: string, x: number, y: number, z: number, yaw: number }

local SirenFence = {}

local PANELS_PER_SIDE = 4
local SIDES = { 0, 90, 180, 270 }
local distance = Config.sirenTower.fenceDistance

SirenFence.WORDS = "BAWAL PUMASOK"
SirenFence.PANEL_WIDTH = 2 * distance / PANELS_PER_SIDE
-- How far a panel reaches above and below the ground at its middle.
SirenFence.HEIGHT = 8.4
SirenFence.DEPTH = 2.6
SirenFence.SIGN_SIZE = { 5, 3.2, 0.2 }

-- The top of the wire mesh. Barbed wire goes above it.
local MESH_TOP = 7
local MESH_GAP = 1.15
local WIRE = 0.09
-- The two layers of wire lie behind each other, because crossing pieces need many more triangles.
local LAYER = 0.06
local BARBED = { 7.6, 8.2 }
local SIGN_HEIGHT = 4.6

local STEEL = { 150, 156, 158 }
local PALE_STEEL = { 178, 184, 184 }
local RUST = { 142, 100, 72 }
local FRAME = CampParts.frame(0, 0, 0)

-- Diagonal wires from the bottom to the top of the mesh, cut off at the posts.
local function addWires(model: Model, direction: number)
	local half, low = SirenFence.PANEL_WIDTH / 2, -SirenFence.DEPTH
	local high = MESH_TOP - low
	for start = -half - high + MESH_GAP / 2, half, MESH_GAP do
		-- Goes one stud to the side for each stud up.
		local from, to = math.max(start, -half), math.min(start + high, half)
		if to - from > 0.6 then
			CampParts.pole(
				model,
				FRAME,
				{ from * direction, low + from - start, LAYER * direction },
				{ to * direction, low + to - start, LAYER * direction },
				WIRE,
				PALE_STEEL
			)
		end
	end
end

-- Has a post at its left end only, because the next panel brings the other one.
local function panel(isGate: boolean): Model
	local model: Model = {}
	local half, low = SirenFence.PANEL_WIDTH / 2, -SirenFence.DEPTH
	addWires(model, 1)
	addWires(model, -1)
	CampParts.pole(model, FRAME, { -half, low, 0 }, { -half, SirenFence.HEIGHT, 0 }, 0.42, STEEL)
	CampParts.pole(model, FRAME, { -half, MESH_TOP, 0 }, { half, MESH_TOP, 0 }, 0.26, STEEL)
	for _, y in BARBED do
		CampParts.pole(model, FRAME, { -half, y, 0 }, { half, y, 0 }, 0.08, RUST)
	end
	if isGate then
		-- Two doors that are chained together.
		for _, x in { -0.24, 0.24 } do
			CampParts.box(model, FRAME, { 0.3, MESH_TOP - 0.7, 0.3 }, STEEL, { x, 3.9, 0 })
		end
		CampParts.box(model, FRAME, { half * 2, 0.3, 0.3 }, STEEL, { 0, 0.9, 0 })
		CampParts.box(model, FRAME, { half * 2, 0.3, 0.3 }, STEEL, { 0, 3.7, 0 })
		CampParts.box(model, FRAME, { 1.1, 0.22, 0.5 }, RUST, { 0, 2.9, 0.1 }, 0, 0, 12)
		CampParts.box(model, FRAME, { 0.5, 0.6, 0.3 }, { 214, 164, 40 }, { 0.1, 2.5, 0.36 })
	end
	return model
end

SirenFence.models = { Fence = panel(false), Gate = panel(true) } :: { [string]: Model }

-- Turns a point of a side, `along` it and `out` from the tower, to where that side is.
local function onSide(yaw: number, along: number, out: number): (number, number)
	local sin, cos = math.sin(math.rad(yaw)), math.cos(math.rad(yaw))
	return cos * along + sin * out, cos * out - sin * along
end

local function groundAt(x: number, z: number): number
	local place = SirenTower.place()
	return Shape.heightAt(place.x + x, place.z + z) - place.y
end

function SirenFence.panels(): { Placed }
	local panels: { Placed } = {}
	for _, yaw in SIDES do
		for index = 1, PANELS_PER_SIDE do
			local along = (index - 0.5) * SirenFence.PANEL_WIDTH - distance
			local x, z = onSide(yaw, along, distance)
			-- The gate is on the south side, where people come from the shop.
			local model = if yaw == 0 and index == 3 then "Gate" else "Fence"
			table.insert(panels, { model = model, x = x, y = groundAt(x, z), z = z, yaw = yaw })
		end
	end
	return panels
end

-- Two on each side, at eye height.
function SirenFence.signs(): { Placed }
	local signs: { Placed } = {}
	for _, yaw in SIDES do
		for _, side in { -1, 1 } do
			local along = side * SirenFence.PANEL_WIDTH * 1.5
			local x, z = onSide(yaw, along, distance + 0.35)
			table.insert(
				signs,
				{ model = "Sign", x = x, y = groundAt(x, z) + SIGN_HEIGHT, z = z, yaw = yaw }
			)
		end
	end
	return signs
end

return SirenFence
