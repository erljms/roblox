--!strict
-- What a big flood leaves on the beach: crates with resources, and once in a while a treasure. Whoever opens one
-- first gets it. What is left is gone when the next siren sounds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeachShapes = require(ReplicatedStorage.Shared.Typhoon.BeachShapes)
local Config = require(ReplicatedStorage.Shared.Config.Beach)
local Loot = require(ReplicatedStorage.Shared.Typhoon.Loot)
local PlantCopy = require(ReplicatedStorage.Shared.Island.PlantCopy)
local Resources = require(ReplicatedStorage.Shared.Config.Resources)
local Signal = require(ReplicatedStorage.Shared.Signal)

local BeachFinds = require(script.Parent.BeachFinds)
local Clock = require(script.Parent.Clock)
local Inventory = require(script.Parent.Parent.Inventory)
local Match = require(script.Parent.Parent.Match)
local Notices = require(script.Parent.Notices)
local PlantModels = require(script.Parent.Parent.Island.PlantModels)

local Crates = {
	-- Typhoon passes it on to Money, which adds it to what the player has.
	moneyFound = Signal.new() :: Signal.Signal<{ userId: number, amount: number }>,
}

local rule = Config.crates
-- The sea put them down a little crooked, and a bit into the sand.
local LEAN = math.rad(4)
local SUNK = -0.25

local random = Random.new()
local models: Folder? = nil
local removers: { () -> () } = {}

local function nextNumber(): number
	return random:NextNumber()
end

local function tell(player: Player, found: { string })
	Notices.send(player, `You found {table.concat(found, ", ")}`)
end

-- Gives what fits. The rest stays in the crate for whoever comes next.
local function openCrate(player: Player, piles: { Loot.Pile }, money: number)
	local found: { string } = {}
	for index = #piles, 1, -1 do
		local pile = piles[index]
		local got = Inventory.give(player.UserId, pile.item, pile.amount)
		if got > 0 then
			table.insert(found, `{got} {Resources.items[pile.item].label}`)
		end
		pile.amount -= got
		if pile.amount <= 0 then
			table.remove(piles, index)
		end
	end
	if money > 0 then
		Crates.moneyFound:fire({ userId = player.UserId, amount = money })
		table.insert(found, `₱{money}`)
	end
	if #found == 0 then
		Notices.send(player, "Your bag is full")
	else
		tell(player, found)
	end
end

local function add(name: string, look: string, at: Vector3, take: (Player) -> boolean): boolean
	local template = models and models:FindFirstChild(look)
	local place = BeachFinds.placeNear(at, rule.spread, rule.inland)
	if template == nil or place == nil then
		return false
	end
	local lean = CFrame.Angles(random:NextNumber(-LEAN, LEAN), 0, random:NextNumber(-LEAN, LEAN))
	table.insert(
		removers,
		BeachFinds.add({
			name = name,
			action = "Buksan",
			holdSeconds = rule.holdSeconds,
			model = PlantCopy.make(
				template :: PVInstance,
				place * CFrame.new(0, SUNK, 0) * lean,
				1
			),
			place = place,
			take = take,
		})
	)
	return true
end

local function addCrate(signal: number, at: Vector3): boolean
	local piles = Loot.crate(signal, nextNumber)
	local money = Loot.crateMoney(signal)
	return add("Crate", "Crate", at, function(player)
		openCrate(player, piles, money)
		-- Only the first one who opens it gets the money.
		money = 0
		return #piles == 0
	end)
end

local function addTreasure(signal: number, at: Vector3)
	add("Treasure", "Treasure", at, function(player)
		local amount = Config.money.inTreasure[signal]
		Crates.moneyFound:fire({ userId = player.UserId, amount = amount })
		tell(player, { `a treasure with ₱{amount}` })
		return true
	end)
end

local function clear()
	for _, remove in removers do
		remove()
	end
	table.clear(removers)
end

local function washAshore(signal: number)
	local positions = BeachFinds.positions()
	if #positions == 0 then
		return
	end
	local count = 0
	for index = 1, Loot.crateCount(#positions) do
		if addCrate(signal, positions[(index - 1) % #positions + 1]) then
			count += 1
		end
	end
	if Loot.hasTreasure(signal, nextNumber()) then
		addTreasure(signal, positions[random:NextInteger(1, #positions)])
	end
	if count > 0 then
		for _, player in Match.getPlayers() do
			Notices.send(player, "The flood left crates on the beach. Look for the orange floats")
		end
	end
end

-- For the test buttons: crates like after a typhoon with this signal, near this player.
function Crates.test(player: Player, signal: number): string
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return "You are not on the island"
	end
	clear()
	local count = 0
	for _ = 1, rule.least do
		if addCrate(signal, root.Position) then
			count += 1
		end
	end
	return `{count} crates from a Signal {signal} flood, on the beach closest to you`
end

function Crates.start()
	BeachFinds.start()
	task.spawn(function()
		models = PlantModels.build(BeachShapes)
	end)
	Clock.event:connect(function(event)
		if event.kind == "Siren" then
			clear()
		elseif event.kind == "FloodGone" then
			local typhoon = Clock.info(event.number)
			if Loot.isBigFlood(typhoon.signal, typhoon.rain) then
				washAshore(typhoon.signal)
			end
		end
	end)
end

return Crates
