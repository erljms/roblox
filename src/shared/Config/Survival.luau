--!strict
-- Every number for health, hunger, cold, and day and night (Phase 6). Health, hunger, warmth and air go
-- from 0 to 100. Times are in seconds, lengths in studs.

local Survival = {
	hungerSeconds = 15 * 60,
	-- How long full health lasts once hunger or warmth is empty.
	starvingSeconds = 5 * 60,
	freezingSeconds = 3 * 60,

	cold = {
		-- How long full warmth lasts in water, and outside in typhoon rain.
		waterSeconds = 30,
		rainSeconds = 3 * 60,
		-- Cold comes this many times as fast.
		night = 1.5,
		bundok = 1.5,
	},
	warm = {
		-- From empty to full: indoors or at a fire, and dry but outside.
		shelterSeconds = 20,
		outsideSeconds = 40,
		fireReach = 12,
	},

	airSeconds = 20,
	airBackSeconds = 5,
	drowningPerSecond = 10,

	-- { wind strength outside, health per second }. Values in between are in between.
	wind = { { 2, 0 }, { 3, 0.5 }, { 4, 1 }, { 5, 2 } },

	healing = {
		perSecond = 1,
		-- Only with more hunger than this.
		aboveHunger = 25,
	},

	falls = {
		free = 16,
		perStud = 2.5,
		-- Studs per second. Walking down a slope or a ladder is slower than the first. A fall is certain at
		-- the second, and over when slower than the third.
		walking = 17,
		falling = 30,
		landed = 5,
		-- Being slow counts after this many looks, because a hiccup in the connection makes a falling player stand still once.
		slowLooks = 2,
		gravity = 196.2,
		-- Faster than this many times what gravity can do by then, plus a bit, means the game moved the player.
		-- Not exactly gravity, because the server can see two parts of a fall at once.
		movedTimes = 2,
		movedExtra = 45,
	},

	collapse = {
		damage = 20,
		-- The most in this many seconds.
		most = 60,
		mostSeconds = 3,
		-- How far below a falling piece it still hits.
		reach = 12,
		-- How far beside it.
		margin = 1,
	},
	landslideDamage = 80,

	helpedUp = { health = 30, warmth = 30 },

	foods = {
		Strawberry = { hunger = 5, warmth = 0 },
		Fish = { hunger = 8, warmth = 0 },
		Kamote = { hunger = 12, warmth = 0 },
		CookedKamote = { hunger = 30, warmth = 50 },
		CookedFish = { hunger = 35, warmth = 50 },
	} :: { [string]: { hunger: number, warmth: number } },
	medkit = { health = 60, reach = 10 },

	downSeconds = 30,
	helping = { seconds = 3, reach = 10 },
	-- Away for longer than this in last-week typhoons counts as dying.
	mostAwaySeconds = 60,
	-- When only players who left could still win, the match waits this long for them. It also never ends
	-- earlier than this, because some may still be loading.
	emptyMatchSeconds = 60,
	lastWeekDay = 43,
	lastTyphoon = 9,
	-- Between the end of the last typhoon and the end of the match, so Phase 7 can pay first.
	finishSeconds = 3,

	-- This share of every day is light, and the rest is night. Typhoon decides how long a day takes.
	lightShare = 0.6,
	-- Hours. Every day starts at sunrise.
	sunrise = 6,
	sunset = 18,
	-- It gets dark and light this many hours around them.
	twilight = 1,
	light = {
		updateSeconds = 0.25,
		dayBrightness = 3,
		nightBrightness = 1,
		-- { red, green, blue }. Nights are dark, but not black.
		dayAmbient = { 70, 70, 70 },
		nightAmbient = { 64, 70, 94 },
		dayOutdoor = { 128, 128, 128 },
		nightOutdoor = { 108, 118, 152 },
	},

	-- How often the server looks at every player.
	updateSeconds = 0.5,
	fallSeconds = 0.1,
	-- From the middle of a character down to the feet, and up from there. The head's height is its top, because
	-- someone who swims at the surface has half of it in the water.
	feetBelowMiddle = 3,
	kneeHeight = 2,
	headHeight = 5,

	-- Requests one player may send in `requestSeconds`.
	requestLimit = 8,
	requestSeconds = 1,
}

return Survival
