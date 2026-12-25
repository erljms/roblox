--!strict
-- The places where landslides can happen. Each marked area gets an invisible box for Phase 5 to use, and
-- warning signs at its corners. The slope below the hills gets only signs. Brown soil comes from Surface.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Landslides = require(ReplicatedStorage.Shared.Island.Landslides)
local Shape = require(ReplicatedStorage.Shared.Island.Shape)
local PartMaker = require(script.Parent.PartMaker)

local LandslideAreas = {}

local YELLOW = Color3.fromRGB(240, 190, 40)
local WOOD = Color3.fromRGB(110, 82, 56)
local POST_HEIGHT = 7
local ROOTS = 3
local DEPTH_BELOW_GROUND = 10

local function addText(board: Part, face: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(0, 0, 0)
	label.Text = "DANGER\nLandslide area"
	label.Parent = gui
end

local function buildSign(x: number, z: number, center: Vector3, parent: Instance)
	local ground = Shape.heightAt(x, z)
	local spot = Vector3.new(x, ground, z)
	local facing = CFrame.lookAt(spot, Vector3.new(center.X, ground, center.Z))
	PartMaker.make(
		"SignPost",
		Vector3.new(0.6, POST_HEIGHT + ROOTS, 0.6),
		facing + Vector3.new(0, (POST_HEIGHT - ROOTS) / 2, 0),
		Enum.Material.Wood,
		WOOD,
		parent
	)
	local board = PartMaker.make(
		"Sign",
		Vector3.new(7, 3.5, 0.4),
		facing * CFrame.new(0, POST_HEIGHT + 1.5, 0),
		Enum.Material.SmoothPlastic,
		YELLOW,
		parent
	)
	-- Readable from inside and outside the area.
	addText(board, Enum.NormalId.Front)
	addText(board, Enum.NormalId.Back)
end

function LandslideAreas.build(parent: Instance): { BasePart }
	local boxes: { BasePart } = {}
	local half = Config.landslides.size / 2

	for index, area in Config.landslides.areas do
		local model = PartMaker.model(`LandslideArea{index}`, parent)

		local lowest, highest = math.huge, -math.huge
		for x = area.x - half, area.x + half, 4 do
			for z = area.z - half, area.z + half, 4 do
				local height = Shape.heightAt(x, z)
				lowest = math.min(lowest, height)
				highest = math.max(highest, height)
			end
		end

		local bottom = lowest - DEPTH_BELOW_GROUND
		local top = highest + Config.landslides.heightAboveGround
		local center = Vector3.new(area.x, (bottom + top) / 2, area.z)
		local box = PartMaker.make(
			"Area",
			Vector3.new(half * 2, top - bottom, half * 2),
			CFrame.new(center),
			Enum.Material.SmoothPlastic,
			WOOD,
			model
		)
		box.Transparency = 1
		box.CanCollide = false
		box.CanQuery = false
		box.CanTouch = false
		box.CastShadow = false
		table.insert(boxes, box)

		for _, corner in { { -half, -half }, { -half, half }, { half, -half }, { half, half } } do
			buildSign(area.x + corner[1], area.z + corner[2], center, model)
		end
	end

	local slope = PartMaker.model("LandslideSlope", parent)
	local peak = Vector3.new(Config.mountain.x, 0, Config.mountain.z)
	for _, spot in Landslides.signSpots() do
		buildSign(spot.x, spot.z, peak, slope)
	end
	return boxes
end

return LandslideAreas
