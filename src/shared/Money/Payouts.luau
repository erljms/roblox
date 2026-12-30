--!strict
-- What living through a typhoon and winning pay, and how money is written.

local Config = require("../Config/Money")
local Contracts = require("../Contracts")

local Payouts = {}

function Payouts.amount(signal: number, rain: Contracts.RainLength): number
	local extra = if rain == "Long" then Config.longRainExtra else 0
	return math.round(Config.payouts[signal] * (1 + extra))
end

-- What goes to the lobby at the end of a run.
function Payouts.takeHome(left: number, won: boolean): number
	return left + (if won then Config.winBonus else 0)
end

-- Like ₱1,500.
function Payouts.peso(amount: number): string
	local backwards = string.reverse(string.format("%d", amount))
	local grouped = string.gsub(backwards, "(%d%d%d)", "%1,")
	local text = string.gsub(string.reverse(grouped), "^,", "")
	return `₱{text}`
end

function Payouts.message(amount: number, signal: number, rain: Contracts.RainLength): string
	local long = if rain == "Long" then " with long rain" else ""
	return `+{Payouts.peso(amount)}, you survived Signal No. {signal}{long}`
end

return Payouts
