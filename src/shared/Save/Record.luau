--!strict
-- What we save for each player, and the only ways it changes. Plain rules, so the tests can check them.

local Bonus = require("../Classes/Bonus")

export type Record = {
	-- For later changes to what is in here.
	version: number,
	money: number,
	-- Bought with money. Classes from a game pass aren't saved, because a pass can be refunded.
	classes: { [string]: boolean },
	-- The chosen one. It can also come from a game pass.
	class: string,
	-- The last matches that paid, so none pays twice.
	paid: { string },
}
export type Problem = "Unknown" | "Owned" | "TooExpensive"

local Record = {}

local VERSION = 1
-- Far more than the matches that can still be saving at the same time.
local MOST_PAID = 20

local function isAmount(amount: any): boolean
	-- Also false for a number that isn't one, because every comparison with it is.
	return type(amount) == "number" and amount > 0 and amount < math.huge and amount % 1 == 0
end

-- A copy of what was stored, without anything broken. Nil gives an empty record for someone new.
function Record.read(stored: any): Record
	local old = if type(stored) == "table" then stored else {}
	local classes: { [string]: boolean } = {}
	for id, isOwned in if type(old.classes) == "table" then old.classes else {} do
		if isOwned == true and Bonus.find(id) then
			classes[id] = true
		end
	end
	local paid: { string } = {}
	for _, match in if type(old.paid) == "table" then old.paid else {} do
		if type(match) == "string" then
			table.insert(paid, match)
		end
	end
	return {
		version = VERSION,
		money = if isAmount(old.money) then old.money else 0,
		classes = classes,
		class = if Bonus.find(old.class) then old.class else Bonus.FREE,
		paid = paid,
	}
end

function Record.owns(record: Record, class: string): boolean
	return class == Bonus.FREE or record.classes[class] == true
end

-- False when this match already paid, or when there is nothing to pay.
function Record.pay(record: Record, match: string, amount: number): boolean
	if not isAmount(amount) or table.find(record.paid, match) then
		return false
	end
	record.money += amount
	table.insert(record.paid, match)
	while #record.paid > MOST_PAID do
		table.remove(record.paid, 1)
	end
	return true
end

-- Takes the money and gives the class. Returns what is wrong, and then changes nothing.
function Record.buy(record: Record, id: string): Problem?
	local class = Bonus.find(id)
	if class == nil then
		return "Unknown"
	elseif Record.owns(record, id) then
		return "Owned"
	elseif record.money < class.price then
		return "TooExpensive"
	end
	record.money -= class.price
	record.classes[id] = true
	return nil
end

return Record
