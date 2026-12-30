--!strict
-- Every number for money, the merchant's store, the radio and saving (Phase 7). Times are in seconds, lengths in studs.

export type Good = {
	-- What a client asks for. The only thing it sends.
	id: string,
	-- An id from Config/Resources.
	item: string,
	amount: number,
	price: number,
	-- What it is good for, in a few words.
	text: string,
}

-- Something that pays once per player, ever. The money goes straight to what they have saved.
export type Achievement = { id: string, item: string, pays: number, text: string }

local Money = {
	-- For living through a typhoon of signal 1 to 5.
	payouts = { 100, 200, 350, 500, 1000 },
	-- A long rain pays this share on top.
	longRainExtra = 0.5,
	-- For being alive at the end. It goes to the lobby with what is left.
	winBonus = 2000,

	-- In the order of the store.
	goods = {
		{
			id = "Radyo",
			item = "Radyo",
			amount = 1,
			price = 150,
			text = "Tells you which typhoon is coming",
		},
		{
			id = "Brace",
			item = "Brace",
			amount = 4,
			price = 100,
			text = "Each makes one piece stronger",
		},
		{
			id = "Flashlight",
			item = "Flashlight",
			amount = 1,
			price = 50,
			text = "Light with free hands. Use it in the bag",
		},
		{
			id = "Medkit",
			item = "Medkit",
			amount = 1,
			price = 100,
			text = "Heals whoever near you is hurt most",
		},
		{
			id = "Kapote",
			item = "Kapote",
			amount = 1,
			price = 150,
			text = "Rain makes you cold more slowly",
		},
		{
			id = "Salbabida",
			item = "Salbabida",
			amount = 1,
			price = 200,
			text = "Floods carry you half as fast",
		},
	} :: { Good },

	store = {
		-- The prompt is this high above the ground of the shop spot.
		promptHeight = 4,
		promptDistance = 12,
		-- The store closes further away than this.
		reach = 16,
		-- Allowed on top, because the server sees a moving player a moment late.
		reachSlack = 4,
		-- How often the server looks if the merchant is there.
		updateSeconds = 0.5,
	},

	radio = {
		item = "Radyo",
		-- How long before a typhoon or drought it tells something.
		formingBefore = 300,
		forecastBefore = 180,
		droughtBefore = 180,
		updateSeconds = 1,
		-- The start of a typhoon may move this much before the screens hear about it. Only test buttons move it.
		startSlack = 3,
	},

	-- It makes nights easier, but the sun and a siga are still brighter.
	flashlight = { item = "Flashlight", range = 60, angle = 70, brightness = 3 },
	-- Works while it is in the bag. Rain takes this share of the warmth it normally takes.
	kapote = { item = "Kapote", rainWarmth = 0.75 },
	-- Works while it is in the bag. The flood carries its owner at this share of the normal speed.
	salbabida = { item = "Salbabida", carryShare = 0.5 },

	-- What the merchant pays for fish. Which kind is in which group is in the fish config.
	fish = {
		prices = { Common = 5, Medium = 15, Big = 40, Golden = 200 } :: { [string]: number },
		-- A fish without a kind.
		plain = { Fish = "Common" } :: { [string]: string },
		-- The most each player gets for fish from the end of one typhoon to the end of the next. Without a limit,
		-- fishing would pay more than living through a typhoon.
		limit = 100,
		-- Outside that limit, but only one per player per match.
		golden = "Golden",
	},
	-- What the merchant asks for on each visit. It pays this share more, and doesn't count for the limit.
	wanted = {
		extra = 0.5,
		-- The fewest and the most of it, for the groups he asks for.
		amounts = { Common = { 4, 6 }, Medium = { 2, 3 } } :: { [string]: { number } },
	},

	-- For helping others: repairing a part of another team's house, and helping someone up.
	helping = {
		repair = 20,
		rescue = 150,
		-- For both together, from the end of one typhoon to the end of the next. Otherwise friends could knock
		-- themselves down to be paid.
		limit = 200,
	},
	-- For finding the merchant's lost dog. The discount lasts this many days.
	dog = { pays = 200, discount = 0.2, days = 1 },

	achievements = {
		{
			id = "Carnation",
			item = "Carnation",
			pays = 2000,
			text = "You found the rare carnation",
		},
	} :: { Achievement },
	-- How often the server looks who has one.
	achievementSeconds = 2,

	saving = {
		-- How often the lobby looks again, because a match can pay while its player is already there.
		reloadSeconds = 30,
		-- A match starts without someone's class when their record takes longer than this to load.
		loadingSeconds = 6,
		tries = 3,
		retrySeconds = 1,
		-- When all of those failed, it starts again after this long.
		againSeconds = 5,
		-- A closing server waits at most this long for saves. Roblox stops it after 30.
		closingSeconds = 25,
	},

	-- What the test buttons give, in a match and in the lobby.
	testMoney = 500,
	testSavedMoney = 5000,

	-- Requests one player may send in `requestSeconds`.
	requestLimit = 5,
	requestSeconds = 1,
}

return Money
