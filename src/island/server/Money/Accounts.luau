--!strict
-- Everyone's money in this match, shown to them, and the pay for each typhoon. Kept by user id, so leaving and
-- rejoining changes nothing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Contracts)
local Messages = require(ReplicatedStorage.Shared.Money.Messages)
local Payouts = require(ReplicatedStorage.Shared.Money.Payouts)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Wallets = require(ReplicatedStorage.Shared.Money.Wallets)

local Match = require(script.Parent.Parent.Match)
local Survival = require(script.Parent.Parent.Survival)
local Typhoon = require(script.Parent.Parent.Typhoon)

local Accounts = {}

local wallets = Wallets.new()
local noticeRemote = Remotes.create(Messages.notice)

local function show(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		player:SetAttribute(Messages.balance, wallets:balance(userId))
	end
end

function Accounts.balance(userId: number): number
	return wallets:balance(userId)
end

function Accounts.add(userId: number, amount: number)
	wallets:add(userId, amount)
	show(userId)
end

function Accounts.spend(userId: number, amount: number): boolean
	local isPaid = wallets:spend(userId, amount)
	show(userId)
	return isPaid
end

-- Takes everything out, once their run is over.
function Accounts.close(userId: number): number
	local left = wallets:close(userId)
	show(userId)
	return left
end

function Accounts.tell(player: Player, text: string)
	noticeRemote:FireClient(player, text)
end

-- Survival hears about the end of the last typhoon first and ends the match, but only some seconds later. By then
-- everyone is paid, because nothing in here waits.
local function onTyphoonEnded(typhoon: Contracts.TyphoonInfo)
	for _, player in Match.getPlayers() do
		local userId = player.UserId
		if not Survival.isAlive(userId) or Match.isAway(userId) then
			continue
		end
		local amount = wallets:payTyphoon(userId, typhoon)
		if amount > 0 then
			show(userId)
			Accounts.tell(player, Payouts.message(amount, typhoon.signal, typhoon.rain))
		end
	end
end

function Accounts.start()
	Typhoon.ended:connect(onTyphoonEnded)
	-- Typhoon tells the player what they found.
	Typhoon.moneyFound:connect(function(found)
		Accounts.add(found.userId, found.amount)
	end)
	Match.playerJoined:connect(function(player)
		show(player.UserId)
	end)
end

return Accounts
