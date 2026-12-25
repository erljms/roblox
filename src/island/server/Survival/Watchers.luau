--!strict
-- What a dead player sees. The island is only loaded around one point for each player, so the server moves that
-- point to whoever they watch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Watching = require(ReplicatedStorage.Shared.Survival.Watching)

local Bodies = require(script.Parent.Bodies)
local Match = require(script.Parent.Parent.Match)
local People = require(script.Parent.People)

local Watchers = {}

-- User id -> an invisible part where they died. They look at that place when nobody is left to watch.
local markers: { [number]: BasePart } = {}

local function living(): { number }
	local list: { number } = {}
	for userId, person in People.all() do
		if person.isHere and People.isLiving(person) and Bodies.root(userId) then
			table.insert(list, userId)
		end
	end
	return list
end

local function markerFor(person: People.Person): BasePart
	local marker = markers[person.userId]
	if marker == nil then
		local new = Instance.new("Part")
		new.Name = "DiedHere"
		new.Anchored = true
		new.CanCollide = false
		new.CanQuery = false
		new.CanTouch = false
		new.Transparency = 1
		new.Size = Vector3.one
		new.CFrame = person.place or Match.getBeach(person.userId)
		new.Parent = Workspace
		markers[person.userId] = new
		return new
	end
	return marker
end

-- `step` is 1 for the next player, -1 for the previous one and 0 to stay. Call it often, because the watched
-- player can die or leave.
function Watchers.update(person: People.Person, step: number)
	local player = Players:GetPlayerByUserId(person.userId)
	if player == nil then
		return
	end
	local list = Watching.order(living(), Match.getTeam(person.userId))
	person.watching = Watching.move(list, person.watching, step)
	local root = if person.watching then Bodies.root(person.watching) else nil
	local focus = root or markerFor(person)
	if player.ReplicationFocus ~= focus then
		player.ReplicationFocus = focus
	end
	player:SetAttribute("DiedAt", markerFor(person).Position)
	player:SetAttribute("Watching", person.watching or 0)
end

function Watchers.stop(person: People.Person)
	person.watching = nil
	local marker = markers[person.userId]
	markers[person.userId] = nil
	if marker then
		marker:Destroy()
	end
	local player = Players:GetPlayerByUserId(person.userId)
	if player then
		player.ReplicationFocus = nil
	end
end

return Watchers
