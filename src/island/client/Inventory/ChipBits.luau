--!strict
-- The little pieces of wood, stone or leaves that fly off when a tool hits something.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local ChipShapes = require(Shared:WaitForChild("Resources"):WaitForChild("ChipShapes"))
local Messages = require(Shared:WaitForChild("Resources"):WaitForChild("Messages"))
local GraphicsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Graphics"))
local Graphics = require(Shared:WaitForChild("Graphics"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))

local ChipBits = {}

-- Bits don't start inside of what is hit.
local GAP = 0.3

local random = Random.new()

-- `target` is the invisible part around a tree, rock or plant, and `from` is where the player stands.
function ChipBits.fly(target: BasePart, from: Vector3)
	local colors = ChipShapes.colors[target:GetAttribute(Messages.spotKind) :: string]
	if colors == nil then
		return
	end
	local rule = Config.swing.chips
	local most = if DeviceSpeed.isPhone() then rule.phoneAmount else rule.amount
	local amount = math.ceil(most * Graphics.share(GraphicsConfig.low.bits))
	local flat = (from - target.Position) * Vector3.new(1, 0, 1)
	local out = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
	local ground = target.Position.Y - target.Size.Y / 2
	local start = Vector3.new(
		target.Position.X,
		ground + math.min(target.Size.Y * 0.7, Config.swing.ring.highestHit),
		target.Position.Z
	) + out * (target.Size.X / 2 + GAP)

	for index = 1, amount do
		local color = colors[index % #colors + 1]
		local bit = Instance.new("Part")
		bit.Name = "ChipBit"
		bit.Size = Vector3.new(1, 0.4, 0.7) * rule.size * random:NextNumber(0.6, 1.3)
		bit.Color = Color3.fromRGB(color[1], color[2], color[3])
		bit.Material = Enum.Material.SmoothPlastic
		bit.CanCollide = false
		bit.CanQuery = false
		bit.CanTouch = false
		bit.CastShadow = false
		bit.CFrame = CFrame.new(start) * CFrame.Angles(random:NextNumber(0, 6), index, 0)
		local side = random:NextUnitVector() * 0.7
		bit.Parent = Workspace
		bit.AssemblyLinearVelocity = (out * 0.5 + Vector3.yAxis + side) * rule.speed
		bit.AssemblyAngularVelocity = random:NextUnitVector() * 20
		Debris:AddItem(bit, rule.seconds)
	end
end

return ChipBits
