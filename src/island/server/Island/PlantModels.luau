--!strict
-- Turns the plants of shared/Island/Plants into models to copy. Each one is joined into a single part, or
-- one for each material, so a whole field of flowers stays light on phones.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CutShapes = require(ReplicatedStorage.Shared.Island.CutShapes)
local LifeShapes = require(ReplicatedStorage.Shared.Island.LifeShapes)
local Plants = require(ReplicatedStorage.Shared.Island.Plants)
local StormTrees = require(ReplicatedStorage.Shared.Island.StormTrees)

local PlantModels = {}

-- How many models of one set are made at the same time, so a small server isn't asked for a hundred at once.
local MOST_AT_ONCE = 16

local function makePiece(piece: Plants.Piece): Part
	local part = Instance.new("Part")
	if CutShapes.planes(piece.shape, 1, 1, 1) == nil then
		part.Shape = (Enum.PartType :: any)[piece.shape]
	end
	part.Size = Vector3.new(piece.size[1], piece.size[2], piece.size[3])
	part.CFrame = CFrame.Angles(0, math.rad(piece.yaw), 0)
		* CFrame.new(0, piece.y, -piece.out)
		* CFrame.Angles(math.rad(piece.tilt), 0, math.rad(piece.roll))
		* CFrame.Angles(0, math.rad(piece.spin or 0), 0)
	part.Color = Color3.fromRGB(piece.color[1], piece.color[2], piece.color[3])
	part.Material = if piece.material
		then (Enum.Material :: any)[piece.material]
		else Enum.Material.SmoothPlastic
	return part
end

