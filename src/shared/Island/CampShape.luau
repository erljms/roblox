--!strict
-- How the shop camp looks: open, with the merchant packing up, closed in a storm, washed away in a heavy
-- flood, and after that flood. The middle is the shop spot, z goes to the front, toward the river, and y is the height above the ground.

local CampClosed = require("./CampClosed")
local CampFlooded = require("./CampFlooded")
local CampParts = require("./CampParts")
local CampSpots = require("./CampSpots")
local CampStall = require("./CampStall")
local CampTents = require("./CampTents")
local PlantShapes = require("./PlantShapes")

type Model = PlantShapes.Model
type Solid = CampParts.Solid
export type LookName = "Open" | "Leaving" | "Closed" | "Flooded" | "AfterFlood"
-- `models` are the names of what stands there.
export type Look = { models: { string }, fireBurns: boolean }
-- A board with words on its +z side.
export type Sign = { place: CampParts.Point, roll: number }

local colors = CampParts.colors
local box, can, pole = CampParts.box, CampParts.can, CampParts.pole

local GROUND, FIRE = CampParts.places.ground, CampParts.places.fire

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
-- Low enough for the merchant's feet to touch the ground: see "Sit" in PeopleRig.
local SEAT_HEIGHT = 0.95
local SEATS = { { -7.6, 11.8, 82 }, { -1.2, 18, 6 } }

-- What players bump into, for each model.
local solids: { [string]: { Solid } } = {
	BigTent = CampTents.bigTentSolids,
	Counter = CampTents.counterSolids,
	SmallTent = CampTents.smallTentSolids,
	Stall = CampStall.solids,
	TiedCurtains = CampClosed.curtainSolids,
	Supplies = {},
	Seats = {},
	Campfire = {},
}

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
		table.insert(solids.Supplies, CampParts.solid(frame, { wide, high, deep }, 0, 0, y))
	end

	for _, barrel in BARRELS do
		local x, z, high = barrel[1], barrel[2], barrel[3]
		can(model, GROUND, 2, high, colors.OLD_WOOD, { x, 0, z })
		can(model, GROUND, 1.7, 0.1, colors.PALE_WOOD, { x, high, z })
		for _, share in { 0.2, 0.78 } do
			can(model, GROUND, 2.12, 0.24, colors.OLD_IRON, { x, high * share, z })
		end
		table.insert(solids.Supplies, CampParts.solid(GROUND, { 1.7, high, 1.7 }, x, z))
	end
	return model
end

-- What is packed away before a storm.
local function smallThings(): Model
	local model = CampStall.hangingGoods()
	-- A water can and a box on the long crate.
	box(model, GROUND, { 1.1, 1.5, 0.7 }, colors.RED, { 10.7, 3.05, 13 }, -30)
	box(model, GROUND, { 0.5, 0.25, 0.3 }, colors.DARK_RED, { 10.7, 3.9, 13 }, -30)
	box(model, GROUND, { 1.5, 0.9, 1 }, colors.GREEN, { 12.8, 2.75, 13.7 }, -20)
	return model
end

local function seats(): Model
	local model: Model = {}
	for _, seat in SEATS do
		local frame = CampParts.frame(seat[1], seat[2], seat[3])
		pole(
			model,
			frame,
			{ -2.7, SEAT_HEIGHT / 2, 0 },
			{ 2.7, SEAT_HEIGHT / 2, 0 },
			SEAT_HEIGHT,
			colors.OLD_WOOD
		)
		pole(
			model,
			frame,
			{ -2.75, SEAT_HEIGHT / 2, 0 },
			{ 2.75, SEAT_HEIGHT / 2, 0 },
			SEAT_HEIGHT * 0.77,
			colors.LIGHT_POLE
		)
		table.insert(solids.Seats, CampParts.solid(frame, { 5.4, 0.9, 0.85 }, 0, 0))
	end
	return model
end

-- Only the wood. The flames are added in the game, because they move and can go out.
local function campfire(hasFallen: boolean): Model
	local model: Model = {}
	can(model, FIRE, 4.6, 0.12, colors.ASH, { 0, 0, 0 })
	for index = 0, 5 do
		local x, z = math.cos(math.rad(index * 60 + 17)), math.sin(math.rad(index * 60 + 17))
		local color = if index % 2 == 0 then colors.WOOD else colors.OLD_WOOD
		-- Fallen logs lie on top of each other.
		local top = if hasFallen then 0.5 + index * 0.09 else 1.55
		local burnt = if hasFallen then 0.43 else 0.96
		pole(model, FIRE, { x * 2, 0.25, z * 2 }, { -x / 4, top, -z / 4 }, 0.55, color)
		pole(
			model,
			FIRE,
			{ x * 0.75, burnt, z * 0.75 },
			{ -x * 0.3, top + 0.05, -z * 0.3 },
			0.62,
			colors.BLACK
		)
	end
	for index = 0, 7 do
		local x, z = math.cos(math.rad(index * 45)), math.sin(math.rad(index * 45))
		local at = { x * 2.55, 0.25, z * 2.55 }
		box(model, FIRE, { 1.1, 0.55, 0.75 }, colors.DARK_POLE, at, 90 - index * 45)
	end
	return model
end

