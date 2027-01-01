-- Tests for src/shared/Resources: the bag, crafting, gathering and growing back.

local Bag = require("../src/shared/Resources/Bag")
local Building = require("../src/shared/Config/Building")
local Config = require("../src/shared/Config/Resources")
local Crafting = require("../src/shared/Resources/Crafting")
local Fish = require("../src/shared/Config/Fish")
local Gathering = require("../src/shared/Resources/Gathering")
local IslandConfig = require("../src/shared/Config/Island")
local Plants = require("../src/shared/Island/Plants")
local PropShapes = require("../src/shared/Resources/PropShapes")
local RegrowQueue = require("../src/shared/Resources/RegrowQueue")
local ResourceSpots = require("../src/shared/Island/ResourceSpots")
local SeaCreatures = require("../src/shared/Island/SeaCreatures")
local SeaFloor = require("../src/shared/Island/SeaFloor")
local Shape = require("../src/shared/Island/Shape")
local Shipwreck = require("../src/shared/Island/Shipwreck")
local SpotShare = require("../src/shared/Resources/SpotShare")
local TreePlants = require("../src/shared/Island/TreePlants")

local function bagWith(items: { [string]: number }): Bag.Bag
	local bag = Bag.new(Config.bagLimit)
	for item, amount in items do
		assert(bag:put(item, amount) == amount, `{amount} {item} don't fit`)
	end
	return bag
end

local function recipe(id: string): Config.Recipe
	return assert(Crafting.find(id), `no recipe {id}`)
end

local function counter(items: { [string]: number }): (string) -> number
	return function(item)
		return items[item] or 0
	end
end

