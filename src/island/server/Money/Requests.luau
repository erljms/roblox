--!strict
-- The only place that listens to clients about money. Every value they send is checked here, in Shop or in FishTrade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Money)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Messages = require(ReplicatedStorage.Shared.Money.Messages)
local RateLimit = require(ReplicatedStorage.Shared.RateLimit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Accounts = require(script.Parent.Accounts)
local DebugTools = require(script.Parent.DebugTools)
local FishTrade = require(script.Parent.FishTrade)
local Radio = require(script.Parent.Radio)
local Shop = require(script.Parent.Shop)

local Requests = {}

local limit = RateLimit.new(Config.requestLimit, Config.requestSeconds)

-- Returns what to tell the player, or nil.
local function handle(player: Player, action: any, value: any): string?
	if action == "Buy" then
		local text = Shop.buy(player, value)
		-- So a new radio tells its news right away.
		Radio.update(player)
		return text
	elseif action == "Sell" or action == "SellAll" then
		return FishTrade.sell(player, value, action == "SellAll")
	elseif action == "Bring" then
		return FishTrade.fill(player)
	elseif action == "Test" and Debug.enabled then
		return DebugTools.run(player, value)
	end
	return nil
end

function Requests.start()
	local function mayAsk(player: Player): boolean
		return limit:allow(player.UserId, os.clock())
	end
	Remotes.create(Messages.request).OnServerEvent:Connect(function(player, action, value)
		if mayAsk(player) then
			local text = handle(player, action, value)
			if text then
				Accounts.tell(player, text)
			end
		end
	end)
	Shop.start(mayAsk)
	Players.PlayerRemoving:Connect(function(player)
		limit:forget(player.UserId)
	end)
end

return Requests
