--!strict
-- What a radio tells its owner right now, and in which words.

local Config = require("../Config/Money")
local Contracts = require("../Contracts")
local Survival = require("../Config/Survival")
local Typhoon = require("../Config/Typhoon")
local Wind = require("../Typhoon/Wind")

export type Facts = {
	typhoon: Contracts.TyphoonInfo?,
	-- Seconds until it starts.
	typhoonIn: number,
	isTyphoonNow: boolean,
	drought: number?,
	droughtIn: number,
	-- The class bonus. Makes every time before a typhoon or drought longer.
	lead: number,
	-- The time on the server, which the screens know too.
	now: number,
}
-- "Forming" has only its number, so that a client can't find out more than the radio says.
export type News = {
	kind: "Forming" | "Typhoon" | "Drought",
	number: number,
	startsAt: number?,
	signal: number?,
	rain: Contracts.RainLength?,
}

local Forecast = {}

local rule = Config.radio

local function typhoonNews(facts: Facts): News?
	local typhoon = facts.typhoon
	if not typhoon then
		return nil
	end
	-- Players get all the time there is to prepare for the last one.
	local isLast = typhoon.number >= Survival.lastTyphoon and not facts.isTyphoonNow
	if isLast or facts.typhoonIn <= rule.forecastBefore * facts.lead then
		return {
			kind = "Typhoon",
			number = typhoon.number,
			startsAt = facts.now + facts.typhoonIn,
			signal = typhoon.signal,
			rain = typhoon.rain,
		}
	elseif facts.typhoonIn <= rule.formingBefore * facts.lead then
		return { kind = "Forming", number = typhoon.number }
	end
	return nil
end

local function droughtNews(facts: Facts): News?
	local drought = facts.drought
	if drought and facts.droughtIn <= rule.droughtBefore * facts.lead then
		return { kind = "Drought", number = drought, startsAt = facts.now + facts.droughtIn }
	end
	return nil
end

-- Nil when there is nothing to tell. What comes first is told first.
function Forecast.news(facts: Facts): News?
	local typhoon, drought = typhoonNews(facts), droughtNews(facts)
	if typhoon and drought then
		return if facts.droughtIn < facts.typhoonIn then drought else typhoon
	end
	return typhoon or drought
end

-- Whether both tell the same thing, apart from when it starts.
function Forecast.isSame(a: News?, b: News?): boolean
	if a == nil or b == nil then
		return a == b
	end
	return a.kind == b.kind and a.number == b.number and a.signal == b.signal and a.rain == b.rain
end

-- Whether the start is at another moment than the owner was told.
function Forecast.hasMoved(a: News?, b: News?): boolean
	local before, after = a and a.startsAt, b and b.startsAt
	if before == nil or after == nil then
		return before ~= after
	end
	return math.abs(before - after) > rule.startSlack
end

local function untilStart(news: News, now: number): string
	local minutes = math.round(((news.startsAt or now) - now) / 60)
	if minutes < 1 then
		return "In less than a minute."
	end
	return `In about {minutes} {if minutes == 1 then "minute" else "minutes"}.`
end

function Forecast.describe(news: News?, now: number): string
	if news == nil then
		return "RADYO: No news right now."
	elseif news.kind == "Forming" then
		return "RADYO: May namumuo. A typhoon is forming out at sea. More news soon."
	elseif news.kind == "Drought" then
		return `RADYO: A drought is coming. Dry houses can catch fire. {untilStart(news, now)}`
	end
	local signal = news.signal or 1
	local slowest, fastest = Wind.kph(signal)
	local rain: Contracts.RainLength = news.rain or "Normal"
	local rainMinutes = Typhoon.rainSeconds[rain] / 60
	return `RADYO: Signal No. {signal}. Wind {slowest}-{fastest} kph. Rain for {rainMinutes} minutes. `
		.. untilStart(news, now)
end

return Forecast
