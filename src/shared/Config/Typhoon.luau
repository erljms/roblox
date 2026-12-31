--!strict
-- Every number for typhoons, floods, wind, droughts and fire (Phase 5). Times are in seconds of the match's
-- clock, lengths in studs.

export type RainLength = "Short" | "Normal" | "Long"
export type WindRule = {
	-- Damage per second to a side that faces the wind, for wind of strength 1 to 5.
	perSecond: { number },
	-- Damage per second under water.
	inWater: number,
	burns: boolean,
}

-- How the sky and the air look in one kind of storm. Colors are { red, green, blue }.
type Sky = {
	cloudColor: { number },
	fogColor: { number },
	fogHaze: number,
	saturation: number,
	brightness: number,
	tint: { number },
}

local Typhoon = {
	days = 50,
	calmDaySeconds = 120,
	-- A day with a typhoon takes as long as its rain.
	typhoonDays = 1,
	typhoons = {
		{ day = 6, signal = 1 },
		{ day = 10, signal = 1 },
		{ day = 14, signal = 2 },
		{ day = 23, signal = 2 },
		{ day = 27, signal = 3 },
		{ day = 31, signal = 3 },
		{ day = 35, signal = 4 },
		{ day = 45, signal = 5 },
		{ day = 50, signal = 5 },
	},
	rainSeconds = { Short = 120, Normal = 240, Long = 360 } :: { [RainLength]: number },
	-- How many typhoons of a match have each length. They are shuffled.
	rainCounts = { Short = 3, Normal = 3, Long = 3 } :: { [RainLength]: number },
	-- At least one of this many last typhoons has long rain.
	longAmongLast = 2,
	-- How long before a typhoon nature shows signs, and the siren sounds.
	signsBefore = 110,
	sirenBefore = 60,

	droughts = {
		{ firstDay = 18, lastDay = 19 },
		{ firstDay = 39, lastDay = 40 },
	},
	droughtWarningBefore = 60,

	-- In the middle of a typhoon with this signal, the wind stops for a while.
	eye = { signal = 5, seconds = 30 },

	flood = {
		-- The low ground, where the depths below are measured.
		groundY = 6,
		-- How deep it is when the rain ends, for signals 1 to 5.
		depths = {
			Short = { 0.7, 2.2, 2.2, 3, 4 },
			Normal = { 2.2, 3, 4, 7, 7 },
			Long = { 4, 4, 7, 14, 14 },
		} :: { [RainLength]: { number } },
		-- The water takes this long between the sea and the low ground, both when it comes and when it goes.
		beachSeconds = 20,
		goneSeconds = 120,
		-- Water this deep carries people, this many studs per second. It is faster while it goes back to the sea.
		carryDepth = 3,
		carrySpeed = 3,
		carrySpeedGoing = 5,
	},
	-- In the sea, the river and a flood, people can only swim, not jump out of the water.
	swimming = {
		-- Water this deep is for swimming. People in anything lower still jump.
		depth = 2.5,
		-- The middle of the body is at most this far above the surface when water holds someone.
		inWater = 2.5,
		-- Swimming up ends with the middle of the body this far under the surface, so the head is out to breathe.
		restBelow = 0.5,
		-- How quickly they slow down on the way up, and the fastest they sink back. Per second, and studs per second.
		slowing = 8,
		sinkSpeed = 6,
		-- Land, rocks and floors this far ahead can be climbed onto with a jump, when their top is between these
		-- heights from the surface.
		ledgeAhead = { 2, 3.5 },
		ledge = { -1.5, 6 },
	},
	cave = {
		-- Just below the lowest floor, and just above the highest ceiling.
		bottomY = 94,
		topY = 138,
		fillSeconds = 60,
		-- Studs per second that the water pushes people out.
		pushSpeed = 7,
	},

	wind = {
		-- Added to the signal in each area. Never above 5 or below 0.
		areas = { Low = -2, Hills = 0, Bundok = 0.5 } :: { [string]: number },
		strongest = 5,
		-- What players read, for signals 1 to 5: { from, to }
		kph = { { 40, 60 }, { 60, 90 }, { 90, 120 }, { 120, 185 }, { 185, 250 } },
		-- What wind of strength 1 to 5 does to people who walk or run outside. It never moves anyone who stands
		-- still. These are shares of their speed: walking into the wind is slower, and away from it faster.
		slow = { 0, 0.12, 0.25, 0.38, 0.5 },
		boost = { 0, 0.1, 0.2, 0.3, 0.4 },
		-- 1 makes people faster with the wind behind them. -1 turns that around.
		boostSide = 1,
		stumble = {
			-- The chance each second on the faster side, for strength 1 to 5.
			perSecond = { 0, 0.03, 0.07, 0.12, 0.18 },
			-- In every other direction it is this share of that.
			otherSides = 0.2,
			-- How long people lie and get up, and how long after that they can't stumble again.
			seconds = 1.5,
			pauseSeconds = 5,
			-- Share of their speed that is gone while they stumble.
			slow = 0.85,
			-- Slower than this isn't walking, and in deeper water people swim. Studs per second, and studs.
			minSpeed = 6,
			maxWater = 2,
		},
		-- Sides that don't face the wind take this share of the damage.
		otherSides = 0.6,
		-- A piece with a steel brace takes this share. Never 0, because no piece is safe.
		braced = 0.4,
		-- Each storey above the first adds this share.
		perStorey = 0.15,
		-- Pieces are a little lucky or unlucky, so a house breaks bit by bit.
		luck = { 0.7, 1.3 },
		-- How much of the wind each kind of piece takes.
		kinds = {
			Wall = 1,
			Window = 1,
			Door = 1,
			Roof = 1,
			Post = 0.2,
			Floor = 0.2,
			Stairs = 0.2,
			Baul = 0,
		} :: { [string]: number },
	},
	materials = {
		Kogon = { perSecond = { 0.6, 1.5, 3, 5, 8 }, inWater = 0.1, burns = true },
		Kahoy = { perSecond = { 0, 0.1, 1, 2, 5 }, inWater = 0.1, burns = true },
		KahoyPako = { perSecond = { 0, 0, 0.1, 0.2, 3 }, inWater = 0.1, burns = true },
		Yero = { perSecond = { 0, 0, 0.1, 0.2, 1 }, inWater = 0.05, burns = false },
		Bato = { perSecond = { 0, 0, 0, 0.1, 2.7 }, inWater = 0.03, burns = false },
		Baul = { perSecond = { 0, 0, 0, 0, 0 }, inWater = 0, burns = false },
	} :: { [string]: WindRule },

	-- A piece dries this long after rain, water or a balde last reached it.
	drySeconds = 120,
	-- Rain and wind reach a piece when nothing of a house is this close on that side.
	coverDistance = 60,
	-- Rain puts out a siga without a roof after this long.
	sigaRainSeconds = 5,
	-- How long one round over all pieces takes, and how often a part of them gets its turn. In real seconds.
	roundSeconds = 5,
	stepSeconds = 0.1,

	fire = {
		rollSeconds = 30,
		firstChance = 0.03,
		addedChance = 0.005,
		-- A fire left alone grows from nothing to its full strength in this time.
		growSeconds = 30,
		-- Share of its full health that a piece loses each second, at the start and at full strength.
		burnShare = { 0.005, 0.035 },
		-- From this share of its strength on, a fire spreads: 15 seconds after it started.
		spreadStrength = 0.5,
		-- How often it tries then, and the chance for each piece it can reach.
		spreadSeconds = 5,
		spreadChance = 0.3,
		-- It reaches pieces of the same house that touch, and those with their middle this close.
		spreadReach = 10,
		-- A balde wets every piece this close to where the water lands.
		splashRadius = 10,
		splashDistance = 6,
		-- The button to throw it shows for a fire this close. It works a bit inside the real reach, because the server
		-- sees a moving player a moment later.
		buttonReach = 24,
		buttonSpare = 1.5,
	},

	landslides = {
		chance = 0.5,
		rumbleSeconds = 10,
		-- When it comes, as a share of the typhoon.
		earliest = 0.3,
		latest = 0.8,
		-- People this close to a house on the slope are caught with it.
		reach = 12,
	},

	-- How the weather looks. Only the screens use this.
	look = {
		updateSeconds = 0.25,
		-- How stormy it looks, from 0 to 1. A typhoon adds a bit for each signal.
		storm = { Signs = 0.25, Siren = 0.45, Typhoon = 0.6, Eye = 0.3, Receding = 0.3 } :: { [string]: number },
		stormPerSignal = 0.08,
		-- Seconds for a change from clear to the worst storm.
		changeSeconds = 25,
		cloudCover = 0.95,
		cloudDensity = 0.9,
		-- Typhoons from this signal on look like a thunderstorm, and weaker ones like plain gray rain.
		thunderSignal = 3,
		-- Seconds for a change between the two.
		thunderSeconds = 12,
		-- Harder rain hides more: how thick the air is, and which share of the drops falls, for signals 1 to 5.
		-- The fog is the same with low graphics, so nobody sees further than others.
		fogDensity = { 0.38, 0.44, 0.51, 0.58, 0.65 },
		rainDrops = { 0.5, 0.65, 0.8, 0.9, 1 },
		-- Saturation and brightness are added to the normal colors at the worst.
		rain = {
			cloudColor = { 128, 134, 142 },
			fogColor = { 152, 159, 166 },
			fogHaze = 6,
			saturation = -0.4,
			brightness = -0.07,
			tint = { 220, 227, 234 },
		} :: Sky,
		thunder = {
			cloudColor = { 66, 66, 96 },
			fogColor = { 88, 90, 126 },
			fogHaze = 5,
			saturation = -0.22,
			brightness = -0.16,
			tint = { 190, 194, 238 },
		} :: Sky,
		-- How much of a storm's darkness is left at night, which is already dark. All of it made Signal 4 nights black.
		nightDarkness = 0.3,
		droughtTint = { 255, 236, 200 },
		-- Muddy water.
		floodColor = { 116, 98, 70 },
		-- Studs per second of the wind that moves plants, clouds and rain.
		windSigns = 14,
		windSiren = 20,
		windTyphoon = 18,
		windPerStrength = 11,
		windEye = 3,

		-- Real water is only made this many blocks of `chunkStuds` around the camera. A flat sheet shows the rest.
		chunkStuds = 128,
		chunksAround = 2,
		phoneChunksAround = 1,
		-- Water is made again when it rose or sank this much.
		waterStep = 0.25,
		sheetReach = 1000,

		drops = 170,
		phoneDrops = 60,
		dropReach = 38,
		dropHeight = 45,
		dropSpeed = 110,
		-- Share of the wind that falling drops follow. Plain rain falls almost straight down.
		rainSlant = 0.12,
		thunderSlant = 0.85,
		-- Rings that open where drops land. Everything beyond these numbers lands without one.
		rings = 45,
		phoneRings = 14,
		ringSeconds = 0.45,
		-- In a thunderstorm, soft sheets of rain blow past: how many each second.
		sheets = 14,
		phoneSheets = 5,
		-- Foam and spray that strong wind blows over the water near the camera.
		windyWater = {
			most = 90,
			phoneMost = 24,
			reach = 70,
			-- From 0 to 1, like the force that trees sway with.
			startForce = 0.12,
			-- Share of the wind that the foam and the spray move with.
			windShare = 0.16,
			sprayWind = 0.4,
			sprayBits = 2,
			seconds = { 1.2, 2.6 },
			triesPerFrame = 2,
		},
		-- Mist that drifts over the ground: seconds between two clouds, and how far away they start.
		mistSeconds = 0.35,
		phoneMistSeconds = 1,
		mistDistance = { 22, 75 },
		-- Puddles form on flat ground in a thunderstorm. The ground is split into squares, and some get one.
		puddles = {
			square = 22,
			chance = 0.45,
			reach = 75,
			phoneReach = 45,
			most = 24,
			phoneMost = 10,
			-- Their length and width.
			size = { 5, 11 },
			-- Ground that is less flat than this over the size of a puddle stays without one.
			unevenness = 0.35,
			fillSeconds = 30,
			checkSeconds = 1,
		},
		-- Seconds between two flashes of lightning, how long a bolt takes to vanish, and how far away it is.
		lightningSeconds = { 9, 24 },
		boltSeconds = 0.55,
		boltDistance = { 150, 270 },
		boltHeight = 190,

		-- Pictures to compare with our own shapes. Only Studio loads them, until we know that we may use them.
		-- Not made by us. A tutorial showed them: youtube.com/watch?v=vqhhMHFm-go
		-- Each has its name on Roblox and who uploaded it. None is marked as free to use.
		pictures = {
			-- "Texture" by BIack_Iced
			glass = 132461981078574,
			-- "rain drop" by xzvxzvxzvxzx
			lightRain = 3806148993,
			-- "Rain effect" by mrbananana_bro
			heavyRain = 17628471654,
			-- "rippleeffect" by kyfriez
			splash = 16587390596,
			-- "Images/SmokeFlipbook" by PrimeVoxel. 8 by 8 small pictures that make an animation.
			mist = 13712000835,
		} :: { [string]: number },

		shakeReach = 220,
		mud = {
			thickness = 3.5,
			-- How far the mud goes, next to the size of the place that slides.
			spread = 1.3,
			-- It breaks loose this long before the rumble ends, so it arrives when the damage does.
			headStart = 1.5,
			slideSeconds = 5,
			staySeconds = 15,
			sinkSeconds = 6,
			updateSeconds = 0.07,
			phoneUpdateSeconds = 0.2,
			-- Mud further away than this isn't shown. All the ground this close is loaded.
			showDistance = 300,
		},
	},
}

return Typhoon
