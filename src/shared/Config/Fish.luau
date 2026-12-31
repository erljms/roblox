--!strict
-- Every fish and shellfish that players can catch (Phase 3). Each is an item of its own, so the merchant can pay
-- more for some and ask for others. How they look and where they live is in Island/SeaCreatures.

-- The prices for these are in the money config (Phase 7).
export type Tier = "Common" | "Medium" | "Big" | "Golden"
export type Kind = { id: string, label: string, tier: Tier }

return {
	-- In the order of the bag. Cooking uses the first ones first, so it never takes a tuna by mistake.
	kinds = {
		{ id = "Tilapia", label = "Tilapia", tier = "Common" },
		{ id = "Ayungin", label = "Ayungin", tier = "Common" },
		{ id = "Biya", label = "Biya", tier = "Common" },
		{ id = "Martiniko", label = "Martiniko", tier = "Common" },
		{ id = "Bangus", label = "Bangus", tier = "Common" },
		{ id = "Clownfish", label = "Clownfish", tier = "Common" },
		{ id = "Halaan", label = "Halaan", tier = "Common" },
		{ id = "Tahong", label = "Tahong", tier = "Common" },
		{ id = "Dalag", label = "Dalag", tier = "Medium" },
		{ id = "Hito", label = "Hito", tier = "Medium" },
		{ id = "Igat", label = "Igat", tier = "Medium" },
		{ id = "Ulang", label = "Ulang", tier = "Medium" },
		{ id = "LapuLapu", label = "Lapu-lapu", tier = "Medium" },
		{ id = "MayaMaya", label = "Maya-maya", tier = "Medium" },
		{ id = "Loro", label = "Loro", tier = "Medium" },
		{ id = "Alimasag", label = "Alimasag", tier = "Medium" },
		{ id = "Banagan", label = "Banagan", tier = "Medium" },
		{ id = "Tuna", label = "Tuna", tier = "Big" },
		-- Only to sell. It can't be eaten or cooked, so nobody loses it that way.
		{ id = "GoldenTilapia", label = "Golden tilapia", tier = "Golden" },
	} :: { Kind },

	golden = {
		look = "GoldenTilapia",
		-- Swims where one of these would have been.
		insteadOf = "Tilapia",
		-- For each new tilapia. A match has 3 to 5 places for them, and they come back every 3 minutes.
		chance = 0.02,
		-- While the test button "Fast growing" is on.
		testChance = 0.5,
	},
}
