--!strict
-- What a player takes to the lobby when their run is over: the money they have left, plus the win bonus. It belongs to
-- the match, not to the player's connection, so whoever left gets it too.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Money)
local Messages = require(ReplicatedStorage.Shared.Money.Messages)
local Payouts = require(ReplicatedStorage.Shared.Money.Payouts)
local SaveStore = require(ReplicatedStorage.Shared.Save.SaveStore)

local Accounts = require(script.Parent.Accounts)
local Survival = require(script.Parent.Parent.Survival)

local Savings = {}

-- One server runs one match, so its own id is enough to pay each player once.
local MATCH = HttpService:GenerateGUID(false)

local rule = Config.saving
-- Saves that aren't done.
local unsaved = 0

-- Calls `save` until it returns true. A closing server waits for it.
function Savings.keepTrying(save: () -> boolean)
	unsaved += 1
	task.spawn(function()
		while not save() do
			task.wait(rule.againSeconds)
		end
		unsaved -= 1
	end)
end

local function onRunOver(over: { userId: number, won: boolean })
	local userId = over.userId
	local amount = Payouts.takeHome(Accounts.close(userId), over.won)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		player:SetAttribute(Messages.takenHome, amount)
	end
	if amount <= 0 then
		return
	end
	Savings.keepTrying(function()
		return SaveStore:pay(userId, MATCH, amount)
	end)
	if player then
		Accounts.tell(player, `{Payouts.peso(amount)} goes to your saved money`)
	end
end

function Savings.start()
	Survival.runOver:connect(onRunOver)
	-- When nobody is left, Survival ends every run in its own BindToClose, and Roblox runs them side by side.
	game:BindToClose(function()
		local waited = 0
		repeat
			waited += task.wait()
		until (waited > 1 and unsaved == 0) or waited > rule.closingSeconds
		if unsaved > 0 then
			warn(`The server closed before {unsaved} players' money was saved`)
		end
	end)
end

return Savings
