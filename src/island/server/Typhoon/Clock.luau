--!strict
-- The match's clock. It knows the plan of the match, tells the other modules when something happens, and
-- shows the weather to the players' screens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Calendar = require(ReplicatedStorage.Shared.Typhoon.Calendar)
local Config = require(ReplicatedStorage.Shared.Config.Typhoon)
local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Flood = require(ReplicatedStorage.Shared.Typhoon.Flood)
local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Wind = require(ReplicatedStorage.Shared.Typhoon.Wind)

local Match = require(script.Parent.Parent.Match)

local Clock = {
	event = Signal.new() :: Signal.Signal<Calendar.Event>,
}

local random = Random.new()
local rains = Calendar.shuffleRain(function(highest)
	return random:NextInteger(1, highest)
end)
local plan = Calendar.plan(rains)

-- Match seconds at one moment of os.clock, and how fast they go. Only test buttons change the speed.
local passed, passedAt = 0, 0
local speed = 1
local isRunning = false
-- The next event in the plan.
local nextIndex = 1
-- Where the wind of this typhoon blows to, before the eye.
local windTo = Vector3.xAxis
local shownFlood: { speed: number }? = nil

function Clock.now(): number
	return if isRunning then passed + (os.clock() - passedAt) * speed else passed
end

function Clock.speed(): number
	return speed
end

function Clock.day(): number
	return Calendar.dayAt(plan, Clock.now())
end

function Clock.typhoon(): Calendar.Typhoon?
	return Calendar.typhoonAt(plan, Clock.now())
end

-- What other systems get to know about a typhoon.
function Clock.info(number: number): Contracts.TyphoonInfo
	local typhoon = plan.typhoons[number]
	return { number = number, signal = typhoon.signal, rain = typhoon.rain }
end

function Clock.nextTyphoon(): (Calendar.Typhoon?, number)
	local now = Clock.now()
	local typhoon = Calendar.nextTyphoon(plan, now)
	return typhoon, if typhoon then typhoon.startsAt - now else math.huge
end

function Clock.flood(): Flood.Level?
	local now = Clock.now()
	local typhoon = Calendar.floodAt(plan, now)
	return if typhoon then Flood.levelAt(typhoon, now) else nil
end

function Clock.caveWater(): Flood.Level?
	local now = Clock.now()
	local typhoon = Calendar.floodAt(plan, now)
	return if typhoon then Flood.caveLevelAt(typhoon, now) else nil
end

-- Where the wind blows to now.
function Clock.windTo(): Vector3
	local typhoon = Clock.typhoon()
	return if typhoon and Wind.isTurned(typhoon, Clock.now()) then -windTo else windTo
end

-- The signal of the wind that blows now. 0 in the eye and without a typhoon.
function Clock.windSignal(): number
	local typhoon = Clock.typhoon()
	if typhoon == nil or Wind.isEye(typhoon, Clock.now()) then
		return 0
	end
	return typhoon.signal
end

function Clock.state(): Messages.State
	local now = Clock.now()
	local typhoon = Calendar.typhoonAt(plan, now)
	if typhoon then
		return if Wind.isEye(typhoon, now) then "Eye" else "Typhoon"
	elseif Calendar.droughtAt(plan, now) then
		return "Drought"
	end
	local coming, seconds = Clock.nextTyphoon()
	if coming and seconds <= Config.sirenBefore then
		return "Siren"
	elseif Calendar.floodAt(plan, now) then
		return "Receding"
	elseif coming and seconds <= Config.signsBefore then
		return "Signs"
	end
	for _, drought in plan.droughts do
		if now < drought.startsAt and now >= drought.startsAt - Config.droughtWarningBefore then
			return "DroughtWarning"
		end
	end
	return "Calm"
end

-- Screens work out the height of the water in between, so this sends something only when its speed changes.
local function showFlood()
	local level = Clock.flood()
	if level == nil then
		shownFlood = nil
		Workspace:SetAttribute(Messages.floodY, nil)
		return
	end
	local realSpeed = level.speed * speed
	if shownFlood and math.abs(shownFlood.speed - realSpeed) < 0.0001 then
		return
	end
	shownFlood = { speed = realSpeed }
	Workspace:SetAttribute(Messages.floodSpeed, realSpeed)
	Workspace:SetAttribute(Messages.floodAt, Workspace:GetServerTimeNow())
	Workspace:SetAttribute(Messages.floodY, level.y)
