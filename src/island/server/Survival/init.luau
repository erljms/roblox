--!strict
-- Health, lives, and who is still in the match.
-- Stand-in: Phase 6 replaces the insides. The functions must keep matching Contracts.Survival.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Signal = require(ReplicatedStorage.Shared.Signal)

local died = Signal.new() :: Signal.Signal<number>
local runOver = Signal.new() :: Signal.Signal<{ userId: number, won: boolean }>

local Survival: Contracts.Survival = {
	start = function() end,

	damage = function(_userId, _amount, _cause) end,

	heal = function(_userId, _amount) end,

	isAlive = function(_userId)
		return true
	end,

	isOut = function(_userId)
		return false
	end,

	died = died,
	runOver = runOver,
}

return Survival
