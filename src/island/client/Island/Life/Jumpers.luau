--!strict
-- Now and then a fish jumps out of the river or the sea, with a splash where it leaves and lands.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Life")).jumpers
local Island = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local LifeRules = require(Shared:WaitForChild("Island"):WaitForChild("LifeRules"))
local LifeEvents = require(script.Parent:WaitForChild("LifeEvents"))
local Stage = require(script.Parent:WaitForChild("Stage"))

local Jumpers = {}

-- Comes with Roblox, so nothing has to be uploaded.
local SPRAY_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local SPRAY_COLOR = Color3.fromRGB(236, 248, 250)
local TRIES = 5
-- Its middle starts this far under water.
local START_DEPTH = 0.7
local DROPS_OUT, DROPS_IN = 6, 14

local fish: BasePart? = nil
local spray: Part
local drops: ParticleEmitter

local startedAt: number? = nil
local from, way = Vector3.zero, Vector3.xAxis
local nextAt = 0

function Jumpers.start()
	fish = Stage.copy("Jumper", 1)
	spray = Stage.part(Vector3.new(1, 0.1, 1), SPRAY_COLOR)
	spray.Transparency = 1
	drops = Instance.new("ParticleEmitter")
	drops.Texture = SPRAY_TEXTURE
	drops.Color = ColorSequence.new(SPRAY_COLOR)
	drops.Size = NumberSequence.new(0.35, 0.12)
	drops.Transparency = NumberSequence.new(0.1, 0.7)
	drops.Lifetime = NumberRange.new(0.35, 0.65)
	drops.Speed = NumberRange.new(7, 12)
	drops.Acceleration = Vector3.new(0, -38, 0)
	drops.SpreadAngle = Vector2.new(32, 32)
	drops.EmissionDirection = Enum.NormalId.Top
	drops.LightInfluence = 1
	drops.Rate = 0
	drops.Parent = spray
end

local function splash(at: Vector3, amount: number)
	spray.CFrame = CFrame.new(at.X, Island.seaLevel + 0.1, at.Z)
	drops:Emit(amount)
end

function Jumpers.update(now: number)
	local body = fish
	if startedAt == nil or body == nil then
		return
	end
	local share = (now - startedAt) / Config.seconds
	local across = from + way * Config.length * math.min(share, 1)
	if share >= 1 then
		startedAt = nil
		Stage.hide(body)
		splash(across, DROPS_IN)
		LifeEvents.fishSplashed:fire(Vector3.new(across.X, Island.seaLevel, across.Z))
		return
	end
	local height, climb = LifeRules.jump(share)
	Stage.move(
		body,
		CFrame.lookAlong(across + Vector3.yAxis * (height - START_DEPTH), way)
			* CFrame.Angles(math.rad(climb), 0, math.sin(now * 24) * 0.12)
	)
end

-- About once a second.
function Jumpers.look(camera: Vector3)
	local now = os.clock()
	if fish == nil or startedAt or now < nextAt or not Stage.isCalm() then
		return
	end
	for _ = 1, TRIES do
		local x, z = Stage.around(camera, Config.nearest, Config.farthest)
		local angle = Stage.random:NextNumber(0, 2 * math.pi)
		local toX, toZ = math.cos(angle), math.sin(angle)
		if
			LifeRules.canJump(x, z)
			and LifeRules.canJump(x + toX * Config.length, z + toZ * Config.length)
		then
			from = Vector3.new(x, Island.seaLevel, z)
			way = Vector3.new(toX, 0, toZ)
			startedAt = now
			nextAt = now + Stage.between(Config.waitSeconds)
			splash(from, DROPS_OUT)
			return
		end
	end
end

return Jumpers
