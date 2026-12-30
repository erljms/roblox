-- Tests for what helping others pays, and the lost dog's discount.

local Config = require("../src/shared/Config/Money")
local HelpPay = require("../src/shared/Money/HelpPay")
local Store = require("../src/shared/Money/Store")

return {
	["repairs and rescues pay what the brothers agreed"] = function()
		local help = HelpPay.new()
		assert(help:repair(1) == 20)
		assert(help:rescue(1, 2) == 150)
	end,

	["both together stop at 200 until the typhoon is over"] = function()
		local help = HelpPay.new()
		assert(help:rescue(1, 2) == 150)
		assert(help:rescue(1, 3) == 50, "the rest up to the limit")
		assert(help:repair(1) == 0)
		assert(help:repair(2) == 20, "someone else's limit changed")
		help:nextTyphoon()
		assert(help:repair(1) == 20)
	end,

	["helping the same person up pays once per match"] = function()
		local help = HelpPay.new()
		assert(help:rescue(1, 2) == 150)
		help:nextTyphoon()
		assert(help:rescue(1, 2) == 0)
		assert(help:rescue(3, 2) == 150, "for another helper it is the first time")
		assert(help:rescue(1, 1) == 0, "paid for themselves")
	end,

	["a rescue over the limit still pays later"] = function()
		local help = HelpPay.new()
		for _ = 1, 10 do
			assert(help:repair(1) == 20)
		end
		assert(help:rescue(1, 2) == 0)
		help:nextTyphoon()
		assert(help:rescue(1, 2) == 150)
	end,

	["the discount lasts a day, and rounds to whole pesos"] = function()
		assert(Config.dog.pays == 200 and Config.dog.discount == 0.2)
		assert(HelpPay.hasDiscount(3.5, 3.5) and HelpPay.hasDiscount(3.5, 4.49))
		assert(not HelpPay.hasDiscount(3.5, 4.5) and not HelpPay.hasDiscount(nil, 4))
		assert(Store.price({ price = 150 } :: any, 0.2) == 120)
		assert(Store.price({ price = 150 } :: any, 0) == 150)
		for _, good in Config.goods do
			local price = Store.price(good, Config.dog.discount)
			assert(price % 1 == 0 and price > 0 and price < good.price, good.id)
		end
	end,
}
