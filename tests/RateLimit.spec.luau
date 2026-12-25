-- Tests for src/shared/RateLimit.luau.

local RateLimit = require("../src/shared/RateLimit")

return {
	["allows the limit, then refuses until time passes"] = function()
		local limit = RateLimit.new(2, 5)
		assert(limit:allow(1, 0) and limit:allow(1, 1), "refused too early")
		assert(limit:allow(1, 4.9) == false, "allowed a 3rd")
		assert(limit:allow(1, 5), "refused after the first one expired")
		assert(limit:allow(1, 5.5) == false, "allowed too many")
	end,

	["players have separate limits"] = function()
		local limit = RateLimit.new(1, 5)
		assert(limit:allow(1, 0) and limit:allow(2, 0), "shared a limit")
	end,

	["forgetting a player resets them"] = function()
		local limit = RateLimit.new(1, 5)
		limit:allow(1, 0)
		limit:forget(1)
		assert(limit:allow(1, 0), "still limited")
	end,
}
