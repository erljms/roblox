--!strict
-- What each piece looks like. The server builds the real pieces with this, and the client the preview.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Building"))
local Grid = require(script.Parent:WaitForChild("Grid"))

type Shape = {
	name: string?,
	class: ("Part" | "WedgePart" | "TrussPart")?,
	size: Vector3,
	offset: CFrame?,
}
type Look = { material: Enum.Material, color: Color3 }

local PieceModels = {}

local SQUARE = Config.square
local WALL = Config.wallHeight
local THICK = Config.wallThickness
local DOOR_WIDTH = 4
local DOOR_HEIGHT = 7
local LEAF_THICKNESS = 0.4
-- Trusses only come in whole pairs of studs.
local TRUSS = 2

local LOOKS: { [string]: Look } = {
	Kahoy = { material = Enum.Material.WoodPlanks, color = Color3.fromRGB(168, 124, 78) },
	KahoyPako = { material = Enum.Material.WoodPlanks, color = Color3.fromRGB(112, 74, 46) },
	Bato = { material = Enum.Material.Cobblestone, color = Color3.fromRGB(140, 142, 145) },
	Kogon = { material = Enum.Material.Grass, color = Color3.fromRGB(198, 172, 98) },
	Yero = { material = Enum.Material.CorrodedMetal, color = Color3.fromRGB(168, 178, 186) },
	Baul = { material = Enum.Material.Wood, color = Color3.fromRGB(96, 58, 34) },
}
local STEEL = { material = Enum.Material.Metal, color = Color3.fromRGB(62, 66, 74) }
local STRAPS = "Brace"
local STRAP_WIDTH = 0.35
-- How far straps stick out on each side.
local STRAP_OUT = 0.06
local GLASS = { material = Enum.Material.Glass, color = Color3.fromRGB(190, 220, 230) }

local function shapesOf(slot: Grid.Slot, length: number): { Shape }
	local kind = slot.kind
	if kind == "Post" then
		return { { size = Vector3.new(Config.postWidth, length, Config.postWidth) } }
	elseif kind == "Floor" then
		return { { size = Vector3.new(SQUARE, Config.floorThickness, SQUARE) } }
	elseif kind == "Wall" then
		return { { size = Vector3.new(SQUARE, WALL, THICK) } }
	elseif kind == "Window" then
		return {
			{ size = Vector3.new(SQUARE, 3, THICK), offset = CFrame.new(0, -3, 0) },
			{ size = Vector3.new(SQUARE, 2, THICK), offset = CFrame.new(0, 3.5, 0) },
			{ name = "Glass", size = Vector3.new(SQUARE, 4, 0.2), offset = CFrame.new(0, 0.5, 0) },
		}
	elseif kind == "Door" then
		local side = (SQUARE - DOOR_WIDTH) / 2
		local fromMiddle = (DOOR_WIDTH + side) / 2
		return {
			{ size = Vector3.new(side, WALL, THICK), offset = CFrame.new(-fromMiddle, 0, 0) },
			{ size = Vector3.new(side, WALL, THICK), offset = CFrame.new(fromMiddle, 0, 0) },
			{
				size = Vector3.new(DOOR_WIDTH, WALL - DOOR_HEIGHT, THICK),
				offset = CFrame.new(0, DOOR_HEIGHT / 2, 0),
			},
			{ name = "Leaf", size = Vector3.new(DOOR_WIDTH, DOOR_HEIGHT, LEAF_THICKNESS) },
		}
	elseif Grid.isLadder(slot) then
		return { { class = "TrussPart", size = Vector3.new(TRUSS, length, TRUSS) } }
	elseif kind == "Stairs" then
		return { { class = "WedgePart", size = Vector3.new(SQUARE - 2, Config.storey, SQUARE) } }
	elseif kind == "Roof" then
		if slot.turn == 4 then
			return { { size = Vector3.new(SQUARE, Config.floorThickness, SQUARE) } }
		end
		return { { class = "WedgePart", size = Vector3.new(SQUARE, Config.roofRise, SQUARE) } }
	end
	return {
		{ size = Vector3.new(4, 2.2, 2.8), offset = CFrame.new(0, -0.4, 0) },
		{ size = Vector3.new(4.2, 0.8, 3), offset = CFrame.new(0, 1.1, 0) },
	}
end

