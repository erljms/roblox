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
local Tide = require(ReplicatedStorage.Shared.Typhoon.Tide)
local Wind = require(ReplicatedStorage.Shared.Typhoon.Wind)

local Match = require(script.Parent.Parent.Match)

local Clock = {
	event = Signal.new() :: Signal.Signal<Calendar.Event>,
}

-- Attributes that belong together, for showMoving.
local FLOOD = { value = Messages.floodY, speed = Messages.floodSpeed, at = Messages.floodAt }
local SEA_DROP =
	{ value = Messages.seaDrop, speed = Messages.seaDropSpeed, at = Messages.seaDropAt }
local DAY_SHARE =
	{ value = Messages.dayShare, speed = Messages.dayShareSpeed, at = Messages.dayShareAt }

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
-- The speeds that screens know, by attribute.
local shownSpeeds: { [string]: number } = {}
-- A smaller change of speed than this isn't sent.
local SPEED_STEP = 0.0001

function Clock.now(): number
	return if isRunning then passed + (os.clock() - passedAt) * speed else passed
end

function Clock.speed(): number
	return speed
end

function Clock.day(): number
	return Calendar.dayAt(plan, Clock.now())
end

function Clock.dayShare(): number
	return Calendar.dayTimeAt(plan, Clock.now()).share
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

function Clock.nextDrought(): (number?, number)
	local now = Clock.now()
	local drought = Calendar.nextDrought(plan, now)
	if drought == nil then
		return nil, math.huge
	end
	return drought.number, drought.startsAt - now
end

function Clock.flood(): Flood.Level?
	local now = Clock.now()
	local typhoon = Calendar.floodAt(plan, now)
	return if typhoon then Flood.levelAt(typhoon, now) else nil
end

-- How far the sea has sunk before a typhoon.
function Clock.seaDrop(): Flood.Level?
	local _, seconds = Clock.nextTyphoon()
	return Tide.dropAt(seconds)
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

-- Screens work out how a value goes on by themselves, so this sends one only when its speed changes. `matchSpeed`
-- is its change in one second of the match's clock.
local function showMoving(
	names: { value: string, speed: string, at: string },
	value: number,
	matchSpeed: number
)
	local realSpeed = if isRunning then matchSpeed * speed else 0
	local shown = shownSpeeds[names.value]
	if shown and math.abs(shown - realSpeed) < SPEED_STEP then
		return
	end
	shownSpeeds[names.value] = realSpeed
	Workspace:SetAttribute(names.speed, realSpeed)
	Workspace:SetAttribute(names.at, Workspace:GetServerTimeNow())
	Workspace:SetAttribute(names.value, value)
end

local function showLevel(names: { value: string, speed: string, at: string }, level: Flood.Level?)
	if level == nil then
		shownSpeeds[names.value] = nil
		Workspace:SetAttribute(names.value, nil)
		return
	end
	showMoving(names, level.y, level.speed)
end

local function showDayShare()
	local time = Calendar.dayTimeAt(plan, Clock.now())
	showMoving(DAY_SHARE, time.share, time.speed)
end

local function show()
	local typhoon = Clock.typhoon()
	local direction = Clock.windTo()
	Workspace:SetAttribute(Messages.day, Clock.day())
	Workspace:SetAttribute(Messages.signal, if typhoon then typhoon.signal else 0)
	Workspace:SetAttribute(Messages.windX, direction.X)
	Workspace:SetAttribute(Messages.windZ, direction.Z)
	showLevel(FLOOD, Clock.flood())
	showLevel(SEA_DROP, Clock.seaDrop())
	showDayShare()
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
	table.clear(shownSpeeds)
end

function Clock.setSpeed(newSpeed: number)
	passed, passedAt = Clock.now(), os.clock()
	speed = newSpeed
	table.clear(shownSpeeds)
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
local LAST_TEST_TYPHOON = #Config.typhoons - 2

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

-- Goes to the signs of the next typhoon, without changing which one it is.
function Clock.testSea(): boolean
	local coming = Clock.nextTyphoon()
	if coming == nil or Clock.state() ~= "Calm" then
		return false
	end
	setClock(coming.startsAt - Config.signsBefore)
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
