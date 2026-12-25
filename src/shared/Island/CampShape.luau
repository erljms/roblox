--!strict
-- How the shop camp looks: tents, a stall, crates and a campfire. The middle is the shop spot, z goes to the
-- front, toward the river, and y is the height above the ground.

local CampParts = require("./CampParts")
local CampStall = require("./CampStall")
local CampTents = require("./CampTents")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Solid = CampParts.Solid

local colors = CampParts.colors
local box, can, pole = CampParts.box, CampParts.can, CampParts.pole

local GROUND = CampParts.frame(0, 0, 0)
local FIRE = { x = -1, z = 11 }

-- { x, z, how high it starts, yaw, width, height, depth }
local CRATES = {
	{ 11.6, 13.4, 0, -20, 5, 2.3, 3 },
	{ -19.4, 6, 0, 34, 2.6, 2.4, 2.6 },
	{ 19.4, 8.8, 0, -40, 4, 2.6, 3 },
	{ 19.5, 8.6, 2.6, -30, 3.2, 2, 2.4 },
}
-- { x, z, height }
local BARRELS = { { 16.2, 12.4, 2.7 }, { 17.9, 14, 2.4 } }
-- Logs to sit on: { x, z, yaw }
local SEATS = { { -7.6, 11.8, 82 }, { -1.2, 18, 6 } }

local solids: { Solid } = {}
for _, list in { CampTents.solids, CampStall.solids } do
	for _, solid in list do
		table.insert(solids, solid)
	end
end

local function supplies(): Model
	local model: Model = {}
	for _, crate in CRATES do
		local frame = CampParts.frame(crate[1], crate[2], crate[4])
		local y, wide, high, deep = crate[3], crate[5], crate[6], crate[7]
		box(model, frame, { wide, high, deep }, colors.WOOD, { 0, y + high / 2, 0 })
		for _, share in { 0.1, 0.9 } do
			box(
				model,
				frame,
				{ wide + 0.16, high * 0.15, deep + 0.16 },
				colors.PALE_WOOD,
				{ 0, y + high * share, 0 }
			)
		end
		for _, side in { -1, 1 } do
			box(
				model,
				frame,
				{ 0.42, high + 0.06, deep + 0.2 },
				colors.OLD_WOOD,
				{ side * (wide / 2 - 0.22), y + high / 2, 0 }
			)
		end
		table.insert(solids, CampParts.solid(frame, { wide, high, deep }, 0, 0, y))
	end

	for _, barrel in BARRELS do
		local x, z, high = barrel[1], barrel[2], barrel[3]
		can(model, GROUND, 2, high, colors.OLD_WOOD, { x, 0, z })
		can(model, GROUND, 1.7, 0.1, colors.PALE_WOOD, { x, high, z })
		for _, share in { 0.2, 0.78 } do
			can(model, GROUND, 2.12, 0.24, colors.OLD_IRON, { x, high * share, z })
		end
		table.insert(solids, CampParts.solid(GROUND, { 1.7, high, 1.7 }, x, z))
	end

	-- A water can and a box on the long crate.
	box(model, GROUND, { 1.1, 1.5, 0.7 }, colors.RED, { 10.7, 3.05, 13 }, -30)
	box(model, GROUND, { 0.5, 0.25, 0.3 }, colors.DARK_RED, { 10.7, 3.9, 13 }, -30)
	box(model, GROUND, { 1.5, 0.9, 1 }, colors.GREEN, { 12.8, 2.75, 13.7 }, -20)

	for _, seat in SEATS do
		local frame = CampParts.frame(seat[1], seat[2], seat[3])
		pole(model, frame, { -2.7, 0.75, 0 }, { 2.7, 0.75, 0 }, 1.5, colors.OLD_WOOD)
		pole(model, frame, { -2.75, 0.75, 0 }, { 2.75, 0.75, 0 }, 1.15, colors.LIGHT_POLE)
		table.insert(solids, CampParts.solid(frame, { 5.4, 1.4, 1.3 }, 0, 0))
	end
	return model
end

-- Only the wood. The flames are added in the game, because they move and can go out.
local function campfire(): Model
	local model: Model = {}
	local frame = CampParts.frame(FIRE.x, FIRE.z, 0)
	can(model, frame, 4.6, 0.12, colors.ASH, { 0, 0, 0 })
	for index = 0, 5 do
		local x, z = math.cos(math.rad(index * 60 + 17)), math.sin(math.rad(index * 60 + 17))
		local color = if index % 2 == 0 then colors.WOOD else colors.OLD_WOOD
		pole(model, frame, { x * 2, 0.25, z * 2 }, { -x / 4, 1.55, -z / 4 }, 0.55, color)
		-- The burnt end.
		pole(
			model,
			frame,
			{ x * 0.75, 0.96, z * 0.75 },
			{ -x * 0.3, 1.6, -z * 0.3 },
			0.62,
			colors.BLACK
		)
	end
	for index = 0, 7 do
		local x, z = math.cos(math.rad(index * 45)), math.sin(math.rad(index * 45))
		box(
			model,
			frame,
			{ 1.1, 0.55, 0.75 },
			colors.DARK_POLE,
			{ x * 2.55, 0.25, z * 2.55 },
			90 - index * 45
		)
	end
	table.insert(solids, CampParts.solid(frame, { 4, 1, 4 }, 0, 0))
	return model
end

return {
	-- Each model is joined into one part, so none may have too many pieces.
	models = {
		BigTent = CampTents.bigTent(),
		Counter = CampTents.counter(),
		SmallTent = CampTents.smallTent(),
		Stall = CampStall.stall(),
		Goods = CampStall.goods(),
		HangingGoods = CampStall.hangingGoods(),
		Supplies = supplies(),
		Campfire = campfire(),
	} :: { [string]: Model },
	-- Models large enough for their shadow to matter.
	shadows = { BigTent = true, SmallTent = true, Stall = true, Supplies = true } :: {
		[string]: boolean,
	},
	solids = solids,
	-- The middle of the flames.
	fire = { x = FIRE.x, y = 1.4, z = FIRE.z },
}
