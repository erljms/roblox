-- Tests for src/shared/Survival/Run.luau.

local Run = require("../src/shared/Survival/Run")

local CALM = { isTyphoon = false, isLastWeek = false }
local TYPHOON = { isTyphoon = true, isLastWeek = false }
local LAST_TYPHOON = { isTyphoon = true, isLastWeek = true }
local LAST_BREAK = { isTyphoon = false, isLastWeek = true }

return {
	["someone who is down dies after 30 seconds"] = function()
		local run = Run.new()
		Run.knockDown(run, 100)
		assert(run.state == "Down" and Run.step(run, 129.9) == nil, "too early")
		assert(Run.step(run, 130) == "Die", "still down")
		Run.die(run, 130, CALM)
		assert(run.state == "Dead" and run.lives == 2, `{run.state}, {run.lives} lives`)
	end,

	["being helped up keeps the life"] = function()
		local run = Run.new()
		assert(Run.helpUp(run) == false, "helped someone who stands")
		Run.knockDown(run, 100)
		assert(Run.helpUp(run) and run.state == "Alive" and run.lives == 3, "not helped")
		assert(Run.step(run, 200) == nil, "still counting down")
	end,

	["dying on a calm day returns after 30 seconds, also when a typhoon starts"] = function()
		local run = Run.new()
		Run.die(run, 100, CALM)
		assert(Run.step(run, 129) == nil, "too early")
		assert(Run.step(run, 130) == "Return", "not back")
		-- Until there is a dry place.
		assert(run.state == "Dead" and Run.step(run, 140) == "Return", "gave up")
		Run.comeBack(run)
		assert(run.state == "Alive" and Run.step(run, 150) == nil, "not alive")
	end,

	["dying in a typhoon returns when it ends"] = function()
		local run = Run.new()
		Run.die(run, 100, TYPHOON)
		assert(run.endsAt == nil and Run.step(run, 1000) == nil, "came back during it")
		Run.typhoonEnded(run, 1000)
		assert(Run.step(run, 1000) == "Return", "not back")
	end,

	["the third death is the last"] = function()
		local run = Run.new()
		for _ = 1, 2 do
			Run.die(run, 0, CALM)
			assert(run.state == "Dead", run.state)
			Run.comeBack(run)
		end
		Run.die(run, 0, CALM)
		assert(run.state == "Out" and run.lives == 0, `{run.state}, {run.lives} lives`)
		assert(Run.step(run, 1000) == nil, "came back")
		Run.typhoonEnded(run, 1000)
		Run.comeBack(run)
		assert(run.state == "Out", "came back")
	end,

	["any death in the last week is the last"] = function()
		for _, calendar in { LAST_TYPHOON, LAST_BREAK } do
			local run = Run.new()
			Run.die(run, 0, calendar)
			assert(run.state == "Out" and run.lives == 0, `{run.state}, {run.lives} lives`)
		end
	end,

	["nobody dies twice"] = function()
		local run = Run.new()
		Run.die(run, 0, CALM)
		Run.die(run, 1, CALM)
		Run.knockDown(run, 1)
		assert(run.state == "Dead" and run.lives == 2, `{run.state}, {run.lives} lives`)
	end,

	["more than 60 seconds away in a last-week typhoon is too long"] = function()
		local run = Run.new()
		assert(not Run.away(run, 60, LAST_TYPHOON) and Run.away(run, 1, LAST_TYPHOON), "61")
		run = Run.new()
		assert(not Run.away(run, 31, LAST_TYPHOON) and Run.away(run, 30, LAST_TYPHOON), "31 + 30")
	end,

	["being away at other times counts nothing"] = function()
		local run = Run.new()
		for _, calendar in { CALM, TYPHOON, LAST_BREAK } do
			assert(not Run.away(run, 1000, calendar), "counted")
		end
		assert(not Run.away(run, 60, LAST_TYPHOON), "remembered the calm days")
	end,

	["where to come back"] = function()
		assert(Run.canReturn(true, false, false) == "Home", "not home")
		assert(Run.canReturn(true, true, false) == "Beach", "wet home")
		assert(Run.canReturn(false, false, false) == "Beach", "no home")
		assert(Run.canReturn(true, false, true) == "Home", "home is dry")
		assert(Run.canReturn(true, true, true) == nil, "both wet")
		assert(Run.canReturn(false, false, true) == nil, "wet beach")
	end,
}
