--!strict
-- White foam along the edge of the sea while it is pulled back, which turns into a wave when the water returns, and
-- the flopping of fish that lie on the sand. Only for looks.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Beach"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Rules = Shared:WaitForChild("Typhoon")
local BeachSpots = require(Rules:WaitForChild("BeachSpots"))
local Messages = require(Rules:WaitForChild("Messages"))
local Tide = require(Rules:WaitForChild("Tide"))
local LowSea = require(script.Parent.Parent:WaitForChild("Island"):WaitForChild("LowSea"))
local Weather = require(script.Parent:WaitForChild("Weather"))

type Piece = { part: BasePart, mesh: SpecialMesh }
type Slot = { x: number, z: number, isBeach: boolean }

local SeaEdge = {}

local look = Config.look
local AWAY = CFrame.new(0, -500, 0)
local COLOR = Color3.fromRGB(240, 245, 250)
-- Long, flat and wide. The wave is this much higher and wider.
local FLAT = Vector3.new(9, 0.4, 2.4)
local WAVE = Vector3.new(12, 1.9, 3.8)
-- How quickly foam becomes a wave, in seconds.
local GROW_SECONDS = 2
local SLOT_ANGLE = look.foamGap / Island.coast.radius

local amount = if DeviceSpeed.isPhone() then look.phoneFoam else look.foam
local pieces: { Piece } = {}
-- Where the shore is, by slot number. Slots stay in their place when the camera moves.
local slots: { [number]: Slot } = {}
local isShown = false
local wave = 0
local lastDrop = 0
-- Where the server put each fish.
local resting: { [PVInstance]: CFrame } = {}

local function makePiece(folder: Folder): Piece
	local part = Instance.new("Part")
	part.Name = "SeaFoam"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = COLOR
	part.Transparency = 0.15
	part.Size = Vector3.one
	part.CFrame = AWAY
	-- Round, so it has no corners.
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = folder
	return { part = part, mesh = mesh }
end

local function slotAt(index: number): Slot
	local slot = slots[index]
	if slot == nil then
		local x, z = BeachSpots.at(index * SLOT_ANGLE, 0)
		slot = { x = x, z = z, isBeach = BeachSpots.isBeach(x, z) }
		slots[index] = slot
	end
	return slot
end

local function hide()
	for _, piece in pieces do
		piece.part.CFrame = AWAY
	end
	table.clear(slots)
	wave = 0
	isShown = false
end

-- The bottom gets deeper evenly near the shore, so this is how far out the water's edge is.
local function edgeDistance(drop: number): number
	local deep = Island.coast.profile[1]
	return drop * deep[1] / deep[2]
end

local function moveFoam(at: Vector3, drop: number, now: number)
	local out = edgeDistance(drop)
	local middle = math.round(math.atan2(at.Z, at.X) / SLOT_ANGLE)
	local size = FLAT:Lerp(WAVE, wave)
	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	for index, piece in pieces do
		local number = middle + index - math.floor(#pieces / 2)
		local slot = slotAt(number)
		local place = AWAY
		if slot.isBeach then
			local shore = Vector3.new(slot.x, 0, slot.z)
			local away = shore.Unit
			-- The edge comes and goes a little, and never as one straight line.
			local lap = math.sin(now * 1.3 + number * 0.9) * 0.8
			local spot = shore + away * (out + lap)
			local y = Tide.seaY(drop, spot.X, spot.Z) + size.Y * 0.15
			place = CFrame.lookAlong(Vector3.new(spot.X, y, spot.Z), away)
			local change = 1 + 0.25 * math.sin(number * 2.4 + now * 0.8)
			piece.mesh.Scale = Vector3.new(size.X, size.Y * change, size.Z * change)
		end
		parts[index] = piece.part
		places[index] = place
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function moveFish(at: Vector3, now: number)
	for model, place in resting do
		if (place.Position - at).Magnitude > look.flopDistance then
			continue
		end
		local jump = LowSea.flop(now, place.X * 0.7 + place.Z * 1.3)
		model:PivotTo(
			(place + Vector3.yAxis * jump * 0.7) * CFrame.Angles(0, jump * 0.5, jump * 0.4)
		)
	end
end

function SeaEdge.start()
	local folder = Instance.new("Folder")
	folder.Name = "SeaEdge"
	folder.Parent = Workspace
	for index = 1, amount do
		pieces[index] = makePiece(folder)
	end
	local function onFish(thing: Instance)
		if thing:IsA("PVInstance") then
			resting[thing] = thing:GetPivot()
		end
	end
	CollectionService:GetInstanceAddedSignal(Messages.strandedFish):Connect(onFish)
	CollectionService:GetInstanceRemovedSignal(Messages.strandedFish):Connect(function(thing)
		resting[thing :: any] = nil
	end)
	for _, thing in CollectionService:GetTagged(Messages.strandedFish) do
		onFish(thing)
	end

	RunService.Heartbeat:Connect(function(delta)
		local drop = Weather.seaDrop()
		local camera = Workspace.CurrentCamera
		if camera == nil or drop <= 0 then
			if isShown then
				hide()
			end
			lastDrop = drop
			return
		end
		local at = camera.CFrame.Position
		local now = Workspace:GetServerTimeNow()
		moveFish(at, now)
		local step = delta / GROW_SECONDS
		wave = math.clamp(wave + (if drop < lastDrop then step else -step), 0, 1)
		lastDrop = drop
		local x, z = BeachSpots.at(math.atan2(at.Z, at.X), 0)
		if (Vector3.new(x, at.Y, z) - at).Magnitude <= look.foamReach then
			moveFoam(at, drop, now)
			isShown = true
		elseif isShown then
			hide()
		end
	end)
end

return SeaEdge
