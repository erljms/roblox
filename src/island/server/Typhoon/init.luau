--!strict
-- The 300-day clock, typhoons, wind and flood.
-- Stand-in: Phase 5 replaces the insides. The functions must keep matching Contracts.Typhoon.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Signal = require(ReplicatedStorage.Shared.Signal)

local siren = Signal.new() :: Signal.Signal<Contracts.TyphoonInfo>
local started = Signal.new() :: Signal.Signal<Contracts.TyphoonInfo>
local ended = Signal.new() :: Signal.Signal<Contracts.TyphoonInfo>
local floodGone = Signal.new() :: Signal.Signal<Contracts.TyphoonInfo>
local droughtStarted = Signal.new() :: Signal.Signal<number>
local droughtEnded = Signal.new() :: Signal.Signal<number>
local landslideHit = Signal.new() :: Signal.Signal<number>

local Typhoon: Contracts.Typhoon = {
	start = function() end,

	getDay = function()
		return 1
	end,

	isActive = function()
		return false
	end,

	getWaterDepth = function(_position)
		return 0
	end,

	getWind = function(_position)
		return 0
	end,

	getNext = function()
		return nil, math.huge
	end,

	siren = siren,
	started = started,
	ended = ended,
	floodGone = floodGone,
	droughtStarted = droughtStarted,
	droughtEnded = droughtEnded,
	landslideHit = landslideHit,
}

return Typhoon
