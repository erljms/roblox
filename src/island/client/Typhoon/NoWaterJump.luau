--!strict
-- Keeps this player from jumping out of deep water: they can only swim. It has to happen here, because each player's
-- device moves its own character. Next to land, a rock or a floor they can still jump, to get out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Swimming = require(Shared:WaitForChild("Typhoon"):WaitForChild("Swimming"))

local NoWaterJump = {}

local player = Players.LocalPlayer
local rule = Config.swimming
local JUMPING = Enum.HumanoidStateType.Jumping
-- How far above and below the middle of the body to look for the surface, and how far down for the ground.
local LOOK_UP = 5
local LOOK_DOWN = 10
-- Steeper than this isn't a place to stand.
local FLAT = 0.6

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Include
waterParams.FilterDescendantsInstances = { Workspace.Terrain }

local solidParams = RaycastParams.new()
solidParams.FilterType = Enum.RaycastFilterType.Exclude
solidParams.RespectCanCollide = true
solidParams.IgnoreWater = true

local function findSurface(middle: Vector3): number?
	local from = middle + Vector3.new(0, LOOK_UP, 0)
	local hit = Workspace:Raycast(from, Vector3.new(0, -LOOK_UP - LOOK_DOWN, 0), waterParams)
	return if hit and hit.Material == Enum.Material.Water then hit.Position.Y else nil
end

local function findGround(middle: Vector3): number?
	local hit = Workspace:Raycast(middle, Vector3.new(0, -LOOK_DOWN, 0), solidParams)
	return if hit then hit.Position.Y else nil
end

local function isBesideLedge(root: BasePart, humanoid: Humanoid, surface: number): boolean
	local ahead = humanoid.MoveDirection
	if ahead.Magnitude < 0.1 then
		ahead = root.CFrame.LookVector
	end
	ahead = Vector3.new(ahead.X, 0, ahead.Z)
	if ahead.Magnitude < 0.01 then
		return false
	end
	local top = surface + rule.ledge[2]
	local down = Vector3.new(0, rule.ledge[1] - rule.ledge[2], 0)
	for _, distance in rule.ledgeAhead do
		local at = root.Position + ahead.Unit * distance
		local hit = Workspace:Raycast(Vector3.new(at.X, top, at.Z), down, solidParams)
		if hit and hit.Normal.Y > FLAT and Swimming.isLedge(hit.Position.Y, surface) then
			return true
		end
	end
	return false
end

local function update()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or root == nil or not root:IsA("BasePart") or root.Anchored then
		return
	end
	-- People in the water are nothing to stand on or climb.
	local people = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(people, other.Character)
		end
	end
	solidParams.FilterDescendantsInstances = people

	local middle = root.Position
	local surface = findSurface(middle)
	local isSwimming = humanoid:GetState() == Enum.HumanoidStateType.Swimming
	local onlySwims = Swimming.onlySwims(middle.Y, surface, findGround(middle), isSwimming)
		and not (surface and isBesideLedge(root, humanoid, surface))
	if humanoid:GetStateEnabled(JUMPING) == onlySwims then
		humanoid:SetStateEnabled(JUMPING, not onlySwims)
	end
	if onlySwims and surface then
		-- Holding jump also swims up, fast enough to leave the water without a jump.
		local velocity = root.AssemblyLinearVelocity
		local most = Swimming.mostRise(middle.Y, surface)
		if velocity.Y > most then
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, most, velocity.Z)
		end
	end
end

function NoWaterJump.start()
	RunService.PreSimulation:Connect(update)
end

return NoWaterJump
