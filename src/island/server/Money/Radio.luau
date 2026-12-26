--!strict
-- Tells everyone who has a radio what is coming. The news only goes to them, never into attributes, because
-- anyone could read those.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Money)
local Forecast = require(ReplicatedStorage.Shared.Money.Forecast)
local Messages = require(ReplicatedStorage.Shared.Money.Messages)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Classes = require(script.Parent.Parent.Classes)
local Inventory = require(script.Parent.Parent.Inventory)
local Match = require(script.Parent.Parent.Match)
local Survival = require(script.Parent.Parent.Survival)
local Typhoon = require(script.Parent.Parent.Typhoon)

local Radio = {}

local newsRemote = Remotes.create(Messages.news)
-- User id -> what their screen shows now. Nil for no news.
local told: { [number]: Forecast.News } = {}

local function hasRadio(userId: number): boolean
	return Survival.isAlive(userId) and Inventory.count(userId, Config.radio.item) > 0
end

local function newsFor(userId: number): Forecast.News?
	local typhoon, typhoonIn = Typhoon.getNext()
	local drought, droughtIn = Typhoon.getNextDrought()
	return Forecast.news({
		typhoon = typhoon,
		typhoonIn = typhoonIn,
		isTyphoonNow = Typhoon.isActive(),
		drought = drought,
		droughtIn = droughtIn,
		lead = Classes.getBonus(userId, "ForecastLead"),
		now = Workspace:GetServerTimeNow(),
	})
end

-- Sends the news if it isn't what this player already knows. Call this too when someone just got a radio.
function Radio.update(player: Player)
	local userId = player.UserId
	local news = if hasRadio(userId) then newsFor(userId) else nil
	local before = told[userId]
	if Forecast.isSame(before, news) and not Forecast.hasMoved(before, news) then
		return
	end
	told[userId] = news :: any
	newsRemote:FireClient(player, news, false)
end

local function onUsed(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	if player and hasRadio(userId) then
		local news = newsFor(userId)
		told[userId] = news :: any
		newsRemote:FireClient(player, news, true)
	end
end

function Radio.start()
	Match.playerJoined:connect(function(player)
		-- Their screen starts empty again.
		told[player.UserId] = nil
		Radio.update(player)
	end)
	Inventory.itemUsed:connect(function(used)
		if used.itemId == Config.radio.item then
			onUsed(used.userId)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.radio.updateSeconds)
			for _, player in Match.getPlayers() do
				Radio.update(player)
			end
		end
	end)
end

return Radio
