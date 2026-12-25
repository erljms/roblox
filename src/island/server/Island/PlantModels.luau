--!strict
-- Turns the plants of shared/Island/Plants into models to copy. Each one is joined into a single part, so a
-- whole field of flowers stays light on phones.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Plants = require(ReplicatedStorage.Shared.Island.Plants)

local PlantModels = {}

local function makePiece(piece: Plants.Piece): Part
	local part = Instance.new("Part")
	part.Shape = (Enum.PartType :: any)[piece.shape]
	part.Size = Vector3.new(piece.size[1], piece.size[2], piece.size[3])
	part.CFrame = CFrame.Angles(0, math.rad(piece.yaw), 0)
		* CFrame.new(0, piece.y, -piece.out)
		* CFrame.Angles(math.rad(piece.tilt), 0, math.rad(piece.roll))
		* CFrame.Angles(0, math.rad(piece.spin or 0), 0)
	part.Color = Color3.fromRGB(piece.color[1], piece.color[2], piece.color[3])
	part.Material = Enum.Material.SmoothPlastic
	return part
end

-- Scenery never gets in the way of players, building or anything that looks for parts.
local function makeHarmless(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

local function makeModel(name: string, plant: Plants.Model): PVInstance
	-- Joining works on parts in the world. This is inside the mountain, where nobody sees them.
	local workshop = Instance.new("Folder")
	workshop.Parent = Workspace

	local parts: { BasePart } = {}
	for _, piece in plant do
		local part = makePiece(piece)
		makeHarmless(part)
		part.Parent = workshop
		table.insert(parts, part)
	end

	local first = table.remove(parts, 1) :: BasePart
	local ok, result = pcall(function()
		return first:UnionAsync(parts, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
	end)
	if ok then
		local joined = result :: PartOperation
		joined.Name = name
		-- Keeps the color of each piece.
		joined.UsePartColor = false
		makeHarmless(joined)
		-- Placing the model puts the bottom of the plant there, not its middle.
		joined.PivotOffset = joined.CFrame:Inverse()
		workshop:Destroy()
		return joined
	end

	-- Loose parts look the same, but are slower to draw.
	warn(`Could not join the plant {name}: {result}`)
	local model = Instance.new("Model")
	model.Name = name
	first.Parent = model
	for _, part in parts do
		part.Parent = model
	end
	workshop:Destroy()
	model.WorldPivot = CFrame.identity
	return model
end

function PlantModels.build(plants: { [string]: Plants.Model }): Folder
	local folder = Instance.new("Folder")
	for name, plant in plants do
		makeModel(name, plant).Parent = folder
	end
	return folder
end

-- Puts the scenery where clients can copy it.
function PlantModels.share()
	local folder = PlantModels.build(Plants.scenery)
	folder.Name = "PlantModels"
	-- Last, so a client that finds the folder finds everything in it.
	folder.Parent = ReplicatedStorage
end

return PlantModels
