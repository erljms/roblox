--!strict
-- Studio-only: shows what the island's rules say about the place you are standing on, to check them by
-- walking around.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local Rules = Shared:WaitForChild("Island")
local Cave = require(Rules:WaitForChild("Cave"))
local Landslides = require(Rules:WaitForChild("Landslides"))
local Shape = require(Rules:WaitForChild("Shape"))
local Zones = require(Rules:WaitForChild("Zones"))

local UPDATE_SECONDS = 0.25

if not (Debug.enabled and RunService:IsStudio() and Config.debug.showAreaReadout) then
	return
end

local player = Players.LocalPlayer

local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { Workspace.Terrain }

local gui = Instance.new("ScreenGui")
gui.Name = "AreaReadout"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 8)
label.Size = UDim2.fromOffset(620, 48)
label.BackgroundColor3 = Color3.new(0, 0, 0)
label.BackgroundTransparency = 0.4
label.TextColor3 = Color3.new(1, 1, 1)
label.TextSize = 16
label.Font = Enum.Font.Code
label.Text = ""
label.Parent = gui

while true do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local position = root.Position
		local x, y, z = position.X, position.Y, position.Z
		local hit = Workspace:Raycast(position, Vector3.new(0, -100, 0), onlyTerrain)
		label.Text = string.format(
			"%s   cave: %s   can build: %s   landslide: %s\nx %.0f  y %.0f  z %.0f   planned ground %.1f  real %s",
			Zones.areaAt(x, z, y),
			if Cave.contains(x, y, z) then "yes" else "no",
			if Zones.canBuildAt(x, y, z) then "yes" else "no",
			if Landslides.isRiskAt(x, z) then "yes" else "no",
			x,
			y,
			z,
			Shape.heightAt(x, z),
			if hit then string.format("%.1f", hit.Position.Y) else "-"
		)
	end
	task.wait(UPDATE_SECONDS)
end
