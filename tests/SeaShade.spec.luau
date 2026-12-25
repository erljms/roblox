-- Tests for how dark the water looks, in src/shared/Island/SeaShade.

local Config = require("../src/shared/Config/Scenery")
local Island = require("../src/shared/Config/Island")
local SeaShade = require("../src/shared/Island/SeaShade")

local most = Config.seaShade.most

return {
	["the water gets darker the deeper a player goes"] = function()
		local before = 0
		for depth = 1, Config.seaShade.darkestDepth do
			local amount = SeaShade.amountAt(depth, 0)
			assert(amount > before, `not darker at {depth}`)
			before = amount
		end
		assert(math.abs(before - most) < 1e-6, "the bottom isn't the darkest")
	end,

	["looking down is darker than looking up"] = function()
		for depth = 2, 20, 2 do
			local down, level, up =
				SeaShade.amountAt(depth, -0.6),
				SeaShade.amountAt(depth, 0),
				SeaShade.amountAt(depth, 0.6)
			assert(down > level and level > up, `at {depth}: {down}, {level}, {up}`)
		end
	end,

	["nothing changes above the water, and it starts softly"] = function()
		assert(SeaShade.amountAt(0, -1.5) == 0 and SeaShade.amountAt(-5, -1.5) == 0)
		assert(SeaShade.amountAt(0.1, -1.5) < 0.05, "it jumps at the surface")
	end,

	["corals and fish stay visible at the bottom"] = function()
		assert(most <= 0.5, "too dark")
		for depth = 0, 30 do
			for pitch = -1.5, 1.5, 0.25 do
				local amount = SeaShade.amountAt(depth, pitch)
				assert(amount >= 0 and amount <= most, `{amount} at {depth}`)
			end
		end
	end,

	["the darkest depth is the sea floor"] = function()
		assert(Config.seaShade.darkestDepth == -Island.coast.profile[1][2])
	end,

	["the top of the screen looks higher than the bottom"] = function()
		local view = math.rad(70)
		assert(math.abs(SeaShade.pitchAtRow(0.2, view, 0.5) - 0.2) < 1e-6)
		assert(math.abs(SeaShade.pitchAtRow(0, view, 0) - view / 2) < 1e-6)
		assert(math.abs(SeaShade.pitchAtRow(0, view, 1) + view / 2) < 1e-6)
	end,
}
