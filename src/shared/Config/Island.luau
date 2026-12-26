--!strict
-- Every number for the island (Phase 2). Lengths are in studs, X is east, Z is south, and the sea
-- surface is at height 0. The map is in docs/plans/phase-2.md.

export type Place = { x: number, z: number }
export type CavePoint = { x: number, z: number, floor: number, radius: number }
-- `turn` is in degrees.
export type Rock = { x: number, z: number, turn: number, scale: number }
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
		radius = 1170,
		wobble = 20,
		wobbleSize = 300,
		-- { distance inland from the shore, highest ground allowed there }
		profile = { { -80, -24 }, { 0, 0 }, { 50, 6 }, { 90, 60 } },
	},

	mountain = {
		x = 0,
		z = -240,
		wobble = 35,
		wobbleSize = 240,
		-- { distance from the peak, ground height }
		profile = {
			{ 0, 240 },
			{ 90, 232 },
			{ 300, 118 },
			{ 360, 90 },
			{ 600, 70 },
			{ 655, 38 },
			{ 810, 26 },
			{ 835, 6 },
		},
		-- Small bumps, which fade out before the edge of the hills so the bank there stays steep.
		bumps = 4,
		bumpSize = 60,
		bumpsEnd = 790,
		bumpsFade = 60,
	},

	lowGroundBumps = 0.5,
	lowGroundBumpSize = 40,

	river = {
		-- From the waterfall's pool to the sea.
		path = {
			{ x = 375, z = 285 },
			{ x = 450, z = 495 },
			{ x = 270, z = 705 },
			{ x = 345, z = 930 },
			{ x = 300, z = 1185 },
		} :: { Place },
		-- { distance from the middle of the river, height of the ground between its walls }
		-- Deep in the middle, and shallow enough to stand in at the sides.
		profile = { { 0, -12 }, { 5, -11 }, { 12, -6 }, { 19, -1.5 }, { 30, 5.5 }, { 34, 6 } },
		-- The bed rises toward the sea. This much of the depth is left at the shore, and all of it this far inland.
		mouthDepth = 0.45,
		mouthLength = 260,
		-- Where the river cuts through the hill, its rock walls lean out over it, so players can't climb
		-- them. Distances are from the middle of the river, at height wallBaseY.
		wallDistance = 32,
		wallBaseY = 6,
		-- How far the wall comes forward for each stud up.
		wallLean = 0.1,
	},

	-- The stream on the hill that feeds the waterfall: from the top of the cliff up to a pond.
	stream = {
		path = {
			{ x = 364, z = 269 },
			{ x = 335, z = 209 },
			{ x = 302, z = 183 },
		} :: { Place },
		-- Height of the water.
		waterY = 68,
		-- { distance from the middle, highest ground allowed there }
		profile = { { 0, 64 }, { 7, 64 }, { 24, 84 }, { 40, 400 } },
		pondProfile = { { 0, 63 }, { 15, 64 }, { 32, 84 }, { 48, 400 } },
		width = 9,
		pondRadius = 17,
	},
	-- Digs the pool deeper and wider than the river, so the water lands in it.
	poolProfile = { { 0, -15 }, { 12, -12 }, { 22, -7.6 }, { 26, -7 }, { 32, 6 } },
	waterfall = {
		-- Distances from the middle of the pool, toward the mountain.
		topDistance = 28,
		bottomDistance = 13,
		-- Nobody may build stairs up the cliff.
		noBuildRadius = 60,
		-- Raises the hill around the falls above the stream: { distance from the pool, height }
		outcrop = { { 0, 71 }, { 50, 71 }, { 120, 24 }, { 140, -100 } },
		width = 14,
		strands = 7,
	},

	-- One set of steps that curves along the hillside.
	terraces = {
		-- The middle.
		x = -271,
		z = 383,
		-- From end to end, in degrees around the peak. 0 is south and negative is west.
		fromAngle = -50,
		toAngle = 3,
		-- Distances from the peak.
		top = 575,
		bottom = 785,
		fade = 15,
		-- Longer at both ends, because the steps are up to 20 studs above the hill there.
		endFade = 60,
		-- Two terrain blocks, so the steps come out crisp.
		step = 8,
		-- The slope that gets cut into steps: { distance from the peak, ground height }
		profile = { { 565, 76 }, { 800, 28 } },
		-- Dirt paths that go straight up through the steps, so the walls don't cut the hill in two.
		pathAngles = { -41, -24, -7 },
		pathWidth = 7,
		pathFade = 5,
	},
	strawberryField = { x = -525, z = 720, radius = 90, rowWidth = 8 },
	pineForest = { x = -570, z = -150, radius = 250 },
	shop = {
		x = 0,
		z = 780,
		noBuildRadius = 30,
		-- Bare soil where people walk around the campfire.
		soilRadius = 18,
		-- The tents and goods are gone when the flood is this deep, which is up to a player's chest.
		goneAtDepth = 3.5,
		-- After the siren the merchant no longer sells, packs up and walks to the hills. This is enough time for
		-- all of it, wherever the merchant was, and less than the minute until the typhoon.
		leaveSeconds = 56,
		-- The way of the merchant and the dogs from the camp up to where they live in the hills. They can't
		-- walk around anything, so nothing grows there and nobody can build there.
		trail = {
			{ x = 26, z = 752 },
			{ x = 24, z = 690 },
			{ x = 14, z = 630 },
			{ x = 4, z = 604 },
			{ x = -6, z = 578 },
			{ x = -15, z = 566 },
			{ x = -28, z = 560 },
		} :: { Place },
		-- From the middle to each side.
		trailWidth = 4,
		trailNoBuild = 6,
		-- Around the end of the trail, where the rocks are that they disappear behind.
		hideNoBuild = 18,
		hideRocks = {
			{ x = -24, z = 573, turn = 20, scale = 2.4 },
			{ x = -32, z = 570, turn = 140, scale = 2.7 },
			{ x = -40, z = 565, turn = 260, scale = 2.2 },
		} :: { Rock },
	},
	soil = {
		-- After the rain and the flood, the soil dries for this long. Then the merchant sets off from the hills.
		drySeconds = 20,
		-- How fast it gets wet, and how much of its brightness is left then.
		wetSeconds = 12,
		wetBrightness = 0.5,
	},
	-- Every fire tagged NightFire follows this.
	nightFire = {
		-- Off means that fires always burn.
		onlyAtNight = true,
		-- Hours of Lighting.ClockTime. The same as in `Survival/Sky`.
		lightsAt = 18,
		goesOutAt = 6,
	},

	-- One tunnel that widens into two rooms. Floors are flat and `radius` sets the width and height.
	cave = {
		points = {
			{ x = -300, z = -240, floor = 106, radius = 12 },
			{ x = -256, z = -246, floor = 104, radius = 11 },
			{ x = -226, z = -245, floor = 104, radius = 11 },
			{ x = -186, z = -235, floor = 104, radius = 28 },
			{ x = -176, z = -232, floor = 104, radius = 28 },
			{ x = -141, z = -255, floor = 100, radius = 11 },
			{ x = -101, z = -278, floor = 96, radius = 28 },
			{ x = -91, z = -284, floor = 96, radius = 28 },
		} :: { CavePoint },
		-- A tunnel that goes on from the last room, for a later update. It is closed off, and invisible blocks fill
		-- it from `closedFrom` studs along it, so nobody can get in or be stuck there. The end is around a bend.
		closedTunnel = {
			{ x = -91, z = -284, floor = 96, radius = 10 },
			{ x = -53, z = -306, floor = 96, radius = 10 },
			{ x = -36, z = -334, floor = 96, radius = 10 },
		} :: { CavePoint },
		closedFrom = 28,
		-- Stones that glow a little, instead of lamps. Each stands against the wall that is in the direction `angle`
		-- (0 is east, 90 is south) from its place.
		glowStones = {
			{ x = -282, z = -243, angle = -90 },
			{ x = -240, z = -245, angle = 90 },
			{ x = -181, z = -233, angle = 50 },
			{ x = -181, z = -233, angle = 130 },
			{ x = -181, z = -233, angle = -110 },
			{ x = -148, z = -250, angle = 58 },
			{ x = -126, z = -264, angle = -120 },
			{ x = -96, z = -281, angle = 65 },
			{ x = -96, z = -281, angle = -95 },
			{ x = -96, z = -281, angle = 200 },
			{ x = -50, z = -311, angle = 40 },
		},
		glowRange = 26,
		glowBrightness = 0.55,
		-- How far the middle of the tunnel is above its floor.
		centerHeight = 4,
		noBuildDistance = 15,
		-- Rooms are at least this wide. Narrower parts are tunnel.
		roomRadius = 20,
		-- A flat yard cut into the slope, so the entrance is a tall opening that people can see.
		yard = {
			path = { { x = -345, z = -240 }, { x = -302, z = -240 } } :: { Place },
			profile = { { 0, 106 }, { 15, 106 }, { 20, 135 }, { 40, 400 } },
			noBuildDistance = 25,
		},
		-- Where the wooden frame of the entrance stands.
		doorX = -292,
		-- A dirt path that leads people to the entrance.
		trail = {
			{ x = -345, z = -240 },
			{ x = -430, z = -205 },
			{ x = -560, z = -120 },
			{ x = -700, z = 20 },
			{ x = -860, z = 90 },
		} :: { Place },
		trailWidth = 5,
	},

	ruins = {
		{ x = -840, z = 225 },
		{ x = 720, z = 570 },
		{ x = 90, z = -750 },
	} :: { Place },

	landslides = {
		size = 80,
		-- How far the areas reach above the ground, to cover a tall house.
		heightAboveGround = 80,
		areas = {
			{ x = 618, z = -131 },
			{ x = 163, z = 367 },
			{ x = -590, z = -455 },
			{ x = 314, z = -784 },
			{ x = 153, z = -111 },
			{ x = -68, z = -428 },
		} :: { Place },
		-- The slope between low ground and the hills, all the way around. minY is just above the bumps of
		-- the flat low ground, and maxY is the top of the slope.
		lowSlope = {
			minY = 6.5,
			maxY = 26,
			minSlope = 20,
		},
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

	-- The warning tower on the peak, at the middle of `mountain`. A watchman on top sounds the siren.
	sirenTower = {
		-- Nobody may build this close to its middle. Just outside the corners of the fence, because the peak is
		-- the only flat ground up high and players want to live there.
		noBuildRadius = 32,
		-- From the middle to the fence around it, which is square.
		fenceDistance = 18,
		-- No plants or rocks this close to the fence, on both sides.
		clearOfFence = 2,
		-- An invisible block fills everything inside the fence, up to this far above the ground. Players can't jump
		-- in, stand on the tower or get stuck inside, whatever they build.
		blockHeight = 400,
		-- Further away than this, the watchman isn't shown.
		viewDistance = 260,

		-- The sound of the siren. This one comes with Roblox and is only a short ping, played over and over.
		-- Pick a longer, steady tone in Studio and put its id here: the game makes it go up and down.
		sirenSound = "rbxasset://sounds/electronicpingshort.wav",
		-- Next to the tower. It gets quieter evenly from fullDistance on, and nobody hears it past
		-- silentDistance. The furthest beach is about 1,450 studs away.
		sirenVolume = 1.5,
		fullDistance = 150,
		silentDistance = 3600,
		-- How fast the sound plays at its lowest and highest, and the seconds from low to high and back.
		lowSpeed = 0.6,
		highSpeed = 1.35,
		waveSeconds = 7,
		-- How long the siren takes to get going, and to run out.
		windSeconds = 2.5,
		-- Seconds that the red light is on, and then off, while the siren sounds and during the typhoon.
		sirenBlink = 0.4,
		stormBlink = 1.2,
	},

	-- One big wreck on the beach, because that is how players got stuck here.
	shipwreck = {
		-- It lies at the middle between two groups of spawns, on the side of this place. This is the shop's
		-- side, so people pass it.
		near = { x = 0, z = 1100 },
		-- In degrees. 0 points straight up the beach.
		turn = 16,
		-- No building, trees or fish this close to its middle. A house on the wreck would be free height.
		radius = 55,
	},

	-- Amounts are for a full match of 40. Phase 3 uses fewer when fewer people play.
	spots = {
		maxSlope = 35,
		clearOfLandmarks = 30,
		clearOfRiver = 45,
		clearOfTrail = 9,
		rules = {
			Kahoy = { amount = 1400, spacing = 9 },
			Bato = { amount = 360, spacing = 12 },
			Iron = { amount = 40, spacing = 7 },
			Kogon = { amount = 450, spacing = 8 },
			Strawberry = { amount = 80, spacing = 8 },
			Kamote = { amount = 120, spacing = 8 },
			Fish = { amount = 200, spacing = 16 },
		} :: { [string]: SpotRule },
		-- The share of Kahoy in the pine forest, and in the rest of the hills. What is left is on low ground.
		forestShare = 0.55,
		hillsShare = 0.17,
		-- The share of Fish found in the river. The rest is in the sea near the beach.
		riverShare = 0.25,
		-- The share of the spots in the river and in the sea that lie on the bottom, for shellfish.
		onFloorShare = 0.3,
		-- Every match uses these fish spots at the big reef near the shipwreck, where players first look for fish.
		reefFish = { amount = 8, radius = 45 },
	},

	terrain = {
		-- Half the width of the square that gets ground and sea.
		halfSize = 1408,
		bottomY = -40,
		-- Blocks per side of one written chunk. Each block is 4 studs.
		chunkBlocks = 32,
		-- Seconds of work before letting the server breathe.
		workSlice = 0.1,
		-- Invisible walls that stop players from swimming off the edge.
		wallDistance = 1380,
		-- { red, green, blue } for each ground material. Slate is the dark brown rock of the cliffs. Roblox's own greens are very dark.
		colors = {
			Sand = { 226, 204, 156 },
			Grass = { 122, 156, 62 },
			LeafyGrass = { 88, 130, 58 },
			Ground = { 164, 136, 98 },
			Mud = { 150, 88, 56 },
			Slate = { 98, 76, 62 },
			Basalt = { 74, 74, 80 },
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
		-- Buttons that jump to each place.
		showPlaceButtons = true,
		-- Measures the finished ground and prints how far it is from the plan.
		checkGround = true,
		-- A see-through sheet at maxFloodY, to check that the hills stay dry.
		showHighestFlood = false,
	},
}

return Island
