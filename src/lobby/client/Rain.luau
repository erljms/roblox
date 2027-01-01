--!strict
-- Light rain around the covered court. It falls only outside the roof, so nothing has to look for what is below a drop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CourtPlan = require(Shared:WaitForChild("Lobby"):WaitForChild("CourtPlan"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))

local Rain = {}

local DROPS, PHONE_DROPS = 260, 110
local SIZE = Vector3.new(0.06, 3.2, 0.06)
local COLOR = Color3.fromRGB(206, 216, 224)
local SPEED = 95
local TOP, BOTTOM = 46, -2
-- How far from the roof it still rains.
local REACH = 45

local random = Random.new()

-- A random place beside the roof.
local function findPlace(): (number, number)
	local wide = CourtPlan.halfWidth + CourtPlan.overhang
	while true do
		local x = random:NextNumber(-wide - REACH, wide + REACH)
		local z = random:NextNumber(CourtPlan.back - REACH, CourtPlan.front + REACH)
		if not CourtPlan.isInside(x, z, -CourtPlan.overhang - 1) then
			return x, z
		end
	end
end

function Rain.start()
	local folder = Instance.new("Folder")
	folder.Name = "Rain"
	local parts: { BasePart } = {}
	local places: { Vector3 } = {}
	for _ = 1, if DeviceSpeed.isPhone() then PHONE_DROPS else DROPS do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = COLOR
		part.Transparency = 0.5
		part.Size = SIZE
		part.Parent = folder
		table.insert(parts, part)
		local x, z = findPlace()
		table.insert(places, Vector3.new(x, random:NextNumber(BOTTOM, TOP), z))
	end
	folder.Parent = Workspace

	local frames: { CFrame } = {}
	RunService.Heartbeat:Connect(function(delta)
		for index, place in places do
			local y = place.Y - SPEED * delta
			if y < BOTTOM then
				local x, z = findPlace()
				place = Vector3.new(x, TOP, z)
			else
				place = Vector3.new(place.X, y, place.Z)
			end
			places[index] = place
			frames[index] = CFrame.new(place)
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return Rain
