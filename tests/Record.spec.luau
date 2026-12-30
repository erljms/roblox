-- Tests for src/shared/Save/Record.luau: saved money and classes.

local Record = require("../src/shared/Save/Record")

local function rich(money: number): Record.Record
	local record = Record.read(nil)
	record.money = money
	return record
end

return {
	["someone new has no money and only the free class"] = function()
		local record = Record.read(nil)
		assert(record.money == 0 and record.class == "Survivor")
		assert(Record.owns(record, "Survivor") and not Record.owns(record, "Medic"))
	end,

	["a match pays once, however often it is asked"] = function()
		local record = Record.read(nil)
		assert(Record.pay(record, "a", 500) and record.money == 500)
		for _ = 1, 10 do
			assert(not Record.pay(record, "a", 500))
			assert(not Record.pay(record, "a", 900))
		end
		assert(Record.pay(record, "b", 200) and record.money == 700, `{record.money}`)
	end,

	["the last matches are remembered, and the list stays short"] = function()
		local record = Record.read(nil)
		for match = 1, 100 do
			assert(Record.pay(record, `m{match}`, 1))
		end
		assert(record.money == 100 and #record.paid == 20, `{#record.paid} remembered`)
		assert(not Record.pay(record, "m100", 1) and not Record.pay(record, "m81", 1))
	end,

	["strange amounts pay nothing"] = function()
		local record = rich(100)
		for _, amount in { -1, 0, 0.5, 0 / 0, math.huge } do
			assert(not Record.pay(record, "x", amount), `paid {amount}`)
			assert(record.money == 100 and #record.paid == 0)
		end
	end,

	["buying takes the money and gives the class, once"] = function()
		local record = rich(7000)
		assert(Record.buy(record, "Medic") == nil)
		assert(record.money == 4000 and Record.owns(record, "Medic"))
		assert(record.class == "Medic", "didn't choose the new class")
		assert(Record.buy(record, "Medic") == "Owned" and record.money == 4000, "paid twice")
	end,

	["buying needs enough money and a real class"] = function()
		local record = rich(2999)
		assert(Record.buy(record, "Medic") == "TooExpensive")
		assert(Record.buy(record, "King") == "Unknown")
		assert(Record.buy(record, "Survivor") == "Owned")
		assert(record.money == 2999 and next(record.classes) == nil)
	end,

	["reading what was stored gives the same back"] = function()
		local record = rich(7000)
		Record.pay(record, "a", 5)
		Record.buy(record, "Minero")
		record.class = "Minero"
		local again = Record.read(record)
		assert(again.money == 2505 and Record.owns(again, "Minero") and again.class == "Minero")
		assert(not Record.pay(again, "a", 5), "forgot the match")
	end,

	["the chosen class only counts while they have it"] = function()
		local record = Record.read({ classes = { Medic = true }, class = "Minero" })
		assert(Record.inUse(record, {}) == "Survivor", "used a class they don't have")
		assert(Record.inUse(record, { Minero = true }) == "Minero", "a game pass didn't count")
		record.class = "Medic"
		assert(Record.inUse(record, {}) == "Medic")
		assert(Record.has(record, "Medic", {}) and not Record.has(record, "Minero", {}))
		assert(
			Record.has(record, "Survivor", {}) and Record.has(record, "Minero", { Minero = true })
		)
	end,

	["broken records keep what is still good"] = function()
		local record = Record.read({
			money = 0 / 0,
			classes = { Medic = true, King = true, Minero = "yes" },
			class = "King",
			paid = { "a", 5, "b" },
		})
		assert(record.money == 0 and Record.inUse(record, {}) == "Survivor")
		assert(Record.owns(record, "Medic") and not Record.owns(record, "Minero"))
		assert(not Record.pay(record, "a", 1) and not Record.pay(record, "b", 1))
		for _, stored in { "text", 5, true, { money = -5 }, { classes = 1, paid = 1 } } :: { any } do
			assert(Record.read(stored).money == 0)
		end
	end,

	["an old server keeps what a newer one saved"] = function()
		local record = Record.read({
			version = 9,
			money = 100,
			classes = { NewClass = true },
			class = "NewClass",
			claimed = { Carnation = true },
		})
		assert(Record.pay(record, "a", 50) and record.money == 150)
		local stored = record :: any
		assert(stored.classes.NewClass == true, "lost a class it doesn't know")
		assert(stored.class == "NewClass", "forgot the chosen class")
		assert(stored.claimed.Carnation == true, "lost something it doesn't know")
		assert(stored.version == 9, "lowered the version")
		assert(Record.inUse(record, {}) == "Survivor", "used a class it doesn't know")
	end,

	["an achievement pays once, ever"] = function()
		local record = Record.read(nil)
		assert(Record.achieve(record, "Carnation", 2000) and record.money == 2000)
		assert(not Record.achieve(record, "Carnation", 2000) and record.money == 2000)
		local again = Record.read(record)
		assert(not Record.achieve(again, "Carnation", 2000), "forgot it")
		assert(Record.achieve(again, "Other", 500) and again.money == 2500)
	end,

	["a strange achievement pays nothing and stays open"] = function()
		local record = Record.read({ achievements = { Good = true, Bad = 5, [3] = true } })
		assert(record.achievements.Good and record.achievements.Bad == nil)
		assert(not Record.achieve(record, "New", 0 / 0) and not Record.achieve(record, "New", -5))
		assert(record.money == 0 and Record.achieve(record, "New", 10))
	end,

	["reading never changes what was stored"] = function()
		local stored = { money = 5, classes = {}, class = "Survivor", paid = { "a" } }
		Record.pay(Record.read(stored), "b", 10)
		assert(stored.money == 5 and #stored.paid == 1)
	end,
}
