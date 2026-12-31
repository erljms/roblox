--!strict
-- Every number for gathering, items and crafting (Phase 3). Lengths are in studs, times in seconds.

local Fish = require("./Fish")

export type ToolKind = "Axe" | "Pickaxe"
export type SpotRule = {
	-- How many pieces a spot of average size holds. Bigger ones hold more.
	amount: number,
	-- Smallest and largest, compared to the model.
	sizes: { number },
	growSeconds: number,
	-- The share of the island's spots that even the smallest match gets.
	minimumShare: number,
	reach: number,
	-- Seconds for one piece by hand. Nil when it needs a tool.
	handSeconds: number?,
	-- The tools that work, best first.
	tools: { { item: string, seconds: number } }?,
	-- What to say to someone without the right tool.
	needs: string?,
	-- The Minero gets more of these.
	isMined: boolean?,
}
-- How a character moves when it takes a piece. All angles are in degrees.
export type SwingStyle = {
	-- The direction of each swing, one after the other: 0 is sideways from the right, 90 is straight down
	-- from above, and more than 90 comes from the left.
	angles: { number },
	-- How far the arm and the upper body turn along that direction, before and at the hit.
	raised: { arm: number, body: number },
	hit: { arm: number, body: number },
	-- How far the arm hangs down in a sideways swing.
	drop: number,
}
-- How a small part falls after it was shaken off.
export type Fall = {
	size: { number },
	-- Studs per second at the start, and how much faster it gets every second.
	speed: number,
	gravity: number,
	-- How far it swings to the sides on its way.
	flutter: number,
	-- When it goes away, counted from when it comes off.
	seconds: number,
}
export type ItemRule = {
	label: string,
	-- "Carried" things take room, and are lost on death. Tools and gear do neither.
	group: "Carried" | "Tool" | "Gear",
	use: ("Eat" | "Heal" | "PlaceFire" | "LightTorch" | "Splash" | "Signal")?,
	-- Only one of these per bag. Items with the same word here count as the same thing.
	onlyOne: string?,
	-- Recipes that need this other item take this one too, and eating it does the same.
	countsAs: string?,
	-- Which price group a fish is in. Nil for everything that isn't one.
	fish: Fish.Tier?,
}
export type Recipe = {
	id: string,
	item: string,
	amount: number,
	cost: { [string]: number },
	needsFire: boolean?,
}

