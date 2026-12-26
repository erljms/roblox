--!strict
-- Shows people who stumble in the wind: they fall forward, and get up again. Every screen does this for every
-- character nearby.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Messages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))

-- What holds the body to its invisible root: a motor, or an attachment in newer characters.
type Joint = { set: (CFrame) -> (), normal: CFrame }

local Stumbling = {}

local SECONDS = Config.wind.stumble.seconds
local FALL_SECONDS = 0.3
local RISE_SECONDS = 0.55
-- How far the body leans at most, and how much lower it is then.
local LEAN = math.rad(78)
local DROP = 2.1

local fallen: { [Player]: Joint } = {}

local function secondsSince(player: Player): number
	local at = player:GetAttribute(Messages.stumbledAt)
	return if type(at) == "number" then Workspace:GetServerTimeNow() - at else math.huge
end

function Stumbling.isDown(player: Player): boolean
	return secondsSince(player) < SECONDS
end

-- 0 standing, 1 flat on the ground.
local function downShare(seconds: number): number
	local share = math.min(seconds / FALL_SECONDS, (SECONDS - seconds) / RISE_SECONDS, 1)
	local t = math.max(share, 0)
	return t * t * (3 - 2 * t)
end

local function findJoint(character: Model): Joint?
	local root = character:FindFirstChild("HumanoidRootPart")
	for _, thing in character:GetDescendants() do
		if thing:IsA("Motor6D") and thing.Part0 == root then
			return {
				normal = thing.C0,
				set = function(place)
					thing.C0 = place
				end,
			}
		elseif thing:IsA("AnimationConstraint") then
			local holder = thing.Attachment0
			if holder and holder.Parent == root then
				return {
					normal = holder.CFrame,
					set = function(place)
						holder.CFrame = place
					end,
				}
			end
		end
	end
	return nil
end

local function update()
	for _, player in Players:GetPlayers() do
		local joint = fallen[player]
		if Stumbling.isDown(player) then
			if joint == nil and player.Character then
				joint = findJoint(player.Character)
				fallen[player] = joint
			end
			if joint then
				local share = downShare(secondsSince(player))
				joint.set(
					CFrame.new(0, -DROP * share, 0)
						* CFrame.Angles(-LEAN * share, 0, 0)
						* joint.normal
				)
			end
		elseif joint then
			joint.set(joint.normal)
			fallen[player] = nil
		end
	end
end

function Stumbling.start()
	RunService.PreRender:Connect(update)
	Players.PlayerRemoving:Connect(function(player)
		fallen[player] = nil
	end)
end

return Stumbling
