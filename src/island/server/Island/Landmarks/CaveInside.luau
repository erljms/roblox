--!strict
-- What stands in the iron cave: stones that glow a little, and the closed tunnel behind the last room. A later
-- update opens that tunnel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CaveStones = require(ReplicatedStorage.Shared.Island.CaveStones)
local Config = require(ReplicatedStorage.Shared.Config.Island)
local PlantCopy = require(ReplicatedStorage.Shared.Island.PlantCopy)
local PartMaker = require(script.Parent.PartMaker)
local PlantModels = require(script.Parent.Parent.PlantModels)

local CaveInside = {}

local WOOD = Color3.fromRGB(104, 76, 50)
local OLD_WOOD = Color3.fromRGB(84, 62, 44)
local ROCK = Color3.fromRGB(70, 70, 78)
-- Wider and higher than the tunnel, so its walls close every gap.
local KEEP_OUT_SIZE = Vector2.new(24, 24)
local KEEP_OUT_ROOTS = 4
-- The wooden frames that hold up the roof: half their width, and their height.
local FRAME_HALF_WIDTH = 7
local FRAME_HEIGHT = 10.5
-- How far apart the frames are.
local FRAME_GAP = 11
-- { height, lean in degrees } of the boards across the opening. Players can look in between them.
local BOARDS = { { 1.6, 3 }, { 4.4, -4 }, { 9, 2 } }
-- { forward, sideways, size } of the rocks at the end, from the middle of the last frame.
local RUBBLE = {
	{ 2, -4.5, 6 },
	{ 3, 3.5, 6.5 },
	{ 1.5, 0, 4.5 },
	{ 5, -1, 8.5 },
	{ -0.5, 5, 3 },
	{ -1, -3, 2.4 },
	{ 6, 4, 8 },
	{ 6, -5, 8 },
}

local function addStones(parent: Instance)
	local templates = PlantModels.build(CaveStones.models)
	local template = templates:FindFirstChild("GlowStone") :: PVInstance
	local glow = CaveStones.glow
	for _, spot in CaveStones.places() do
		local place = CFrame.new(spot.x, spot.y, spot.z) * CFrame.Angles(0, spot.turn, 0)
		local stone = PlantCopy.make(template, place, 1)
		local lit: BasePart? = nil
		for _, part in stone:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide = part.Material ~= Enum.Material.Neon
				lit = if part.Material == Enum.Material.Neon then part else lit
			end
		end
		stone.Parent = parent
		if lit then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(glow[1], glow[2], glow[3])
			light.Range = Config.cave.glowRange
			light.Brightness = Config.cave.glowBrightness
			-- Shadows from many lights are slow on phones.
			light.Shadows = false
			light.Parent = lit
		end
	end
	templates:Destroy()
end

local function addWood(name: string, size: Vector3, place: CFrame, color: Color3, parent: Instance)
	PartMaker.make(name, size, place, Enum.Material.Wood, color, parent)
end

-- `place` is on the floor, in the middle of the tunnel, and looks into it.
local function addFrame(place: CFrame, parent: Instance)
	for _, side in { -1, 1 } do
		addWood(
			"Post",
			Vector3.new(1.3, FRAME_HEIGHT + 1, 1.3),
			place * CFrame.new(side * FRAME_HALF_WIDTH, FRAME_HEIGHT / 2 - 0.5, 0),
			WOOD,
			parent
		)
	end
	addWood(
		"Beam",
		Vector3.new(FRAME_HALF_WIDTH * 2 + 3, 1.4, 1.5),
		place * CFrame.new(0, FRAME_HEIGHT + 0.5, 0),
		WOOD,
		parent
	)
end

local function addSign(place: CFrame, parent: Instance)
	local board = PartMaker.make(
		"Sign",
		Vector3.new(8, 2.6, 0.3),
		place * CFrame.new(0, 6.6, 1.1) * CFrame.Angles(0, 0, math.rad(-3)),
		Enum.Material.WoodPlanks,
		OLD_WOOD,
		parent
	)
	local face = Instance.new("SurfaceGui")
	-- The side toward the room.
	face.Face = Enum.NormalId.Back
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 40
	local words = Instance.new("TextLabel")
	words.Size = UDim2.fromScale(1, 1)
	words.BackgroundTransparency = 1
	words.Font = Enum.Font.GothamBold
	words.TextScaled = true
	words.TextColor3 = Color3.fromRGB(240, 220, 170)
	words.Text = "UNDER\nCONSTRUCTION"
	words.Parent = face
	face.Parent = board
end

local function addTunnel(parent: Instance)
	local cave = Config.cave
	local before = 0
	for index = 1, #cave.closedTunnel - 1 do
		local from, to = cave.closedTunnel[index], cave.closedTunnel[index + 1]
		local start = Vector3.new(from.x, from.floor, from.z)
		local along = Vector3.new(to.x - from.x, to.floor - from.floor, to.z - from.z)
		local first = math.max(cave.closedFrom - before, 0)
		local function placeAt(distance: number): CFrame
			return CFrame.lookAlong(start + along.Unit * distance, along)
		end

		-- One block for each straight part, long enough to close the outside of the bend and the round end.
		local last = along.Magnitude + to.radius
		local block = PartMaker.make(
			"KeepOut",
			Vector3.new(KEEP_OUT_SIZE.X, KEEP_OUT_SIZE.Y, last - first),
			placeAt((first + last) / 2) * CFrame.new(0, KEEP_OUT_SIZE.Y / 2 - KEEP_OUT_ROOTS, 0),
			Enum.Material.SmoothPlastic,
			ROCK,
			parent
		)
		block.Transparency = 1
		block.CastShadow = false
		block.CanTouch = false

		if first > 0 then
			local door = placeAt(first)
			for _, board in BOARDS do
				addWood(
					"Board",
					Vector3.new(FRAME_HALF_WIDTH * 2 + 2, 1.1, 0.4),
					door * CFrame.new(0, board[1], 0.8) * CFrame.Angles(0, 0, math.rad(board[2])),
					OLD_WOOD,
					parent
				)
			end
			addSign(door, parent)
		end
		for distance = first, along.Magnitude - 2, FRAME_GAP do
			addFrame(placeAt(distance), parent)
		end
		before += along.Magnitude

		if index == #cave.closedTunnel - 1 then
			for order, rock in RUBBLE do
				PartMaker.make(
					"Rubble",
					Vector3.new(rock[3], rock[3] * 0.8, rock[3] * 0.9),
					placeAt(along.Magnitude + rock[1])
						* CFrame.new(rock[2], rock[3] * 0.25, 0)
						* CFrame.Angles(order * 0.7, order * 1.3, order * 0.5),
					Enum.Material.Basalt,
					ROCK,
					parent
				)
			end
		end
	end
end

function CaveInside.build(parent: Instance)
	local model = PartMaker.model("CaveInside", parent)
	addStones(model)
	addTunnel(model)
end

return CaveInside
