--!strict
-- What the merchant asks for on a visit, such as 5 tilapia. It is the same for everyone.

local Config = require("../Config/Money")
local Selling = require("./Selling")

export type Want = { kind: Selling.Kind, amount: number }

local Wanted = {}

function Wanted.pay(kind: Selling.Kind, amount: number): number
	return math.round(kind.price * amount * (1 + Config.wanted.extra))
end

-- The two shares are random numbers from 0 to just under 1. `before` is the item of the last visit. Nil when there is
-- nothing he could ask for.
function Wanted.pick(
	kinds: { Selling.Kind },
	before: string?,
	kindShare: number,
	amountShare: number
): Want?
	local choices: { Selling.Kind } = {}
	local same: Selling.Kind? = nil
	for _, kind in kinds do
		if Config.wanted.amounts[kind.tier] == nil then
			continue
		elseif kind.item == before then
			same = kind
		else
			table.insert(choices, kind)
		end
	end
	local kind = if #choices > 0 then choices[1 + math.floor(kindShare * #choices)] else same
	if kind == nil then
		return nil
	end
	local amounts = Config.wanted.amounts[kind.tier]
	local fewest, most = amounts[1], amounts[2]
	return { kind = kind, amount = fewest + math.floor(amountShare * (most - fewest + 1)) }
end

return Wanted
