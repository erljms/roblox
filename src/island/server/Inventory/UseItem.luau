--!strict
-- What using an item does. Phases 5 and 6 listen to `itemUsed` for what it does to players and fires.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Resources)
local Signal = require(ReplicatedStorage.Shared.Signal)

local Bags = require(script.Parent.Bags)
local Fires = require(script.Parent.Fires)
local HeldItem = require(script.Parent.HeldItem)

local UseItem = {
	itemUsed = Signal.new() :: Signal.Signal<{ userId: number, itemId: string }>,
}

-- Returns what is wrong, or nil. Nothing in here waits, so an item can't be used twice.
local function apply(player: Player, item: string): string?
	local userId = player.UserId
	local use = Config.items[item].use
	if use == nil then
		return "You can't use this"
	elseif Bags.count(userId, item) < 1 then
		return "You don't have this"
	elseif use == "Eat" then
		local hunger = player:GetAttribute("Hunger")
		if type(hunger) == "number" and hunger >= Config.eatBelowHunger then
			return "You're not hungry"
		end
	elseif use == "PlaceFire" then
		local problem = Fires.place(player)
		if problem then
			return problem
		end
	elseif use == "LightTorch" then
		if HeldItem.hasTorch(userId) then
			return "Your sulo is still burning"
		end
		HeldItem.lightTorch(userId)
	end

	if use ~= "Signal" then
		Bags.take(userId, item, 1)
	end
	if use == "Splash" then
		Bags.give(userId, "Balde", 1)
	end
	return nil
end

function UseItem.use(player: Player, item: string): string?
	local problem = apply(player, item)
	if problem == nil then
		-- Survival knows what a fish does, whichever kind it is.
		local usedAs = Config.items[item].countsAs or item
		UseItem.itemUsed:fire({ userId = player.UserId, itemId = usedAs })
	end
	return problem
end

return UseItem