-- The straps of a brace: two at most, because there can be thousands. `body` is the size of the first part.
local function strapsOf(slot: Grid.Slot, body: Vector3): { Shape }
	local kind = slot.kind
	local thick = THICK + 2 * STRAP_OUT
	if kind == "Wall" then
		-- A cross. One strap is a bit thicker, so they don't flicker where they meet.
		local angle = math.atan(WALL / SQUARE)
		return {
			{
				size = Vector3.new(11, STRAP_WIDTH, thick),
				offset = CFrame.Angles(0, 0, angle),
			},
			{
				size = Vector3.new(11, STRAP_WIDTH, thick + 0.03),
				offset = CFrame.Angles(0, 0, -angle),
			},
		}
	elseif kind == "Window" then
		-- Above and below the glass.
		local size = Vector3.new(SQUARE - 0.2, STRAP_WIDTH, thick)
		return {
			{ size = size, offset = CFrame.new(0, -2, 0) },
			{ size = size, offset = CFrame.new(0, 3.2, 0) },
		}
	elseif kind == "Door" then
		-- On the frame, so the moving part stays free.
		local size = Vector3.new(STRAP_WIDTH, WALL - 0.2, thick)
		return {
			{ size = size, offset = CFrame.new(-3, 0, 0) },
			{ size = size, offset = CFrame.new(3, 0, 0) },
		}
	elseif kind == "Post" or Grid.isLadder(slot) then
		local size = Vector3.new(body.X + 2 * STRAP_OUT, STRAP_WIDTH, body.Z + 2 * STRAP_OUT)
		return {
			{ size = size, offset = CFrame.new(0, body.Y / 4, 0) },
			{ size = size, offset = CFrame.new(0, -body.Y / 4, 0) },
		}
	elseif kind == "Floor" or slot.turn == 4 then
		local size = Vector3.new(STRAP_WIDTH, body.Y + 2 * STRAP_OUT, body.Z - 0.1)
		return {
			{ size = size, offset = CFrame.new(-2, 0, 0) },
			{ size = size, offset = CFrame.new(2, 0, 0) },
		}
	end
	-- Stairs and sloped roofs: along the slope, which goes through the middle and is highest at +z.
	local along = math.sqrt(body.Y ^ 2 + body.Z ^ 2) - 0.2
	local tilt = CFrame.Angles(-math.atan(body.Y / body.Z), 0, 0)
	local size = Vector3.new(STRAP_WIDTH, 2 * STRAP_OUT, along)
	return {
		{ size = size, offset = CFrame.new(-2, 0, 0) * tilt },
		{ size = size, offset = CFrame.new(2, 0, 0) * tilt },
	}
end

-- `length` is from the bottom of the first floor to the ground, and only matters for a post under the house
-- and a ladder.
local function lengthOf(slot: Grid.Slot, length: number?): number
	if slot.kind == "Post" then
		return if slot.storey == 0 then length or WALL else WALL
	elseif Grid.isLadder(slot) then
		-- Reaches up to the top of the floor.
		return math.ceil(((length or WALL) + Config.floorThickness) / TRUSS) * TRUSS
	end
	return 0
end

-- The middle of the piece, also for the ones that reach down to the ground.
function PieceModels.cframe(house: Grid.HousePlace, slot: Grid.Slot, length: number?): CFrame
	local at = Grid.toWorld(house, slot)
	local y = at.y
	if slot.storey == 0 then
		if Grid.isLadder(slot) then
			y += Config.floorThickness
		end
		y -= lengthOf(slot, length) / 2
	end
	return CFrame.new(at.x, y, at.z) * CFrame.Angles(0, math.rad(at.turn), 0)
end

-- A box around the whole piece, centered on its cframe.
function PieceModels.size(slot: Grid.Slot, length: number?): Vector3
	local kind = slot.kind
	if Grid.isWall(kind) then
		return Vector3.new(SQUARE, WALL, THICK)
	elseif kind == "Baul" then
		return Vector3.new(4.2, 3, 3)
	end
	return shapesOf(slot, lengthOf(slot, length))[1].size
end

-- Where the moving part of a door is. It turns on its left side.
function PieceModels.leafCFrame(piece: CFrame, isOpen: boolean): CFrame
	local closed = piece * CFrame.new(0, (DOOR_HEIGHT - WALL) / 2, 0)
	if not isOpen then
		return closed
	end
	local hinge = CFrame.new(-DOOR_WIDTH / 2, 0, 0)
	return closed * hinge * CFrame.Angles(0, math.rad(90), 0) * hinge:Inverse()
end

function PieceModels.paint(model: Model, material: string)
	local look = LOOKS[material]
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "Glass" and part.Name ~= STRAPS then
			part.Material = look.material
			part.Color = look.color
		end
	end
end

-- Shows that a piece has a brace. `middle` is its PieceModels.cframe.
function PieceModels.addStraps(model: Model, slot: Grid.Slot, middle: CFrame)
	local body = model:FindFirstChildWhichIsA("BasePart")
	if body == nil then
		return
	end
	for _, shape in strapsOf(slot, body.Size) do
		local strap = Instance.new("Part")
		strap.Name = STRAPS
		strap.Anchored = true
		-- Only to look at: nothing touches it, and clicks reach the piece behind it.
		strap.CanCollide = false
		strap.CanQuery = false
		strap.CanTouch = false
		strap.CastShadow = false
		strap.Material = STEEL.material
		strap.Color = STEEL.color
		strap.Size = shape.size
		strap.CFrame = middle * (shape.offset or CFrame.identity)
		strap.Parent = model
	end
end

function PieceModels.build(
	house: Grid.HousePlace,
	slot: Grid.Slot,
	material: string,
	length: number?
): Model
	local model = Instance.new("Model")
	model.Name = slot.kind
	local middle = PieceModels.cframe(house, slot, length)
	for _, shape in shapesOf(slot, lengthOf(slot, length)) do
		local part = Instance.new(shape.class or "Part") :: BasePart
		part.Name = shape.name or "Body"
		part.Anchored = true
		part.Size = shape.size
		part.CFrame = if shape.name == "Leaf"
			then PieceModels.leafCFrame(middle, false)
			else middle * (shape.offset or CFrame.identity)
		if shape.name == "Glass" then
			part.Material = GLASS.material
			part.Color = GLASS.color
			part.Transparency = 0.6
		end
		part.Parent = model
	end
	PieceModels.paint(model, material)
	return model
end

return PieceModels
