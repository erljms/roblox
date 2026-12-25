--!strict
-- The houses players build.
-- Stand-in: Phase 4 replaces the insides. The functions must keep matching Contracts.Building.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Signal = require(ReplicatedStorage.Shared.Signal)

local pieceFell = Signal.new() :: Signal.Signal<Model>

local Building: Contracts.Building = {
	start = function() end,

	getPieces = function()
		return {}
	end,

	damage = function(_piece, _amount, _cause) end,

	setWet = function(_piece, _isWet) end,

	getTouching = function(_piece)
		return {}
	end,

	isIndoors = function(_position)
		return false
	end,

	getHome = function(_userId)
		return nil
	end,

	pieceFell = pieceFell,
}

return Building
