--!strict
-- Every number for the small animals, the waves and the dust that make the island look alive. Only for looks.
-- Lengths are in studs, speeds in studs per second. Phones and low graphics get the phone amounts.

return {
	-- Small birds on the grass.
	birds = {
		groups = 2,
		phoneGroups = 1,
		each = 4,
		groupWidth = 5,
		nearest = 28,
		farthest = 60,
		tooFar = 95,
		-- They fly off when the player is this close, and a new group comes after this many seconds.
		scaredAt = 15,
		awaySeconds = 14,
		flySeconds = 3.5,
		flySpeed = 24,
		hopSeconds = { 0.8, 2.6 },
	},

	crabs = {
		amount = 6,
		phoneAmount = 3,
		nearest = 12,
		farthest = 45,
		tooFar = 70,
		-- They live on the dry sand, this far inland.
		from = 4,
		to = 34,
		walk = 7,
		speed = 5,
		waitSeconds = { 0.4, 2.4 },
		-- They run off and dig themselves in when the player is this close.
		scaredAt = 9,
		runSpeed = 13,
		runSeconds = 1.1,
		digSeconds = 0.5,
		awaySeconds = 9,
	},

	fireflies = {
		amount = 26,
		phoneAmount = 10,
		nearest = 6,
		farthest = 40,
		tooFar = 55,
		size = 0.17,
		color = { 214, 255, 122 },
		blinkSeconds = 2.6,
		-- They come out when there is less daylight than this, from 0 to 1.
		darkness = 0.25,
	},

	dragonflies = {
		amount = 5,
		phoneAmount = 2,
		reach = 45,
		tooFar = 80,
		-- They stay this close to the middle of the river, and this high above it.
		side = 15,
		height = { 1.2, 3.5 },
		speed = 16,
		waitSeconds = { 0.5, 2 },
	},

	jumpers = {
		waitSeconds = { 4, 10 },
		nearest = 16,
		farthest = 65,
		height = 3.2,
		length = 6,
		seconds = 0.95,
		-- Only where the water is this deep.
		deepest = 3.5,
	},

	waves = {
		amount = 15,
		phoneAmount = 9,
		-- The width of each piece of foam, and how far apart they are.
		width = 19,
		gap = 14,
		seconds = 7.5,
		-- From this far out to this far up the sand.
		from = -17,
		to = 4,
		-- No waves when the shore is further away than this.
		distance = 130,
	},

	bats = {
		eachRoom = 4,
		phoneEachRoom = 2,
		scaredAt = 24,
		flySeconds = 7,
		-- They stay at the ceiling for at least this long before they fly again.
		restSeconds = 35,
		circle = 13,
		-- Above the floor of the room, while they fly.
		height = 18,
		speed = 21,
		-- Not shown further away than this.
		distance = 95,
	},

	steps = {
		checkSeconds = 0.1,
		-- Only at players this close, who move at least this fast.
		distance = 70,
		slowest = 9,
		dustRate = 9,
		splashRate = 26,
		-- Water up to this deep splashes. Deeper, players swim.
		deepest = 4,
	},
}
