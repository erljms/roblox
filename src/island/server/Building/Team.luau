--!strict
-- Who belongs to which house, and where players are.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Building)

local Match = require(script.Parent.Parent.Match)

local Team = {}

-- For testing: Studio has no lobby to make teams in, so this puts everyone in one.
local isEveryoneTogether = false

local function membersOf(userId: number): { number }
	if not isEveryoneTogether then
		return Match.getTeam(userId)
	end
	local members: { number } = {}
	for _, player in Players:GetPlayers() do
		table.insert(members, player.UserId)
	end
	return members
end

-- The lowest user id of the team, which stays the same when someone leaves and rejoins.
function Team.houseId(userId: number): number
	return math.min(userId, unpack(membersOf(userId)))
end

function Team.size(userId: number): number
	return math.max(#membersOf(userId), 1)
end

-- Tells the player's client which house is its own.
function Team.tell(player: Player)
	player:SetAttribute("HouseId", Team.houseId(player.UserId))
end

function Team.putEveryoneTogether()
	isEveryoneTogether = true
	for _, player in Players:GetPlayers() do
		Team.tell(player)
	end
end

function Team.position(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

function Team.isNear(player: Player, position: Vector3, reach: number): boolean
	local from = Team.position(player)
	return from ~= nil and (from - position).Magnitude <= reach + Config.reachSlack
end

-- Where everyone on the island is.
function Team.everyonesPositions(): { Vector3 }
	local found: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local position = Team.position(player)
		if position then
			table.insert(found, position)
		end
	end
	return found
end

return Team
