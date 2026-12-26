--!strict
-- Branches that broke off a tree: the wind carries them, they land, and after a while they are gone. They go
-- through nobody's roof and hurt nobody.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local PlantCopy = require(Shared:WaitForChild("Island"):WaitForChild("PlantCopy"))

type Branch = {
	model: PVInstance,
	position: Vector3,
	velocity: Vector3,
	turn: CFrame,
	axis: Vector3,
	spin: number,
	-- How long it has been in the air, and on the ground.
	flown: number,
	lain: number?,
}

local FlyingBranches = {}

local rule = Config.stormTrees
local GRAVITY = Vector3.new(0, -26, 0)
-- How fast it gets the speed of the wind.
local DRAG = 1.2
local LONGEST_FLIGHT = 12
local SINK_SECONDS, SINK_DEPTH = 2, 4

local random = Random.new()
local branches: { Branch } = {}
local isRunning = false

local function step(branch: Branch, wind: Vector3, delta: number): boolean
	local lain = branch.lain
	if lain then
		lain += delta
		branch.lain = lain
		local sunk = math.clamp((lain - rule.lieSeconds) / SINK_SECONDS, 0, 1)
		if sunk > 0 then
			local spot = branch.position - Vector3.yAxis * SINK_DEPTH * sunk
			branch.model:PivotTo(CFrame.new(spot) * branch.turn)
		end
		return sunk < 1
	end
	branch.flown += delta
	local goal = wind * rule.branchWind
	local flat = branch.velocity * Vector3.new(1, 0, 1)
	branch.velocity += (goal - flat) * math.min(DRAG * delta, 1) + GRAVITY * delta
	local move = branch.velocity * delta
	-- Trunks, roofs and water count too. Leaves and bushes don't.
	local hit = Workspace:Raycast(branch.position, move)
	branch.turn = CFrame.fromAxisAngle(branch.axis, branch.spin * delta) * branch.turn
	if hit then
		branch.position = hit.Position + hit.Normal * 0.4
		branch.lain = 0
	else
		branch.position += move
	end
	branch.model:PivotTo(CFrame.new(branch.position) * branch.turn)
	return branch.flown < LONGEST_FLIGHT
end

local function update(delta: number)
	local wind = Workspace.GlobalWind
	-- A slow frame must not throw one through the ground.
	local seconds = math.min(delta, 0.1)
	for index = #branches, 1, -1 do
		if not step(branches[index], wind, seconds) then
			branches[index].model:Destroy()
			table.remove(branches, index)
		end
	end
end

-- `from` is where the branch grew, at the trunk.
function FlyingBranches.launch(kind: string, from: Vector3, scale: number)
	local most = if DeviceSpeed.isPhone() then rule.phoneFlying else rule.flying
	local models = ReplicatedStorage:FindFirstChild("StormTreeModels")
	local folder = models and models:FindFirstChild("Branches")
	local template = folder and folder:FindFirstChild(kind)
	if template == nil or #branches >= most then
		return
	end
	local wind = Workspace.GlobalWind
	local along = if wind.Magnitude > 0.1 then wind.Unit else Vector3.xAxis
	-- On the side the wind blows to, so the trunk isn't in its way.
	local position = from + along * 5 * scale + Vector3.yAxis * 2
	local turn = CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), random:NextNumber(-0.5, 0.5))
	local model = PlantCopy.make(template :: PVInstance, CFrame.new(position) * turn, scale)
	model.Parent = Workspace
	table.insert(branches, {
		model = model,
		position = position,
		velocity = along * 6 + Vector3.yAxis * random:NextNumber(4, 10),
		turn = turn,
		axis = random:NextUnitVector(),
		spin = random:NextNumber(3, 7),
		flown = 0,
		lain = nil,
	})
	if not isRunning then
		isRunning = true
		RunService.Heartbeat:Connect(update)
	end
end

return FlyingBranches
