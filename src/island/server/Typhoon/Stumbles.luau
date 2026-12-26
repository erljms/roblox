--!strict
-- Decides when the wind makes someone stumble. It is only for looks and slows them for a moment: it takes no
-- health. The screens show it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Typhoon)
local Messages = require(ReplicatedStorage.Shared.Typhoon.Messages)
local Wind = require(ReplicatedStorage.Shared.Typhoon.Wind)

local Clock = require(script.Parent.Clock)

local Stumbles = {}

local rule = Config.wind.stumble
-- Faster than this up or down is jumping or falling.
local MAX_RISE = 8

local random = Random.new()
-- When each player can stumble again, by user id.
local nextAt: { [number]: number } = {}

function Stumbles.stumble(player: Player)
	nextAt[player.UserId] = os.clock() + rule.seconds + rule.pauseSeconds
	player:SetAttribute(Messages.stumbledAt, Workspace:GetServerTimeNow())
end

-- Asks about one player who was in this wind for the last `seconds`.
function Stumbles.check(
	player: Player,
	root: BasePart,
	felt: number,
	water: number,
	seconds: number
)
	if felt <= 0 or water > rule.maxWater or os.clock() < (nextAt[player.UserId] or 0) then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	-- Someone who is knocked down already lies on the ground.
	if humanoid == nil or humanoid.Health <= 0 or humanoid.PlatformStand or humanoid.Sit then
		return
	end
	local velocity = root.AssemblyLinearVelocity
	local walking = Vector3.new(velocity.X, 0, velocity.Z)
	if walking.Magnitude < rule.minSpeed or math.abs(velocity.Y) > MAX_RISE then
		return
	end
	local along = walking.Unit:Dot(Clock.windTo())
	if random:NextNumber() < Wind.stumbleChance(felt, along) * seconds then
		Stumbles.stumble(player)
	end
end

function Stumbles.start()
	Players.PlayerRemoving:Connect(function(player)
		nextAt[player.UserId] = nil
	end)
end

return Stumbles
