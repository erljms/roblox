--!strict
-- What the player points at: with the mouse, or with the middle of the screen on a phone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Site = require(Shared:WaitForChild("Building"):WaitForChild("Site"))

local Aim = {}

local REACH = 120
-- Where a piece shows when the player aims at the sky.
local OPEN_AIR = 28

function Aim.usesTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- `at` is a point on the whole screen, with the top bar included.
local function cast(at: Vector2, ignore: { Instance }): (Vector3, Instance?)
	local camera = Workspace.CurrentCamera
	local ray = camera:ViewportPointToRay(at.X, at.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local character = Players.LocalPlayer.Character
	if character then
		table.insert(ignore, character)
	end
	-- Pieces go over decorative rocks, so players aim at the ground behind them.
	local scenery = Workspace:FindFirstChild(Site.SCENERY)
	if scenery then
		table.insert(ignore, scenery)
	end
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * REACH, params)
	if hit then
		return hit.Position, hit.Instance
	end
	return ray.Origin + ray.Direction * OPEN_AIR, nil
end

function Aim.point(ignore: Instance?): Vector3
	local at = if Aim.usesTouch()
		then Workspace.CurrentCamera.ViewportSize / 2
		else UserInputService:GetMouseLocation()
	return (cast(at, if ignore then { ignore } else {}))
end

-- What is under a click or tap.
function Aim.instanceAt(at: Vector2): Instance?
	local _, instance = cast(at, {})
	return instance
end

return Aim
