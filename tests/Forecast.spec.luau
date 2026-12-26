-- Tests for src/shared/Money/Forecast.luau: what the radio tells, and when.

local Forecast = require("../src/shared/Money/Forecast")
local Survival = require("../src/shared/Config/Survival")

local LAST = Survival.lastTyphoon

local function facts(changes: { [string]: any }): Forecast.Facts
	local new: { [string]: any } = {
		typhoon = { number = 3, signal = 2, rain = "Normal" },
		typhoonIn = 10000,
		isTyphoonNow = false,
		drought = nil,
		droughtIn = math.huge,
		lead = 1,
		now = 5000,
	}
	for key, value in changes do
		new[key] = value
	end
	return new :: any
end

local function kindAt(changes: { [string]: any }): string
	local news = Forecast.news(facts(changes))
	return if news then news.kind else "Nothing"
end

return {
	["it is quiet until 5 minutes before a typhoon"] = function()
		assert(kindAt({ typhoonIn = 301 }) == "Nothing", "too early")
		assert(kindAt({ typhoonIn = 300 }) == "Forming", "not at 5 minutes")
		assert(kindAt({ typhoonIn = 181 }) == "Forming", "not at 181 seconds")
		assert(kindAt({ typhoonIn = 180 }) == "Typhoon", "not at 3 minutes")
		assert(kindAt({ typhoonIn = 1 }) == "Typhoon", "not until it starts")
	end,

	["a forming typhoon tells nothing about itself"] = function()
		local news = assert(Forecast.news(facts({ typhoonIn = 250 })), "nothing")
		for key in news :: any do
			assert(key == "kind" or key == "number", `it also tells {key}`)
		end
	end,

	["the full forecast tells the signal, the rain and the start"] = function()
		local news = assert(Forecast.news(facts({ typhoonIn = 170 })), "nothing")
		assert(news.signal == 2 and news.rain == "Normal", "wrong typhoon")
		assert(news.startsAt == 5170, tostring(news.startsAt))
	end,

	["the last typhoon is told as soon as the one before it is over"] = function()
		local last = { number = LAST, signal = 5, rain = "Long" }
		assert(kindAt({ typhoon = last, typhoonIn = 900 }) == "Typhoon", "not told")
		local early = { typhoon = last, typhoonIn = 900, isTyphoonNow = true }
		assert(kindAt(early) == "Nothing", "told during the one before")
		local before = { number = LAST - 1, signal = 5, rain = "Long" }
		assert(kindAt({ typhoon = before, typhoonIn = 900 }) == "Nothing", "told the wrong one")
	end,

	["nothing is left after the last typhoon"] = function()
		assert(kindAt({ typhoon = false, typhoonIn = math.huge }) == "Nothing", "told something")
	end,

	["a drought is told 3 minutes before"] = function()
		assert(kindAt({ drought = 1, droughtIn = 181 }) == "Nothing", "too early")
		local news = assert(Forecast.news(facts({ drought = 1, droughtIn = 180 })), "nothing")
		assert(news.kind == "Drought" and news.number == 1, news.kind)
		assert(news.startsAt == 5180, tostring(news.startsAt))
	end,

	["what comes first is told first"] = function()
		local both = { typhoonIn = 170, drought = 1, droughtIn = 100 }
		assert(kindAt(both) == "Drought", "the drought is sooner")
		both.droughtIn = 175
		assert(kindAt(both) == "Typhoon", "the typhoon is sooner")
	end,

	["a class bonus makes every time longer"] = function()
		assert(kindAt({ lead = 1.2, typhoonIn = 361 }) == "Nothing", "forming too early")
		assert(kindAt({ lead = 1.2, typhoonIn = 360 }) == "Forming", "forming")
		assert(kindAt({ lead = 1.2, typhoonIn = 216 }) == "Typhoon", "forecast")
		assert(kindAt({ lead = 1.2, drought = 1, droughtIn = 216 }) == "Drought", "drought")
	end,

	["the same news isn't told again while time passes"] = function()
		local first = Forecast.news(facts({ typhoonIn = 170, now = 5000 }))
		local later = Forecast.news(facts({ typhoonIn = 100.4, now = 5069.7 }))
		assert(Forecast.isSame(first, later) and not Forecast.hasMoved(first, later), "changed")
		assert(Forecast.isSame(nil, nil) and not Forecast.isSame(first, nil), "nil")
		assert(not Forecast.isSame(nil, first), "nil first")
	end,

	["another typhoon, signal, rain or kind is new"] = function()
		local first = Forecast.news(facts({ typhoonIn = 170 }))
		local others: { { [string]: any } } = {
			{ typhoonIn = 170, typhoon = { number = 4, signal = 2, rain = "Normal" } },
			{ typhoonIn = 170, typhoon = { number = 3, signal = 3, rain = "Normal" } },
			{ typhoonIn = 170, typhoon = { number = 3, signal = 2, rain = "Long" } },
			{ typhoonIn = 200 },
		}
		for index, other in others do
			assert(not Forecast.isSame(first, Forecast.news(facts(other))), `case {index}`)
		end
	end,

	["a start that moved is noticed"] = function()
		local first = Forecast.news(facts({ typhoonIn = 170 }))
		local moved = Forecast.news(facts({ typhoonIn = 150 }))
		assert(Forecast.isSame(first, moved) and Forecast.hasMoved(first, moved), "not noticed")
	end,

	["the words"] = function()
		local function say(changes: { [string]: any }, at: number): string
			return Forecast.describe(Forecast.news(facts(changes)), at)
		end
		local last = { typhoon = { number = LAST, signal = 5, rain = "Long" }, typhoonIn = 180 }
		local text = say(last, 5000)
		assert(
			text == "RADYO: Signal No. 5. Wind 185-250 kph. Rain for 6 minutes. In about 3 minutes.",
			text
		)
		text = say(last, 5115)
		assert(string.find(text, "In about 1 minute.", 1, true), text)
		text = say(last, 5160)
		assert(string.find(text, "In less than a minute.", 1, true), text)
		text = say({ typhoonIn = 250 }, 5000)
		assert(string.find(text, "May namumuo", 1, true), text)
		text = say({ drought = 2, droughtIn = 180 }, 5000)
		assert(string.find(text, "drought", 1, true), text)
		assert(string.find(text, "In about 3 minutes.", 1, true), text)
		assert(say({}, 5000) == "RADYO: No news right now.", say({}, 5000))
	end,
}
