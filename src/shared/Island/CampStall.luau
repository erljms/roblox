--!strict
-- The market stall of the shop camp, and the goods on it. They are only for looks: Phase 7 does the selling.

local CampParts = require("./CampParts")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Point = CampParts.Point

local colors = CampParts.colors
local box, can, cloth, pole = CampParts.box, CampParts.can, CampParts.cloth, CampParts.pole

local STALL = CampParts.frame(16, -0.5, -34)
-- Half the width, where the back and front stand, and how high they are.
local WIDE, BACK, FRONT, BACK_TOP, FRONT_TOP = 5.6, -3, 3.2, 11, 8
-- The trays lean toward the customers. `bottom` and `top` are { height, z } of their middles.
local LEAN = 32
local TRAYS: { [string]: { number } } = { bottom = { 1.35, 2.35 }, top = { 4.35, -0.6 } }
type Tray = "bottom" | "top"

-- A place on a tray: sideways, `down` its slope, and `up` from its boards.
local function onTray(tray: Tray, x: number, down: number, up: number): Point
	local place = TRAYS[tray]
	local s, c = math.sin(math.rad(LEAN)), math.cos(math.rad(LEAN))
	return { x, place[1] - s * down + c * up, place[2] + c * down + s * up }
end

-- The middle of one of the four boxes in a tray.
local function boxAt(slot: number): number
	return -5.625 + slot * 2.25
end

local function stall(): Model
	local model: Model = {}
	for _, side in { -1, 1 } do
		local x = side * WIDE
		pole(model, STALL, { x, 0, BACK }, { x, BACK_TOP + 1, BACK - 0.2 }, 0.5, colors.POLE)
		pole(
			model,
			STALL,
			{ x, 0, FRONT - 0.6 },
			{ x, FRONT_TOP + 1.1, FRONT + 0.1 },
			0.48,
			colors.POLE
		)
		pole(
			model,
			STALL,
			{ x, BACK_TOP - 0.1, BACK - 0.9 },
			{ x, FRONT_TOP - 0.25, FRONT + 1 },
			0.4,
			colors.LIGHT_POLE
		)
		pole(
			model,
			STALL,
			{ x + side * 0.3, 0.2, FRONT },
			{ x + side * 0.3, BACK_TOP - 2.2, BACK },
			0.34,
			colors.DARK_POLE
		)
		CampParts.lash(model, STALL, { x, FRONT_TOP + 0.1, FRONT + 0.05 }, 0.8)
		CampParts.lash(model, STALL, { x, BACK_TOP - 0.1, BACK - 0.1 }, 0.8)
		box(model, STALL, { 0.35, 2.9, 1.5 }, colors.OLD_WOOD, { side * 4.4, 1.45, 0.8 })
		box(model, STALL, { 0.35, 4.6, 0.35 }, colors.OLD_WOOD, { side * 4.2, 2.2, -1.5 })
	end
	for _, place in { { BACK_TOP, BACK - 0.1 }, { FRONT_TOP, FRONT + 0.1 } } do
		local y, z = place[1] + 0.05, place[2]
		pole(model, STALL, { -WIDE - 1, y, z }, { WIDE + 1, y, z }, 0.4, colors.LIGHT_POLE)
	end

	local roof = {}
	local from, to = { BACK - 0.7, BACK_TOP + 0.55 }, { FRONT + 1.6, FRONT_TOP + 0.2 }
	for _, point in CampParts.hanging(from, to, 4, 0.4) do
		table.insert(
			roof,
			{ { -WIDE - 0.2, point[2], point[1] }, { WIDE + 0.2, point[2], point[1] } }
		)
	end
	cloth(model, STALL, roof, { colors.LIGHT_RUST, colors.RUST })
	for index = 0, 6 do
		local isLight = index % 2 == 1
		local drop = if isLight then 0.85 else 1.15
		box(
			model,
			STALL,
			{ 1.64, drop, 0.12 },
			if isLight then colors.CREAM else colors.DARK_RUST,
			{ 0.65 - WIDE + index * 1.65, FRONT_TOP + 0.1 - drop / 2, FRONT + 1.6 }
		)
	end

	-- The back wall, with a painted sun.
	local wall = {}
	for _, point in { { BACK_TOP - 0.2, 0 }, { 6.3, -0.12 }, { 0.5, 0 } } do
		local z = BACK + point[2]
		table.insert(wall, { { 0.1 - WIDE, point[1], z }, { WIDE - 0.1, point[1], z } })
	end
	cloth(model, STALL, wall, { colors.LIGHT_RUST, colors.RUST })
	for index = 0, 3 do
		box(
			model,
			STALL,
			{ 2.9, 0.3, 0.06 + index * 0.01 },
			colors.RED,
			{ 0, 7.9, BACK + 0.12 },
			0,
			0,
			index * 45
		)
	end
	box(model, STALL, { 1.4, 1.4, 0.08 }, colors.YELLOW, { 0, 7.9, BACK + 0.18 }, 0, 0, 22)

	for _, tray in { "bottom", "top" } :: { Tray } do
		box(model, STALL, { 9, 0.22, 2.5 }, colors.WOOD, onTray(tray, 0, 0, 0), 0, LEAN)
		for _, down in { -1.2, 1.2 } do
			local at = onTray(tray, 0, down, 0.28)
			box(model, STALL, { 9.2, 0.62, 0.18 }, colors.PALE_WOOD, at, 0, LEAN)
		end
		for index = 0, 4 do
			local at = onTray(tray, -4.5 + index * 2.25, 0, 0.28)
			box(model, STALL, { 0.18, 0.62, 2.5 }, colors.PALE_WOOD, at, 0, LEAN)
		end
	end
	box(model, STALL, { 10, 0.3, 1.7 }, colors.PALE_WOOD, { 0, 2.95, 0.9 })
	return model
