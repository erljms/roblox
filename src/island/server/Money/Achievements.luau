--!strict
-- Things that pay once per player, ever. The money goes straight to what they have saved, so it is theirs whatever
-- happens in this match.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Money)
local Payouts = require(ReplicatedStorage.Shared.Money.Payouts)
local Resources = require(ReplicatedStorage.Shared.Config.Resources)
local SaveStore = require(ReplicatedStorage.Shared.Save.SaveStore)

local Accounts = require(script.Parent.Accounts)
local Inventory = require(script.Parent.Parent.Inventory)
local Match = require(script.Parent.Parent.Match)
local Savings = require(script.Parent.Savings)
local Survival = require(script.Parent.Parent.Survival)

local Achievements = {}

-- What this match already saved or is saving: user id -> ids.
local seen: { [number]: { [string]: boolean } } = {}

function Achievements.earn(userId: number, achievement: Config.Achievement)
	local mine = seen[userId] or {}
	seen[userId] = mine
	if mine[achievement.id] then
		return
	end
	mine[achievement.id] = true
	Savings.keepTrying(function()
		local result = SaveStore:achieve(userId, achievement.id, achievement.pays)
		local player = Players:GetPlayerByUserId(userId)
		if player and result == "Paid" then
			local pay = Payouts.peso(achievement.pays)
			Accounts.tell(player, `{achievement.text}! {pay} goes to your saved money`)
		elseif player and result == "Had" then
			Accounts.tell(player, `{achievement.text} again! It only pays the first time`)
		end
		return result ~= nil
	end)
end

local function check(userId: number)
	for _, achievement in Config.achievements do
		-- The bag doesn't know things that aren't in the game yet.
		if Resources.items[achievement.item] and Inventory.count(userId, achievement.item) > 0 then
			Achievements.earn(userId, achievement)
		end
	end
end

function Achievements.start()
	-- For who left right after finding something. Their bag stays until the match is over.
	Survival.runOver:connect(function(over)
		check(over.userId)
	end)
	task.spawn(function()
		while true do
			task.wait(Config.achievementSeconds)
			for _, player in Match.getPlayers() do
				check(player.UserId)
			end
		end
	end)
end

return Achievements
