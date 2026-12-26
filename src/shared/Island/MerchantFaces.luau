--!strict
-- The faces of the merchant, and which one belongs to a day. A face is a list of plain numbers, like a pose in
-- PeopleRig, so one face slowly changes into the next. The numbers become a few flat blocks on the front of the
-- head, which also blink and move a little all the time.

local CampParts = require("./CampParts")
local FaceParts = require("./FaceParts")
local PeopleRig = require("./PeopleRig")
local PlantShapes = require("./PlantShapes")

type Block = FaceParts.Block
type Model = PlantShapes.Model
-- Heights and widths are in studs, and angles in degrees.
export type Look = PeopleRig.Pose

-- Turns with the neck: see MerchantShape.
local NECK = { 0, 4.1, 0 }
local SIDES = { -1, 1 }
local EYE_X, EYE_Y = 0.24, 4.78
-- How thin a closed eye is.
local CLOSED = 0.06

-- One for every day, in this order. Worried isn't here: it is for when the siren sounds.
local DAILY = { "FaceCheerful", "FaceWinking", "FaceShy", "FaceSleepy", "FaceCurious" }
local WORRIED = "FaceWorried"

-- How often the merchant blinks, and for how long.
local BLINK_EVERY, BLINK_LONG = 4.6, 0.5

local COLORS: { [string]: { number } } = {
	FaceDark = CampParts.colors.HAIR,
	FaceWhite = CampParts.colors.WHITE,
	FaceLid = { 190, 134, 96 },
	FaceLip = { 160, 58, 52 },
	FaceMouth = { 96, 34, 36 },
	FaceBlush = { 232, 132, 112 },
	FaceSweat = { 150, 205, 226 },
}

-- What every face has, unless it says something else.
local CALM: Look = {
	-- How far each eye is open, from 0 to 1, and how tall it is then.
	eyeLeft = 1,
	eyeRight = 1,
	eyeTall = 0.29,
	-- A closed eye is bent like a roof below 0.
	eyeBend = -30,
	-- Where the eyes look: the place of the white spots.
	lookSide = 0,
	lookUp = 0.05,
	lids = 0,
	-- Above 0, the outer end of a brow is higher, which looks angry.
	browRoll = -8,
	browLeft = 0,
	browRight = 0,
	blushWide = 0.18,
	-- How far the corners of the mouth go up.
	smile = 30,
	mouthWide = 0.16,
	mouthSide = 0,
	mouthUp = 0,
	mouthOpen = 0,
	teeth = 0,
	tongue = 0,
	sweat = 0,
}

local function lookOf(changes: Look): Look
	local look = table.clone(CALM)
	for name, value in changes do
		look[name] = value
	end
	return look
end

local LOOKS: { [string]: Look } = {
	FaceCheerful = lookOf({
		eyeLeft = 0,
		eyeRight = 0,
		mouthWide = 0.3,
		mouthOpen = 0.16,
		mouthUp = 0.05,
		teeth = 1,
		tongue = 1,
		blushWide = 0.2,
	}),
	FaceWinking = lookOf({
		eyeRight = 0,
		browLeft = 0.04,
		browRight = -0.03,
		mouthSide = 0.03,
		mouthOpen = 0.08,
		tongue = 1,
	}),
	FaceShy = lookOf({
		lookSide = -0.05,
		lookUp = -0.05,
		browRoll = -14,
		blushWide = 0.3,
		smile = 34,
		mouthWide = 0.05,
	}),
	FaceSleepy = lookOf({
		eyeLeft = 0.35,
		eyeRight = 0.35,
		lids = 1,
		browRoll = -10,
		smile = 14,
		mouthWide = 0.08,
	}),
	-- One brow up, looking around with a small smile.
	FaceCurious = lookOf({
		eyeTall = 0.3,
		lookSide = 0.04,
		browLeft = 0.05,
		browRoll = -5,
		smile = 26,
		mouthWide = 0.12,
		mouthSide = -0.04,
	}),
	FaceWorried = lookOf({
		eyeTall = 0.27,
		browRoll = -26,
		browLeft = -0.02,
		browRight = -0.02,
		blushWide = 0,
		smile = -26,
		mouthWide = 0.1,
		mouthUp = 0.03,
		sweat = 1,
	}),
}

