-- Tests for src/shared/Survival/Run.luau.

local Run = require("../src/shared/Survival/Run")

local CALM = { isTyphoon = false, isLastWeek = false }
local TYPHOON = { isTyphoon = true, isLastWeek = false }
local LAST_TYPHOON = { isTyphoon = true, isLastWeek = true }
local LAST_BREAK = { isTyphoon = false, isLastWeek = true }

return {
	["someone who is down has 30 seconds"] = function()
		local run = Run.new()
		assert(not Run.isTimeUp(run, 100), "time is up while standing")
		Run.knockDown(run, 100)
		assert(run.state == "Down" and not Run.isTimeUp(run, 129.9), "too early")
		assert(Run.isTimeUp(run, 130), "still down")
	end,

	["being helped up saves them"] = function()
		local run = Run.new()
		assert(Run.helpUp(run) == false, "helped someone who stands")
		Run.knockDown(run, 100)
		assert(Run.helpUp(run) and run.state == "Alive", "not helped")
		assert(not Run.isTimeUp(run, 200), "still counting down")
	end,

	["there is only one life"] = function()
		local run = Run.new()
		Run.die(run)
		assert(run.state == "Out", run.state)
		Run.knockDown(run, 1)
		assert(Run.helpUp(run) == false and run.state == "Out", "came back")
		assert(not Run.isTimeUp(run, 1000), "still counting down")
	end,

	["more than 60 seconds away in a last-week typhoon is too long"] = function()
		local run = Run.new()
		assert(not Run.away(run, 60, LAST_TYPHOON) and Run.away(run, 1, LAST_TYPHOON), "61")
		run = Run.new()
		assert(not Run.away(run, 31, LAST_TYPHOON) and Run.away(run, 30, LAST_TYPHOON), "31 + 30")
	end,

	["someone who first comes near the end was away until then"] = function()
		assert(not Run.isGone(Run.new(60)) and Run.isGone(Run.new(61)), "61")
		assert(not Run.isGone(Run.new()), "gone from the start")
		local run = Run.new(31)
		assert(Run.away(run, 30, LAST_TYPHOON), "forgot the time before they came")
	end,

	["only last-week typhoons count as time away"] = function()
		assert(Run.countsAway(LAST_TYPHOON))
		for _, calendar in { CALM, TYPHOON, LAST_BREAK } do
			assert(not Run.countsAway(calendar))
		end
	end,

	["being away at other times counts nothing"] = function()
		local run = Run.new()
		for _, calendar in { CALM, TYPHOON, LAST_BREAK } do
			assert(not Run.away(run, 1000, calendar), "counted")
		end
		assert(not Run.away(run, 60, LAST_TYPHOON), "remembered the calm days")
	end,
}