local Resources = {
	bagLimit = 100,
	-- What the test button "Big bag" gives, to build whole houses while testing.
	testBagLimit = 5000,
	startingItem = "PalakolBasic",

	-- Allowed on top of every reach, because the server sees a moving player a moment late.
	reachSlack = 4,

	-- A full match, which uses every spot on the island.
	fullMatch = 40,

	spots = {
		Kahoy = {
			amount = 10,
			sizes = { 0.7, 1.5 },
			growSeconds = 180,
			-- High, so the forest looks full in a small match too.
			minimumShare = 0.6,
			reach = 9,
			tools = {
				{ item = "PalakolIron", seconds = 0.5 },
				{ item = "PalakolBato", seconds = 0.7 },
				{ item = "PalakolBasic", seconds = 1 },
			},
			needs = "You need a palakol",
		},
		Bato = {
			amount = 8,
			sizes = { 0.7, 1.3 },
			growSeconds = 240,
			minimumShare = 0.25,
			reach = 9,
			-- An axe works slowly, because the first pickaxe is made of bato.
			tools = {
				{ item = "PikoIron", seconds = 0.6 },
				{ item = "PikoBato", seconds = 1 },
				{ item = "PalakolIron", seconds = 2.5 },
				{ item = "PalakolBato", seconds = 2.5 },
				{ item = "PalakolBasic", seconds = 2.5 },
			},
			needs = "You need a piko",
			isMined = true,
		},
		Iron = {
			amount = 10,
			sizes = { 0.7, 1.3 },
			growSeconds = 360,
			minimumShare = 0.1,
			reach = 9,
			tools = {
				{ item = "PikoIron", seconds = 1.2 },
				{ item = "PikoBato", seconds = 2 },
			},
			needs = "You need a piko",
			isMined = true,
		},
		Kogon = {
			amount = 5,
			sizes = { 0.6, 1.4 },
			growSeconds = 120,
			minimumShare = 0.25,
			reach = 8,
			handSeconds = 0.6,
		},
		Strawberry = {
			amount = 3,
			sizes = { 0.6, 1.4 },
			growSeconds = 180,
			minimumShare = 0.25,
			reach = 8,
			handSeconds = 1,
		},
		Kamote = {
			amount = 2,
			sizes = { 0.6, 1.4 },
			growSeconds = 180,
			minimumShare = 0.25,
			reach = 8,
			handSeconds = 1,
		},
		Fish = {
			amount = 2,
			sizes = { 0.6, 1.4 },
			growSeconds = 180,
			-- High, because the coast is long, and one player has to find some too.
			minimumShare = 0.6,
			reach = 12,
			handSeconds = 3,
		},
	} :: { [string]: SpotRule },

	swing = {
		-- From the start of a swing until the tool is raised, until it hits, and until the arm rests again.
		raiseSeconds = 0.16,
		hitSeconds = 0.25,
		stuckSeconds = 0.33,
		restSeconds = 0.65,
		-- Players further away than this don't see it.
		seenFrom = 150,
		styles = {
			Chop = {
				angles = { 0, 12, -8 },
				raised = { arm = -90, body = -40 },
				hit = { arm = -45, body = 45 },
				drop = 32,
			},
			Mine = {
				angles = { 90, 50, 115, 70, 100, 45 },
				raised = { arm = -135, body = -12 },
				hit = { arm = -28, body = 24 },
				drop = 8,
			},
			Pick = {
				angles = { 90, 62, 118 },
				raised = { arm = -110, body = 5 },
				hit = { arm = -60, body = 40 },
				drop = 0,
			},
		} :: { [string]: SwingStyle },
		-- The ring that shows when the next hit is ready. Its size is in pixels, and the heights are in studs.
		-- Trees are hit at most `highestHit` above the ground, where their notch is.
		ring = { size = 72, dots = 12, flashSeconds = 0.25, highestHit = 2.6, above = 2.4 },
		-- The little pieces that fly off with each hit, only on the screens of players.
		chips = { amount = 6, phoneAmount = 3, size = 0.35, speed = 13, seconds = 0.9 },
		-- What is hit shakes, and small parts of it fall off. Fish are missing, because they swim.
		shake = {
			seconds = 0.45,
			swings = 2.5,
			-- How far each kind leans at the most. Low plants need more to show it.
			degrees = {
				Kahoy = 2.5,
				Bato = 5,
				Iron = 5,
				Kogon = 14,
				Strawberry = 14,
				Kamote = 14,
				Carnation = 12,
			} :: { [string]: number },
			-- Per hit, and all together. Low graphics shows fewer.
			amount = 6,
			phoneAmount = 3,
			most = 60,
			sheds = {
				Kahoy = "Leaf",
				Bato = "Stone",
				Iron = "Stone",
				Kogon = "Leaf",
				Strawberry = "Leaf",
				Kamote = "Leaf",
				Carnation = "Leaf",
			} :: { [string]: string },
			falls = {
				Leaf = {
					size = { 0.5, 0.06, 0.32 },
					speed = 4,
					gravity = 5,
					flutter = 0.8,
					seconds = 2.4,
				},
				Stone = {
					size = { 0.32, 0.26, 0.3 },
					speed = 1,
					gravity = 70,
					flutter = 0,
					seconds = 1.2,
				},
			} :: { [string]: Fall },
		},
	},

	-- Picking the carnation. Where it grows, and how rarely, is in Scenery.luau.
	carnation = {
		item = "Carnation",
		reach = 9,
		holdSeconds = 1,
		-- The one burst when it is picked. Sizes are in studs.
		sparkles = 16,
		sparkleSize = 0.7,
		sparkleSpeed = 7,
		sparkleSeconds = 1,
	},

	-- How the server puts spots in the world: a little work, many times a second.
	growing = {
		updateSeconds = 0.1,
		updateBudget = 0.004,
		-- How long to wait when a spot and all its spares have something on them.
		retrySeconds = 30,
		-- Other places to try right away when a house or player is in the way.
		triesElsewhere = 5,
		-- What the test button "Fast growing" sets every wait to.
		testSeconds = 5,
	},

	-- Filling the balde. The river is about 20 studs from its middle to the edge of the water.
	river = {
		reach = 27,
		height = 14,
		seconds = 1.5,
	},

	fire = {
		seconds = 240,
		perPlayer = 2,
		-- How close to stand for melting and cooking. Phase 6 warms players from as far.
		reach = 12,
		placeDistance = 5,
		-- Between two sigas.
		gap = 4,
	},
	torchSeconds = 240,

	-- Phase 6 keeps this attribute on each player. Above it food would be wasted.
	eatBelowHunger = 95,

	items = {
		Kahoy = { label = "Kahoy", group = "Carried" },
		Bato = { label = "Bato", group = "Carried" },
		Iron = { label = "Iron", group = "Carried" },
		Kogon = { label = "Kogon", group = "Carried" },
		Pako = { label = "Pako", group = "Carried" },
		Yero = { label = "Yero", group = "Carried" },
		Brace = { label = "Bakal na brace", group = "Carried" },
		Strawberry = { label = "Strawberry", group = "Carried", use = "Eat" },
		Kamote = { label = "Kamote", group = "Carried", use = "Eat" },
		-- Any fish. What players catch are the kinds in Config/Fish, which are added below.
		Fish = { label = "Isda", group = "Carried", use = "Eat" },
		CookedKamote = { label = "Nilagang kamote", group = "Carried", use = "Eat" },
		CookedFish = { label = "Inihaw na isda", group = "Carried", use = "Eat" },
		Sulo = { label = "Sulo", group = "Carried", use = "LightTorch" },
		Siga = { label = "Siga", group = "Carried", use = "PlaceFire" },
		PalakolBasic = { label = "Palakol", group = "Tool", onlyOne = "PalakolBasic" },
		PalakolBato = { label = "Stone palakol", group = "Tool", onlyOne = "PalakolBato" },
		PalakolIron = { label = "Iron palakol", group = "Tool", onlyOne = "PalakolIron" },
		PikoBato = { label = "Stone piko", group = "Tool", onlyOne = "PikoBato" },
		PikoIron = { label = "Iron piko", group = "Tool", onlyOne = "PikoIron" },
		Martilyo = { label = "Martilyo", group = "Tool", onlyOne = "Martilyo" },
		Balde = { label = "Balde", group = "Tool", onlyOne = "Balde" },
		BaldeTubig = {
			label = "Balde with water",
			group = "Tool",
			onlyOne = "Balde",
			use = "Splash",
		},
		-- Sold by Phase 7.
		Radyo = { label = "Radyo", group = "Gear", onlyOne = "Radyo", use = "Signal" },
		Flashlight = {
			label = "Flashlight",
			group = "Gear",
			onlyOne = "Flashlight",
			use = "Signal",
		},
		Medkit = { label = "Medkit", group = "Gear", use = "Heal" },
		Kapote = { label = "Kapote", group = "Gear", onlyOne = "Kapote" },
		Salbabida = { label = "Salbabida", group = "Gear", onlyOne = "Salbabida" },
		-- Only to keep. Gear, so nobody can throw the rarest thing on the island away by mistake.
		Carnation = { label = "Rare carnation", group = "Gear", onlyOne = "Carnation" },
	} :: { [string]: ItemRule },
	-- The order in the bag.
	itemOrder = {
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
		"BaldeTubig",
		"Medkit",
		"Radyo",
		"Flashlight",
		"Kapote",
		"Salbabida",
		"Carnation",
		"PalakolBasic",
		"PalakolBato",
		"PalakolIron",
		"PikoBato",
		"PikoIron",
		"Martilyo",
		"Balde",
	},

	-- In the order of the crafting list.
	recipes = {
		{ id = "Martilyo", item = "Martilyo", amount = 1, cost = { Kahoy = 10 } },
		{ id = "PikoBato", item = "PikoBato", amount = 1, cost = { Kahoy = 10, Bato = 10 } },
		{ id = "PalakolBato", item = "PalakolBato", amount = 1, cost = { Kahoy = 10, Bato = 10 } },
		{ id = "Balde", item = "Balde", amount = 1, cost = { Kahoy = 10 } },
		{ id = "Siga", item = "Siga", amount = 1, cost = { Kahoy = 10 } },
		{ id = "Sulo", item = "Sulo", amount = 1, cost = { Kahoy = 3, Kogon = 2 } },
		{
			id = "Pako",
			item = "Pako",
			amount = 5,
			cost = { Iron = 1, Kahoy = 1 },
			needsFire = true,
		},
		{
			id = "Yero",
			item = "Yero",
			amount = 1,
			cost = { Iron = 2, Kahoy = 1 },
			needsFire = true,
		},
		{ id = "Brace", item = "Brace", amount = 1, cost = { Iron = 2 }, needsFire = true },
		{
			id = "PikoIron",
			item = "PikoIron",
			amount = 1,
			cost = { Kahoy = 10, Iron = 10 },
			needsFire = true,
		},
		{
			id = "PalakolIron",
			item = "PalakolIron",
			amount = 1,
			cost = { Kahoy = 10, Iron = 10 },
			needsFire = true,
		},
		{
			id = "CookedKamote",
			item = "CookedKamote",
			amount = 1,
			cost = { Kamote = 1 },
			needsFire = true,
		},
		{
			id = "CookedFish",
			item = "CookedFish",
			amount = 1,
			cost = { Fish = 1 },
			needsFire = true,
		},
	} :: { Recipe },
	mostAtOnce = 10,

	-- A tool goes away this long after the last swing.
	toolSeconds = 2,

	-- Requests one player may send in `requestSeconds`.
	requestLimit = 12,
	requestSeconds = 1,
}

local afterFish = assert(table.find(Resources.itemOrder, "Fish"))
for index, kind in Fish.kinds do
	local isFood = kind.tier ~= "Golden"
	Resources.items[kind.id] = {
		label = kind.label,
		group = "Carried",
		use = if isFood then "Eat" else nil,
		countsAs = if isFood then "Fish" else nil,
		fish = kind.tier,
	}
	table.insert(Resources.itemOrder, afterFish + index, kind.id)
end

return Resources
