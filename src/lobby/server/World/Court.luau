--!strict
-- The covered court itself: floor, painted lines, roof, posts, basketball rings, bleachers and lamps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CourtPlan = require(ReplicatedStorage.Shared.Lobby.CourtPlan)
local Parts = require(script.Parent.Parts)

local Court = {}

local WOOD = Color3.fromRGB(198, 142, 84)
local LINE = Color3.fromRGB(246, 232, 200)
local CONCRETE = Color3.fromRGB(150, 148, 142)
local STEEL = Color3.fromRGB(196, 206, 212)
local ROOF = Color3.fromRGB(62, 106, 136)
local ORANGE = Color3.fromRGB(210, 84, 44)
local BENCHES =
	{ Color3.fromRGB(66, 112, 74), Color3.fromRGB(226, 178, 70), Color3.fromRGB(170, 66, 46) }
local LAMP = Color3.fromRGB(255, 236, 196)

local ROOF_STRIPS = 14
local POST_XS = { -84, -42, 0, 42, 84 }
local LINE_HEIGHT, LINE_WIDTH = 0.06, 0.6
-- The painted court, smaller than the floor.
local COURT_X, COURT_BACK, COURT_FRONT = 76, -58, 18
local MIDDLE_Z = (COURT_BACK + COURT_FRONT) / 2
local WALL_HEIGHT = 60

local WIDTH = 2 * CourtPlan.halfWidth
local DEPTH = CourtPlan.front - CourtPlan.back
local FLOOR_Z = (CourtPlan.front + CourtPlan.back) / 2

local function buildFloor(parent: Instance)
	Parts.make(
		"Floor",
		Vector3.new(WIDTH, 2, DEPTH),
		CFrame.new(0, -1, FLOOR_Z),
		WOOD,
		parent,
		{ material = Enum.Material.WoodPlanks, isSolid = true }
	)
	Parts.make(
		"Slab",
		Vector3.new(WIDTH + 2 * CourtPlan.slabEdge, 7, DEPTH + 2 * CourtPlan.slabEdge),
		CFrame.new(0, -3.8, FLOOR_Z),
		CONCRETE,
		parent,
		{ material = Enum.Material.Concrete, isSolid = true }
	)

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Anchored = true
	spawnLocation.Size = Vector3.new(16, 1, 12)
	-- Its top is level with the floor.
	spawnLocation.Position = Vector3.new(0, -0.5, 0)
	spawnLocation.Transparency = 1
	spawnLocation.Parent = parent
end

local function line(x: number, z: number, long: number, deep: number, parent: Instance)
	Parts.make(
		"Line",
		Vector3.new(long, LINE_HEIGHT, deep),
		CFrame.new(x, LINE_HEIGHT / 2, z),
		LINE,
		parent
	)
end

local function buildLines(parent: Instance)
	local depth = COURT_FRONT - COURT_BACK
	for _, z in { COURT_BACK, COURT_FRONT } do
		line(0, z, 2 * COURT_X, LINE_WIDTH, parent)
	end
	for _, x in { -COURT_X, 0, COURT_X } do
		line(x, MIDDLE_Z, LINE_WIDTH, depth, parent)
	end
	-- The circle in the middle is a light plate with a smaller one of wood on it.
	local at = Vector3.new(0, 0.05, MIDDLE_Z)
	Parts.disc("Circle", 22, 0.1, at, LINE, parent)
	Parts.disc(
		"CircleInside",
		20.8,
		0.12,
		at,
		WOOD,
		parent,
		{ material = Enum.Material.WoodPlanks }
	)
	for _, side in { -1, 1 } do
		local x = side * (COURT_X - 9)
		line(x, MIDDLE_Z - 8, 18, LINE_WIDTH, parent)
		line(x, MIDDLE_Z + 8, 18, LINE_WIDTH, parent)
		line(side * (COURT_X - 18), MIDDLE_Z, LINE_WIDTH, 16, parent)
	end
end

