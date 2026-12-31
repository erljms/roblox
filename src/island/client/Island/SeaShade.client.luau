--!strict
-- Makes the water darker while the camera is in it: the color far away changes with the depth, and a soft
-- shade over the screen is darker toward the bottom of the sea. Above the water everything is normal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Scenery"))
local SeaShade = require(Shared:WaitForChild("Island"):WaitForChild("SeaShade"))
local Shape = require(Shared:WaitForChild("Island"):WaitForChild("Shape"))
local Tide = require(Shared:WaitForChild("Typhoon"):WaitForChild("Tide"))
local TyphoonConfig = require(Shared:WaitForChild("Config"):WaitForChild("Typhoon"))
local Weather = require(script.Parent.Parent:WaitForChild("Typhoon"):WaitForChild("Weather"))

-- The shade is worked out for this many rows of the screen, and Roblox blends between them.
local ROWS = 6
-- Smaller changes than these, in studs and radians, can't be seen, so they are skipped.
local DEPTH_STEP = 0.1
local PITCH_STEP = 0.01

local function toColor(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local clearColor = toColor(Config.river.color)
local floodColor = toColor(TyphoonConfig.look.floodColor)
local deepColor = toColor(Config.seaShade.deepColor)
local terrain = Workspace.Terrain

local gui = Instance.new("ScreenGui")
gui.Name = "SeaShade"
gui.ResetOnSpawn = false
-- Also behind the bar at the top of the screen, and under every button.
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = -100
gui.Enabled = false

local cover = Instance.new("Frame")
cover.Size = UDim2.fromScale(1, 1)
cover.BorderSizePixel = 0
cover.BackgroundColor3 = toColor(Config.seaShade.shadeColor)
cover.Active = false
cover.Parent = gui

local gradient = Instance.new("UIGradient")
gradient.Rotation = 90
gradient.Parent = cover
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- How deep the camera is in the water, or 0 when it isn't in it.
local function depthOf(position: Vector3): number
	local waterY = Weather.floodY() or Tide.seaY(Weather.seaDrop(), position.X, position.Z)
	local depth = waterY - position.Y
	if depth <= 0 or Shape.heightAt(position.X, position.Z) > position.Y then
		return 0
	end
	return depth
end

local lastDepth, lastPitch, lastView = 0, 0, 0

RunService.RenderStepped:Connect(function()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local depth = depthOf(camera.CFrame.Position)
	local normalColor = clearColor:Lerp(floodColor, Weather.mud())
	if depth == 0 then
		gui.Enabled = false
		if terrain.WaterColor ~= normalColor then
			terrain.WaterColor = normalColor
		end
		return
	end

	local pitch = math.asin(math.clamp(camera.CFrame.LookVector.Y, -1, 1))
	local view = math.rad(camera.FieldOfView)
	if
		gui.Enabled
		and math.abs(depth - lastDepth) < DEPTH_STEP
		and math.abs(pitch - lastPitch) < PITCH_STEP
		and math.abs(view - lastView) < PITCH_STEP
	then
		return
	end
	lastDepth, lastPitch, lastView = depth, pitch, view

	terrain.WaterColor = normalColor:Lerp(deepColor, SeaShade.depthShare(depth))
	local points: { NumberSequenceKeypoint } = {}
	for index = 0, ROWS - 1 do
		local row = index / (ROWS - 1)
		local amount = SeaShade.amountAt(depth, SeaShade.pitchAtRow(pitch, view, row))
		table.insert(points, NumberSequenceKeypoint.new(row, 1 - amount))
	end
	gradient.Transparency = NumberSequence.new(points)
	gui.Enabled = true
end)
