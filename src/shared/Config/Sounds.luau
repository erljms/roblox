--!strict
-- Every sound of the island (Phase 8): which ones, how loud, and from how far. The wind's numbers are in
-- Config/Beach, and the siren's in Config/Island.
--
-- Every sound must be free to use in a published game. All of these are from ProSoundEffects, a library that Roblox
-- offers for free on its Creator Store: create.roblox.com/docs/audio/assets. Don't add uploads from players, because
-- those may be copied from somewhere else.

export type Clip = {
	-- Numbers on the Creator Store. One of them is picked each time.
	ids: { number },
	volume: number,
	-- The slowest and the fastest it plays, so that the same sound isn't the same every time.
	speed: { number },
	-- Studs until nobody hears it. Without this it is heard everywhere.
	reach: number?,
}

return {
	clips = {
		-- Long waves that roll in all the time.
		Waves = {
			ids = { 9126201834 },
			volume = 0.5,
			speed = { 1, 1 },
		},
		-- Birds in Hawaii.
		Birds = {
			ids = { 9112811455 },
			volume = 0.35,
			speed = { 1, 1 },
		},
		-- Frogs, insects and wind in the leaves.
		Night = {
			ids = { 9112809278 },
			volume = 0.35,
			speed = { 1, 1 },
		},
		-- Light gusts.
		Breeze = {
			ids = { 9114057128 },
			volume = 0.3,
			speed = { 1, 1 },
		},
		-- Heavy rain on a hard floor.
		Rain = {
			ids = { 9112793875 },
			volume = 0.6,
			speed = { 1, 1 },
		},
		-- Heavy rain in Malaysia, on grass and a wooden roof.
		RainOnRoof = {
			ids = { 9112853422 },
			volume = 0.6,
			speed = { 1, 1 },
		},
		-- Water that trickles in a cave.
		Cave = {
			ids = { 9120505101 },
			volume = 0.4,
			speed = { 0.9, 0.9 },
		},
		-- A small river in Hawaii.
		River = {
			ids = { 9119647238 },
			volume = 0.5,
			speed = { 1, 1 },
			reach = 110,
		},
		-- A heavy waterfall.
		Waterfall = {
			ids = { 9120551109 },
			volume = 0.8,
			speed = { 1, 1 },
			reach = 260,
		},
		-- A fireplace that crackles.
		Fire = {
			ids = { 9112780193 },
			volume = 0.6,
			speed = { 1, 1 },
			reach = 55,
		},
		-- Lightning strikes with a long tail.
		Thunder = {
			ids = { 9116282646, 9116282647, 9120019610 },
			volume = 0.8,
			speed = { 0.85, 1 },
		},
		-- An avalanche that gets closer.
		Rumble = {
			ids = { 9113222895 },
			volume = 0.9,
			speed = { 0.9, 1 },
			reach = 400,
		},
		-- Rocks that burst and fall.
		Landslide = {
			ids = { 9113218938 },
			volume = 1,
			speed = { 0.95, 1.05 },
			reach = 450,
		},
		-- Chopping wood outside.
		Chop = {
			ids = { 9120808574, 9120811299, 9120809592, 9120807653 },
			volume = 0.6,
			speed = { 0.9, 1.1 },
			reach = 110,
		},
		-- Rock that hits rock.
		Mine = {
			ids = { 9125869504, 9125869495, 9125869138, 9125869107 },
			volume = 0.6,
			speed = { 0.9, 1.15 },
			reach = 110,
		},
		-- Leaves that move.
		Rustle = {
			ids = { 9114518560, 9114519078 },
			volume = 0.5,
			speed = { 1.1, 1.4 },
			reach = 60,
		},
		-- Small splashes.
		Splash = {
			ids = { 9117946658, 9117948326, 9117947034 },
			volume = 0.45,
			speed = { 0.9, 1.2 },
			reach = 80,
		},
		-- A purse that is caught.
		Pickup = {
			ids = { 9113731039 },
			volume = 0.25,
			speed = { 1.3, 1.5 },
		},
		-- A hammer and a nail.
		Build = {
			ids = { 9114756156, 9114755819 },
			volume = 0.5,
			speed = { 0.9, 1.1 },
			reach = 90,
		},
		-- A wooden roof that crashes down.
		Break = {
			ids = { 9120957469, 9120957463 },
			volume = 0.9,
			speed = { 0.85, 1.05 },
			reach = 220,
		},
		-- Wing flaps.
		BirdsFlee = {
			ids = { 9113443901, 9113443896 },
			volume = 0.5,
			speed = { 1, 1.2 },
			reach = 80,
		},
		-- Bats that fly off.
		Bats = {
			ids = { 9125386815, 9125386814, 9125386730 },
			volume = 0.5,
			speed = { 1, 1.2 },
			reach = 80,
		},
		-- Foam on the sand.
		WaveLands = {
			ids = { 9126010630, 9126010643 },
			volume = 0.35,
			speed = { 0.9, 1.1 },
			reach = 90,
		},
		-- A brass hand bell.
		Bell = {
			ids = { 9113584861 },
			volume = 0.6,
			speed = { 1, 1 },
		},
	} :: { [string]: Clip },
	-- What each thing sounds like when it is hit or picked.
	hits = {
		Kahoy = "Chop",
		Bato = "Mine",
		Iron = "Mine",
		Kogon = "Rustle",
		Strawberry = "Rustle",
		Kamote = "Rustle",
		Carnation = "Rustle",
		Fish = "Splash",
	} :: { [string]: string },
	surroundings = {
		-- Studs from the shore: full until the first, gone from the second.
		wavesFull = 15,
		wavesEnd = 230,
		-- The share of the waves that is left on a calm day.
		calmWaves = 0.6,
		-- Birds and insects come in over the first studs of land.
		landFade = 60,
		-- They are silent from this much storm on. The first signs of a typhoon reach 0.25.
		quietFromStorm = 0.2,
		-- Heights for the light wind on the mountain.
		breezeFrom = 60,
		breezeFull = 180,
		-- What is left of the outside under a roof, and of the rain in the cave.
		indoors = 0.5,
		indoorRain = 0.35,
		caveRain = 0.12,
		eyeRain = 0.15,
		-- From silent to the loudest.
		changeSeconds = 3,
	},
	-- Studs each second. The real one is much faster, but then it never feels far away.
	thunderSpeed = 140,
	-- Full volume until this share of the reach.
	fullShare = 0.12,
	firesAtOnce = 3,
	-- Short sounds at the same time, for slow phones.
	mostAtOnce = 16,
	-- A piece that appears this close to the player was just built.
	buildDistance = 45,
}
