-- Tests for src/shared/Classes/Bonus.luau and the numbers in Config/Classes.

local Bonus = require("../src/shared/Classes/Bonus")
local Classes = require("../src/shared/Config/Classes")
local Costs = require("../src/shared/Building/Costs")

local BUILDING = require("../src/shared/Config/Building")

return {
	["there are 7 classes, and the free one comes first"] = function()
		assert(#Classes == 7, `{#Classes} classes`)
		assert(Classes[1].id == Bonus.FREE and Classes[1].price == 0, "the first one isn't free")
		assert(next(Classes[1].bonuses) == nil, "the free one has a bonus")
	end,

	["every class but the free one has its own game pass"] = function()
		assert(Classes[1].passId == 0, "the free one has a pass")
		local seen: { [number]: boolean } = {}
		for index = 2, #Classes do
			local class = Classes[index]
			assert(class.passId > 0, `{class.id} has no pass`)
			assert(not seen[class.passId], `{class.id} shares a pass`)
			seen[class.passId] = true
		end
	end,

	["every other class costs what the design says and gives 15 to 20%"] = function()
		local seen: { [string]: boolean } = { [Classes[1].id] = true }
		for index = 2, #Classes do
			local class = Classes[index]
			assert(not seen[class.id], `{class.id} is there twice`)
			seen[class.id] = true
			assert(class.price >= 3000 and class.price <= 6000, `{class.id} costs {class.price}`)
			assert(next(class.bonuses) ~= nil, `{class.id} has no bonus`)
			for bonus, amount in class.bonuses do
				local change = math.abs(amount - 1)
				assert(change > 0.149 and change < 0.201, `{class.id} {bonus} {amount}`)
			end
		end
	end,

	["a bonus only counts for its own class"] = function()
		assert(Bonus.of("Minero", "MiningYield") == 1.2)
		assert(Bonus.of("Minero", "SwimSpeed") == 1)
		assert(Bonus.of("Survivor", "MiningYield") == 1)
		assert(Bonus.of("Nobody", "MiningYield") == 1)
	end,

	["only real classes are found"] = function()
		assert(assert(Bonus.find("Medic")).name == "Medic")
		for _, id in { "", "medic", 1, true, {}, 0 / 0 } :: { any } do
			assert(Bonus.find(id) == nil, `found {tostring(id)}`)
		end
		assert(Bonus.find(nil) == nil)
	end,

	["a karpintero saves something on a house, but never more than a quarter of a piece"] = function()
		local bonus = Bonus.of("Karpintero", "BuildCost")
		local full, less = 0, 0
		for kind, piece in BUILDING.pieces do
			for item, amount in Costs.toBuild(kind, bonus) do
				local normal = piece.cost[item]
				assert(amount <= normal and amount >= normal * 0.75, `{kind}: {amount} of {normal}`)
				full += normal
				less += amount
			end
		end
		local share = less / full
		assert(share > 0.8 and share < 0.9, `pays {share}`)
	end,
}
