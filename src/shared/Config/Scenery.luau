--!strict
-- Every number for the island's scenery: plants, animals, sky and wind. It is only for looks, so nothing
-- here changes how the game plays. Lengths are in studs.

local Scenery = {
	plants = {
		-- The island is split into squares of this size, and only squares near the camera get plants.
		cellSize = 40,
		-- Places tried along each side of a square.
		triesPerSide = 5,
		-- How far away the large kinds are still shown, and the grass and flowers, which look like dots there.
		distance = 220,
		phoneDistance = 120,
		smallDistance = 130,
		phoneSmallDistance = 80,
		largeKinds = {
			Bush = true,
			GrassRock = true,
			MossSlab = true,
			MossRock = true,
			MediumStones = true,
			LargeStones = true,
			Foam = true,
			SeaRock = true,
			ReefRock = true,
		} :: { [string]: boolean },
		-- Seconds of each frame that growing new plants may take.
		growBudget = 0.002,
		-- Flowers grow in patches about this wide.
		patchSize = 70,
		-- The mountain top, which has more grass, starts at this height.
		peakY = 200,
		-- Keeps plants out of the tents and the stall of the shop camp.
		clearOfShop = 25,
		updateSeconds = 0.2,
	},

	-- In the river and the stream above the waterfall: how likely each thing is at each place that is tried.
	waterPlants = {
		large = 0.08,
		medium = 0.09,
		small = 0.13,
		-- The stream has this many times as many stones.
		streamMore = 1.6,
		-- Grass on the bed, and in the shallow water along the edges.
		deepGrass = 0.16,
		edgeGrass = 0.55,
		-- The share of the grass along the edges that is reeds.
		reeds = 0.3,
	},

	-- The sea floor.
	sea = {
		-- Width of the patches of reef, and how rare they are.
		reefSize = 85,
		reefEdge = 0.06,
		-- Reefs start this far from the shore. Closer by, players catch shellfish.
		reefStart = 28,
		-- Nothing grows in shallower water than this, or this close to the surface.
		shallowest = 2.5,
		underSurface = 1.2,
		kelpScale = 1.5,
		-- Free space at the walls around the map, and beside the middle of the river's mouth.
		edgeGap = 12,
		riverGap = 45,
	},

	-- Schools of small fish. They are only for looks, and swim away from players.
	schools = {
		amount = 4,
		phoneAmount = 2,
		fishEach = 13,
		phoneFishEach = 8,
		speed = 5,
		-- How close a player can come, and how fast the school leaves then.
		scaredAt = 17,
		scaredSpeed = 24,
	},

	-- Single animals that are only for looks: { how many, on phones, studs per second }
	seaAnimals = {
		Stingray = { amount = 2, phoneAmount = 1, speed = 4 },
		MantaRay = { amount = 1, phoneAmount = 1, speed = 7 },
		Seahorse = { amount = 3, phoneAmount = 1, speed = 0.6 },
	} :: { [string]: { amount: number, phoneAmount: number, speed: number } },

	-- For everything that swims in the sea.
	swimming = {
		-- How far from the camera animals appear, and how far away they move somewhere new.
		nearest = 45,
		farthest = 100,
		tooFar = 150,
		-- Free water above the sea floor and below the surface.
		overFloor = 2.5,
		underSurface = 3,
		-- They stay at least this far from the shore.
		offshore = 45,
		-- How far they swim before they turn.
		legLength = 40,
		-- How fast they turn, in degrees per second.
		turnSpeed = 70,
		-- How far fish that can be caught swim from the middle of their spot, and how close the camera has to be.
		circle = 1.8,
		circleSpeed = 0.7,
		circleDistance = 110,
		-- The names above everything that can be caught show from this close.
		hintDistance = 45,
	},

	-- The sea gets darker the deeper players go or look.
	seaShade = {
		-- Far things fade to this color at the bottom, instead of the water's own: { red, green, blue }
		deepColor = { 16, 62, 104 },
		-- The shade over the screen, and how much of the view it may hide at most. More would hide corals and fish.
		shadeColor = { 4, 22, 52 },
		most = 0.5,
		-- The depth where it is darkest: the floor of the open sea.
		darkestDepth = 24,
		-- How far down or up a player looks through the water.
		lookLength = 22,
		-- The shade starts softly over this depth, so it doesn't jump when the camera dips under.
		fadeDepth = 2,
	},

	-- One carnation on the whole island, in very few matches.
	carnation = {
		-- Per match: 0.01%, or 1 in 10,000.
		chance = 0.0001,
		-- Free space around it, so it isn't hidden in a tree or a bush.
		clearance = 4,
		-- In degrees.
		steepest = 20,
	},

	river = {
		-- Clear blue-green, for the river and the sea: { red, green, blue }
		color = { 62, 168, 160 },
		transparency = 0.55,
		reflectance = 0.35,
		-- Near the river the water is clearer and mirrors less of the sky, so players see the fish in it. All of
		-- Roblox's water shares these two numbers, so they change as the camera goes from the river to the sea.
		clearTransparency = 0.92,
		clearReflectance = 0.08,
		-- Clearest this close to the middle of the river, and like the sea this far from it.
		clearNear = 60,
		clearFar = 170,
		-- Low waves, so the foam that floats on them doesn't sink.
		waveSize = 0.06,
		waveSpeed = 12,
		-- In a typhoon they go this much faster for each signal, and strong wind makes them as high as Roblox can.
		waveSpeedPerSignal = 6,
		-- Streaks of foam that float down the river near the camera.
		streaks = 48,
		phoneStreaks = 18,
		speed = 7,
		-- They go this many times as fast where the water falls, both at the edge of the cliff and where it lands.
		-- Further away the speed is normal again. `fade` is how far that reaches down the river, and up the stream.
		fallSpeed = 4,
		fallFade = 150,
		streamFallFade = 30,
		-- How far along the river they reach from the camera, both ways.
		reach = 110,
		-- They stay this close to the middle of the river.
		halfWidth = 13,
		-- The same for the stream above the waterfall. The streaks stop before the edge of the cliff.
		streamStreaks = 18,
		streamPhoneStreaks = 7,
		streamReach = 60,
		streamHalfWidth = 5.5,
		streamEnd = 12,
		-- In a flood the streaks float on top of the high water. They go this many times as fast and as far to the
		-- sides, once the flood is `fullFlood` studs deep.
		floodSpeed = 1.7,
		floodWidth = 1.5,
		fullFlood = 4,
		floodColor = { 214, 200, 172 },
		-- The rings of foam around stones are gone once the flood is this far above them.
		ringUnder = 0.25,
		-- No streaks when the river is further than this.
		tooFar = 200,
	},

	-- Plants near the camera lean with the wind.
	sway = {
		distance = 55,
		most = 100,
		phoneMost = 50,
		updateSeconds = 1 / 30,
		-- In degrees, on a calm day.
		angle = 5,
		speed = 1.8,
	},

	-- Trees near the camera lean and swing in strong wind.
	treeSway = {
		distance = 170,
		phoneDistance = 90,
		most = 60,
		phoneMost = 20,
		-- They start to move at the first wind speed, in studs per second, and move the most at the second.
		-- The strongest gust on a calm day is 14.3.
		startWind = 16,
		fullWind = 85,
		-- In degrees: how far a whole tree leans at most, and how much further its leaves go.
		angle = 7,
		leafAngle = 1.2,
		-- How fast they swing, and how much faster in the strongest wind.
		speed = 1.6,
		speedInStorm = 1.6,
		-- How long a tree takes to start or stop, and how often the nearest trees are looked up.
		easeSeconds = 1,
		pickSeconds = 0.5,
	},

	-- Strong wind breaks branches off trees near the camera and blows leaves away. Only for looks.
	stormTrees = {
		-- From 0 to 1, like the force that trees sway with. Signal 3 gives about 0.5.
		breakForce = 0.45,
		leafForce = 0.25,
		-- Share of the trees that can lose a branch, and the chance each second for one of them.
		share = 0.55,
		perSecond = 0.03,
		-- How many branches fly at the same time.
		flying = 5,
		phoneFlying = 2,
		-- Share of the wind that they fly with, and how long they stay on the ground.
		branchWind = 0.55,
		lieSeconds = 8,
		leaves = 60,
		phoneLeaves = 18,
		leafWind = 0.5,
		leafSeconds = 4,
		-- After a storm a tree is whole again when nobody is looking at it, or when it is this far away.
		healDistance = 120,
	},

	butterflies = {
		amount = 8,
		phoneAmount = 4,
		-- How far from the camera they start, and how far away they move somewhere new.
		nearest = 12,
		farthest = 45,
		tooFar = 75,
	},

	birds = {
		flocks = 3,
		phoneFlocks = 1,
		perFlock = 5,
		circleRadius = 110,
		-- Above the ground under the middle of the circle.
		height = 70,
		-- In studs per second.
		speed = 22,
		-- How far from the camera the middle of a flock's circle is.
		distance = 90,
	},

	-- Leaves that fall around the camera in the pine forest.
	leaves = {
		amount = 16,
		phoneAmount = 8,
		distance = 40,
		height = 26,
		fallSpeed = 3,
	},

	wind = {
		-- Studs per second. Phase 5 replaces this during typhoons.
		calm = { x = 6, z = 2.5 },
		-- A gust makes the wind this many times stronger.
		gust = 2.2,
		gustSeconds = 5,
		secondsBetweenGusts = { 8, 20 },
		updateSeconds = 0.25,
	},

	sky = {
		cloudCover = 0.55,
		cloudDensity = 0.35,
		saturation = 0.12,
		contrast = 0.06,
		-- A slightly warm light: { red, green, blue }
		tint = { 255, 250, 240 },
		sunRays = 0.06,
	},
}

return Scenery
