--!strict
-- The small parts that come off something while it shakes: leaves from trees and plants, bits from stones, and
-- petals from the carnation. They fall to the ground, lie there for a moment and go away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local GraphicsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local ChipShapes = require(Shared:WaitForChild("Resources"):WaitForChild("ChipShapes"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local ShakePose = require(Shared:WaitForChild("Resources"):WaitForChild("ShakePose"))

type Bit = {
	part: BasePart,
	fall: Config.Fall,
	from: Vector3,
	-- How far down the ground is.
	height: number,
	bornAt: number,
	-- So no two of them turn and swing in the same way.
	own: number,
}

local FallingBits = {}

local rule = Config.swing.shake
local random = Random.new()
local bits: { Bit } = {}

-- The box they come from: the leaves of a tree, or all of a rock or plant.
local function sourceOf(target: BasePart, isTree: boolean): (CFrame, Vector3)
	local plant = target:FindFirstChild("Plant")
	if plant then
		local parts = plant:GetDescendants()
		table.insert(parts, plant)
		for _, part in parts do
			if part:IsA("BasePart") and (not isTree or part.Material == Enum.Material.Grass) then
				return part.CFrame, part.Size
			end
		end
	end
	if isTree then
		-- The last hit already took the leaves away. They grew around the top of the trunk.
		local height = target.Size.Y
		return target.CFrame * CFrame.new(0, height / 2, 0), Vector3.new(0.6, 0.4, 0.6) * height
	end
	return target.CFrame, Vector3.new(2, 2, 2):Max(target.Size)
end

local function addBit(color: { number }, fall: Config.Fall, from: Vector3, ground: number)
	local part = Instance.new("Part")
	part.Name = "FallingBit"
	part.Size = Vector3.new(fall.size[1], fall.size[2], fall.size[3]) * random:NextNumber(0.7, 1.4)
	part.Color = Color3.fromRGB(color[1], color[2], color[3])
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = CFrame.new(from)
	part.Parent = Workspace
	table.insert(bits, {
		part = part,
		fall = fall,
		from = from,
		height = math.max(from.Y - ground, 0),
		-- They come loose one after the other, for as long as the shaking lasts.
		bornAt = os.clock() + random:NextNumber(0, rule.seconds),
		own = random:NextNumber(0, 2 * math.pi),
	})
end

-- `target` is the invisible part around a tree, rock or plant.
function FallingBits.shed(target: BasePart)
	local kind = target:GetAttribute(Messages.spotKind) :: string
	local look = target:GetAttribute(Messages.spotLook) :: string?
	local leaves = if look then ChipShapes.leaves[look] else nil
	local colors = leaves or ChipShapes.colors[kind]
	local fall = rule.falls[rule.sheds[kind]]
	if colors == nil or fall == nil then
		return
	end
	local place, size = sourceOf(target, leaves ~= nil)
	local ground = target.Position.Y - target.Size.Y / 2
	local share = Graphics.share(GraphicsConfig.low.bits)
	for index = 1, ShakePose.amount(DeviceSpeed.isPhone(), share) do
		if #bits >= rule.most then
			return
		end
		-- Around the outside, where players see them.
		local turn = random:NextNumber(0, 2 * math.pi)
		local out = random:NextNumber(0.3, 0.45)
		local spot =
			Vector3.new(math.cos(turn) * out, random:NextNumber(-0.4, 0.2), math.sin(turn) * out)
		addBit(colors[index % #colors + 1], fall, place * (spot * size), ground)
	end
end

local function update(now: number)
	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	for index = #bits, 1, -1 do
		local bit = bits[index]
		local fall = bit.fall
		local since = math.max(now - bit.bornAt, 0)
		if since > fall.seconds then
			bit.part:Destroy()
			table.remove(bits, index)
			continue
		end
		local drop = ShakePose.drop(fall, since)
		if drop < bit.height then
			local beat = since * 5 + bit.own
			local swing = Vector3.new(
				math.sin(beat) - math.sin(bit.own),
				0,
				math.cos(beat * 0.8) - math.cos(bit.own)
			)
			table.insert(parts, bit.part)
			table.insert(
				places,
				CFrame.new(bit.from + swing * fall.flutter - Vector3.yAxis * drop)
					* CFrame.Angles(beat * 1.3, beat * 0.8, beat)
			)
		end
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

function FallingBits.start()
	RunService.Heartbeat:Connect(function()
		if #bits > 0 then
			update(os.clock())
		end
	end)
end

return FallingBits
