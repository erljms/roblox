--!strict
-- Test buttons, only while Debug.enabled is on: every danger, night, the last week, and the end of the match.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Survival)
local Sky = require(ReplicatedStorage.Shared.Survival.Sky)

local Around = require(script.Parent.Around)
local Bodies = require(script.Parent.Bodies)
local Ending = require(script.Parent.Ending)
local Lives = require(script.Parent.Lives)
local People = require(script.Parent.People)

local DebugTools = {}

local WINDS = { 0, 3, 5 }
local DAMAGE = 30

local function flood(userId: number): string?
	local root = Bodies.root(userId)
	if root == nil then
		return nil
	end
	local feet = root.Position.Y - Config.feetBelowMiddle
	local floodY = Around.test.floodY
	if floodY == nil then
		Around.test.floodY = feet + Config.kneeHeight + 0.5
		return "Water to your knees here"
	elseif floodY < feet + Config.headHeight then
		Around.test.floodY = feet + Config.headHeight + 1
		return "Water over your head here"
	end
	Around.test.floodY = nil
	return "The water is gone"
end

local function nextWind(): string
	local index = table.find(WINDS, Around.test.wind or 0) or 1
	local wind = WINDS[index % #WINDS + 1]
	Around.test.wind = if wind > 0 then wind else nil
	return `Wind {wind} outside`
end

-- To the next sunset or sunrise.
local function skipSky(): string
	local played = Around.secondsPlayed()
	local wasNight = Sky.isNight(played)
	local now = played % (Config.daySeconds + Config.nightSeconds)
	local length = Config.daySeconds + if wasNight then Config.nightSeconds else 0
	Around.skip(length - now + 1)
	return if wasNight then "Morning" else "Night"
end

-- Must be the same before and after fake requests.
local function printSnapshot(person: People.Person)
	local run = person.run
	print(
		`Survival snapshot: {run.state}, {run.lives} lives, ended {person.hasEnded}, watching {person.watching}`
	)
end

function DebugTools.run(player: Player, person: People.Person, tool: any): string?
	if tool == "Hungry" then
		person.vitals.hunger = 0
		return "You are very hungry"
	elseif tool == "Flood" then
		return flood(player.UserId)
	elseif tool == "Wind" then
		return nextWind()
	elseif tool == "Sky" then
		return skipSky()
	elseif tool == "Hurt" then
		Lives.hurt(person, DAMAGE, "Fall")
	elseif tool == "KnockDown" then
		Lives.knockDown(person)
	elseif tool == "Typhoon" then
		local test = Around.test
		test.isTyphoon = not test.isTyphoon
		if test.isTyphoon then
			return "Cold typhoon rain outside, which you can't see yet"
		end
		Ending.typhoonEnded(1)
		return "The typhoon is over"
	elseif tool == "LastWeek" then
		Around.test.isLastWeek = not Around.test.isLastWeek
		return if Around.test.isLastWeek then "It is Day 294" else "It is before Day 294"
	elseif tool == "LastTyphoonEnds" then
		Ending.typhoonEnded(Config.lastTyphoon)
	elseif tool == "Snapshot" then
		printSnapshot(person)
	end
	return nil
end

return DebugTools
