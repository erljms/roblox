--!strict
-- Which class gives which bonus.

local Classes = require("../Config/Classes")
local Contracts = require("../Contracts")

local Bonus = {
	-- The class that everyone has.
	FREE = Classes[1].id,
	-- An attribute on each player on the island: their class.
	ATTRIBUTE = "Class",
}

-- Takes anything, because clients send ids. Nil when there is no such class.
function Bonus.find(id: any): Classes.Class?
	for _, class in Classes do
		if class.id == id then
			return class
		end
	end
	return nil
end

-- A multiplier. 1 when there is no bonus.
function Bonus.of(id: string, bonus: Contracts.BonusId): number
	local class = Bonus.find(id)
	return if class then class.bonuses[bonus] or 1 else 1
end

return Bonus
