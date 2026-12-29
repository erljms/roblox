--!strict
-- The 50-day clock, typhoons, wind, flood, landslides and droughts. This file has the functions other systems
-- use; the work is in the modules inside.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Signal = require(ReplicatedStorage.Shared.Signal)

local CaveWater = require(script.CaveWater)
local Clock = require(script.Clock)
local Crates = require(script.Crates)
local DebugTools = require(script.DebugTools)
local HouseFires = require(script.HouseFires)
local HouseWeather = require(script.HouseWeather)
local Notices = require(script.Notices)
local Outdoors = require(script.Outdoors)
local Sea = require(script.Sea)
local Slides = require(script.Slides)

local siren = Signal.new() :: Signal.Signal<Contracts.TyphoonInfo>
local started = Signal.new() :: Signal.Signal<Contracts.TyphoonInfo>
local ended = Signal.new() :: Signal.Signal<Contracts.TyphoonInfo>
local floodGone = Signal.new() :: Signal.Signal<Contracts.TyphoonInfo>
local droughtStarted = Signal.new() :: Signal.Signal<number>
local droughtEnded = Signal.new() :: Signal.Signal<number>

-- Nothing fires it yet: the crates and the treasure on the beach will.
local moneyFound = Signal.new() :: Signal.Signal<{ userId: number, amount: number }>

local ofTyphoon: { [string]: Signal.Signal<Contracts.TyphoonInfo> } = {
	Siren = siren,
	Started = started,
	Ended = ended,
	FloodGone = floodGone,
}
local ofDrought: { [string]: Signal.Signal<number> } = {
	DroughtStarted = droughtStarted,
	DroughtEnded = droughtEnded,
}

local Typhoon: Contracts.Typhoon = {
	start = function()
		-- Our own modules listen first, so houses are up to date when another system hears about it.
		Notices.start()
		HouseWeather.start()
		HouseFires.start()
		Slides.start()
		CaveWater.start()
		Outdoors.start()
		Sea.start()
		Crates.start()
		if Debug.enabled then
			DebugTools.start()
		end
		Clock.event:connect(function(event)
			local typhoonSignal, droughtSignal = ofTyphoon[event.kind], ofDrought[event.kind]
			if typhoonSignal then
				typhoonSignal:fire(Clock.info(event.number))
			elseif droughtSignal then
				droughtSignal:fire(event.number)
			end
		end)
		Clock.start()
	end,

	getDay = Clock.day,
	getDayShare = Clock.dayShare,
	getNextDrought = Clock.nextDrought,

	isActive = function()
		return Clock.typhoon() ~= nil
	end,

	getWaterDepth = Outdoors.waterDepth,
	getWind = Outdoors.wind,

	getNext = function()
		local coming, seconds = Clock.nextTyphoon()
		if coming == nil then
			return nil, math.huge
		end
		return Clock.info(coming.number), seconds
	end,

	siren = siren,
	started = started,
	ended = ended,
	floodGone = floodGone,
	droughtStarted = droughtStarted,
	droughtEnded = droughtEnded,
	landslideHit = Slides.hit,
	moneyFound = moneyFound,
}

return Typhoon
