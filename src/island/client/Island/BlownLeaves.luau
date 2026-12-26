--!strict
-- Loose leaves that strong wind blows from the trees near the camera. Each one first looks what is in its way, so
-- none fly through a house.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local TreeSway = require(Shared:WaitForChild("Island"):WaitForChild("TreeSway"))

type Leaf = {
	part: BasePart,
	from: Vector3,
	velocity: Vector3,
	-- Not in the air while this is 0.
	seconds: number,
	passed: number,
	own: number,
}

local BlownLeaves = {}

local rule = Config.stormTrees
local COLORS = {
	Color3.fromRGB(116, 160, 62),
	Color3.fromRGB(58, 104, 62),
	Color3.fromRGB(164, 192, 70),
	Color3.fromRGB(150, 122, 60),
}
local AWAY = CFrame.new(0, -500, 0)
-- How far from the middle of a tree, and how high above its foot, leaves let go.
local OUT = 5
local LOWEST, HIGHEST = 8, 20
-- How far a leaf swings to the sides on its way.
local SWING = 0.9
local MOST_NEW = 2

local random = Random.new()
local leaves: { Leaf } = {}

local function startLeaf(leaf: Leaf, foot: Vector3, wind: Vector3)
	local from = foot
		+ Vector3.new(
			random:NextNumber(-OUT, OUT),
			random:NextNumber(LOWEST, HIGHEST),
			random:NextNumber(-OUT, OUT)
		)
	local velocity = wind * rule.leafWind * random:NextNumber(0.7, 1.2)
		- Vector3.yAxis * random:NextNumber(1.5, 5)
	local seconds = rule.leafSeconds * random:NextNumber(0.6, 1)
	local hit = Workspace:Raycast(from, velocity * seconds)
	leaf.from = from
	leaf.velocity = velocity
	leaf.seconds = if hit then hit.Distance / velocity.Magnitude else seconds
	leaf.passed = 0
end

local function update(amount: number, anyTree: () -> Vector3?, delta: number): boolean
	local wind = Workspace.GlobalWind
	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	local started, isAny = 0, false
	for index, leaf in leaves do
		leaf.passed += delta
		if leaf.passed >= leaf.seconds then
			leaf.seconds = 0
			if index <= amount and started < MOST_NEW then
				started += 1
				local foot = anyTree()
				if foot then
					startLeaf(leaf, foot, wind)
				end
			end
		end
		local place = AWAY
		if leaf.seconds > 0 then
			isAny = true
			local beat = leaf.passed * 6 + leaf.own
			local swing = Vector3.new(math.sin(beat), math.sin(beat * 1.7) * 0.6, math.cos(beat))
			-- Comes straight from its tree, and ends right where it lands.
			local loose = math.sin(math.clamp(leaf.passed / leaf.seconds, 0, 1) * math.pi)
			local spot = leaf.from + leaf.velocity * leaf.passed + swing * SWING * loose
			place = CFrame.new(spot) * CFrame.Angles(beat * 1.3, beat * 0.8, beat * 1.9)
		end
		parts[index] = leaf.part
		places[index] = place
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	return isAny
end

-- `anyTree` gives the foot of a tree near the camera, or nil when there is none.
function BlownLeaves.start(anyTree: () -> Vector3?)
	local folder = Instance.new("Folder")
	folder.Name = "BlownLeaves"
	for index = 1, if DeviceSpeed.isPhone() then rule.phoneLeaves else rule.leaves do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = COLORS[index % #COLORS + 1]
		part.Size = Vector3.new(random:NextNumber(0.4, 0.7), 0.05, random:NextNumber(0.25, 0.4))
		part.CFrame = AWAY
		part.Parent = folder
		table.insert(leaves, {
			part = part,
			from = Vector3.zero,
			velocity = Vector3.zero,
			seconds = 0,
			passed = 0,
			own = random:NextNumber(0, 2 * math.pi),
		})
	end
	folder.Parent = Workspace

	local isAny = false
	RunService.Heartbeat:Connect(function(delta)
		local force = TreeSway.force(Workspace.GlobalWind.Magnitude)
		local isBlowing = force > rule.leafForce
			and not Graphics.isLow()
			and not GuiService.ReducedMotionEnabled
		if isBlowing or isAny then
			isAny = update(if isBlowing then math.ceil(#leaves * force) else 0, anyTree, delta)
		end
	end)
end

return BlownLeaves
