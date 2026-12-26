--!strict
-- The water of the flood. Around the camera it is real Roblox water, so people can swim in it and it gets into
-- houses. It exists only on this player's screen: changing it for the whole island would be far too slow. A
-- flat sheet shows the water further away.
--
-- The server doesn't see this water. It works out how deep everyone stands from the same height.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Weather = require(script.Parent:WaitForChild("Weather"))

type Chunk = { x: number, z: number, y: number, madeAt: number }

local FloodWater = {}

local look = Config.look
local BLOCK = 4
local SIZE = look.chunkStuds
local COUNT = SIZE / BLOCK
local BOTTOM = Island.seaLevel
local LAYERS = math.ceil((Island.maxFloodY - BOTTOM) / BLOCK)
-- Ground that loads late replaces our water, so every chunk is made again after this many seconds.
local REFRESH_SECONDS = 15
-- The sheet lies a little lower, so it doesn't flicker where it meets the real water.
local SHEET_DROP = 0.2
local AWAY = CFrame.new(0, -500, 0)

local around = if DeviceSpeed.isPhone() then look.phoneChunksAround else look.chunksAround
local terrain = Workspace.Terrain
local chunks: { [string]: Chunk } = {}
local sheets: { Part } = {}

-- Fills one chunk up to this height. BOTTOM takes the water away.
local function fill(chunk: Chunk, y: number)
	local corner = Vector3.new(chunk.x * SIZE, BOTTOM, chunk.z * SIZE)
	local region = Region3.new(corner, corner + Vector3.new(SIZE, LAYERS * BLOCK, SIZE))
	local solid = terrain:ReadVoxelChannels(region, BLOCK, { "SolidOccupancy" }).SolidOccupancy
	local shares = table.create(LAYERS, 0)
	for j = 1, LAYERS do
		shares[j] = math.clamp((y - BOTTOM) / BLOCK - (j - 1), 0, 1)
	end
	local liquid: { { { number } } } = {}
	for i = 1, COUNT do
		local slice: { { number } } = {}
		for j = 1, LAYERS do
			local share = shares[j]
			local row = table.create(COUNT, share)
			if share > 0 then
				local ground = solid[i][j]
				for k = 1, COUNT do
					if ground[k] >= 1 then
						row[k] = 0
					end
				end
			end
			slice[j] = row
		end
		liquid[i] = slice
	end
	terrain:WriteVoxelChannels(region, BLOCK, { LiquidOccupancy = liquid })
	chunk.y = y
	chunk.madeAt = os.clock()
end

-- Four sheets around the square of real water.
local function moveSheets(middleX: number, middleZ: number, y: number?)
	if y == nil then
		for _, sheet in sheets do
			sheet.CFrame = AWAY
		end
		return
	end
	local inner = (around + 0.5) * SIZE
	local width = look.sheetReach - inner
	local offset = inner + width / 2
	local height = y - SHEET_DROP
	local long = Vector3.new(look.sheetReach * 2, 0.1, width)
	local short = Vector3.new(width, 0.1, inner * 2)
	sheets[1].Size, sheets[2].Size = long, long
	sheets[3].Size, sheets[4].Size = short, short
	sheets[1].CFrame = CFrame.new(middleX, height, middleZ - offset)
	sheets[2].CFrame = CFrame.new(middleX, height, middleZ + offset)
	sheets[3].CFrame = CFrame.new(middleX - offset, height, middleZ)
	sheets[4].CFrame = CFrame.new(middleX + offset, height, middleZ)
end

-- Makes at most one chunk, the one that needs it most.
local function updateChunks(middleX: number, middleZ: number, y: number?)
	for key, chunk in chunks do
		local isNear = math.abs(chunk.x - middleX) <= around
			and math.abs(chunk.z - middleZ) <= around
		if y == nil or not isNear then
			fill(chunk, BOTTOM)
			chunks[key] = nil
			return
		end
	end
	if y == nil then
		return
	end
	local worst: Chunk? = nil
	local most = 1
	for x = middleX - around, middleX + around do
		for z = middleZ - around, middleZ + around do
			local key = `{x}:{z}`
			local chunk = chunks[key]
			if chunk == nil then
				chunk = { x = x, z = z, y = BOTTOM, madeAt = -math.huge }
				chunks[key] = chunk
			end
			local need = math.max(
				math.abs(chunk.y - y) / look.waterStep,
				(os.clock() - chunk.madeAt) / REFRESH_SECONDS
			)
			if x == middleX and z == middleZ then
				-- The water a player stands in comes first.
				need *= 2
			end
			if need >= most then
				most = need
				worst = chunk
			end
		end
	end
	if worst then
		fill(worst, y)
	end
end

local function makeSheets()
	local color = look.floodColor
	for index = 1, 4 do
		local sheet = Instance.new("Part")
		sheet.Name = "FloodSheet"
		sheet.Anchored = true
		sheet.CanCollide = false
		sheet.CanQuery = false
		sheet.CanTouch = false
		sheet.CastShadow = false
		sheet.Material = Enum.Material.SmoothPlastic
		sheet.Color = Color3.fromRGB(color[1], color[2], color[3])
		sheet.Transparency = 0.08
		sheet.Reflectance = 0.08
		sheet.CFrame = AWAY
		sheet.Parent = Workspace
		sheets[index] = sheet
	end
end

function FloodWater.start()
	makeSheets()
	RunService.Heartbeat:Connect(function()
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		local y = Weather.floodY()
		if y == nil and next(chunks) == nil then
			moveSheets(0, 0, nil)
			return
		end
		local position = camera.CFrame.Position
		local x, z = math.floor(position.X / SIZE), math.floor(position.Z / SIZE)
		updateChunks(x, z, y)
		moveSheets((x + 0.5) * SIZE, (z + 0.5) * SIZE, y)
	end)
end

return FloodWater
