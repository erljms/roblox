--!strict
-- Makes the iron cave easy to find: a wooden frame with a sign and lamps at the entrance, and one lamp
-- in each room.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local PartMaker = require(script.Parent.PartMaker)

local CaveEntrance = {}

local WOOD = Color3.fromRGB(104, 76, 50)
local LAMP = Color3.fromRGB(255, 190, 100)
-- Paler inside, so the rock looks gray and not like dirt.
local ROOM_LAMP = Color3.fromRGB(255, 236, 205)
local HALF_WIDTH = 10
local HEIGHT = 13
local ROOTS = 3

local function addLamp(position: Vector3, range: number, color: Color3, parent: Instance)
	local lamp = PartMaker.make(
		"Lamp",
		Vector3.new(1.2, 1.6, 1.2),
		CFrame.new(position),
		Enum.Material.Neon,
		color,
		parent
	)
	lamp.CanCollide = false
	lamp.CastShadow = false

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 0.6
	-- Shadows from many lamps are slow on phones.
	light.Shadows = false
	light.Parent = lamp
end

function CaveEntrance.build(parent: Instance)
	local model = PartMaker.model("CaveEntrance", parent)
	local cave = Config.cave
	local first = cave.points[1]
	local door = Vector3.new(cave.doorX, first.floor, first.z)

	for _, side in { -1, 1 } do
		PartMaker.make(
			"Post",
			Vector3.new(2, HEIGHT + ROOTS, 2),
			CFrame.new(door + Vector3.new(0, (HEIGHT - ROOTS) / 2, side * HALF_WIDTH)),
			Enum.Material.Wood,
			WOOD,
			model
		)
		addLamp(door + Vector3.new(-2, HEIGHT - 3, side * (HALF_WIDTH - 1.5)), 24, LAMP, model)
	end
	PartMaker.make(
		"Beam",
		Vector3.new(2.4, 2, HALF_WIDTH * 2 + 6),
		CFrame.new(door + Vector3.new(0, HEIGHT + 1, 0)),
		Enum.Material.Wood,
		WOOD,
		model
	)

	-- The front of the sign faces west, out of the cave.
	local sign = PartMaker.make(
		"Sign",
		Vector3.new(14, 4, 0.6),
		CFrame.lookAlong(door + Vector3.new(-2, HEIGHT + 3, 0), -Vector3.xAxis),
		Enum.Material.WoodPlanks,
		WOOD,
		model
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 240, 210)
	label.Text = "IRON CAVE"
	label.Parent = gui

	-- The rooms are listed as pairs of points, so one lamp for every second wide point.
	local wide = 0
	for _, point in cave.points do
		if point.radius >= cave.roomRadius then
			wide += 1
			if wide % 2 == 1 then
				local ceiling = point.floor + cave.centerHeight + point.radius
				addLamp(Vector3.new(point.x, ceiling - 8, point.z), 50, ROOM_LAMP, model)
			end
		end
	end
end

return CaveEntrance
