--!strict
-- What the weather is right now, for everything on this screen that shows it. The server writes a few
-- attributes, and this fills in the smooth changes between them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Beach = require(Shared:WaitForChild("Config"):WaitForChild("Beach"))
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Soil = require(Shared:WaitForChild("Island"):WaitForChild("Soil"))
local Rules = Shared:WaitForChild("Typhoon")
local Messages = require(Rules:WaitForChild("Messages"))

local Weather = {}

local look = Config.look
local MUDDY = 1

local storm, thunder, drought, mud = 0, 0, 0, 0
-- The signal of this typhoon, or of the last one while its sky clears up.
local strength = 1
-- How wet the soil got, and how long ago the last rain or water was there.
local soaked, secondsDry = 0, math.huge

local function read(name: string, default: number): number
	local value = Workspace:GetAttribute(name)
	return if type(value) == "number" then value else default
end

function Weather.state(): Messages.State
	return (Workspace:GetAttribute(Messages.state) or "Calm") :: Messages.State
end

function Weather.day(): number
	return read(Messages.day, 1)
end

-- 0 while there is no typhoon.
function Weather.signal(): number
	return read(Messages.signal, 0)
end

-- Where the wind blows to.
function Weather.windTo(): Vector3
	return Vector3.new(read(Messages.windX, 1), 0, read(Messages.windZ, 0))
end

-- The height of the flood, or nil when there is none.
function Weather.floodY(): number?
	local y = Workspace:GetAttribute(Messages.floodY)
	if type(y) ~= "number" then
		return nil
	end
	local seconds = Workspace:GetServerTimeNow() - read(Messages.floodAt, 0)
	local now = y + read(Messages.floodSpeed, 0) * math.max(seconds, 0)
	return math.clamp(now, Island.seaLevel, Island.maxFloodY)
end

-- How far the sea has sunk before a typhoon. 0 is the normal sea.
function Weather.seaDrop(): number
	local drop = Workspace:GetAttribute(Messages.seaDrop)
	if type(drop) ~= "number" then
		return 0
	end
	local seconds = Workspace:GetServerTimeNow() - read(Messages.seaDropAt, 0)
	local now = drop + read(Messages.seaDropSpeed, 0) * math.max(seconds, 0)
	return math.clamp(now, 0, Beach.sea.drop)
end

-- 0 on a clear day, 1 in the worst storm. Changes slowly.
function Weather.storm(): number
	return storm
end

-- 0 for plain rain, 1 for a thunderstorm, and in between while it changes.
function Weather.thunder(): number
	return thunder
end

-- Reads a list with one number for each signal, at a strength that changes slowly.
function Weather.bySignal(list: { number }): number
	local below = math.clamp(math.floor(strength), 1, #list)
	local above = math.min(below + 1, #list)
	return list[below] + (list[above] - list[below]) * (strength - below)
end

-- 0 or 1, and in between while it changes.
function Weather.drought(): number
	return drought
end

-- How muddy the water is, from 0 to 1.
function Weather.mud(): number
	return mud
end

-- How wet the soil is, from 0 to 1. The merchant comes back when it reaches 0.
function Weather.wetness(): number
	return soaked * Soil.wetness(secondsDry)
end

local function approach(from: number, to: number, step: number): number
	return from + math.clamp(to - from, -step, step)
end

RunService.Heartbeat:Connect(function(delta)
	local state = Weather.state()
	local target = look.storm[state] or 0
	if state == "Typhoon" then
		target += look.stormPerSignal * Weather.signal()
	end
	local step = delta / look.changeSeconds
	storm = approach(storm, math.min(target, 1), step)
	local isThunder = state == "Typhoon" and Weather.signal() >= look.thunderSignal
	thunder = approach(thunder, if isThunder then 1 else 0, delta / look.thunderSeconds)
	if Weather.signal() > 0 then
		-- Without a storm in the sky nobody sees this jump.
		strength = if storm <= 0
			then Weather.signal()
			else approach(strength, Weather.signal(), delta * 5 / look.thunderSeconds)
	end
	drought = approach(drought, if state == "Drought" then 1 else 0, step)
	if Soil.isSoaked(state, Weather.floodY()) then
		-- Goes on from how wet it still was.
		soaked = Weather.wetness()
		secondsDry = 0
		soaked = approach(soaked, 1, delta / Island.soil.wetSeconds)
	else
		secondsDry += delta
	end
	mud = approach(mud, if Weather.floodY() then MUDDY else 0, step)
end)

return Weather
