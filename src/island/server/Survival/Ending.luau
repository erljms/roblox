--!strict
-- Decides when the match is over and who won, once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Survival)
local MatchEnd = require(ReplicatedStorage.Shared.Survival.MatchEnd)
local Run = require(ReplicatedStorage.Shared.Survival.Run)

local Around = require(script.Parent.Around)
local Lives = require(script.Parent.Lives)
local Match = require(script.Parent.Parent.Match)
local People = require(script.Parent.People)
local Typhoon = require(script.Parent.Parent.Typhoon)

local Ending = {}

-- How long nobody who can still win has been here.
local secondsWithoutAnyone = 0

local function finish(winners: { number })
	if Lives.isFrozen then
		return
	end
	Lives.isFrozen = true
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
		return
	end
	-- They come back a moment later, after Phase 7 has paid everyone who stayed alive.
	for _, person in People.all() do
		Run.typhoonEnded(person.run, Workspace:GetServerTimeNow())
		People.show(person)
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
			Lives.finishRun(person, false)
		end
	end)
end

return Ending
