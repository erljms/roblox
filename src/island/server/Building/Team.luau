--!strict
-- Who belongs to which house, and where players are.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Building)

local Match = require(script.Parent.Parent.Match)

local Team = {}

-- The lowest user id of the team, which stays the same when someone leaves and rejoins.
function Team.houseId(userId: number): number
	return math.min(userId, unpack(Match.getTeam(userId)))
end

function Team.size(userId: number): number
	return math.max(#Match.getTeam(userId), 1)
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

-- Everyone on the island who isn't on this house's team, with where they are.
function Team.strangers(houseId: number): { Vector3 }
	local found: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local position = Team.position(player)
		if position and Team.houseId(player.UserId) ~= houseId then
			table.insert(found, position)
		end
	end
	return found
end

return Team
