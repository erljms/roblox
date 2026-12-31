--!strict
-- The only place that listens to clients about gathering and items. Every value they send is checked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bag = require(ReplicatedStorage.Shared.Resources.Bag)
local Config = require(ReplicatedStorage.Shared.Config.Resources)
local Crafting = require(ReplicatedStorage.Shared.Resources.Crafting)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local Gathering = require(ReplicatedStorage.Shared.Resources.Gathering)
local RateLimit = require(ReplicatedStorage.Shared.RateLimit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Bags = require(script.Parent.Bags)
local Classes = require(script.Parent.Parent.Classes)
local DebugTools = require(script.Parent.DebugTools)
local Fires = require(script.Parent.Fires)
local HeldItem = require(script.Parent.HeldItem)
local Match = require(script.Parent.Parent.Match)
local Spots = require(script.Parent.Spots)
local Swings = require(script.Parent.Swings)
local UseItem = require(script.Parent.UseItem)
local Where = require(script.Parent.Where)

local Requests = {}

local limit = RateLimit.new(Config.requestLimit, Config.requestSeconds)
local timer = Gathering.newTimer()
local noticeRemote: RemoteEvent
-- User id -> the part of a bonus piece they still get. Kept when they leave.
local saved: { [number]: number } = {}

local function gather(player: Player, position: Vector3, id: any): string?
	local userId = player.UserId
	local spot = Spots.get(id)
	if spot == nil then
		return nil
	end
	local rule = Config.spots[spot.kind]
	if (spot.place.Position - position).Magnitude > rule.reach + Config.reachSlack then
		return nil
	end
	local bag = Bags.get(userId)
	local swing = Gathering.swingFor(spot.kind, function(item)
		return bag:count(item)
	end)
	if swing == nil then
		return rule.needs
	elseif bag:space() < 1 then
		return "Your bag is full"
	elseif not timer:swing(userId, os.clock(), swing.seconds) then
		return nil
	end

	local pieces = 1
	if rule.isMined then
		pieces, saved[userId] =
			Gathering.withBonus(saved[userId] or 0, Classes.getBonus(userId, "MiningYield"))
	end
	Spots.takeOne(spot, position)
	Bags.give(userId, Gathering.itemFor(spot.kind, spot.look), pieces)
	HeldItem.show(userId, swing.tool)
	Swings.send(player, Gathering.styleFor(spot.kind, swing.tool), spot.root)
	return nil
end

local function fill(player: Player, position: Vector3): string?
	local userId = player.UserId
	if not Gathering.isAtRiver(position.X, position.Y, position.Z) then
		return nil
	elseif Bags.count(userId, "Balde") < 1 then
		return nil
	elseif not timer:swing(userId, os.clock(), Config.river.seconds) then
		return nil
	end
	Bags.take(userId, "Balde", 1)
	Bags.give(userId, "BaldeTubig", 1)
	HeldItem.show(userId, "BaldeTubig")
	Swings.send(player, "Pick", nil)
	return "Your balde is full of water"
end

local function craft(player: Player, position: Vector3, id: any, times: any): string?
	local recipe = Crafting.find(id)
	if recipe == nil or not Bag.isAmount(times) or times > Config.mostAtOnce then
		return nil
	end
	local problem = Crafting.make(Bags.get(player.UserId), recipe, times, Fires.isNear(position))
	if problem then
		return problem
	end
	Bags.changed(player.UserId)
	return `You made {recipe.amount * times} {Config.items[recipe.item].label}`
end

local function throwAway(player: Player, item: any, amount: any): string?
	if type(item) ~= "string" or Config.items[item] == nil or not Bag.isAmount(amount) then
		return nil
	elseif not Bag.takesRoom(item) then
		return "You can't throw this away"
	end
	Bags.take(player.UserId, item, amount)
	return nil
end

-- Returns what to tell the player, or nil.
local function handle(player: Player, action: any, value: any, amount: any): string?
	local position = Where.position(player)
	if position == nil then
		return nil
	elseif action == "Gather" then
		return gather(player, position, value)
	elseif action == "Fill" then
		return fill(player, position)
	elseif action == "Craft" then
		return craft(player, position, value, amount)
	elseif action == "Use" then
		if type(value) == "string" and Config.items[value] then
			return UseItem.use(player, value)
		end
	elseif action == "ThrowAway" then
		return throwAway(player, value, amount)
	elseif action == "Test" and Debug.enabled then
		return DebugTools.run(player, value)
	end
	return nil
end

-- Shows a line of text to a player.
function Requests.notify(player: Player, text: string)
	noticeRemote:FireClient(player, text)
end

function Requests.start()
	local requestRemote = Remotes.create("BagRequest")
	noticeRemote = Remotes.create("BagNotice")

	requestRemote.OnServerEvent:Connect(function(player, action, value, amount)
		local userId = player.UserId
		if not limit:allow(userId, os.clock()) or not Match.canAct(userId) then
			return
		end
		local text = handle(player, action, value, amount)
		if text then
			Requests.notify(player, text)
		end
	end)
	Match.playerJoined:connect(function(player)
		Bags.changed(player.UserId)
	end)
	Players.PlayerRemoving:Connect(function(player)
		limit:forget(player.UserId)
		timer:forget(player.UserId)
	end)
end

return Requests
