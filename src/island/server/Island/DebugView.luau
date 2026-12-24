--!strict
-- Studio-only helpers for checking the island: a marker on every resource spot, and a sheet at the height
-- of the deepest flood. Turn them on or off in Config/Island.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Island)
local Debug = require(ReplicatedStorage.Shared.Config.Debug)
local ResourceSpots = require(ReplicatedStorage.Shared.Island.ResourceSpots)
local PartMaker = require(script.Parent.Landmarks.PartMaker)

local DebugView = {}

local COLORS: { [ResourceSpots.Kind]: Color3 } = {
	Kahoy = Color3.fromRGB(40, 100, 50),
	Bato = Color3.fromRGB(130, 130, 130),
	Iron = Color3.fromRGB(190, 100, 60),
	Kogon = Color3.fromRGB(215, 200, 100),
	Strawberry = Color3.fromRGB(220, 40, 60),
	Kamote = Color3.fromRGB(140, 70, 140),
	Fish = Color3.fromRGB(60, 110, 220),
}

function DebugView.build(spots: { [ResourceSpots.Kind]: { CFrame } }, parent: Instance)
	if not (Debug.enabled and RunService:IsStudio()) then
		return
	end

	if Config.debug.showResourceSpots then
		local model = PartMaker.model("SpotMarkers", parent)
		for kind, places in spots do
			-- Tall markers for trees give a feel for the forest before Phase 3 grows it.
			local height = if kind == "Kahoy" then 14 else 2
			for _, place in places do
				local marker = PartMaker.make(
					kind,
					Vector3.new(2, height, 2),
					place + Vector3.new(0, height / 2, 0),
					Enum.Material.SmoothPlastic,
					COLORS[kind],
					model
				)
				marker.CanCollide = false
			end
		end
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