-- Only stones get in the way of players, and makeModel turns that on for them.
local function makeHarmless(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

-- Cuts the corners off a block, for shapes that Roblox has no part for.
local function cut(part: Part, piece: Plants.Piece): BasePart
	local width, height, depth = piece.size[1], piece.size[2], piece.size[3]
	local planes = CutShapes.planes(piece.shape, width, height, depth)
	if planes == nil then
		return part
	end
	-- Large enough to take away everything beyond its plane.
	local length = 3 * math.max(width, height, depth)
	local cutters: { BasePart } = {}
	for _, plane in planes do
		local cutter = Instance.new("Part")
		cutter.Size = Vector3.one * length
		cutter.CFrame = part.CFrame
			* CFrame.Angles(0, math.rad(plane.yaw), 0)
			* CFrame.Angles(math.rad(plane.up), 0, 0)
			* CFrame.new(0, 0, -plane.distance - length / 2)
		-- The cut sides get the color and material of what cut them.
		cutter.Color = part.Color
		cutter.Material = part.Material
		makeHarmless(cutter)
		cutter.Parent = part.Parent
		table.insert(cutters, cutter)
	end
	local ok, result = pcall(function()
		return part:SubtractAsync(
			cutters,
			Enum.CollisionFidelity.Box,
			Enum.RenderFidelity.Automatic
		)
	end)
	for _, cutter in cutters do
		cutter:Destroy()
	end
	if not ok then
		warn(`Could not cut a {piece.shape}: {result}`)
		return part
	end
	local shaped = result :: PartOperation
	shaped.UsePartColor = false
	makeHarmless(shaped)
	shaped.Parent = part.Parent
	part:Destroy()
	return shaped
end

-- Joins pieces into one part, or returns nil if that fails. Its pivot is the bottom of the plant.
local function join(
	name: string,
	material: Enum.Material,
	parts: { BasePart },
	isSolid: boolean
): BasePart?
	local first = parts[1]
	local others = table.move(parts, 2, #parts, 1, {})
	-- Players bump into the real shape of a stone. The rest needs no shape at all.
	local fidelity = if isSolid then Enum.CollisionFidelity.Default else Enum.CollisionFidelity.Box
	local ok, result = pcall(function()
		return first:UnionAsync(others, fidelity, Enum.RenderFidelity.Automatic)
	end)
	if not ok then
		warn(`Could not join the plant {name}: {result}`)
		return nil
	end
	local joined = result :: PartOperation
	joined.Name = name
	-- Keeps the color of each piece.
	joined.UsePartColor = false
	joined.Material = material
	makeHarmless(joined)
	-- Placing the model puts the bottom of the plant there, not its middle.
	joined.PivotOffset = joined.CFrame:Inverse()
	return joined
end

local function makeModel(name: string, plant: Plants.Model): PVInstance
	-- Joining works on parts in the world. This is inside the mountain, where nobody sees them.
	local workshop = Instance.new("Folder")
	workshop.Parent = Workspace

	-- A joined part has only one material, so a tree becomes two parts: its wood and its leaves.
	local groups: { [Enum.Material]: { BasePart } } = {}
	for _, piece in plant do
		local part = makePiece(piece)
		local material = part.Material
		makeHarmless(part)
		part.Parent = workshop
		local group = groups[material] or {}
		groups[material] = group
		table.insert(group, cut(part, piece))
	end

	local isSolid = Plants.solid[name] == true
	local finished: { BasePart } = {}
	for material, parts in groups do
		local joined = if #parts > 1 then join(name, material, parts, isSolid) else nil
		if joined then
			table.insert(finished, joined)
		else
			-- Loose parts look the same, but are slower to draw.
			table.move(parts, 1, #parts, #finished + 1, finished)
		end
	end
	for _, part in finished do
		part.CanCollide = isSolid
		part.CanQuery = Plants.climbable[name] == true
		-- Must be out of the workshop before it is destroyed.
		part.Parent = nil
	end
	workshop:Destroy()

	if #finished == 1 and finished[1]:IsA("PartOperation") then
		return finished[1]
	end
	local model = Instance.new("Model")
	model.Name = name
	for _, part in finished do
		part.Parent = model
	end
	model.WorldPivot = CFrame.identity
	return model
end

-- One plain part that isn't joined to anything, for outlines that must stay sharp from far away. It can't be a
-- shape from CutShapes.
function PlantModels.part(piece: Plants.Piece): Part
	local part = makePiece(piece)
	makeHarmless(part)
	return part
end

-- Makes the models at the same time. Roblox joins parts in the background, so one after another is mostly waiting.
-- Returns when all of them are finished.
function PlantModels.build(plants: { [string]: Plants.Model }): Folder
	local folder = Instance.new("Folder")
	local caller = coroutine.running()
	local working = 0
	local isWaiting = false
	local problem: string? = nil
	for name, plant in plants do
		while working >= MOST_AT_ONCE do
			isWaiting = true
			coroutine.yield()
		end
		working += 1
		task.spawn(function()
			local ok, result = pcall(makeModel, name, plant)
			if ok then
				(result :: PVInstance).Parent = folder
			else
				problem = `Could not make the plant {name}: {result}`
			end
			working -= 1
			if isWaiting then
				isWaiting = false
				task.spawn(caller)
			end
		end)
	end
	while working > 0 do
		isWaiting = true
		coroutine.yield()
	end
	if problem then
		error(problem)
	end
	return folder
end

-- One joined part for every bite that is taken out of a model. Each has all bites before it too. There are
-- fewer when cutting fails. The model must be of one material.
function PlantModels.carve(name: string, plant: Plants.Model, bites: { Plants.Piece }): { BasePart }
	local workshop = Instance.new("Folder")
	workshop.Parent = Workspace

	local parts: { BasePart } = {}
	for _, piece in plant do
		local part = makePiece(piece)
		makeHarmless(part)
		part.Parent = workshop
		table.insert(parts, cut(part, piece))
	end
	local material = parts[1].Material
	local body = if #parts > 1 then join(name, material, parts, false) else parts[1]

	local stages: { BasePart } = {}
	for _, bite in bites do
		if body == nil then
			break
		end
		body.Parent = workshop
		local cutter = makePiece(bite)
		makeHarmless(cutter)
		cutter.Parent = workshop
		local whole = body
		local ok, result = pcall(function()
			return whole:SubtractAsync(
				{ cutter },
				Enum.CollisionFidelity.Box,
				Enum.RenderFidelity.Automatic
			)
		end)
		cutter:Destroy()
		if not ok then
			warn(`Could not carve {name}: {result}`)
			break
		end
		local carved = result :: PartOperation
		carved.Name = name
		-- Fresh cuts keep the color of what cut them.
		carved.UsePartColor = false
		carved.Material = material
		makeHarmless(carved)
		carved.PivotOffset = carved.CFrame:Inverse()
		table.insert(stages, carved)
		body = carved
	end
	for _, stage in stages do
		stage.Parent = nil
	end
	workshop:Destroy()
	return stages
end

-- Puts the scenery where clients can copy it.
function PlantModels.share()
	local folder = PlantModels.build(Plants.scenery)
	folder.Name = "PlantModels"
	-- Last, so a client that finds the folder finds everything in it.
	folder.Parent = ReplicatedStorage

	local animals = PlantModels.build(Plants.seaAnimals)
	animals.Name = "SeaAnimalModels"
	animals.Parent = ReplicatedStorage

	-- Nobody needs these right away, so nothing waits for them.
	task.spawn(function()
		local life = PlantModels.build(LifeShapes)
		life.Name = "LifeModels"
		life.Parent = ReplicatedStorage

		local storm = Instance.new("Folder")
		storm.Name = "StormTreeModels"
		local torn, branches =
			PlantModels.build(StormTrees.torn), PlantModels.build(StormTrees.branches)
		torn.Name, branches.Name = "Torn", "Branches"
		torn.Parent, branches.Parent = storm, storm
		storm.Parent = ReplicatedStorage
	end)
end

return PlantModels
