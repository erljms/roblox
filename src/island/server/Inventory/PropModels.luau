--!strict
-- Makes the models of tools, the torch and the campfire from shared/Resources/PropShapes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlantModels = require(script.Parent.Parent.Island.PlantModels)
local PlantShapes = require(ReplicatedStorage.Shared.Island.PlantShapes)
local PropShapes = require(ReplicatedStorage.Shared.Resources.PropShapes)

local PropModels = {}

local templates: { [string]: Model } = {}

local function isGlowing(piece: PlantShapes.Piece): boolean
	return table.find(PropShapes.glowing, piece.color) ~= nil
end

local function eachPart(instance: Instance, visit: (part: BasePart) -> ())
	if instance:IsA("BasePart") then
		visit(instance)
	end
	for _, child in instance:GetDescendants() do
		if child:IsA("BasePart") then
			visit(child)
		end
	end
end

-- Joining takes a moment, so all of it happens before anyone plays.
function PropModels.start()
	-- Joined parts can't be half glowing, so the flames are joined separately.
	local plain: { [string]: PlantShapes.Model } = {}
	local glowing: { [string]: PlantShapes.Model } = {}
	for name, shape in PropShapes.shapes do
		plain[name] = {}
		for _, piece in shape do
			if isGlowing(piece) then
				glowing[name] = glowing[name] or {}
				table.insert(glowing[name], piece)
			else
				table.insert(plain[name], piece)
			end
		end
	end
	local plainParts, glowingParts = PlantModels.build(plain), PlantModels.build(glowing)

	for name in PropShapes.shapes do
		local model = Instance.new("Model")
		model.Name = name
		local body = plainParts:FindFirstChild(name) :: PVInstance
		body.Name = "Body"
		body:PivotTo(CFrame.identity)
		body.Parent = model
		local flames = glowingParts:FindFirstChild(name) :: PVInstance?
		if flames then
			flames.Name = "Flames"
			flames:PivotTo(CFrame.identity)
			eachPart(flames, function(part)
				part.Material = Enum.Material.Neon
			end)
			flames.Parent = model
		end
		model.WorldPivot = CFrame.identity
		templates[name] = model
	end
end

function PropModels.addLight(model: Instance, range: number)
	local flames = model:FindFirstChild("Flames")
	local part = flames
		and (flames:IsA("BasePart") and flames or flames:FindFirstChildWhichIsA("BasePart"))
	if part then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 170, 90)
		light.Range = range
		light.Brightness = 2
		light.Parent = part
	end
end

-- Stands on the ground at `place`.
function PropModels.place(name: string, place: CFrame): Model
	local model = templates[name]:Clone()
	model:PivotTo(place)
	return model
end

-- To hold in the hand. Roblox holds a tool by the part named Handle.
function PropModels.hold(name: string): Tool
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 0.2)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Massless = true
	handle.CFrame = CFrame.identity
	handle.Parent = tool

	for _, child in templates[name]:Clone():GetChildren() do
		child.Parent = tool
		eachPart(child, function(part)
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
			part.Anchored = false
		end)
	end
	return tool
end

return PropModels