end

local function flashlights(model: Model, tray: Tray, slot: number, handles: { { number } })
	for index, handle in handles do
		local x = boxAt(slot) + index - 1.5
		pole(model, STALL, onTray(tray, x, -0.8, 0.38), onTray(tray, x, 0.45, 0.38), 0.36, handle)
		pole(
			model,
			STALL,
			onTray(tray, x, 0.45, 0.4),
			onTray(tray, x, 0.9, 0.4),
			0.6,
			colors.YELLOW
		)
	end
end

local function phones(model: Model, tray: Tray, slot: number)
	for _, side in { -0.5, 0.5 } do
		local x = boxAt(slot) + side
		box(model, STALL, { 0.72, 0.16, 1.35 }, colors.BLACK, onTray(tray, x, 0, 0.25), 0, LEAN)
		box(model, STALL, { 0.56, 0.06, 1 }, colors.SCREEN, onTray(tray, x, -0.05, 0.35), 0, LEAN)
	end
end

local function medkit(model: Model, tray: Tray, slot: number)
	local x = boxAt(slot)
	box(model, STALL, { 1.6, 0.75, 1.4 }, colors.GREEN, onTray(tray, x, 0, 0.5), 0, LEAN)
	box(model, STALL, { 0.9, 0.06, 0.26 }, colors.WHITE, onTray(tray, x, 0, 0.9), 0, LEAN)
	box(model, STALL, { 0.26, 0.06, 0.9 }, colors.WHITE, onTray(tray, x, 0, 0.9), 0, LEAN)
end

local function foldedKapote(model: Model, tray: Tray, slot: number, color: { number })
	local x = boxAt(slot)
	box(model, STALL, { 1.6, 0.35, 1.6 }, colors.DARK_YELLOW, onTray(tray, x, 0, 0.3), 0, LEAN)
	box(model, STALL, { 1.45, 0.3, 1.45 }, color, onTray(tray, x, 0, 0.6), 0, LEAN)
end

