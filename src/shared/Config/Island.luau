--!strict
-- Every number for the island (Phase 2). Lengths are in studs, X is east, Z is south, and the sea
-- surface is at height 0. The map is in docs/plans/phase-2.md.

export type Place = { x: number, z: number }
export type CavePoint = { x: number, z: number, floor: number, radius: number }
export type SpotRule = { amount: number, spacing: number }

local Island = {
	seaLevel = 0,
	-- Phase 5 must keep the flood at or below this height: 14 studs over the low ground.
	maxFloodY = 20,
	-- Ground higher than this is Hills. Keep it just above maxFloodY: ground that stays dry but still
	-- counts as Low would be a safe place.
	lowMaxY = 21,
	bundokMinY = 90,

	coast = {
		radius = 780,
		wobble = 20,
		wobbleSize = 200,
		-- { distance inland from the shore, highest ground allowed there }
		profile = { { -80, -24 }, { 0, 0 }, { 50, 6 }, { 90, 60 } },
	},

	mountain = {
		x = 0,
		z = -160,
		wobble = 30,
		wobbleSize = 160,
		-- { distance from the peak, ground height }
		profile = {
			{ 0, 240 },
			{ 40, 220 },
			{ 190, 125 },
			{ 250, 90 },
			{ 390, 70 },
			{ 440, 40 },
			{ 540, 26 },
			{ 565, 6 },
		},
		-- Small bumps, which fade out before the edge of the hills so the bank there stays steep.
		bumps = 4,
		bumpSize = 60,
		bumpsEnd = 520,
		bumpsFade = 60,
	},

	lowGroundBumps = 0.5,
	lowGroundBumpSize = 40,

	river = {
		-- From the waterfall's pool to the sea.
		path = {
			{ x = 250, z = 190 },
			{ x = 300, z = 330 },
			{ x = 180, z = 470 },
			{ x = 230, z = 620 },
			{ x = 200, z = 790 },
		} :: { Place },
		-- { distance from the middle of the river, highest ground allowed there }
		profile = { { 0, -5 }, { 12, -4 }, { 30, 5.5 }, { 45, 60 }, { 60, 400 } },
	},

	terraces = {
		x = -230,
		z = 230,
		radius = 80,
		fade = 15,
		-- Two terrain blocks, so the steps come out crisp.
		step = 8,
		-- The slope that gets cut into steps: { distance from the peak, ground height }
		profile = { { 370, 76 }, { 535, 28 } },
	},
	strawberryField = { x = -350, z = 480, radius = 70, rowWidth = 8 },
	pineForest = { x = -380, z = -100, radius = 170 },
	shop = { x = 0, z = 520, noBuildRadius = 30 },

	-- One tunnel that widens into two rooms. Floors are flat and `radius` sets the width and height.
	cave = {
		points = {
			{ x = -240, z = -160, floor = 106, radius = 9 },
			{ x = -150, z = -170, floor = 104, radius = 9 },
			{ x = -120, z = -165, floor = 104, radius = 9 },
			{ x = -80, z = -155, floor = 104, radius = 28 },
			{ x = -70, z = -152, floor = 104, radius = 28 },
			{ x = -35, z = -175, floor = 100, radius = 9 },
			{ x = 5, z = -198, floor = 96, radius = 28 },
			{ x = 15, z = -204, floor = 96, radius = 28 },
		} :: { CavePoint },
		-- How far the middle of the tunnel is above its floor.
		centerHeight = 4,
		noBuildDistance = 15,
	},

	viewDeck = { x = 200, z = -310, width = 36, depth = 24 },
	ruins = {
		{ x = -560, z = 150 },
		{ x = 480, z = 380 },
		{ x = 60, z = -500 },
	} :: { Place },

	landslides = {
		size = 80,
		-- How far the areas reach above the ground, to cover a tall house.
		heightAboveGround = 80,
		areas = {
			{ x = 409, z = -88 },
			{ x = 107, z = 241 },
			{ x = -390, z = -302 },
			{ x = 208, z = -519 },
			{ x = 153, z = -31 },
			{ x = -68, z = -348 },
		} :: { Place },
	},

	spawns = {
		groups = 20,
		perGroup = 5,
		groupRadius = 6,
		distanceInland = 25,
		minDistanceToRiver = 90,
		heightAboveGround = 4,
		noBuildRadius = 20,
	},

	-- Amounts are for a full match of 40. Phase 3 uses fewer when fewer people play.
	spots = {
		maxSlope = 35,
		clearOfLandmarks = 30,
		clearOfRiver = 45,
		rules = {
			Kahoy = { amount = 600, spacing = 10 },
			Bato = { amount = 240, spacing = 12 },
			Iron = { amount = 40, spacing = 7 },
			Kogon = { amount = 300, spacing = 8 },
			Strawberry = { amount = 60, spacing = 8 },
			Kamote = { amount = 80, spacing = 8 },
			Fish = { amount = 30, spacing = 20 },
		} :: { [string]: SpotRule },
		-- The share of Kahoy found in the pine forest. The rest is on low ground.
		forestShare = 0.65,
		-- The share of Fish found in the river. The rest is in the sea near the beach.
		riverShare = 0.6,
	},

	terrain = {
		-- Half the width of the square that gets ground and sea.
		halfSize = 1024,
		bottomY = -40,
		-- Blocks per side of one written chunk. Each block is 4 studs.
		chunkBlocks = 32,
		-- Seconds of work before letting the server breathe.
		workSlice = 0.05,
		-- Invisible walls that stop players from swimming off the edge.
		wallDistance = 1000,
		-- { red, green, blue } for each ground material. Roblox's own greens are very dark.
		colors = {
			Sand = { 222, 203, 150 },
			Grass = { 112, 152, 72 },
			LeafyGrass = { 78, 124, 66 },
			Ground = { 128, 96, 66 },
			Mud = { 150, 88, 56 },
			Rock = { 122, 118, 110 },
			Slate = { 108, 108, 112 },
		} :: { [string]: { number } },
	},

	fog = {
		lowDensity = 0.3,
		highDensity = 0.5,
		-- Softens the line where the sea ends.
		haze = 2,
		-- Fog thickens between these camera heights.
		startY = 60,
		fullY = 180,
		updateSeconds = 0.25,
	},

	-- Studio-only helpers, used when Debug.enabled is on.
	debug = {
		showAreaReadout = true,
		showResourceSpots = true,
		-- Measures the finished ground and prints how far it is from the plan.
		checkGround = true,
		-- A see-through sheet at maxFloodY, to check that the hills stay dry.
		showHighestFlood = false,
	},
}

return Island
