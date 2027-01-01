--!strict
-- Tests for how the lobby's class cards fit on a computer and on a small phone.

local Classes = require("../src/shared/Config/Classes")
local LobbyLayout = require("../src/lobby/client/LobbyLayout")

-- What the panel has around its cards.
local AROUND_X, AROUND_Y = 28, 110

return {
	["a computer shows all cards in two rows"] = function()
		local grid = LobbyLayout.grid(#Classes, 1280, 662, 1, AROUND_X, AROUND_Y)
		assert(grid.columns == 4)
		assert(grid.width == grid.fullWidth, "nothing to scroll")
		assert(grid.height + AROUND_Y <= 662)
	end,

	["a small phone shows one row that scrolls, and it fits"] = function()
		local scale = 0.75
		local grid = LobbyLayout.grid(#Classes, 667, 375 - 58, scale, AROUND_X, AROUND_Y)
		assert(grid.columns == #Classes)
		assert(grid.width < grid.fullWidth)
		assert((grid.width + AROUND_X) * scale <= 667)
		assert((grid.height + AROUND_Y) * scale <= 375 - 58)
	end,

	["cards don't overlap, and the last one is inside"] = function()
		for _, columns in { 4, #Classes } do
			local firstX = LobbyLayout.place(1, columns)
			local nextX = LobbyLayout.place(2, columns)
			assert(nextX - firstX > LobbyLayout.CARD.width)
		end
		local grid = LobbyLayout.grid(#Classes, 1280, 662, 1, AROUND_X, AROUND_Y)
		local x, y = LobbyLayout.place(#Classes, grid.columns)
		assert(x + LobbyLayout.CARD.width <= grid.fullWidth)
		assert(y + LobbyLayout.CARD.height <= grid.height)
	end,

	["it still gives a card before the screen has a size"] = function()
		local grid = LobbyLayout.grid(#Classes, 0, 0, 0.75, AROUND_X, AROUND_Y)
		assert(grid.width >= LobbyLayout.CARD.width)
	end,
}