-- Where the pig is tied up, and what it eats from.
local function pigPost(): Model
	local model: Model = {}
	local post, trough = CampSpots.post, CampSpots.trough
	can(model, GROUND, 0.5, 2.6, colors.POLE, { post[1], 0, post[2] })
	can(model, GROUND, 0.62, 0.3, colors.ROPE, { post[1], 1.9, post[2] })
	local x, z = trough[1], trough[2]
	box(model, GROUND, { 2.4, 0.6, 1.2 }, colors.OLD_WOOD, { x, 0.35, z })
	box(model, GROUND, { 2.1, 0.1, 0.9 }, colors.GREEN, { x, 0.67, z })
	for _, side in { -1, 1 } do
		box(model, GROUND, { 0.16, 0.85, 1.2 }, colors.PALE_WOOD, { x + side * 1.2, 0.42, z })
		box(model, GROUND, { 2.5, 0.85, 0.16 }, colors.PALE_WOOD, { x, 0.42, z + side * 0.6 })
	end
	return model
end

-- The boards of a sign. The words are added in the game.
local function signBoards(sign: Sign): Model
	local model: Model = {}
	local x, y, z = sign.place[1], sign.place[2], sign.place[3]
	box(model, GROUND, { 4.6, 2.1, 0.25 }, colors.CREAM, { x, y, z }, 0, 0, sign.roll)
	for _, side in { -1, 1 } do
		local at = { x + side * 0.05, y + side, z }
		box(model, GROUND, { 4.7, 0.2, 0.3 }, colors.OLD_WOOD, at, 0, 0, sign.roll)
	end
	return model
end

solids.Campfire = { CampParts.solid(FIRE, { 4, 1, 4 }, 0, 0) }
solids.DeadFire = solids.Campfire

local signs: { [string]: Sign } = {
	SignOnTent = { place = { 0, 5.3, -0.32 }, roll = -3 },
	SignOnPost = { place = { 5.35, 7.6, -1.65 }, roll = -3 },
}

-- The merchant and the pig aren't in here, because they move: see CampLife.
local withMerchant: Look = {
	models = {
		"BigTent",
		"OpenCurtains",
		"Counter",
		"SmallTent",
		"OpenCover",
		"Stall",
		"Goods",
		"SmallThings",
		"Supplies",
		"Seats",
		"Campfire",
		"PigPost",
	},
	fireBurns = true,
}

local looks: { [LookName]: Look } = {
	Open = withMerchant,
	-- The siren sounds: nothing is sold any more, and the merchant packs up. See `packing`.
	Leaving = withMerchant,
	Closed = {
		models = {
			"BigTent",
			"TiedCurtains",
			"SignOnTent",
			"SmallTent",
			"TiedCover",
			"Stall",
			"StallRopes",
			"Supplies",
			"Tarps",
			"Seats",
			"DeadFire",
			"PigPost",
		},
		fireBurns = false,
	},
	Flooded = { models = { "BarePoles", "SignOnPost", "Driftwood" }, fireBurns = false },
	AfterFlood = { models = { "BarePoles", "SignOnPost", "Driftwood", "Mud" }, fireBurns = false },
}

-- What stands there while the merchant packs up, step by step. CampTrips says when.
local packing: { Look } = {
	-- The fire is out.
	{
		models = {
			"BigTent",
			"OpenCurtains",
			"Counter",
			"SmallTent",
			"OpenCover",
			"Stall",
			"Goods",
			"SmallThings",
			"Supplies",
			"Seats",
			"DeadFire",
			"PigPost",
		},
		fireBurns = false,
	},
	-- The goods are packed, and the crates covered.
	{
		models = {
			"BigTent",
			"OpenCurtains",
			"Counter",
			"SmallTent",
			"OpenCover",
			"Stall",
			"StallRopes",
			"Supplies",
			"Tarps",
			"Seats",
			"DeadFire",
			"PigPost",
		},
		fireBurns = false,
	},
	-- The tents are shut.
	looks.Closed,
}

-- And the other way around, when the merchant is back.
local unpacking: { Look } = { looks.Closed, packing[2], packing[1], looks.Open }

local models: { [string]: Model } = {
	-- Each model is joined into one part, so none may have too many pieces.
	BigTent = CampTents.bigTent(),
	OpenCurtains = CampTents.openCurtains(),
	Counter = CampTents.counter(),
	SmallTent = CampTents.smallTent(),
	OpenCover = CampTents.openCover(),
	Stall = CampStall.stall(),
	Goods = CampStall.goods(),
	SmallThings = smallThings(),
	Supplies = supplies(),
	Seats = seats(),
	Campfire = campfire(false),
	TiedCurtains = CampClosed.curtains(),
	TiedCover = CampClosed.cover(),
	StallRopes = CampClosed.stallRopes(),
	Tarps = CampClosed.tarps(),
	DeadFire = campfire(true),
	SignOnTent = signBoards(signs.SignOnTent),
	SignOnPost = signBoards(signs.SignOnPost),
	BarePoles = CampFlooded.barePoles(),
	Driftwood = CampFlooded.driftwood(),
	Mud = CampFlooded.mud(),
	PigPost = pigPost(),
}

return {
	models = models,
	looks = looks,
	packing = packing,
	unpacking = unpacking,
	signs = signs,
	-- Models large enough for their shadow to matter.
	shadows = {
		BigTent = true,
		SmallTent = true,
		OpenCover = true,
		TiedCover = true,
		Stall = true,
		Supplies = true,
		BarePoles = true,
	} :: { [string]: boolean },
	solids = solids,
	-- The middle of the flames.
	fire = { x = FIRE.place[1], y = 1.4, z = FIRE.place[3] },
}