-- A ring of eight blocks, on a rope.
local function salbabida(model: Model, x: number, y: number, z: number, radius: number)
	pole(model, STALL, { x, y + radius, z }, { x, FRONT_TOP, z }, 0.09, colors.ROPE)
	for index = 0, 7 do
		local angle = index * 45 + 22.5
		local isOrange = index % 2 == 0
		-- Different thickness, so the ends of two colors never lie in the same place.
		local thick = if isOrange then 0.6 else 0.66
		box(
			model,
			STALL,
			{ radius * 1.02, thick, thick },
			if isOrange then colors.ORANGE else colors.WHITE,
			{ x - math.sin(math.rad(angle)) * radius, y + math.cos(math.rad(angle)) * radius, z },
			0,
			0,
			angle
		)
	end
end

local function hangingKapote(model: Model, x: number, z: number)
	pole(model, STALL, { x, 7, z }, { x, FRONT_TOP, z }, 0.1, colors.IRON)
	box(model, STALL, { 1.5, 2.5, 0.45 }, colors.YELLOW, { x, 5.2, z })
	box(model, STALL, { 0.85, 0.7, 0.6 }, colors.DARK_YELLOW, { x, 6.7, z })
	for _, side in { -1, 1 } do
		local at = { x + side * 0.98, 5.5, z }
		box(model, STALL, { 0.5, 2, 0.42 }, colors.DARK_YELLOW, at, 0, 0, side * 14)
	end
	box(model, STALL, { 0.1, 2.2, 0.06 }, colors.WHITE, { x, 5.2, z + 0.25 })
end

-- What lies in the trays.
local function goods(): Model
	local model: Model = {}
	flashlights(model, "bottom", 1, { colors.IRON, colors.BLUE })
	medkit(model, "bottom", 2)
	phones(model, "bottom", 3)
	foldedKapote(model, "bottom", 4, colors.YELLOW)
	phones(model, "top", 1)
	medkit(model, "top", 2)
	flashlights(model, "top", 3, { colors.IRON, colors.RED })
	foldedKapote(model, "top", 4, colors.BLUE)
	return model
end

-- What stands on the table and hangs from the roof.
local function hangingGoods(): Model
	local model: Model = {}
	box(model, STALL, { 1.3, 0.8, 1 }, colors.GREEN, { -3.6, 3.5, 0.9 })
	can(model, STALL, 0.5, 0.9, colors.GLASS, { -2, 3.1, 0.9 })
	can(model, STALL, 0.5, 0.7, colors.RUST, { -1.2, 3.1, 1 })
	box(model, STALL, { 1.8, 0.5, 1.1 }, colors.CREAM, { 0.6, 3.35, 0.9 }, 8)
	box(model, STALL, { 1.5, 0.4, 1 }, colors.YELLOW, { 3.3, 3.3, 0.9 }, -6)
	salbabida(model, -4.1, 5.5, FRONT + 0.55, 1.05)
	hangingKapote(model, 4.2, FRONT + 0.55)

	-- Tuyo, and a scale to weigh it.
	local z = FRONT + 0.35
	for index = 0, 3 do
		local x, long = -2 + index * 0.62, 1.5 - index % 2 * 0.3
		local color = if index % 2 == 0 then colors.FISH else colors.DARK_FISH
		box(model, STALL, { 0.36, long, 0.16 }, color, { x, 7 - long / 2, z })
		box(model, STALL, { 0.5, 0.25, 0.1 }, colors.DARK_FISH, { x, 6.85 - long, z })
	end
	pole(model, STALL, { 1.8, FRONT_TOP, z }, { 1.8, 6.9, z }, 0.08, colors.IRON)
	pole(model, STALL, { 0.8, 6.9, z }, { 2.8, 6.9, z }, 0.14, colors.OLD_IRON)
	for _, x in { 0.8, 2.8 } do
		pole(model, STALL, { x, 6.9, z }, { x, 6, z }, 0.06, colors.IRON)
		can(model, STALL, 0.85, 0.14, colors.OLD_IRON, { x, 5.9, z })
	end
	return model
end

return {
	stall = stall,
	goods = goods,
	hangingGoods = hangingGoods,
	-- The trays and table. The roof isn't solid, so nobody can stand on it above the flood.
	solids = { CampParts.solid(STALL, { 11.2, 4.5, 6.6 }, 0, 0.1) } :: { CampParts.Solid },
}
