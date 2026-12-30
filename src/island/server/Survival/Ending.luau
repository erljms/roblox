--!strict
-- Decides when the match is over and who won, once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Survival)
local MatchEnd = require(ReplicatedStorage.Shared.Survival.MatchEnd)

local Around = require(script.Parent.Around)
local Lives = require(script.Parent.Lives)
local Match = require(script.Parent.Parent.Match)
local People = require(script.Parent.People)
local Typhoon = require(script.Parent.Parent.Typhoon)

local Ending = {}

-- How long nobody who can still win has been here.
local secondsWithoutAnyone = 0
-- Known a few seconds before the match ends, and the server can close in between.
local knownWinners: { number } = {}

local function finish(winners: { number })
	if Lives.isFrozen then
		return
	end
	Lives.isFrozen = true
	knownWinners = winners
	task.delay(Config.finishSeconds, function()
		for userId, person in People.all() do
			Lives.finishRun(person, table.find(winners, userId) ~= nil)
		end
		Match.finish(winners)
	end)
end

function Ending.typhoonEnded(number: number)
	if number >= Config.lastTyphoon then
		finish(MatchEnd.winners(People.summary()))
	end
end

function Ending.update(seconds: number)
	local people = People.summary()
	secondsWithoutAnyone = if MatchEnd.isEmpty(people) then secondsWithoutAnyone + seconds else 0
	-- At the very start others may still be loading.
	local hasStarted = Around.secondsPlayed() >= Config.emptyMatchSeconds
	if hasStarted and MatchEnd.isOver(people, secondsWithoutAnyone) then
		finish({})
	end
end

function Ending.start()
	Typhoon.ended:connect(function(info)
		Ending.typhoonEnded(info.number)
	end)
	-- Roblox closes the server when nobody is left, and the match ends with it.
	game:BindToClose(function()
		for _, person in People.all() do
			Lives.finishRun(person, table.find(knownWinners, person.userId) ~= nil)
		end
	end)
end

return Ending
