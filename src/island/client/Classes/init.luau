--!strict
-- Makes this player faster in water, uphill or on ladders when their class is.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Speed = require(Shared:WaitForChild("Classes"):WaitForChild("Speed"))
local MyClass = require(script:WaitForChild("MyClass"))

local ClassEffects = {}

local UPDATE_SECONDS = 0.1
-- From the middle of a character to a bit below its feet.
local GROUND_REACH = Vector3.new(0, -6, 0)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = true

local function riseUnder(character: Model, root: BasePart, walking: Vector3): number
	params.FilterDescendantsInstances = { character }
	local ground = Workspace:Raycast(root.Position, GROUND_REACH, params)
	if ground == nil then
		return 0
	end
	local normal = ground.Normal
	return Speed.rise(normal.X, normal.Y, normal.Z, walking.X, walking.Z)
end

local function stateOf(humanoid: Humanoid): "Walking" | "Swimming" | "Climbing"
	local state = humanoid:GetState()
	if state == Enum.HumanoidStateType.Swimming then
		return "Swimming"
	end
	return if state == Enum.HumanoidStateType.Climbing then "Climbing" else "Walking"
end

local function watch()
	local current: Humanoid? = nil
	local normalSpeed = 0
	while true do
		task.wait(UPDATE_SECONDS)
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character == nil or humanoid == nil or root == nil or not root:IsA("BasePart") then
			continue
		end
		if humanoid ~= current then
			current = humanoid
			normalSpeed = humanoid.WalkSpeed
		end
		local bonuses = { swim = MyClass.bonus("SwimSpeed"), climb = MyClass.bonus("ClimbSpeed") }
		local factor = Speed.factor({
			state = stateOf(humanoid),
			rise = if bonuses.climb ~= 1
				then riseUnder(character, root, humanoid.MoveDirection)
				else 0,
		}, bonuses)
		humanoid.WalkSpeed = normalSpeed * factor
	end
end

function ClassEffects.start()
	task.spawn(watch)
end

return ClassEffects
