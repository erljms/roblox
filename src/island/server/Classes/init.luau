--!strict
-- What bonuses each player's class gives.
-- Stand-in: Phase 7 replaces the insides. The functions must keep matching Contracts.Classes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)

local Classes: Contracts.Classes = {
	start = function() end,

	getBonus = function(_userId, _bonus)
		return 1
	end,
}

return Classes
