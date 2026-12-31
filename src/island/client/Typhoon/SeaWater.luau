--!strict
-- Lowers the sea around the camera while it is pulled back before a typhoon. It is real Roblox water, and like the
-- flood it changes only on this player's screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Beach"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Tide = require(Shared:WaitForChild("Typhoon"):WaitForChild("Tide"))
local Weather = require(script.Parent:WaitForChild("Weather"))

type Chunk = {
	x: number,
	z: number,
	-- How much of the drop each column of blocks gets.
	shares: { { number } },
	drop: number,
	madeAt: number,
}

local SeaWater = {}

local look = Config.look
local BLOCK = 4
local SIZE = look.chunkStuds
local COUNT = SIZE / BLOCK
-- Only the water that can disappear is touched.
local LAYERS = math.ceil(Config.sea.drop / BLOCK)
local BOTTOM = Island.seaLevel - LAYERS * BLOCK
-- Ground that loads late brings the normal sea with it, so everything is made again after this many seconds.
local REFRESH_SECONDS = 15

local around = if DeviceSpeed.isPhone() then look.phoneChunksAround else look.chunksAround
local terrain = Workspace.Terrain
local chunks: { [string]: Chunk } = {}
-- Chunks without any sea that sinks, so they aren't looked at twice.
local isLand: { [string]: boolean } = {}

local function makeChunk(x: number, z: number): Chunk?
	local shares: { { number } } = {}
	local most = 0
	for i = 1, COUNT do
		local row = table.create(COUNT, 0)
		for k = 1, COUNT do
			local share = Tide.share(x * SIZE + (i - 0.5) * BLOCK, z * SIZE + (k - 0.5) * BLOCK)
			row[k] = share
			most = math.max(most, share)
		end
		shares[i] = row
	end
	if most == 0 then
		return nil
	end
	return { x = x, z = z, shares = shares, drop = 0, madeAt = -math.huge }
end

-- 0 brings back the normal sea.
local function fill(chunk: Chunk, drop: number)
	local corner = Vector3.new(chunk.x * SIZE, BOTTOM, chunk.z * SIZE)
	local region = Region3.new(corner, corner + Vector3.new(SIZE, LAYERS * BLOCK, SIZE))
	local solid = terrain:ReadVoxelChannels(region, BLOCK, { "SolidOccupancy" }).SolidOccupancy
	local liquid: { { { number } } } = {}
	for i = 1, COUNT do
		local slice: { { number } } = {}
		local shares = chunk.shares[i]
		for j = 1, LAYERS do
			local row = table.create(COUNT, 0)
			local ground = solid[i][j]
			local blockY = BOTTOM + (j - 1) * BLOCK
			for k = 1, COUNT do
				if ground[k] < 1 then
					local y = Island.seaLevel - drop * shares[k]
					row[k] = math.clamp((y - blockY) / BLOCK, 0, 1)
				end
			end
			slice[j] = row
		end
		liquid[i] = slice
	end
	terrain:WriteVoxelChannels(region, BLOCK, { LiquidOccupancy = liquid })
	chunk.drop = drop
	chunk.madeAt = os.clock()
end

-- Puts back one chunk that is far away, or any when the sea is normal again.
local function restoreOne(middleX: number, middleZ: number, drop: number): boolean
	for key, chunk in chunks do
		local isNear = math.abs(chunk.x - middleX) <= around
			and math.abs(chunk.z - middleZ) <= around
		if drop <= 0 or not isNear then
			fill(chunk, 0)
			chunks[key] = nil
			return true
		end
	end
	return false
end

-- Makes at most one chunk, the one that needs it most. Close ones come first.
local function update(middleX: number, middleZ: number, drop: number)
	if restoreOne(middleX, middleZ, drop) or drop <= 0 then
		return
	end
	local worst: Chunk? = nil
	local most = 1
	for x = middleX - around, middleX + around do
		for z = middleZ - around, middleZ + around do
			local key = `{x}:{z}`
			if isLand[key] then
				continue
			end
			local chunk = chunks[key]
			if chunk == nil then
				local made = makeChunk(x, z)
				if made == nil then
					isLand[key] = true
				else
					chunks[key] = made
				end
				-- Working out where the sea sinks is enough for one frame.
				return
			end
			local distance = math.max(math.abs(x - middleX), math.abs(z - middleZ))
			local need = math.max(
				math.abs(chunk.drop - drop) / look.waterStep,
				(os.clock() - chunk.madeAt) / REFRESH_SECONDS
			)
			if need >= 1 and need * 2 / (1 + distance) >= most then
				most = need * 2 / (1 + distance)
				worst = chunk
			elseif need >= 1 and worst == nil then
				worst = chunk
			end
		end
	end
	if worst then
		fill(worst, drop)
	end
end

function SeaWater.start()
	RunService.Heartbeat:Connect(function()
		local drop = Weather.seaDrop()
		if drop <= 0 and next(chunks) == nil then
			return
		end
		local camera = Workspace.CurrentCamera
		if camera then
			local at = camera.CFrame.Position
			update(math.floor(at.X / SIZE), math.floor(at.Z / SIZE), drop)
		end
	end)
end

return SeaWater