end

local function show()
	local typhoon = Clock.typhoon()
	local direction = Clock.windTo()
	Workspace:SetAttribute(Messages.day, Clock.day())
	Workspace:SetAttribute(Messages.signal, if typhoon then typhoon.signal else 0)
	Workspace:SetAttribute(Messages.windX, direction.X)
	Workspace:SetAttribute(Messages.windZ, direction.Z)
	showFlood()
	-- Last, because screens react to this one and then read the others.
	Workspace:SetAttribute(Messages.state, Clock.state())
end

local function step()
	local now = Clock.now()
	while plan.events[nextIndex] and plan.events[nextIndex].at <= now do
		local event = plan.events[nextIndex]
		nextIndex += 1
		if event.kind == "Started" then
			local angle = random:NextNumber(0, 2 * math.pi)
			windTo = Vector3.new(math.cos(angle), 0, math.sin(angle))
		end
		-- Listeners that ask for the weather must already see the new one.
		show()
		Clock.event:fire(event)
	end
	show()
end

function Clock.start()
	show()
	-- Days start with the first player, not while the island is still empty.
	local stop: (() -> ())? = nil
	stop = Match.playerJoined:connect(function()
		if stop then
			stop()
		end
		if isRunning then
			return
		end
		passedAt = os.clock()
		isRunning = true
	end)
	task.spawn(function()
		while true do
			step()
			task.wait(Config.stepSeconds)
		end
	end)
end

-- The rest is only for the test buttons.

local function setClock(seconds: number)
	passed, passedAt = seconds, os.clock()
	nextIndex = 1
	while plan.events[nextIndex] and plan.events[nextIndex].at < seconds do
		nextIndex += 1
	end
	shownFlood = nil
end

function Clock.setSpeed(newSpeed: number)
	passed, passedAt = Clock.now(), os.clock()
	speed = newSpeed
	shownFlood = nil
end

-- Goes to just before the next thing that happens, and returns it.
function Clock.skip(): Calendar.Event?
	local event = plan.events[nextIndex]
	if event then
		setClock(event.at)
	end
	return event
end

local CAN_JUMP: { [string]: boolean } =
	{ Calm = true, Signs = true, Siren = true, DroughtWarning = true }
-- Tests don't use the last two typhoons, because the last one ends the match.
local LAST_TEST_TYPHOON = 8

-- Makes the next typhoon this one, and goes to its signs. False while there is other weather.
function Clock.testTyphoon(signal: number, rain: Config.RainLength): boolean
	if not CAN_JUMP[Clock.state()] then
		return false
	end
	local coming = Clock.nextTyphoon()
	local number = math.min(if coming then coming.number else LAST_TEST_TYPHOON, LAST_TEST_TYPHOON)
	local signals: { number } = {}
	for index, typhoon in plan.typhoons do
		signals[index] = typhoon.signal
	end
	signals[number] = signal
	rains[number] = rain
	plan = Calendar.plan(rains, signals)
	setClock(plan.typhoons[number].startsAt - Config.signsBefore)
	return true
end

-- Starts a typhoon, and goes on to this long before its rain ends, when its water is almost the highest.
function Clock.testFlood(signal: number, rain: Config.RainLength, secondsLeft: number): boolean
	if not Clock.testTyphoon(signal, rain) then
		return false
	end
	local typhoon = Clock.nextTyphoon()
	if typhoon then
		setClock(typhoon.startsAt)
		-- The plan still stands at "Started", so the other modules hear about this typhoon.
		passed = typhoon.endsAt - secondsLeft
	end
	return true
end

function Clock.testDrought(): boolean
	if not CAN_JUMP[Clock.state()] then
		return false
	end
	setClock(plan.droughts[1].startsAt - Config.droughtWarningBefore)
	return true
end

return Clock
