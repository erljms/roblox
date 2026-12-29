--!strict
-- Every number for what the sea does around a typhoon (Phase 5): it pulls back before one, and a big flood leaves
-- crates and treasure on the beach. Lengths are in studs, times in seconds of the match's clock unless noted.

export type Loot = {
	item: string,
	amount: { number },
	-- Only typhoons from this signal on bring it.
	fromSignal: number,
	-- Stronger typhoons bring more of it.
	grows: boolean,
}

return {
	sea = {
		-- How far the water sinks. Never more than 5: heads of people who stand on the bare sand must stay above
		-- the normal sea, or Survival would think that they drown.
		drop = 5,
		-- From nature's first signs, the water takes this long to go out.
		outSeconds = 30,
		-- After the siren it waits this long, and then it is back this quickly.
		graceSeconds = 12,
		backSeconds = 14,
		-- The sea sinks fully up to this far from the shore, less and less after that, and not at all at the end.
		fullUntil = 60,
		zeroAt = 220,
		-- The river runs down to the lower sea over its last stretch.
		riverStretch = 50,
		-- Whoever stands this deep in the water that comes back is swept off their feet and carried out.
		sweepDepth = 1,
		sweepSpeed = 14,
		-- In real seconds.
		sweepSeconds = 4,
		checkSeconds = 0.25,
	},
	fish = {
		perPlayer = 3,
		least = 8,
		most = 60,
		gives = 2,
		holdSeconds = 0.4,
		-- On the sand that the sea uncovers.
		inland = { -14, -4 },
		-- To each side along the beach from a player.
		spread = 110,
		scale = { 0.8, 1.15 },
	},
	crates = {
		-- A flood brings crates when it was this deep over the low ground: chest deep.
		floodDepth = 4,
		playersPerCrate = 4,
		least = 2,
		most = 10,
		holdSeconds = 1.5,
		inland = { 10, 34 },
		spread = 150,
		-- How many different things are in one, for signals 1 to 5, and how much more of each.
		things = { 2, 2, 3, 3, 4 },
		more = { 1, 1.2, 1.5, 1.8, 2.2 },
		loot = {
			{ item = "Kahoy", amount = { 6, 10 }, fromSignal = 1, grows = true },
			{ item = "Kogon", amount = { 6, 10 }, fromSignal = 1, grows = true },
			{ item = "Bato", amount = { 4, 8 }, fromSignal = 1, grows = true },
			{ item = "Kamote", amount = { 2, 4 }, fromSignal = 1, grows = true },
			{ item = "Pako", amount = { 4, 8 }, fromSignal = 2, grows = true },
			{ item = "Iron", amount = { 2, 3 }, fromSignal = 2, grows = true },
			{ item = "Yero", amount = { 1, 3 }, fromSignal = 3, grows = true },
			{ item = "Medkit", amount = { 1, 1 }, fromSignal = 3, grows = false },
			{ item = "Brace", amount = { 1, 2 }, fromSignal = 4, grows = false },
		} :: { Loot },
	},
	money = {
		-- Money belongs to Phase 7. While this is off, crates hold no money and there is no treasure. Turn it on once
		-- Money listens to Typhoon.moneyFound, or players would read that they found money and not get it.
		isOn = false,
		-- In each crate, for signals 1 to 5.
		inCrate = { 10, 15, 20, 25, 30 },
		-- The chance that one treasure comes with the crates, and what it holds.
		treasureChance = { 0, 0, 0.1, 0.2, 0.35 },
		inTreasure = { 100, 100, 150, 200, 300 },
	},
	-- Allowed on top of a prompt's distance, because the server sees a moving player a moment late.
	promptDistance = 10,
	reachSlack = 5,

	-- Only for looks.
	look = {
		-- The lower sea is made this many blocks of `chunkStuds` around the camera, which is as far as ground loads.
		chunkStuds = 128,
		chunksAround = 4,
		phoneChunksAround = 2,
		waterStep = 0.15,
		-- White foam along the edge of the water.
		foam = 34,
		phoneFoam = 16,
		foamGap = 7,
		foamReach = 220,
		flopDistance = 90,
	},
	wind = {
		-- How loud the wind is, from 0 to 1. Typhoons have one number for each signal.
		loudness = { Signs = 0.35, Siren = 0.7, Eye = 0.08, Receding = 0.12 } :: { [string]: number },
		typhoon = { 0.7, 0.78, 0.85, 0.93, 1 },
		-- How much louder or quieter it gets each second. It swells so slowly before a storm that it reaches its
		-- loudest right when the siren ends.
		swell = 0.0065,
		rise = 0.08,
		fall = 0.06,
		-- What Roblox gets at the loudest, and how much of it is left indoors.
		volume = 0.55,
		indoors = 0.45,
		-- Slow and deep when weak, faster and higher when strong.
		pitch = { 0.55, 1 },
	},
}
