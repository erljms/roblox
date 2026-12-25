--!strict
-- Everyone's bag. Kept by user id, so leaving and rejoining changes nothing. Tells each player what's in
-- theirs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bag = require(ReplicatedStorage.Shared.Resources.Bag)
local Config = require(ReplicatedStorage.Shared.Config.Resources)
local Messages = require(ReplicatedStorage.Shared.Resources.Messages)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Bags = {}

local bags: { [number]: Bag.Bag } = {}
-- Players who will hear about their bag at the end of this frame.
local waiting: { [number]: boolean } = {}
local stateRemote = Remotes.create("BagState")

local function get(userId: number): Bag.Bag
	local bag = bags[userId]
	if bag == nil then
		local new = Bag.new(Config.bagLimit)
		new:put(Config.startingItem, 1)
		bags[userId] = new
		return new
	end
	return bag
end
Bags.get = get

-- Call this after changing a bag. One building piece can change it four times, so changes are sent together.
function Bags.changed(userId: number)
	if waiting[userId] then
		return
	end
	waiting[userId] = true
	task.defer(function()
		waiting[userId] = nil
		local player = Players:GetPlayerByUserId(userId)
		if player then
			local bag = get(userId)
			local state: Messages.BagState =
				{ items = bag:contents(), space = bag:space(), limit = bag:limit() }
			stateRemote:FireClient(player, state)
		end
	end)
end

function Bags.give(userId: number, item: string, amount: number): number
	local fits = get(userId):put(item, amount)
	Bags.changed(userId)
	return fits
end

function Bags.take(userId: number, item: string, amount: number): boolean
	local isTaken = get(userId):take(item, amount)
	Bags.changed(userId)
	return isTaken
end

function Bags.count(userId: number, item: string): number
	return get(userId):count(item)
end

function Bags.clearCarried(userId: number)
	get(userId):clearCarried()
	Bags.changed(userId)
end

return Bags
