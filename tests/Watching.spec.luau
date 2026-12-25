-- Tests for src/shared/Survival/Watching.luau.

local Watching = require("../src/shared/Survival/Watching")

return {
	["teammates come first"] = function()
		local list = Watching.order({ 5, 2, 9, 1 }, { 9, 5, 7 })
		assert(table.concat(list, ",") == "5,9,1,2", table.concat(list, ","))
	end,

	["next and previous go around"] = function()
		local list = { 5, 9, 1 }
		assert(Watching.move(list, 5, 1) == 9 and Watching.move(list, 1, 1) == 5, "next")
		assert(Watching.move(list, 5, -1) == 1 and Watching.move(list, 9, -1) == 5, "previous")
	end,

	["it stays with the same player while it can, and otherwise takes the first"] = function()
		assert(Watching.move({ 5, 9 }, 9, 0) == 9, "moved away")
		assert(Watching.move({ 5, 9 }, 7, 0) == 5, "kept someone who is gone")
		assert(Watching.move({ 5, 9 }, nil, 0) == 5, "watches nobody")
		assert(Watching.move({}, 5, 1) == nil, "watches someone who isn't there")
	end,
}