local function blocksOf(look: Look): { Block }
	local blocks: { Block } = {}
	local function add(model: string, size: { number }, at: { number }, roll: number?, yaw: number?)
		table.insert(blocks, { model = model, size = size, at = at, roll = roll, yaw = yaw })
	end

	for _, side in SIDES do
		local open = if side < 0 then look.eyeLeft else look.eyeRight
		local x = side * EYE_X
		-- Two halves, that are one block when it is open, and bend when it closes.
		local tall = CLOSED + (look.eyeTall - CLOSED) * open
		for _, half in SIDES do
			add(
				"FaceDark",
				{ 0.15 - 0.055 * open, tall, 0.08 },
				{ x + half * (0.063 - 0.0155 * open), EYE_Y, 0.6 },
				half * look.eyeBend * (1 - open) ^ 4
			)
		end
		if open > 0.4 then
			add(
				"FaceWhite",
				{ 0.07, 0.1 * open, 0.05 },
				{ x + look.lookSide, EYE_Y + look.lookUp * open, 0.645 }
			)
		end
		if look.lids > 0.1 then
			local lid = 0.09 * look.lids
			add("FaceLid", { 0.24, lid, 0.09 }, { x, EYE_Y + tall / 2 + lid / 2 - 0.01, 0.605 })
		end
		local lift = if side < 0 then look.browLeft else look.browRight
		add(
			"FaceDark",
			{ 0.24, 0.06, 0.07 },
			{ side * 0.27, 5.01 + lift, 0.58 },
			side * look.browRoll
		)
		if look.blushWide > 0.05 then
			add(
				"FaceBlush",
				{ look.blushWide, 0.05 + look.blushWide * 0.4, 0.05 },
				{ side * 0.4, 4.56, 0.5 },
				0,
				side * 38
			)
		end
	end

	local x, y, wide = look.mouthSide, 4.43 + look.mouthUp, look.mouthWide
	add("FaceLip", { wide, 0.06, 0.06 }, { x, y, 0.615 })
	for _, side in SIDES do
		add(
			"FaceLip",
			{ 0.13, 0.06, 0.06 },
			{ x + side * (wide / 2 + 0.04), y + look.smile * 0.001, 0.61 },
			side * look.smile
		)
	end
	local open = look.mouthOpen
	if open > 0.02 then
		add("FaceMouth", { wide, open, 0.06 }, { x, y - open / 2, 0.612 })
		if look.teeth > 0.1 then
			add("FaceWhite", { wide * 0.94, 0.07 * look.teeth, 0.05 }, { x, y - 0.035, 0.625 })
		end
		if look.tongue > 0.1 then
			add("FaceBlush", { wide * 0.6, 0.05, 0.05 }, { x, y - open + 0.025, 0.622 })
		end
	end
	if look.sweat > 0.1 then
		add("FaceSweat", { 0.09, 0.17 * look.sweat, 0.05 }, { 0.44, 4.78, 0.5 }, 0, 35)
	end
	return blocks
end

-- A face that never moves, as one model.
local function still(look: Look): Model
	local model: Model = {}
	local frame = CampParts.joint(NECK[1], NECK[2], NECK[3])
	for _, block in blocksOf(look) do
		local color = COLORS[block.model]
		CampParts.box(model, frame, block.size, color, block.at, block.yaw, 0, block.roll)
	end
	return model
end

local MerchantFaces = {
	models = {} :: { [string]: Model },
	-- For the watchman of the siren tower, whose face doesn't move.
	stills = { FaceWorried = still(LOOKS.FaceWorried) },
	looks = LOOKS,
}
for name, color in COLORS do
	MerchantFaces.models[name] = FaceParts.cube(color)
end

-- The name of the face to show. Days count from 1.
function MerchantFaces.pick(day: number, isLeaving: boolean): string
	if isLeaving then
		return WORRIED
	end
	return DAILY[(day - 1) % #DAILY + 1]
end

-- The face at this moment, with small slow moves of the mouth, brows and eyes.
function MerchantFaces.look(name: string, time: number): Look
	local look = table.clone(LOOKS[name])
	local wave = FaceParts.wave
	look.smile += wave(time, 7) * 5
	look.mouthWide += wave(time, 9) * 0.025
	look.mouthOpen *= 1 + wave(time, 5) * 0.3
	look.lookSide = math.clamp(look.lookSide + wave(time, 11) * 0.035, -0.06, 0.06)
	local lift = wave(time, 6) * 0.015
	look.browLeft += lift + math.max(wave(time, 17), 0) * 0.025
	look.browRight += lift
	-- Tired eyes nearly fall shut, and open again.
	local droop = look.lids * (0.5 + 0.5 * wave(time, 8)) * 0.3
	look.eyeLeft = math.max(look.eyeLeft - droop, 0)
	look.eyeRight = math.max(look.eyeRight - droop, 0)
	return look
end

-- The parts of a face on a head. It blinks here, so a blink never gets lost while one face becomes another.
function MerchantFaces.place(look: Look, head: CampParts.Frame, time: number): { PeopleRig.Placed }
	local now = table.clone(look)
	local open = 1 - FaceParts.blink(time, BLINK_EVERY, BLINK_LONG)
	now.eyeLeft *= open
	now.eyeRight *= open
	return FaceParts.place(blocksOf(now), NECK, head)
end

return MerchantFaces