local function buildRoof(parent: Instance)
	local points = CourtPlan.roof(ROOF_STRIPS)
	for index = 1, #points - 1 do
		local from = Vector3.new(0, points[index][2], points[index][1])
		local to = Vector3.new(0, points[index + 1][2], points[index + 1][1])
		local place = CFrame.lookAt((from + to) / 2, to)
		local long = (to - from).Magnitude + 0.3
		Parts.make(
			"Roof",
			Vector3.new(WIDTH + 2 * CourtPlan.overhang, 0.5, long),
			place,
			ROOF,
			parent,
			{ material = Enum.Material.Metal, hasShadow = true }
		)
		for _, x in POST_XS do
			Parts.make(
				"Rib",
				Vector3.new(0.9, 1.2, long),
				place * CFrame.new(x, -0.9, 0),
				STEEL,
				parent,
				{ material = Enum.Material.Metal }
			)
		end
	end
	local height = CourtPlan.eavesY + 1
	for _, x in POST_XS do
		for _, z in { CourtPlan.back + 1, CourtPlan.front - 1 } do
			Parts.make(
				"Post",
				Vector3.new(1.6, height, 1.6),
				CFrame.new(x, height / 2, z),
				STEEL,
				parent,
				{ material = Enum.Material.Metal, isSolid = true }
			)
			Parts.make(
				"PostFoot",
				Vector3.new(3, 2.4, 3),
				CFrame.new(x, 1.2, z),
				CONCRETE,
				parent,
				{ material = Enum.Material.Concrete, isSolid = true }
			)
		end
	end
end

local function buildRing(side: number, parent: Instance)
	local x = side * (COURT_X + 2)
	local metal: Parts.Look = { material = Enum.Material.Metal, isSolid = true }
	Parts.make(
		"RingPost",
		Vector3.new(1.2, 15, 1.2),
		CFrame.new(x + side * 2, 7.5, MIDDLE_Z),
		STEEL,
		parent,
		metal
	)
	Parts.make(
		"Board",
		Vector3.new(0.5, 7, 11),
		CFrame.new(x, 14.5, MIDDLE_Z),
		Color3.fromRGB(244, 242, 234),
		parent,
		{ isSolid = true }
	)
	local front = x - side * 0.3
	for _, bar in { { 15.6, 4 }, { 12.4, 4 } } do
		Parts.make(
			"Mark",
			Vector3.new(0.1, 0.35, bar[2]),
			CFrame.new(front, bar[1], MIDDLE_Z),
			ORANGE,
			parent
		)
	end
	for _, z in { -1.85, 1.85 } do
		Parts.make(
			"Mark",
			Vector3.new(0.1, 3.5, 0.35),
			CFrame.new(front, 14, MIDDLE_Z + z),
			ORANGE,
			parent
		)
	end
	-- The ring is made of short bars around a circle.
	local bars, radius = 10, 1.7
	for index = 1, bars do
		local turn = CFrame.Angles(0, index / bars * 2 * math.pi, 0)
		Parts.make(
			"Ring",
			Vector3.new(1.15, 0.25, 0.25),
			CFrame.new(x - side * (radius + 0.5), 12, MIDDLE_Z) * turn * CFrame.new(0, 0, radius),
			ORANGE,
			parent,
			{ material = Enum.Material.Metal }
		)
	end
end

local function buildBleachers(parent: Instance)
	for step, color in BENCHES do
		local height = step * 1.6
		Parts.make(
			"Bleacher",
			Vector3.new(68, height, 3.4),
			CFrame.new(0, height / 2, 21 + step * 3.4),
			color,
			parent,
			{ material = Enum.Material.Wood, isSolid = true }
		)
	end
end

local function buildLamps(parent: Instance)
	for _, x in { -56, 0, 56 } do
		for _, z in { -52, 2 } do
			local lamp = Parts.disc(
				"Lamp",
				4,
				1,
				Vector3.new(x, 23, z),
				LAMP,
				parent,
				{ material = Enum.Material.Neon }
			)
			Parts.make("LampRod", Vector3.new(0.2, 9, 0.2), CFrame.new(x, 28, z), STEEL, parent)
			local light = Instance.new("PointLight")
			light.Color = LAMP
			light.Range = 52
			light.Brightness = 0.9
			light.Parent = lamp
		end
	end
end

-- Players can't walk out into the rain.
local function buildWalls(parent: Instance)
	local function wall(size: Vector3, x: number, z: number)
		local part = Parts.make(
			"Edge",
			size,
			CFrame.new(x, WALL_HEIGHT / 2, z),
			CONCRETE,
			parent,
			{ isSolid = true, transparency = 1 }
		)
		part.CanQuery = false
	end
	for _, side in { -1, 1 } do
		wall(Vector3.new(2, WALL_HEIGHT, DEPTH), side * (CourtPlan.halfWidth + 1), FLOOR_Z)
	end
	wall(Vector3.new(WIDTH + 4, WALL_HEIGHT, 2), 0, CourtPlan.back - 1)
	wall(Vector3.new(WIDTH + 4, WALL_HEIGHT, 2), 0, CourtPlan.front + 1)
end

function Court.build()
	local court = Instance.new("Model")
	court.Name = "Court"
	buildFloor(court)
	buildLines(court)
	buildRoof(court)
	buildRing(-1, court)
	buildRing(1, court)
	buildBleachers(court)
	buildLamps(court)
	buildWalls(court)
	court.Parent = Workspace
end

return Court
