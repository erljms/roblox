--!strict
-- Every number for gathering, items and crafting (Phase 3). Lengths are in studs, times in seconds.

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
export type ItemRule = {
	label: string,
	-- "Carried" things take room, and are lost on death. Tools and gear do neither.
	group: "Carried" | "Tool" | "Gear",
	use: ("Eat" | "Heal" | "PlaceFire" | "LightTorch" | "Splash" | "Signal")?,
	-- Only one of these per bag. Items with the same word here count as the same thing.
	onlyOne: string?,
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

return Resources
