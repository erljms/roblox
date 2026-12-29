--!strict
-- Numbers for the merchant's lost dog. After a flood the small dog doesn't come back with the merchant, once per
-- match. Money decides what finding it pays.

return {
	-- The water at the shop has to be this deep, in studs, to count as a flood.
	floodDepth = 1,
	-- It goes missing after one of this many first floods.
	floods = 3,

	-- Where it hides: gentle ground in the hills, where no flood comes.
	-- The furthest from the shop, in studs.
	farthest = 420,
	steepest = 14,
	-- From trees, rocks and plants.
	clearance = 5,
	-- From the place where the merchant lives in the hills, so it is really lost.
	fromTrailEnd = 70,

	-- The way it ran, on squares of this many studs.
	way = {
		square = 10,
		-- Steeper ground than this, in degrees, makes a longer way look better.
		gentle = 18,
		steepest = 48,
		-- The way stays this far from the middle of the camp, and from the merchant's place in the hills.
		aroundCamp = 26,
		-- And this far from water.
		fromWater = 8,
		-- How much it wanders. 0 is the shortest way.
		wander = 0.9,
		longest = 700,
	},

	prints = {
		-- Between two paws, and from the middle of the way to each side.
		step = 2,
		side = 0.5,
		-- They stop this far from the dog. From there its barking leads the way.
		endBefore = 45,
		seenFrom = 60,
	},

	find = {
		distance = 10,
		-- A player still moves while the message travels.
		slack = 6,
		holdSeconds = 1,
	},

	-- Happy for a moment, then it runs home.
	joySeconds = 2.6,
	homeSpeed = 15,

	-- Roblox's free library has no single dog bark, so these are short barks of a coyote, played faster to sound
	-- like a small dog.
	bark = {
		ids = { 9113955372, 9113956178, 9113956187 },
		speed = { 1.2, 1.35 },
		volume = 0.9,
		-- Heard from this far, and loudest within `near`.
		reach = 240,
		near = 25,
	},
}
