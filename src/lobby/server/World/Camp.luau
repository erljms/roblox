--!strict
-- The evacuation center inside the court: tents, relief boxes, sleeping mats, water and the banner.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CourtPlan = require(ReplicatedStorage.Shared.Lobby.CourtPlan)
local Parts = require(script.Parent.Parts)

local Camp = {}

local TENTS = {
	Color3.fromRGB(216, 122, 56),
	Color3.fromRGB(70, 140, 112),
	Color3.fromRGB(70, 112, 158),
	Color3.fromRGB(206, 162, 64),
}
local MATS =
	{ Color3.fromRGB(186, 78, 62), Color3.fromRGB(84, 128, 150), Color3.fromRGB(196, 164, 88) }
local PILLOW = Color3.fromRGB(240, 234, 220)
local BOX, DARK_BOX = Color3.fromRGB(190, 146, 96), Color3.fromRGB(164, 120, 74)
local TAPE = Color3.fromRGB(226, 206, 160)
local WATER, CAP = Color3.fromRGB(120, 180, 210), Color3.fromRGB(48, 96, 150)
local WOOD, PAPER = Color3.fromRGB(110, 72, 42), Color3.fromRGB(234, 217, 176)
local INK = Color3.fromRGB(62, 40, 23)
local OPENING = Color3.fromRGB(52, 42, 38)

local FABRIC = Enum.Material.Fabric
-- Half of a tent's width, its height and its length.
local TENT_WIDE, TENT_HIGH, TENT_LONG = 6.5, 8, 12

local function buildTent(x: number, z: number, color: Color3, parent: Instance)
	local slope = math.sqrt(TENT_WIDE ^ 2 + TENT_HIGH ^ 2)
	for _, side in { -1, 1 } do
		Parts.make(
			"TentSide",
			Vector3.new(slope + 0.4, 0.3, TENT_LONG),
			CFrame.new(x + side * TENT_WIDE / 2, TENT_HIGH / 2, z)
				* CFrame.Angles(0, 0, -side * math.atan2(TENT_HIGH, TENT_WIDE)),
			color,
			parent,
			{ material = FABRIC, isSolid = true, hasShadow = true }
		)
		-- The front is half closed, and dark between the flaps.
		for _, cloth in
			{
				{ color = OPENING, wide = TENT_WIDE, z = TENT_LONG / 2 - 2 },
				{ color = color, wide = TENT_WIDE, z = -TENT_LONG / 2 + 0.3 },
			}
		do
			local wedge = Instance.new("WedgePart")
			wedge.Name = "TentEnd"
			wedge.Anchored = true
			wedge.CanCollide = false
			wedge.CanTouch = false
			wedge.CastShadow = false
			wedge.Material = FABRIC
			wedge.Color = cloth.color
			wedge.Size = Vector3.new(0.2, TENT_HIGH - 0.2, cloth.wide)
			-- A wedge is highest at its +z side, which has to face the middle.
			wedge.CFrame = CFrame.new(x + side * TENT_WIDE / 2, TENT_HIGH / 2, z + cloth.z)
				* CFrame.Angles(0, math.rad(-90 * side), 0)
			wedge.Parent = parent
		end
	end
	Parts.make(
		"TentPole",
		Vector3.new(0.4, 0.4, TENT_LONG + 1.5),
		CFrame.new(x, TENT_HIGH + 0.1, z),
		WOOD,
		parent
	)
end

local function buildBox(at: Vector3, size: number, turn: number, color: Color3, parent: Instance)
	local place = CFrame.new(at + Vector3.new(0, size / 2, 0)) * CFrame.Angles(0, math.rad(turn), 0)
	Parts.make(
		"ReliefBox",
		Vector3.new(size * 1.25, size, size),
		place,
		color,
		parent,
		{ material = Enum.Material.Cardboard, isSolid = true, hasShadow = true }
	)
	Parts.make("Tape", Vector3.new(0.5, size + 0.06, size + 0.06), place, TAPE, parent)
end

local function buildSupplies(parent: Instance)
	-- { x, height, z, size, turn }
	local boxes = {
		{ -19, 0, -72, 4, 4 },
		{ -13.4, 0, -71, 4, -6 },
		{ -16.4, 4, -71.6, 3.6, 10 },
		{ -8.4, 0, -73, 3.4, 20 },
		{ 9, 0, -72, 4, -8 },
		{ 14.6, 0, -71.4, 3.6, 5 },
		{ 11.6, 4, -71.8, 3, 14 },
		{ 78, 0, -40, 4, 84 },
		{ 78, 4, -40, 3.4, 96 },
		{ 78, 0, -46, 3.6, 92 },
	}
	for index, box in boxes do
		local color = if index % 2 == 0 then DARK_BOX else BOX
		buildBox(Vector3.new(box[1], box[2], box[3]), box[4], box[5], color, parent)
	end
	for index = 1, 5 do
		local at = Vector3.new(-3.6 + index * 2.4, 1.4, -72.5 - index % 2 * 2)
		Parts.disc("Water", 1.9, 2.8, at, WATER, parent, { isSolid = true, transparency = 0.25 })
		Parts.disc("WaterCap", 0.9, 0.5, at + Vector3.new(0, 1.6, 0), CAP, parent)
	end
end

local function buildMats(parent: Instance)
	for index = 1, 8 do
		local side = if index <= 4 then -1 else 1
		local x = side * (48 + (index - 1) % 4 * 7)
		Parts.make(
			"Mat",
			Vector3.new(4.6, 0.2, 9),
			CFrame.new(x, 0.1, 26),
			MATS[index % #MATS + 1],
			parent,
			{ material = FABRIC }
		)
		Parts.make(
			"Pillow",
			Vector3.new(3.4, 0.7, 1.8),
			CFrame.new(x, 0.5, 29),
			PILLOW,
			parent,
			{ material = FABRIC }
		)
	end
end

local function buildBanner(parent: Instance)
	local y, z = 21, CourtPlan.back + 2.4
	Parts.make("BannerFrame", Vector3.new(45.2, 9.2, 0.5), CFrame.new(0, y, z), WOOD, parent, {
		material = Enum.Material.Wood,
	})
	local paper = Parts.make(
		"Banner",
		Vector3.new(43, 7, 0.5),
		CFrame.new(0, y, z + 0.2),
		PAPER,
		parent,
		{ material = FABRIC }
	)
	local gui = Instance.new("SurfaceGui")
	-- The side that looks at the players, who stand at +z.
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	-- Under the roof it would be too dark to read.
	gui.LightInfluence = 0.2
	gui.Parent = paper
	local sheet = Instance.new("Frame")
	sheet.Size = UDim2.fromScale(1, 1)
	sheet.BackgroundColor3 = PAPER
	sheet.BorderSizePixel = 0
	sheet.Parent = gui
	for _, row in
		{ { "Evacuation center", 0.6, 0.01 }, { "Step on a circle to join a match", 0.38, 0.59 } }
	do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(0.94, row[2] :: number)
		label.Position = UDim2.fromScale(0.03, row[3] :: number)
		label.Font = Enum.Font.PatrickHand
		label.TextScaled = true
		label.TextColor3 = INK
		label.Text = row[1] :: string
		label.Parent = sheet
	end
end

function Camp.build()
	local camp = Instance.new("Model")
	camp.Name = "EvacuationCenter"
	for index, x in CourtPlan.tentXs do
		buildTent(x, CourtPlan.tentZ, TENTS[index], camp)
	end
	buildSupplies(camp)
	buildMats(camp)
	buildBanner(camp)
	camp.Parent = Workspace
end

return Camp