return {
	["the bag takes only what fits"] = function()
		local bag = bagWith({ Kahoy = 90 })
		assert(bag:put("Bato", 25) == 10 and bag:count("Bato") == 10)
		assert(bag:space() == 0 and bag:put("Kahoy", 1) == 0)
	end,

	["the bag gives all of it or nothing"] = function()
		local bag = bagWith({ Kahoy = 5 })
		assert(not bag:take("Kahoy", 6) and bag:count("Kahoy") == 5)
		assert(bag:take("Kahoy", 5) and bag:count("Kahoy") == 0)
	end,

	["tools fit in a full bag, but only one of each"] = function()
		local bag = bagWith({ Kahoy = 100 })
		assert(bag:put("Martilyo", 1) == 1 and bag:put("Martilyo", 1) == 0)
		assert(bag:put("PikoBato", 5) == 1)
		assert(bag:put("Medkit", 3) == 3, "medkits stack")
	end,

	["a full and an empty balde are the same balde"] = function()
		local bag = bagWith({ BaldeTubig = 1 })
		assert(bag:put("Balde", 1) == 0)
	end,

	["dying keeps tools and gear, and nothing else"] = function()
		local bag = bagWith({ Kahoy = 5, Fish = 2, Siga = 1, Pako = 5, Martilyo = 1, Medkit = 2 })
		bag:clearCarried()
		local left = bag:contents()
		assert(left.Martilyo == 1 and left.Medkit == 2 and bag:space() == Config.bagLimit)
		assert(left.Kahoy == nil and left.Fish == nil and left.Siga == nil and left.Pako == nil)
	end,

	["unknown items and strange amounts are errors"] = function()
		local bag = Bag.new(100)
		assert(not pcall(bag.put, bag, "Diamond", 1))
		for _, amount in { -1, 0.5, 0 / 0, math.huge } do
			assert(not pcall(bag.put, bag, "Kahoy", amount), `put {amount}`)
			assert(not pcall(bag.take, bag, "Kahoy", amount), `took {amount}`)
		end
		assert(bag:put("Kahoy", 0) == 0)
	end,

	["changing the contents list changes nothing inside"] = function()
		local bag = bagWith({ Kahoy = 5 })
		bag:contents().Kahoy = 99
		assert(bag:count("Kahoy") == 5)
	end,

	["every item is in the bag's order once, and recipes use real items"] = function()
		local seen: { [string]: boolean } = {}
		for _, item in Config.itemOrder do
			assert(Config.items[item] and not seen[item], item)
			seen[item] = true
		end
		for item in Config.items do
			assert(seen[item], `{item} is missing from the order`)
		end
		for _, made in Config.recipes do
			assert(Config.items[made.item], made.id)
			for item in made.cost do
				assert(Config.items[item], `{made.id} needs {item}`)
			end
		end
	end,

	["building uses the same items"] = function()
		local inBaul: { [string]: boolean } = {}
		for _, item in Building.baulItems do
			assert(Config.items[item] and Bag.takesRoom(item), `{item} can't go in a baul`)
			inBaul[item] = true
		end
		for item in Config.items do
			-- The kinds of fish still have to be added to the baul's list, which is Phase 4's.
			local isKind = Config.items[item].fish ~= nil
			assert(inBaul[item] or isKind or not Bag.takesRoom(item), `a baul refuses {item}`)
		end
		assert(Config.items[Building.hammer])
		for kind, piece in Building.pieces do
			for item in piece.cost do
				assert(Config.items[item], `{kind} needs {item}`)
			end
		end
		for item in Building.brace.cost do
			assert(Config.items[item], `a brace needs {item}`)
		end
	end,

	["every tool can be made from the basic axe on"] = function()
		local have: { [string]: number } = { [Config.startingItem] = 1 }
		local count = counter(have)
		for _ = 1, 5 do
			for kind in Config.spots do
				if Gathering.swingFor(kind, count) then
					have[kind] = 1000
				end
			end
			for _, made in Config.recipes do
				if Crafting.problem(made, 1, count, 1000, true) == nil then
					have[made.item] = (have[made.item] or 0) + made.amount
				end
			end
		end
		for item, rule in Config.items do
			assert(
				rule.group == "Gear" or rule.fish or item == "BaldeTubig" or have[item],
				`{item} can't be made`
			)
		end
	end,

	["the carnation is something to keep, and there is only one"] = function()
		local item = Config.carnation.item
		local bag = bagWith({ Kahoy = Config.bagLimit })
		assert(bag:put(item, 1) == 1, "a full bag refuses the rarest find")
		assert(bag:put(item, 1) == 0, "two of them")
		assert(not Bag.takesRoom(item), "it can be thrown away")
		for _, made in Config.recipes do
			assert(made.item ~= item and made.cost[item] == nil, made.id)
		end
	end,

	["every creature is an item with the same name, and nothing else is a fish"] = function()
		local tiers: { [string]: number } = {}
		for _, kind in Fish.kinds do
			local creature = assert(SeaCreatures.kinds[kind.id], kind.id)
			assert(
				creature.label == kind.label and Config.items[kind.id].label == kind.label,
				kind.id
			)
			assert(Config.items[kind.id].fish == kind.tier, kind.id)
			assert(Gathering.itemFor("Fish", kind.id) == kind.id)
			tiers[kind.tier] = (tiers[kind.tier] or 0) + 1
		end
		for kind in SeaCreatures.kinds do
			assert(Config.items[kind] and Config.items[kind].fish, `{kind} can't go in the bag`)
		end
		assert(tiers.Big == 1 and tiers.Golden == 1 and tiers.Common > 1 and tiers.Medium > 1)
		assert(Gathering.itemFor("Kahoy", "Pine") == "Kahoy")
	end,

	["the golden tilapia is rare and can only be sold"] = function()
		local golden = Fish.golden
		local rule = Config.items[golden.look]
		assert(rule.use == nil and rule.countsAs == nil and rule.fish == "Golden")
		assert(golden.chance > 0 and golden.chance <= 0.05 and SeaCreatures.kinds[golden.insteadOf])
		local bag = bagWith({ GoldenTilapia = 1 })
		assert(Crafting.make(bag, recipe("CookedFish"), 1, true) ~= nil, "someone cooked it")
		assert(bag:count("GoldenTilapia") == 1)
	end,

	["any fish can be cooked, and the cheapest go first"] = function()
		local bag = bagWith({ Tuna = 2, Tilapia = 1, Hito = 1, GoldenTilapia = 1 })
		assert(Crafting.make(bag, recipe("CookedFish"), 5, true) == "You need 5 Isda")
		assert(bag:count("Tuna") == 2 and bag:count("Tilapia") == 1, "failing took some")
		assert(Crafting.make(bag, recipe("CookedFish"), 3, true) == nil)
		assert(bag:count("CookedFish") == 3 and bag:count("Tuna") == 1)
		assert(bag:count("Tilapia") == 0 and bag:count("Hito") == 0)
		assert(bag:count("GoldenTilapia") == 1)
	end,

	["crafting takes the cost and gives the item"] = function()
		local bag = bagWith({ Iron = 3, Kahoy = 5 })
		assert(Crafting.make(bag, recipe("Pako"), 3, true) == nil)
		assert(bag:count("Pako") == 15 and bag:count("Iron") == 0 and bag:count("Kahoy") == 2)
	end,

	["crafting that fails takes nothing"] = function()
		local bag = bagWith({ Iron = 1, Kahoy = 10 })
		assert(Crafting.make(bag, recipe("Pako"), 2, true) == "You need 2 Kahoy, 2 Iron")
		assert(Crafting.make(bag, recipe("Pako"), 1, false) ~= nil, "melted without a fire")
		assert(Crafting.make(bag, recipe("PikoBato"), 1, true) ~= nil)
		assert(Crafting.make(bag, recipe("Martilyo"), 2, true) ~= nil, "two of one tool")
		assert(bag:count("Iron") == 1 and bag:count("Kahoy") == 10)
	end,

	["a full bag still has room for something smaller than its cost"] = function()
		local bag = bagWith({ Iron = 50, Kahoy = 50 })
		assert(Crafting.make(bag, recipe("Pako"), 1, true) == "Your bag is full")
		assert(Crafting.make(bag, recipe("Yero"), 10, true) == nil and bag:count("Yero") == 10)
		assert(Crafting.make(bag, recipe("Martilyo"), 1, false) == nil)
		assert(Crafting.make(bag, recipe("Martilyo"), 1, false) == "You already have this")
	end,

	["two iron make a brace, at a fire"] = function()
		local bag = bagWith({ Iron = 5 })
		assert(Crafting.make(bag, recipe("Brace"), 1, false) == "Stand next to a lit siga")
		assert(Crafting.make(bag, recipe("Brace"), 2, true) == nil)
		assert(bag:count("Brace") == 2 and bag:count("Iron") == 1)
		assert(Bag.takesRoom("Brace"), "braces weigh nothing")
	end,

	["the radyo is gear that stays, and there is only one"] = function()
		local bag = bagWith({ Radyo = 1, Brace = 3 })
		assert(bag:put("Radyo", 1) == 0, "two of them")
		bag:clearCarried()
		assert(bag:count("Radyo") == 1 and bag:count("Brace") == 0)
		assert(Config.items.Phone == nil and Config.items.Radyo.use == "Signal")
	end,

	["the best tool is used"] = function()
		local basic = assert(Gathering.swingFor("Kahoy", counter({ PalakolBasic = 1 })))
		assert(basic.tool == "PalakolBasic" and basic.seconds == 1)
		local both = counter({ PalakolBasic = 1, PalakolIron = 1, PikoBato = 1 })
		assert(assert(Gathering.swingFor("Kahoy", both)).tool == "PalakolIron")
		assert(assert(Gathering.swingFor("Bato", both)).tool == "PikoBato")
		assert(Gathering.swingFor("Iron", counter({ PalakolIron = 1 })) == nil)
		assert(assert(Gathering.swingFor("Kogon", counter({}))).tool == nil)
	end,

	["the mining bonus adds whole pieces and loses no fractions"] = function()
		local saved, total = 0, 0
		for _ = 1, 100 do
			local pieces
			pieces, saved = Gathering.withBonus(saved, 1.2)
			total += pieces
		end
		assert(total == 120, `{total} pieces`)
		assert(Gathering.withBonus(0, 1) == 1)
	end,

	["asking faster doesn't gather faster"] = function()
		local timer = Gathering.newTimer()
		local pieces = 0
		for step = 0, 1000 do
			if timer:swing(1, step * 0.01, 1) then
				pieces += 1
			end
		end
		assert(pieces <= 11, `{pieces} pieces in 10 seconds`)
		assert(timer:swing(2, 10, 1), "another player has to wait too")
	end,

	["uneven messages lose no pieces"] = function()
		local timer = Gathering.newTimer()
		for index = 0, 50 do
			assert(timer:swing(1, index + index % 2 * 0.2, 1), `swing {index}`)
		end
	end,

	["a balde fills at the river, and not in the hills or the sea"] = function()
		local bend = IslandConfig.river.path[2]
		assert(Gathering.isAtRiver(bend.x, 3, bend.z))
		assert(not Gathering.isAtRiver(bend.x + 60, 3, bend.z))
		assert(not Gathering.isAtRiver(bend.x, 40, bend.z))
	end,

	["more players get more spots, up to all of them"] = function()
		assert(SpotShare.amount("Kahoy", 1, 1400) == 854)
		assert(SpotShare.amount("Iron", 1, 40) == 5 and SpotShare.amount("Iron", 10, 40) == 13)
		assert(SpotShare.amount("Iron", 40, 40) == 40 and SpotShare.amount("Iron", 60, 40) == 40)
		for kind in Config.spots do
			assert(IslandConfig.spots.rules[kind], `the island has no {kind}`)
		end
	end,

	["trees have clearly different sizes, within the limits"] = function()
		local smallest, largest = math.huge, 0
		for id = 1, 50 do
			local size = SpotShare.size("Kahoy", id)
			smallest, largest = math.min(smallest, size), math.max(largest, size)
		end
		local sizes = Config.spots.Kahoy.sizes
		assert(smallest >= sizes[1] and largest <= sizes[2])
		assert(largest > smallest * 1.8, `{smallest} to {largest}`)
	end,

	["bigger trees and rocks give more, and the island gives the same in total"] = function()
		for kind, rule in Config.spots do
			local total = 0
			for id = 1, 1000 do
				total += SpotShare.pieces(kind, id)
			end
			local average = total / 1000
			assert(math.abs(average - rule.amount) < rule.amount * 0.05, `{kind}: {average}`)
		end
		for kind in Config.spots do
			local small, big = 1, 1
			for id = 1, 200 do
				small = if SpotShare.size(kind, id) < SpotShare.size(kind, small) then id else small
				big = if SpotShare.size(kind, id) > SpotShare.size(kind, big) then id else big
			end
			local least, most = SpotShare.pieces(kind, small), SpotShare.pieces(kind, big)
			assert(most >= least * 1.6, `{kind}: {least} to {most}`)
			assert(SpotShare.sizeName(kind, small) == "Small")
			assert(SpotShare.sizeName(kind, big) == "Large")
		end
	end,

	["spots grow back in order, and only when due"] = function()
		local queue = RegrowQueue.new()
		queue:add(1, 30)
		queue:add(2, 10)
		queue:add(3, 20)
		assert(queue:pop(9) == nil)
		assert(queue:pop(25) == 2 and queue:pop(25) == 3 and queue:pop(25) == nil)
		queue:add(4, 100)
		queue:hurry(26)
		local first, second = queue:pop(26), queue:pop(26)
		assert(first and second and first + second == 5 and queue:size() == 0)
	end,

	["even one player finds fish near the coral reef button and all along the coast"] = function()
		local wreck = Shipwreck.place()
		local reefX, reefZ = SeaFloor.findReef(wreck.x, wreck.z)
		for seed = 1, 12 do
			local spots = ResourceSpots.pick("Fish", seed * 777)
			local nearReef = 0
			local slices: { [number]: boolean } = {}
			for index = 1, SpotShare.amount("Fish", 1, #spots) do
				local spot = spots[index]
				local gap = Shape.distance(spot.x, spot.z, reefX, reefZ)
				if gap < 65 and spot.y >= -7 then
					nearReef += 1
				end
				if Shape.distanceInland(spot.x, spot.z) < 0 then
					slices[math.floor(math.atan2(spot.z, spot.x) / (2 * math.pi) * 16)] = true
				end
			end
			assert(nearReef >= 6, `seed {seed}: only {nearReef} fish at the reef`)
			local found = 0
			for _ in slices do
				found += 1
			end
			assert(found == 16, `seed {seed}: fish on {found} of 16 parts of the coast`)
		end
	end,

	["every river and sea creature is there to catch, in all three sizes"] = function()
		local sizes: { [string]: { [string]: boolean } } = {}
		for index, spot in ResourceSpots.pick("Fish", 5) do
			local home = SeaCreatures.homeAt(spot.x, spot.y, spot.z)
			-- Many ids, because one match has only a few of each kind.
			for id = index, 6000, 200 do
				local look = SeaCreatures.pick(id, spot.x, spot.y, spot.z)
				assert(table.find(SeaCreatures.homes[home], look), `{look} in {home}`)
				sizes[look] = sizes[look] or {}
				sizes[look][SpotShare.sizeName("Fish", id)] = true
			end
		end
		for kind in SeaCreatures.kinds do
			if kind == Fish.golden.look then
				continue
			end
			local found = sizes[kind] or {}
			assert(found.Small and found.Medium and found.Large, `{kind} misses a size`)
		end
	end,

	["everything that is shown has a look"] = function()
		for kind, rule in Config.spots do
			-- Trees and fish have several looks, tested with the scenery.
			assert(kind == "Kahoy" or kind == "Fish" or Plants.markers[kind], kind)
			for _, tool in rule.tools or {} do
				assert(PropShapes.shapes[tool.item], tool.item)
			end
		end
		for tree in TreePlants.trunks do
			assert(Plants.markers[tree] and Plants.markers[TreePlants.stumps[tree]], tree)
			assert(Plants.markers[`{tree}Roots`], `{tree} has no roots`)
		end
	end,

	["Kunin knows what is in front of a player"] = function()
		assert(Gathering.isFacing(0, -9, 0, -1), "straight ahead")
		assert(Gathering.isFacing(6, -6, 0, -1), "45 degrees to the side")
		assert(not Gathering.isFacing(9, -1, 0, -1), "beside")
		assert(not Gathering.isFacing(0, 9, 0, -1), "behind")
		assert(Gathering.isFacing(0, 1, 0, -1), "at the feet")
	end,
}
