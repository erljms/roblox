--!strict
-- A Studio-only helper for checking the island: a sheet at the height of the deepest flood. Turn it on or off
-- in Config/Island.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local PartMaker = require(script.Parent.Landmarks.PartMaker)

local DebugView = {}

function DebugView.build(parent: Instance)
	if not (Debug.enabled and RunService:IsStudio()) then
		return
	end

	if Config.debug.showHighestFlood then
		-- Four sheets, because Roblox parts can't be longer than 2,048 studs.
		local size = Config.coast.radius
		for _, corner in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
			local sheet = PartMaker.make(
				"HighestFlood",
				Vector3.new(size, 0.2, size),
				CFrame.new(corner[1] * size / 2, Config.maxFloodY - 0.1, corner[2] * size / 2),
				Enum.Material.SmoothPlastic,
				Color3.fromRGB(40, 90, 200),
				parent
			)
			sheet.Transparency = 0.5
			sheet.CanCollide = false
		end
	end
end

return DebugView
