--!strict
-- What a flood leaves on the beach: how many crates, what is in them, and if there is a treasure.

local Config = require("../Config/Beach")
local Typhoon = require("../Config/Typhoon")

export type Pile = { item: string, amount: number }

local Loot = {}

local rule = Config.crates

-- Only floods that came up to people's chests.
function Loot.isBigFlood(signal: number, rain: Typhoon.RainLength): boolean
	return Typhoon.flood.depths[rain][signal] >= rule.floodDepth
end

function Loot.crateCount(players: number): number
	return math.clamp(math.ceil(players / rule.playersPerCrate), rule.least, rule.most)
end

function Loot.fishCount(players: number): number
	local fish = Config.fish
	return math.clamp(players * fish.perPlayer, fish.least, fish.most)
end

-- `random` returns a number from 0 up to 1, never 1 itself.
function Loot.crate(signal: number, random: () -> number): { Pile }
	local choices: { Config.Loot } = {}
	for _, loot in rule.loot do
		if signal >= loot.fromSignal then
			table.insert(choices, loot)
		end
	end
	local piles: { Pile } = {}
	for _ = 1, rule.things[signal] do
		-- Taken out, so nothing is in a crate twice.
		local loot = table.remove(choices, math.floor(random() * #choices) + 1) :: Config.Loot
		local amount = loot.amount[1] + math.floor(random() * (loot.amount[2] - loot.amount[1] + 1))
		if loot.grows then
			amount = math.round(amount * rule.more[signal])
		end
		table.insert(piles, { item = loot.item, amount = amount })
	end
	return piles
end

-- `roll` is from 0 to 1.
function Loot.hasTreasure(signal: number, roll: number): boolean
	return Config.money.isOn and roll < Config.money.treasureChance[signal]
end

function Loot.crateMoney(signal: number): number
	return if Config.money.isOn then Config.money.inCrate[signal] else 0
end

return Loot
