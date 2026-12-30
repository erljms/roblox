--!strict
-- Pay for helping others, and for finding the merchant's lost dog with its discount in the store.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Money)
local HelpPay = require(ReplicatedStorage.Shared.Money.HelpPay)
local Messages = require(ReplicatedStorage.Shared.Money.Messages)
local Payouts = require(ReplicatedStorage.Shared.Money.Payouts)

local Accounts = require(script.Parent.Accounts)
local Building = require(script.Parent.Parent.Building)
local Survival = require(script.Parent.Parent.Survival)
local Typhoon = require(script.Parent.Parent.Typhoon)

local Rewards = {}

local UPDATE_SECONDS = 1

local help = HelpPay.new()
-- User id -> the day they found the dog, with the part of that day.
local foundDog: { [number]: number } = {}

local function today(): number
	return Typhoon.getDay() + Typhoon.getDayShare()
end

local function pay(userId: number, amount: number, text: string)
	if amount <= 0 or not Survival.isAlive(userId) then
		return
	end
	Accounts.add(userId, amount)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		Accounts.tell(player, `+{Payouts.peso(amount)}, {text}`)
	end
end

-- The share that goes off every price for this player.
function Rewards.discount(userId: number): number
	return if HelpPay.hasDiscount(foundDog[userId], today()) then Config.dog.discount else 0
end

local function show(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		player:SetAttribute(Messages.discount, Rewards.discount(userId))
	end
end

-- They finished the repair of a part of another team's house.
function Rewards.repaired(userId: number)
	pay(userId, help:repair(userId), "you repaired someone's house")
end

function Rewards.rescued(userId: number, helped: number)
	pay(userId, help:rescue(userId, helped), "you helped someone up")
end

function Rewards.dogFound(userId: number)
	foundDog[userId] = today()
	show(userId)
	local percent = math.round(Config.dog.discount * 100)
	pay(
		userId,
		Config.dog.pays,
		`you found the merchant's dog. The store is {percent}% off for a day`
	)
end

-- Nothing reports the dog yet, so only the test button calls dogFound. Island.dogFound comes with the brother's lost
-- dog. Then it needs one line in here: Island.dogFound:connect(Rewards.dogFound)
function Rewards.start()
	Building.repairedForOthers:connect(Rewards.repaired)
	Survival.helpedUp:connect(function(rescue)
		Rewards.rescued(rescue.helper, rescue.helped)
	end)
	Typhoon.ended:connect(function()
		help:nextTyphoon()
	end)
	task.spawn(function()
		while true do
			task.wait(UPDATE_SECONDS)
			for userId in foundDog do
				show(userId)
			end
		end
	end)
end

return Rewards
