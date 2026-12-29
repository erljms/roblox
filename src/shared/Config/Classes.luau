--!strict
-- The 7 classes: what they cost and what they are better at (Phase 7). The first one is free, and everyone has it.
-- A bonus is a multiplier. Below 1 is better where less is better, such as cost, time, cold and wind.

local Contracts = require("../Contracts")

export type Class = {
	id: string,
	name: string,
	-- In saved money.
	price: number,
	-- The game pass that also gives this class. 0 means not made yet, and then there is no Robux button. The price in
	-- Robux is set on the pass itself, on the Creator Dashboard.
	passId: number,
	text: string,
	bonuses: { [Contracts.BonusId]: number },
}

local Classes: { Class } = {
	{
		id = "Survivor",
		name = "Survivor",
		price = 0,
		passId = 0,
		text = "Balanced, with no bonus",
		bonuses = {},
	},
	{
		id = "Medic",
		name = "Medic",
		price = 3000,
		-- Proposed: 79 Robux.
		passId = 0,
		text = "Heals others 20% more",
		bonuses = { HealAmount = 1.2 },
	},
	{
		id = "WeatherWatcher",
		name = "Weather Watcher",
		price = 3000,
		-- Proposed: 79 Robux.
		passId = 0,
		text = "The radio tells its news 20% earlier",
		bonuses = { ForecastLead = 1.2 },
	},
	{
		id = "Mangingisda",
		name = "Mangingisda",
		price = 4000,
		-- Proposed: 99 Robux.
		passId = 0,
		text = "Swims faster, holds breath longer and stays warmer in water",
		bonuses = { SwimSpeed = 1.2, Breath = 1.2, WaterWarmth = 0.8 },
	},
	{
		id = "Minero",
		name = "Minero",
		price = 4500,
		-- Proposed: 119 Robux.
		passId = 0,
		text = "Gets 20% more bato and iron",
		bonuses = { MiningYield = 1.2 },
	},
	{
		id = "Mountaineer",
		name = "Mountaineer",
		price = 5000,
		-- Proposed: 129 Robux.
		passId = 0,
		text = "Faster uphill, and feels the wind less",
		bonuses = { ClimbSpeed = 1.2, WindResist = 0.8 },
	},
	{
		id = "Karpintero",
		name = "Karpintero",
		price = 6000,
		-- Proposed: 149 Robux.
		passId = 0,
		text = "Builds with fewer materials and repairs faster",
		-- Amounts are whole numbers, so 0.8 would save a quarter on most pieces.
		bonuses = { BuildCost = 0.85, RepairSpeed = 0.8 },
	},
}

return Classes
