--!strict

local Config = require("../src/shared/Config/Graphics")
local Graphics = require("../src/shared/Graphics")

local slow, fast = Config.check.slowFrames - 5, Config.check.slowFrames + 10

return {
	["one slow moment doesn't make a device slow"] = function()
		assert(not Graphics.isSlow({}))
		assert(not Graphics.isSlow({ slow }))
		assert(not Graphics.isSlow({ slow, fast, slow }))
		assert(Graphics.isSlow({ fast, slow, slow }))
	end,

	["what the player chose is stronger than the guess"] = function()
		local heard = 0
		Graphics.changed:connect(function()
			heard += 1
		end)
		assert(not Graphics.isLow() and Graphics.share(0.4) == 1)
		Graphics.suggestLow()
		assert(Graphics.isLow() and Graphics.share(0.4) == 0.4)
		Graphics.choose(false)
		Graphics.suggestLow()
		assert(not Graphics.isLow(), "the guess won")
		assert(heard == 2, `told {heard} times`)
	end,
}
