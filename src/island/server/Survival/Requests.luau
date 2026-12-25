--!strict
-- The only place that listens to clients about lives and watching. Every value they send is checked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Survival)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local RateLimit = require(ReplicatedStorage.Shared.RateLimit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local DebugTools = require(script.Parent.DebugTools)
local Helping = require(script.Parent.Helping)
local Inventory = require(script.Parent.Parent.Inventory)
local Lives = require(script.Parent.Lives)
local People = require(script.Parent.People)
local Vitals = require(ReplicatedStorage.Shared.Survival.Vitals)
local Watchers = require(script.Parent.Watchers)

local Requests = {}

local limit = RateLimit.new(Config.requestLimit, Config.requestSeconds)

-- Returns what to tell the player, or nil.
local function handle(person: People.Person, player: Player, action: any, value: any): string?
	local state = person.run.state
	if action == "GiveUp" then
		if state == "Down" then
			Lives.die(person)
		end
	elseif action == "Watch" then
		if (value == 1 or value == -1) and (state == "Dead" or state == "Out") then
			Watchers.update(person, value)
		end
	elseif action == "EndRun" then
		Lives.endRun(person)
	elseif action == "Test" and Debug.enabled then
		return DebugTools.run(player, person, value)
	end
	return nil
end

local function onItemUsed(userId: number, itemId: string): string?
	local person = People.get(userId)
	if person == nil or person.run.state ~= "Alive" then
		return nil
	elseif itemId == "Medkit" then
		return Helping.useMedkit(person)
	elseif Vitals.eat(person.vitals, itemId) then
		People.show(person)
	end
	return nil
end

function Requests.start()
	local requestRemote = Remotes.create("SurvivalRequest")
	local noticeRemote = Remotes.create("SurvivalNotice")

	requestRemote.OnServerEvent:Connect(function(player, action, value)
		local person = People.get(player.UserId)
		if person == nil or not person.isHere or not limit:allow(player.UserId, os.clock()) then
			return
		end
		local text = handle(person, player, action, value)
		if text then
			noticeRemote:FireClient(player, text)
		end
	end)
	Inventory.itemUsed:connect(function(used)
		local text = onItemUsed(used.userId, used.itemId)
		local player = Players:GetPlayerByUserId(used.userId)
		if text and player then
			noticeRemote:FireClient(player, text)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		limit:forget(player.UserId)
	end)
end

return Requests
