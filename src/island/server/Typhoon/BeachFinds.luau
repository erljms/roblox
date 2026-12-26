--!strict
-- Things that lie on the beach until someone takes them: a model with a prompt. What a player gets is up to the
-- module that put it there.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BeachSpots = require(ReplicatedStorage.Shared.Typhoon.BeachSpots)
local Config = require(ReplicatedStorage.Shared.Config.Beach)
local RateLimit = require(ReplicatedStorage.Shared.RateLimit)

local Match = require(script.Parent.Parent.Match)

export type Find = {
	name: string,
	action: string,
	holdSeconds: number,
	model: PVInstance,
	place: CFrame,
	-- Returns true when nothing is left of it.
	take: (player: Player) -> boolean,
}

local BeachFinds = {}

local TRIES = 6
local SEARCH_HEIGHT = 60

local random = Random.new()
local limit = RateLimit.new(5, 1)
local folder = Instance.new("Folder")
folder.Name = "BeachFinds"
folder.Parent = Workspace

local function isNear(player: Player, position: Vector3): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil
		and root:IsA("BasePart")
		and (root.Position - position).Magnitude <= Config.promptDistance + Config.reachSlack
end

-- Only sand may be there, and nothing above it, so nothing lands in a house.
local function isFree(x: number, y: number, z: number): boolean
	local from = Vector3.new(x, y + SEARCH_HEIGHT, z)
	local hit = Workspace:Raycast(from, Vector3.yAxis * -SEARCH_HEIGHT * 1.5)
	return hit == nil or hit.Instance == Workspace.Terrain
end

-- A free place on the beach, near where a player's side of the island meets the sea.
function BeachFinds.placeNear(position: Vector3, spread: number, inland: { number }): CFrame?
	local angle = math.atan2(position.Z, position.X)
	for _ = 1, TRIES do
		local spot = BeachSpots.pick(angle, spread, inland, function()
			return random:NextNumber()
		end)
		if spot and isFree(spot.x, spot.y, spot.z) then
			return CFrame.new(spot.x, spot.y, spot.z)
				* CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
		end
	end
	return nil
end

-- Where everybody is, in a mixed order, so finds can be shared out over them.
function BeachFinds.positions(): { Vector3 }
	local positions: { Vector3 } = {}
	for _, player in Match.getPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(positions, root.Position)
		end
	end
	random:Shuffle(positions)
	return positions
end

-- Returns a function that takes it away.
function BeachFinds.add(find: Find): () -> ()
	local part = Instance.new("Part")
	part.Name = find.name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = find.place + Vector3.yAxis * 1.5

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = find.name
	prompt.ActionText = find.action
	prompt.HoldDuration = find.holdSeconds
	prompt.MaxActivationDistance = Config.promptDistance
	-- The find itself would hide it.
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	find.model.Parent = part
	part.Parent = folder

	local isGone = false
	local function remove()
		isGone = true
		part:Destroy()
	end
	prompt.Triggered:Connect(function(player)
		-- Roblox trusts the client about where it is, so the distance is checked again.
		if
			not isGone
			and limit:allow(player.UserId, os.clock())
			and Match.canAct(player.UserId)
			and isNear(player, part.Position)
			and find.take(player)
		then
			remove()
		end
	end)
	return remove
end

function BeachFinds.start()
	Players.PlayerRemoving:Connect(function(player)
		limit:forget(player.UserId)
	end)
end

return BeachFinds
