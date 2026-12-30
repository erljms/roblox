-- Tests for src/shared/Money: what a typhoon pays, everyone's money, and buying.

local Config = require("../src/shared/Config/Money")
local Payouts = require("../src/shared/Money/Payouts")
local Store = require("../src/shared/Money/Store")
local Wallets = require("../src/shared/Money/Wallets")

local RADIO = assert(Store.find("Radyo"), "the store has no radio")
local BRACE = assert(Store.find("Brace"), "the store has no brace")

local function buyer(changes: { [string]: any }?): Store.Buyer
	local new: { [string]: any } =
		{ canAct = true, isOpen = true, isNear = true, hasOne = false, balance = 150, discount = 0 }
	for key, value in changes or {} do
		new[key] = value
	end
	return new :: any
end

-- A bag with this much room, and a wallet.
local function traderWith(room: number, balance: number)
	local has = { items = 0, balance = balance }
	local trader: Store.Trader = {
		give = function(_item, amount)
			local fits = math.min(amount, room - has.items)
			has.items += fits
			return fits
		end,
		take = function(_item, amount)
			has.items -= amount
			return true
		end,
		spend = function(amount)
			if has.balance < amount then
				return false
			end
			has.balance -= amount
			return true
		end,
	}
	return trader, has
end

return {
	["every signal pays what the design says"] = function()
		for signal, amount in { 100, 200, 350, 500, 1000 } do
			assert(Payouts.amount(signal, "Short") == amount, `short {signal}`)
			assert(Payouts.amount(signal, "Normal") == amount, `normal {signal}`)
			assert(Payouts.amount(signal, "Long") == amount * 1.5, `long {signal}`)
		end
	end,

	["the message tells the amount and the signal"] = function()
		local text = Payouts.message(200, 2, "Normal")
		assert(text == "+₱200, you survived Signal No. 2", text)
		text = Payouts.message(1500, 5, "Long")
		assert(text == "+₱1,500, you survived Signal No. 5 with long rain", text)
	end,

	["money is written with commas"] = function()
		for amount, text in
			{ [0] = "₱0", [999] = "₱999", [1000] = "₱1,000", [1234567] = "₱1,234,567" }
		do
			assert(Payouts.peso(amount) == text, Payouts.peso(amount))
		end
	end,

	["a typhoon pays each player once"] = function()
		local wallets = Wallets.new()
		local typhoon = { number = 3, signal = 2, rain = "Long" } :: any
		assert(wallets:payTyphoon(1, typhoon) == 300 and wallets:balance(1) == 300, "not paid")
		assert(wallets:payTyphoon(1, typhoon) == 0 and wallets:balance(1) == 300, "paid twice")
		assert(wallets:payTyphoon(2, typhoon) == 300, "the second player got nothing")
		assert(wallets:payTyphoon(1, { number = 4, signal = 2, rain = "Short" }) == 200, "next")
		assert(wallets:balance(1) == 500 and wallets:balance(2) == 300, "wrong balances")
	end,

	["nobody can spend what they don't have"] = function()
		local wallets = Wallets.new()
		assert(wallets:balance(1) == 0, "didn't start with zero")
		assert(not wallets:spend(1, 1), "spent nothing")
		wallets:add(1, 100)
		assert(not wallets:spend(1, 101) and wallets:balance(1) == 100, "spent too much")
		assert(wallets:spend(1, 100) and wallets:balance(1) == 0, "couldn't spend it all")
	end,

	["strange amounts change nothing"] = function()
		local wallets = Wallets.new()
		wallets:add(1, 100)
		for _, amount in { -50, 0 / 0, math.huge, 0.5 } do
			assert(not wallets:spend(1, amount), `spent {amount}`)
			assert(wallets:balance(1) == 100, `{amount} changed the balance`)
			assert(not pcall(wallets.add, wallets, 1, amount), `added {amount}`)
			assert(wallets:balance(1) == 100, `{amount} changed the balance`)
		end
	end,

	["a wallet closes once, and nothing gets in or out after that"] = function()
		local wallets = Wallets.new()
		wallets:add(1, 700)
		wallets:spend(1, 200)
		assert(wallets:close(1) == 500 and wallets:balance(1) == 0, "wrong amount")
		assert(wallets:close(1) == 0, "took it twice")
		wallets:add(1, 100)
		assert(wallets:payTyphoon(1, { number = 1, signal = 5, rain = "Short" }) == 0, "paid")
		assert(wallets:balance(1) == 0 and not wallets:spend(1, 0), "still open")
		assert(wallets:close(2) == 0, "someone without money")
	end,

	["a run takes home what is left, and winners get 2,000 more"] = function()
		assert(Payouts.takeHome(500, false) == 500 and Payouts.takeHome(500, true) == 2500)
		assert(Payouts.takeHome(0, false) == 0 and Payouts.takeHome(0, true) == 2000)
	end,

	["the store sells the radio for 150 and 4 braces for 100"] = function()
		assert(RADIO.price == 150 and RADIO.amount == 1 and RADIO.item == "Radyo", "radio")
		assert(BRACE.price == 100 and BRACE.amount == 4 and BRACE.item == "Brace", "brace")
	end,

	["the gear costs what the design says"] = function()
		for id, price in { Flashlight = 50, Medkit = 100, Kapote = 150, Salbabida = 200 } do
			local good = assert(Store.find(id), `the store has no {id}`)
			assert(good.price == price and good.amount == 1 and good.item == id, id)
		end
	end,

	["every good has its own id and a price"] = function()
		local seen: { [string]: boolean } = {}
		for _, good in Config.goods do
			assert(not seen[good.id], `{good.id} is there twice`)
			seen[good.id] = true
			assert(good.price > 0 and good.price % 1 == 0, `{good.id} has a strange price`)
			assert(good.amount > 0 and good.amount % 1 == 0, `{good.id} has a strange amount`)
		end
	end,

	["only real goods are found"] = function()
		for _, id in { "Kahoy", "", 1, true, {}, 0 / 0 } :: { any } do
			assert(Store.find(id) == nil, `found {tostring(id)}`)
		end
		assert(Store.find(nil) == nil, "found nil")
	end,

	["someone who may buy has no problem"] = function()
		assert(Store.problem(RADIO, buyer()) == nil, "refused")
	end,

	["each reason not to sell has its own words"] = function()
		local cases = {
			{ { canAct = false }, "You can't do that now" },
			{ { isOpen = false }, "The merchant is away" },
			{ { isNear = false }, "You're too far from the store" },
			{ { hasOne = true }, "You already have one" },
			{ { balance = 149 }, "You need ₱1 more" },
			{ { balance = 0 }, "You need ₱150 more" },
		} :: { { any } }
		for _, case in cases do
			local problem = Store.problem(RADIO, buyer(case[1]))
			assert(problem == case[2], `{problem} instead of {case[2]}`)
		end
	end,

	["buying gives the goods and takes the money once"] = function()
		local trader, has = traderWith(10, 250)
		assert(Store.trade(BRACE, 100, trader) == nil, "refused")
		assert(has.items == 4 and has.balance == 150, `{has.items} items, {has.balance} left`)
	end,

	["a full bag costs nothing and keeps nothing"] = function()
		for room = 0, 3 do
			local trader, has = traderWith(room, 250)
			assert(
				Store.trade(BRACE, 100, trader) == "Your bag has no room for this",
				`room {room}`
			)
			assert(has.items == 0 and has.balance == 250, `room {room}: {has.items} items`)
		end
	end,

	["goods go back when the money isn't there"] = function()
		local trader, has = traderWith(10, 99)
		assert(Store.trade(BRACE, 100, trader) ~= nil, "sold")
		assert(has.items == 0 and has.balance == 99, "kept something")
	end,
}
