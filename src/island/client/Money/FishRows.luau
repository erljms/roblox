--!strict
-- The store's list for selling: what the merchant asks for, and the fish in your bag. The server decides; this only
-- shows and asks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Money"))
local Messages = require(Shared:WaitForChild("Money"):WaitForChild("Messages"))
local Payouts = require(Shared:WaitForChild("Money"):WaitForChild("Payouts"))
local Selling = require(Shared:WaitForChild("Money"):WaitForChild("Selling"))
local Wanted = require(Shared:WaitForChild("Money"):WaitForChild("Wanted"))

local BagData = require(script.Parent.Parent:WaitForChild("Inventory"):WaitForChild("BagData"))
local StoreRow = require(script.Parent:WaitForChild("StoreRow"))

local FishRows = {}

local player = Players.LocalPlayer

-- How much money the merchant still pays for fish.
function FishRows.left(): number
	local value = player:GetAttribute(Messages.fishLeft)
	return if type(value) == "number" then value else Config.fish.limit
end

local function addWanted(list: Instance, send: (action: string, value: any) -> ())
	local kind = Selling.find(Workspace:GetAttribute(Messages.wantedItem))
	local amount = Workspace:GetAttribute(Messages.wantedAmount)
	if kind == nil or type(amount) ~= "number" then
		return
	end
	if player:GetAttribute(Messages.wantedDone) == true then
		StoreRow.add(list, 1, "Thanks for bringing it!\nThe merchant asks again after a storm", {})
		return
	end
	local has = BagData.count(kind.item)
	local pay = Payouts.peso(Wanted.pay(kind, amount))
	StoreRow.add(list, 1, `Wanted: {amount} {kind.label} for {pay}\nYou have {has}`, {
		{
			text = "Give",
			isReady = has >= amount,
			press = function()
				send("Bring", nil)
			end,
		},
	})
end

local function addFish(list: Instance, order: number, kind: Selling.Kind, has: number, send: any)
	local hasSoldGolden = player:GetAttribute(Messages.goldenSold) == true
	local most = Selling.most(kind, has, FishRows.left(), hasSoldGolden)
	local note = `You can sell {most} for {Payouts.peso(most * kind.price)}`
	if most == 0 then
		note = if Selling.isGolden(kind)
			then "Only one per match"
			else "Buys more after the next typhoon"
	end
	StoreRow.add(list, order, `{has} {kind.label}: {Payouts.peso(kind.price)} each\n{note}`, {
		{
			text = "Sell 1",
			isReady = most > 0,
			press = function()
				send("Sell", kind.item)
			end,
		},
		{
			text = "All",
			isReady = most > 0,
			press = function()
				send("SellAll", kind.item)
			end,
		},
	})
end

function FishRows.show(list: Instance, send: (action: string, value: any) -> ())
	addWanted(list, send)
	local hasAny = false
	for order, kind in Selling.kinds do
		local has = BagData.count(kind.item)
		if has > 0 then
			hasAny = true
			addFish(list, order + 1, kind, has, send)
		end
	end
	if not hasAny then
		StoreRow.add(list, 2, "You have no fish\nThe merchant buys what you catch", {})
	end
end

-- Calls `update` after every change of what the list shows, except the bag.
function FishRows.follow(update: () -> ())
	for _, name in { Messages.fishLeft, Messages.goldenSold, Messages.wantedDone } do
		player:GetAttributeChangedSignal(name):Connect(update)
	end
	for _, name in { Messages.wantedItem, Messages.wantedAmount } do
		Workspace:GetAttributeChangedSignal(name):Connect(update)
	end
end

return FishRows
