--!strict
-- Takes what something costs out of a player's bag, all of it or nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Costs = require(ReplicatedStorage.Shared.Building.Costs)

local Inventory = require(script.Parent.Parent.Inventory)

local Payment = {}

-- Returns nil when paid, or what to tell the player.
function Payment.take(userId: number, cost: Costs.Cost): string?
	for item, amount in cost do
		if Inventory.count(userId, item) < amount then
			return `You need {Costs.describe(cost)}`
		end
	end
	local taken: Costs.Cost = {}
	for item, amount in cost do
		if not Inventory.take(userId, item, amount) then
			-- Can't happen after the check above, unless the bag changed its rules.
			for back, backAmount in taken do
				Inventory.give(userId, back, backAmount)
			end
			return `You need {Costs.describe(cost)}`
		end
		taken[item] = amount
	end
	return nil
end

return Payment
