--!strict
-- What is around a player: water, wind, rain, a roof, fire and night. While testing, the test buttons can make
-- their own weather here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Survival)
local Messages = require(ReplicatedStorage.Shared.Survival.Messages)
local Run = require(ReplicatedStorage.Shared.Survival.Run)
local Sky = require(ReplicatedStorage.Shared.Survival.Sky)
local Vitals = require(ReplicatedStorage.Shared.Survival.Vitals)
local Water = require(ReplicatedStorage.Shared.Survival.Water)

local Building = require(script.Parent.Parent.Building)
local Inventory = require(script.Parent.Parent.Inventory)
local Island = require(script.Parent.Parent.Island)
local Typhoon = require(script.Parent.Parent.Typhoon)

-- The same for everyone at one moment, so it is looked up once per round.
export type Round = { fires: { Vector3 }, isNight: boolean, isTyphoon: boolean }
type TestWeather = {
	isTyphoon: boolean,
	isLastWeek: boolean,
	-- As a share of a day.
	skyAhead: number,
	wind: number?,
	floodY: number?,
}

local Around = {
	-- Only the test buttons change this.
	test = { isTyphoon = false, isLastWeek = false, skyAhead = 0 } :: TestWeather,
}

local startedAt = 0

function Around.start()
	startedAt = os.clock()
end

function Around.secondsPlayed(): number
	return os.clock() - startedAt
end

-- How much of the sky's day is over. Above 1 after the test button.
function Around.skyShare(): number
	return Typhoon.getDayShare() + Around.test.skyAhead
end

-- For testing: only the sky goes on, not the calendar. Screens add the same share.
function Around.skipSky(share: number)
	Around.test.skyAhead = (Around.test.skyAhead + share) % 1
	Workspace:SetAttribute(Messages.skyAhead, Around.test.skyAhead)
end

function Around.calendar(): Run.Calendar
	return {
		isTyphoon = Typhoon.isActive() or Around.test.isTyphoon,
		isLastWeek = Typhoon.getDay() >= Config.lastWeekDay or Around.test.isLastWeek,
	}
end

function Around.round(): Round
	local fires: { Vector3 } = {}
	for _, fire in Inventory.getFires() do
		table.insert(fires, fire:GetPivot().Position)
	end
	return {
		fires = fires,
		isNight = Sky.isNight(Around.skyShare()),
		isTyphoon = Around.calendar().isTyphoon,
	}
end

function Around.isFlooded(point: Vector3): boolean
	local testY = Around.test.floodY
	return Typhoon.getWaterDepth(point) > 0 or (testY ~= nil and point.Y < testY)
end

function Around.isInWater(point: Vector3): boolean
	return Around.isFlooded(point)
		or Water.isInCalmWater(point.X, point.Y, point.Z, Typhoon.getSeaY(point))
end

local function above(middle: Vector3, height: number): Vector3
	return middle + Vector3.yAxis * (height - Config.feetBelowMiddle)
end

-- `middle` is the middle of a character. Water counts from the knees.
function Around.isWading(middle: Vector3): boolean
	return Around.isInWater(above(middle, Config.kneeHeight))
end

local function isNearFire(position: Vector3, fires: { Vector3 }): boolean
	for _, fire in fires do
		if (fire - position).Magnitude <= Config.warm.fireReach then
			return true
		end
	end
	return false
end

function Around.look(middle: Vector3, round: Round): Vitals.Around
	local isIndoors = Building.isIndoors(middle)
	local isOutside = not isIndoors and not Island.isInCave(middle)
	return {
		isInWater = Around.isWading(middle),
		isUnderWater = Around.isInWater(above(middle, Config.headHeight)),
		isInRain = round.isTyphoon and isOutside,
		isIndoors = isIndoors,
		isNearFire = isNearFire(middle, round.fires),
		isNight = round.isNight,
		isOnBundok = Island.getArea(middle) == "Bundok",
		wind = if isOutside then Around.test.wind or Typhoon.getWind(middle) else 0,
	}
end

return Around
