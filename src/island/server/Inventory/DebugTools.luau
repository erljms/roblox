--!strict
-- Test buttons for items, only while Debug.enabled is on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Resources)

local Bags = require(script.Parent.Bags)
local Spots = require(script.Parent.Spots)

local DebugTools = {}

local FREE: { [string]: number } = {
	Kahoy = 30,
	Bato = 15,
	Iron = 15,
	Kogon = 5,
	Brace = 2,
	Kamote = 2,
	-- One or more from each price group.
	Tilapia = 6,
	LapuLapu = 2,
	Tuna = 2,
	GoldenTilapia = 1,
	Medkit = 1,
	Radyo = 1,
}

-- Further than this, so pressing it again goes to another stone.
local OTHER_STONE = 30

local isFast = false

local function goToStone(player: Player): string
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character == nil or root == nil or not root:IsA("BasePart") then
		return "Not while you're dead"
	end
	local at = Spots.nextOf("Bato", root.Position, OTHER_STONE)
	if at == nil then
		return "There is no other stone"
	end
	-- Beside it and a bit up, because the hills are steep.
	local from = at + Vector3.new(6, 6, 0)
	character:PivotTo(CFrame.lookAt(from, Vector3.new(at.X, from.Y, at.Z)))
	return `A stone at x {math.round(at.X)}, z {math.round(at.Z)}`
end

-- Must be the same before and after fake requests.
local function printSnapshot(userId: number)
	local parts: { string } = {}
	for item, amount in Bags.get(userId):contents() do
		table.insert(parts, `{item} {amount}`)
	end
	table.sort(parts)
	print(`Bag snapshot: {table.concat(parts, ", ")}`)
end

function DebugTools.run(player: Player, tool: any): string?
	local userId = player.UserId
	local bag = Bags.get(userId)
	if tool == "BigBag" then
		local isBig = bag:limit() == Config.testBagLimit
		bag:setLimit(if isBig then Config.bagLimit else Config.testBagLimit)
		Bags.changed(userId)
		return `Your bag holds {bag:limit()} now`
	elseif tool == "Items" then
		for item, amount in FREE do
			Bags.give(userId, item, amount)
		end
		return "You got free items"
	elseif tool == "Empty" then
		Bags.clearCarried(userId)
		return "Your bag is empty, like after dying"
	elseif tool == "FastGrowing" then
		isFast = not isFast
		Spots.setFast(isFast)
		return if isFast
			then "Everything grows back in 5 seconds"
			else "Growing takes its normal time"
	elseif tool == "GoToStone" then
		return goToStone(player)
	elseif tool == "Snapshot" then
		printSnapshot(userId)
	end
	return nil
end

return DebugTools
