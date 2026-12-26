--!strict
-- Test buttons for the weather. init only starts this while Debug.enabled is on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Typhoon)
local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local RateLimit = require(ReplicatedStorage.Shared.RateLimit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Clock = require(script.Parent.Clock)
local Crates = require(script.Parent.Crates)
local HouseFires = require(script.Parent.HouseFires)
local Match = require(script.Parent.Parent.Match)
local Notices = require(script.Parent.Notices)
local Slides = require(script.Parent.Slides)
local Stumbles = require(script.Parent.Stumbles)

local DebugTools = {}

local SPEEDS: { [number]: boolean } = { [1] = true, [10] = true, [60] = true }
local BUSY = "Other weather is going on. Press Skip ahead until it is calm"

-- As deep as a flood gets, with this many seconds until the rain ends and the water sinks.
local DEEP_SIGNAL, DEEP_SECONDS = 4, 60

local limit = RateLimit.new(5, 1)

-- Returns what to tell the player.
local function run(player: Player, tool: unknown, first: unknown, second: unknown): string?
	if tool == "Skip" then
		local event = Clock.skip()
		return if event then `Next: {event.kind} {event.number}` else "Nothing comes after this"
	elseif tool == "Speed" and type(first) == "number" and SPEEDS[first] then
		Clock.setSpeed(first)
		return `The weather runs {first} times as fast`
	elseif tool == "Typhoon" and type(first) == "number" and type(second) == "string" then
		local isSignal = first % 1 == 0 and first >= 1 and first <= Config.wind.strongest
		local rain = second :: Config.RainLength
		if not isSignal or Config.rainSeconds[rain] == nil then
			return nil
		end
		return if Clock.testTyphoon(first, rain)
			then `Signal {first} with {string.lower(second)} rain comes in {Config.signsBefore} seconds`
			else BUSY
	elseif tool == "DeepFlood" then
		return if Clock.testFlood(DEEP_SIGNAL, "Long", DEEP_SECONDS)
			then "The deepest flood. It sinks after 1 minute"
			else BUSY
	elseif tool == "Sea" then
		return if Clock.testSea()
			then "The sea goes out. In half a minute the sand is bare"
			else BUSY
	elseif tool == "Crates" and type(first) == "number" then
		if first % 1 ~= 0 or first < 1 or first > Config.wind.strongest then
			return nil
		end
		return Crates.test(player, first)
	elseif tool == "Drought" then
		return if Clock.testDrought() then "A drought comes in 1 minute" else BUSY
	elseif tool == "Fire" then
		for _, userId in Match.getTeam(player.UserId) do
			if HouseFires.test(userId) then
				return "Your house is on fire"
			end
		end
		return "Only in a drought, with a dry kogon or kahoy house"
	elseif tool == "Stumble" then
		Stumbles.stumble(player)
		return "You stumbled"
	elseif tool == "Landslide" then
		Slides.test()
		return "All landslides at once"
	end
	return nil
end

function DebugTools.start()
	Remotes.create(Messages.test).OnServerEvent:Connect(function(player, tool, first, second)
		if limit:allow(player.UserId, os.clock()) then
			local answer = run(player, tool, first, second)
			if answer then
				Notices.send(player, answer)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		limit:forget(player.UserId)
	end)
end

return DebugTools
