--!strict
-- Whether the camera is under the open sky. Effects in front of the camera would go through roofs without this.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cave = require(Shared:WaitForChild("Island"):WaitForChild("Cave"))

local Outside = {}

local ROOF_SEARCH = 60
local CHECK_SECONDS = 0.25

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local checkedAt = -math.huge
local isOutside = false

function Outside.isCamera(): boolean
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return false
	end
	if os.clock() - checkedAt > CHECK_SECONDS then
		checkedAt = os.clock()
		-- The player's own hat isn't a roof.
		local character = Players.LocalPlayer.Character
		params.FilterDescendantsInstances = if character then { character } else {}
		local at = camera.CFrame.Position
		isOutside = not Cave.contains(at.X, at.Y, at.Z)
			and Workspace:Raycast(at, Vector3.yAxis * ROOF_SEARCH, params) == nil
	end
	return isOutside
end

return Outside
