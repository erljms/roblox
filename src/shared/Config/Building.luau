--!strict
-- Every number for building (Phase 4). Lengths are in studs, times in seconds.

local Resources = require("./Resources")

export type MaterialRule = {
	health: number,
	-- What one repair hit costs.
	repair: { [string]: number },
	-- What it takes to turn a piece into `next`.
	upgrade: { next: string, cost: { [string]: number } }?,
	weakWhenWet: boolean,
	-- Whether a steel brace fits on it.
	canBrace: boolean?,
	-- What players see.
	label: string,
}

local Building = {
	-- The grid
	square = 8,
	storey = 10,
	floorThickness = 1,
	wallHeight = 9,
	wallThickness = 0.8,
	postWidth = 1.4,
	roofRise = 4,
	maxStoreys = 3,
	-- Squares away from the first piece, in each direction.
	maxSquares = 20,

	-- How high the first floor can be above the ground. The highest clears the deepest flood, which is 14
	-- studs over low ground. 0 puts it on the ground, where the flood just covers the roof.
	lifts = { 0, 4, 8, 12, 16 },
	turnStep = 15,

	-- Placing
	piecesPerPlayer = 150,
	reach = 24,
	-- Allowed on top of `reach`, because the server sees a moving player a moment late.
	reachSlack = 5,
	gapToOthers = 12,
	-- Limits building on steep ground.
	longestPost = 18,
	shortestPost = 0.5,
	-- Air allowed between the ground and the middle of a floor that lies on it.
	floorGap = 2,

	-- What a new piece is made of, and what it costs.
	pieces = {
		Post = { label = "Post", material = "Kahoy", cost = { Kahoy = 4 } },
		Floor = { label = "Floor", material = "Kahoy", cost = { Kahoy = 8 } },
		Wall = { label = "Wall", material = "Kahoy", cost = { Kahoy = 8 } },
		Window = { label = "Window", material = "Kahoy", cost = { Kahoy = 8 } },
		Door = { label = "Door", material = "Kahoy", cost = { Kahoy = 10 } },
		Stairs = { label = "Stairs", material = "Kahoy", cost = { Kahoy = 8 } },
		Roof = { label = "Roof", material = "Kogon", cost = { Kogon = 10, Kahoy = 2 } },
		Baul = { label = "Baul", material = "Baul", cost = { Kahoy = 15 } },
	} :: { [string]: { label: string, material: string, cost: { [string]: number } } },
	-- The order of the buttons.
	kinds = { "Post", "Floor", "Wall", "Window", "Door", "Stairs", "Roof", "Baul" },

	materials = {
		Kahoy = {
			label = "Kahoy",
			health = 100,
			repair = { Kahoy = 1 },
			upgrade = { next = "KahoyPako", cost = { Pako = 4 } },
			weakWhenWet = true,
		},
		KahoyPako = {
			label = "Kahoy with pako",
			health = 200,
			repair = { Kahoy = 1 },
			upgrade = { next = "Bato", cost = { Bato = 12, Pako = 2 } },
			weakWhenWet = true,
			canBrace = true,
		},
		Bato = {
			label = "Bato",
			health = 400,
			repair = { Bato = 2 },
			weakWhenWet = false,
			canBrace = true,
		},
		Kogon = {
			label = "Kogon",
			health = 40,
			repair = { Kogon = 1 },
			upgrade = { next = "Yero", cost = { Yero = 2, Pako = 2 } },
			weakWhenWet = true,
		},
		Yero = {
			label = "Yero",
			health = 150,
			repair = { Pako = 1 },
			weakWhenWet = false,
			canBrace = true,
		},
		Baul = { label = "Baul", health = 300, repair = { Kahoy = 1 }, weakWhenWet = false },
	} :: { [string]: MaterialRule },

	-- Steel straps that make the wind hurt a piece less. How much less is in Config/Typhoon.
	brace = { cost = { Brace = 1 } :: { [string]: number } },

	-- How much of its health a wet piece still has.
	wetHealth = 0.75,

	-- The martilyo
	hammer = "Martilyo",
	-- Share of full health that one hit gives back.
	repairShare = 0.2,
	repairSeconds = 1,
	-- Share of the cost that taking down gives back.
	refundShare = 0.5,

	-- The baul. Tools aren't on the list, because they can't leave the bag.
	baulLimit = 400,
	baulItems = {
		"Kahoy",
		"Bato",
		"Iron",
		"Kogon",
		"Pako",
		"Yero",
		"Brace",
		"Strawberry",
		"Kamote",
		"Fish",
		"CookedKamote",
		"CookedFish",
		"Sulo",
		"Siga",
	} :: { string },

	-- Falling
	updateSeconds = 0.1,
	-- Work per update. Houses that don't fit wait for the next one.
	updateBudget = 0.004,
	fallSeconds = 3,
	-- More than this many falling at once would slow down phones, so the rest vanish.
	maxFalling = 60,

	-- Doors and bauls
	promptDistance = 9,

	-- Requests one player may send in `requestSeconds`.
	requestLimit = 12,
	requestSeconds = 1,
}

-- Every kind of fish can be stored too. `fish` comes with the kinds of fish. Until those are in, this adds nothing.
local afterFish = assert(table.find(Building.baulItems, "Fish"))
for _, item in Resources.itemOrder do
	if (Resources.items[item] :: any).fish then
		afterFish += 1
		table.insert(Building.baulItems, afterFish, item)
	end
end

return Building
