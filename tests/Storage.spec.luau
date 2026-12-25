-- Tests for src/shared/Building/Storage.luau.

local Storage = require("../src/shared/Building/Storage")

return {
	["takes in only what fits"] = function()
		local storage = Storage.new(400)
		assert(storage:put("Kahoy", 390) == 390 and storage:space() == 10)
		assert(storage:put("Bato", 25) == 10)
		assert(storage:count("Bato") == 10 and storage:space() == 0)
		assert(storage:put("Bato", 1) == 0)
	end,

	["gives out all of it or none"] = function()
		local storage = Storage.new(400)
		storage:put("Kahoy", 5)
		assert(not storage:take("Kahoy", 6) and storage:count("Kahoy") == 5)
		assert(storage:take("Kahoy", 5) and storage:count("Kahoy") == 0)
		assert(storage:space() == 400 and next(storage:contents()) == nil)
		assert(not storage:take("Yero", 1))
	end,

	["refuses tools and made-up items"] = function()
		local storage = Storage.new(400)
		assert(storage:put("Martilyo", 1) == 0 and storage:put("Diamond", 1) == 0)
		assert(storage:space() == 400)
	end,

	["refuses amounts that aren't whole and positive"] = function()
		local storage = Storage.new(400)
		storage:put("Kahoy", 10)
		for _, amount in { -1, 0, 0.5, 0 / 0, math.huge } do
			assert(storage:put("Kahoy", amount) == 0, `put {amount}`)
			assert(not storage:take("Kahoy", amount), `took {amount}`)
		end
		assert(storage:count("Kahoy") == 10)
	end,

	["changing the contents list changes nothing inside"] = function()
		local storage = Storage.new(400)
		storage:put("Kahoy", 10)
		storage:contents().Kahoy = 99
		assert(storage:count("Kahoy") == 10)
	end,
}
