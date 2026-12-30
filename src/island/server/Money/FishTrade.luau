--!strict
-- Selling fish to the merchant, and what he asks for on each visit. A client only says which fish.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Messages = require(ReplicatedStorage.Shared.Money.Messages)
local Payouts = require(ReplicatedStorage.Shared.Money.Payouts)
local Sales = require(ReplicatedStorage.Shared.Money.Sales)
local Selling = require(ReplicatedStorage.Shared.Money.Selling)
local Store = require(ReplicatedStorage.Shared.Money.Store)
local Wanted = require(ReplicatedStorage.Shared.Money.Wanted)

local Accounts = require(script.Parent.Accounts)
local Inventory = require(script.Parent.Parent.Inventory)
local Match = require(script.Parent.Parent.Match)
local Shop = require(script.Parent.Shop)
local Typhoon = require(script.Parent.Parent.Typhoon)

local FishTrade = {}

local random = Random.new()
local sales = Sales.new()
local want: Wanted.Want? = nil

-- For the store's screen.
local function show(player: Player)
	local userId = player.UserId
	player:SetAttribute(Messages.fishLeft, sales:left(userId))
	player:SetAttribute(Messages.goldenSold, sales:hasSoldGolden(userId))
	player:SetAttribute(Messages.wantedDone, sales:hasFilled(userId))
end

local function showAll()
	for _, player in Players:GetPlayers() do
		show(player)
	end
end

-- Returns what to tell the player, or nil. Nothing in these two waits, so the same fish can't be sold twice.
function FishTrade.sell(player: Player, id: any, isAll: boolean): string?
	local userId = player.UserId
	local kind = Selling.find(id)
	if kind == nil then
		return nil
	end
	local has = Inventory.count(userId, kind.item)
	local problem = Store.visitProblem(Shop.visitor(player))
	if problem then
		return problem
	elseif has == 0 then
		return `You have no {kind.label}`
	end
	local most = sales:most(userId, kind, has)
	if most == 0 then
		return if Selling.isGolden(kind)
			then "The merchant only buys one of these from you"
			else "The merchant buys more fish after the next typhoon"
	end
	local amount = if isAll then most else 1
	if not Inventory.take(userId, kind.item, amount) then
		return nil
	end
	local pay = sales:sell(userId, kind, amount)
	Accounts.add(userId, pay)
	show(player)
	return `You sold {amount} {kind.label} for {Payouts.peso(pay)}`
end

-- Gives the merchant what he asks for.
function FishTrade.fill(player: Player): string?
	local userId = player.UserId
	local problem = Store.visitProblem(Shop.visitor(player))
	local asked = want
	if problem then
		return problem
	elseif asked == nil then
		return nil
	elseif sales:hasFilled(userId) then
		return "You already brought it. The merchant asks again after the next storm"
	elseif not Inventory.take(userId, asked.kind.item, asked.amount) then
		return `Bring {asked.amount} {asked.kind.label}`
	end
	sales:fill(userId)
	local pay = Wanted.pay(asked.kind, asked.amount)
	Accounts.add(userId, pay)
	show(player)
	return `Thanks! You got {Payouts.peso(pay)}`
end

-- The merchant is back, with something else he wants.
function FishTrade.nextVisit()
	local before = if want then want.kind.item else nil
	want = Wanted.pick(Selling.kinds, before, random:NextNumber(), random:NextNumber())
	sales:nextVisit()
	Workspace:SetAttribute(Messages.wantedItem, if want then want.kind.item else nil)
	Workspace:SetAttribute(Messages.wantedAmount, if want then want.amount else nil)
	showAll()
end

function FishTrade.start()
	Shop.opened:connect(FishTrade.nextVisit)
	Typhoon.ended:connect(function()
		sales:nextTyphoon()
		showAll()
	end)
	Match.playerJoined:connect(show)
end

return FishTrade
