--!strict
-- What bonuses each player's class gives. The player's own device does the two for speed, because it moves its own
-- character.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bonus = require(ReplicatedStorage.Shared.Classes.Bonus)
local Contracts = require(ReplicatedStorage.Shared.Contracts)

local Chosen = require(script.Chosen)

local Classes: Contracts.Classes = {
	start = Chosen.start,

	getBonus = function(userId, bonus)
		return Bonus.of(Chosen.of(userId), bonus)
	end,
}

return Classes
