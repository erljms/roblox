-- Tests for src/shared/Save/Saves.luau, with a fake store in place of Roblox's data store.

local Record = require("../src/shared/Save/Record")
local Saves = require("../src/shared/Save/Saves")

-- `plan` says what happens to each call in order: "fail", or "lost" when it was saved but the answer was an error.
-- After that everything works.
local function fakeStore(plan: { string }?)
	local values: { [string]: any } = {}
	local store = { calls = 0, values = values }
	local function nextStep(): string?
		store.calls += 1
		return if plan then plan[store.calls] else nil
	end
	function store:GetAsync(key)
		if nextStep() then
			error("store is down")
		end
		return values[key]
	end
	function store:UpdateAsync(key, change)
		local step = nextStep()
		if step == "fail" then
			error("store is down")
		end
		local value = change(values[key])
		if value ~= nil then
			values[key] = value
		end
		if step == "lost" then
			error("the answer got lost")
		end
		return value
	end
	return store
end

local function new(store: any): Saves.Saves
	return Saves.new(store, { tries = 3, pause = function() end })
end

local DOWN = table.create(99, "fail")

return {
	["money from two matches adds up, and is there for the next server"] = function()
		local store = fakeStore()
		assert(new(store):pay(1, "a", 300) and new(store):pay(1, "b", 200))
		assert(assert(new(store):load(1)).money == 500)
		assert(assert(new(store):load(2)).money == 0, "someone else got it")
	end,

	["money arrives once when the answer got lost"] = function()
		local store = fakeStore({ "lost", "fail" })
		assert(new(store):pay(1, "a", 300))
		assert(assert(new(store):load(1)).money == 300)
	end,

	["a store that stays down says so, and later the money arrives once"] = function()
		local store = fakeStore({ "fail", "fail", "lost" })
		local saves = new(store)
		assert(not saves:pay(1, "a", 300), "said it worked")
		assert(saves:pay(1, "a", 300))
		assert(assert(saves:load(1)).money == 300)
	end,

	["a record that didn't load isn't an empty one"] = function()
		assert(new(fakeStore(DOWN)):load(1) == nil)
	end,

	["buying works when the answer got lost, and takes the money once"] = function()
		local store = fakeStore({ "", "lost" })
		store.calls = 1
		store.values["1"] = { money = 7000 }
		local record, problem = new(store):buy(1, "Medic")
		assert(problem == nil, problem)
		assert(assert(record).money == 4000 and Record.owns(assert(record), "Medic"))
		assert(store.values["1"].money == 4000)
	end,

	["buying says what is wrong"] = function()
		local store = fakeStore()
		local record, problem = new(store):buy(1, "Medic")
		assert(problem == "TooExpensive" and assert(record).money == 0)
		assert(store.values["1"] == nil, "wrote something")
		local nothing, down = new(fakeStore(DOWN)):buy(1, "Medic")
		assert(nothing == nil and down == "StoreFailed")
	end,

	["a match that ends while the player shops loses nothing"] = function()
		local store = fakeStore()
		local lobby, island = new(store), new(store)
		store.values["1"] = { money = 3000 }
		local before = assert(lobby:load(1))
		assert(island:pay(1, "a", 1000))
		assert(before.money == 3000, "the lobby still shows the old amount")
		local record = lobby:buy(1, "Medic")
		assert(assert(record).money == 1000, "the match's money is gone")
	end,

	["an achievement pays once, also when the answer got lost"] = function()
		local store = fakeStore({ "lost" })
		assert(new(store):achieve(1, "Carnation", 2000) == "Paid")
		assert(new(store):achieve(1, "Carnation", 2000) == "Had")
		assert(assert(new(store):load(1)).money == 2000)
		assert(new(fakeStore(DOWN)):achieve(1, "Carnation", 2000) == nil, "said it worked")
	end,

	["the chosen class is kept"] = function()
		local store = fakeStore()
		assert(new(store):choose(1, "Medic"))
		assert(assert(new(store):load(1)).class == "Medic")
		assert(not new(store):choose(1, "King"), "chose a class that doesn't exist")
		assert(assert(new(store):load(1)).class == "Medic")
	end,
}
