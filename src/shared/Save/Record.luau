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
	-- What they were already paid for, once ever.
	achievements: { [string]: boolean },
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

-- Only what is a name with true.
local function readNames(stored: any): { [string]: boolean }
	local names: { [string]: boolean } = {}
	for name, isThere in if type(stored) == "table" then stored else {} do
		if isThere == true and type(name) == "string" then
			names[name] = true
		end
	end
	return names
end

-- A copy of what was stored, with anything broken repaired. Nil gives an empty record for someone new. After an
-- update, old matches still run for up to 2 hours, so what this version doesn't know stays in there.
function Record.read(stored: any): Record
	local old = if type(stored) == "table" then stored else {}
	local paid: { string } = {}
	for _, match in if type(old.paid) == "table" then old.paid else {} do
		if type(match) == "string" then
			table.insert(paid, match)
		end
	end
	local record: any = table.clone(old)
	record.version = if isAmount(old.version) then math.max(old.version, VERSION) else VERSION
	record.money = if isAmount(old.money) then old.money else 0
	record.classes = readNames(old.classes)
	record.class = if type(old.class) == "string" then old.class else Bonus.FREE
	record.paid = paid
	record.achievements = readNames(old.achievements)
	return record
end

function Record.owns(record: Record, class: string): boolean
	return class == Bonus.FREE or record.classes[class] == true
end

-- Bought, or from a game pass. `passes` has the ids of the classes they have a pass for.
function Record.has(record: Record, class: string, passes: { [string]: boolean }): boolean
	return Record.owns(record, class) or passes[class] == true
end

-- The class they play. The free one when they don't have their chosen one any more.
function Record.inUse(record: Record, passes: { [string]: boolean }): string
	local isKnown = Bonus.find(record.class) ~= nil
	return if isKnown and Record.has(record, record.class, passes) then record.class else Bonus.FREE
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

-- False when they already got it, or when there is nothing to pay.
function Record.achieve(record: Record, id: string, amount: number): boolean
	if not isAmount(amount) or record.achievements[id] then
		return false
	end
	record.money += amount
	record.achievements[id] = true
	return true
end

-- Takes the money, gives the class and chooses it. Returns what is wrong, and then changes nothing.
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
	record.class = id
	return nil
end

return Record
