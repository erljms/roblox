-- Tests for what the merchant pays for fish, the limits on it, and what he asks for.

local Config = require("../src/shared/Config/Money")
local Resources = require("../src/shared/Config/Resources")
local Sales = require("../src/shared/Money/Sales")
local Selling = require("../src/shared/Money/Selling")
local Wanted = require("../src/shared/Money/Wanted")

-- As in the brother's fish kinds, so these tests don't depend on which kinds there are.
local COMMON: Selling.Kind = { item = "Tilapia", label = "Tilapia", tier = "Common", price = 5 }
local MEDIUM: Selling.Kind = { item = "Hito", label = "Hito", tier = "Medium", price = 15 }
local BIG: Selling.Kind = { item = "Tuna", label = "Tuna", tier = "Big", price = 40 }
local GOLDEN: Selling.Kind =
	{ item = "GoldenTilapia", label = "Golden tilapia", tier = "Golden", price = 200 }

return {
	["fish pay what the brothers agreed"] = function()
		local prices = Config.fish.prices
		assert(prices.Common == 5 and prices.Medium == 15)
		assert(prices.Big == 40 and prices.Golden == 200)
		assert(Config.fish.limit == 100)
	end,

	["every fish players can catch has a price, and nothing else does"] = function()
		assert(assert(Selling.find("Fish")).price == 5)
		for item, rule in Resources.items do
			local tier = (rule :: any).fish
			local kind = Selling.find(item)
			assert((kind ~= nil) == (tier ~= nil or item == "Fish"), item)
			if kind and tier then
				assert(kind.price == Config.fish.prices[tier], item)
			end
		end
	end,

	["strange ids are no fish"] = function()
		for _, id in { "Kahoy", "CookedFish", "Nothing", 5, 0 / 0, {}, true } :: { any } do
			assert(Selling.find(id) == nil, tostring(id))
		end
		assert(Selling.find(nil) == nil)
	end,

	["the merchant takes no more fish than the limit allows"] = function()
		local sales = Sales.new()
		assert(sales:most(1, COMMON, 3) == 3)
		assert(sales:most(1, COMMON, 50) == 20)
		assert(sales:sell(1, COMMON, 19) == 95)
		assert(sales:left(1) == 5)
		assert(sales:most(1, MEDIUM, 4) == 0, "goes over the limit")
		assert(sales:most(1, COMMON, 4) == 1)
		assert(sales:left(2) == 100, "someone else's limit changed")
	end,

	["selling more than allowed pays nothing"] = function()
		local sales = Sales.new()
		assert(sales:sell(1, BIG, 3) == 0)
		assert(sales:left(1) == 100)
		assert(sales:sell(1, BIG, 0) == 0 and sales:sell(1, BIG, -1) == 0)
		assert(sales:sell(1, BIG, 0.5) == 0 and sales:sell(1, BIG, 0 / 0) == 0)
		assert(sales:left(1) == 100)
	end,

	["after a typhoon the merchant buys fish again"] = function()
		local sales = Sales.new()
		assert(sales:sell(1, COMMON, 20) == 100)
		sales:nextTyphoon()
		assert(sales:left(1) == 100)
	end,

	["one golden tilapia per match, outside the limit"] = function()
		local sales = Sales.new()
		assert(sales:sell(1, COMMON, 20) == 100)
		assert(sales:most(1, GOLDEN, 2) == 1)
		assert(sales:sell(1, GOLDEN, 1) == 200)
		assert(sales:left(1) == 0)
		assert(sales:hasSoldGolden(1) and not sales:hasSoldGolden(2))
		sales:nextTyphoon()
		assert(sales:most(1, GOLDEN, 1) == 0 and sales:sell(1, GOLDEN, 1) == 0, "sold a second one")
		assert(sales:left(1) == 100)
	end,

	["the merchant pays half more for what he asks"] = function()
		assert(Wanted.pay(COMMON, 6) == 45)
		assert(Wanted.pay(COMMON, 5) == 38, "rounds up a half")
		assert(Wanted.pay(MEDIUM, 2) == 45)
	end,

	["he asks for common and medium fish, in amounts that can be caught"] = function()
		local kinds = { COMMON, MEDIUM, BIG, GOLDEN }
		local seen: { [string]: boolean } = {}
		for step = 0, 99 do
			local share = step / 100
			local want = assert(Wanted.pick(kinds, nil, share, share))
			seen[want.kind.item] = true
			local amounts = Config.wanted.amounts[want.kind.tier]
			assert(want.amount >= amounts[1] and want.amount <= amounts[2], `{want.amount}`)
			assert(want.amount % 1 == 0)
		end
		assert(seen.Tilapia and seen.Hito and not seen.Tuna and not seen.GoldenTilapia)
		local amounts = Config.wanted.amounts.Common
		assert(assert(Wanted.pick({ COMMON }, nil, 0, 0)).amount == amounts[1])
		assert(assert(Wanted.pick({ COMMON }, nil, 0, 0.999)).amount == amounts[2])
	end,

	["he doesn't ask for the same twice in a row, unless there is nothing else"] = function()
		for step = 0, 9 do
			local want = assert(Wanted.pick({ COMMON, MEDIUM }, "Tilapia", step / 10, 0))
			assert(want.kind.item == "Hito")
		end
		assert(assert(Wanted.pick({ COMMON }, "Tilapia", 0, 0)).kind.item == "Tilapia")
		assert(Wanted.pick({ BIG }, nil, 0, 0) == nil)
	end,

	["each player fills a request once, until the merchant comes back"] = function()
		local sales = Sales.new()
		assert(sales:fill(1) and not sales:fill(1))
		assert(sales:hasFilled(1) and not sales:hasFilled(2))
		sales:nextTyphoon()
		assert(sales:hasFilled(1), "a typhoon alone brings no new request")
		sales:nextVisit()
		assert(sales:fill(1))
		assert(sales:left(1) == 100, "a request counted for the limit")
	end,
}
