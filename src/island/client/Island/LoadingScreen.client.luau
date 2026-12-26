--!strict
-- Covers the screen until this player's character is there. Until then the camera is in the middle of the world,
-- where the server puts plants and rocks together, and they would fly past it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ui = require(Shared:WaitForChild("Ui"))

-- Whatever goes wrong, nobody looks at this for longer.
local LONGEST = 90
local CHECK_SECONDS = 0.1

local player = Players.LocalPlayer

local function isReady(): boolean
	local state = player:GetAttribute("LifeState")
	if state ~= nil and state ~= "Alive" then
		-- Someone who is out only watches, and has no character.
		return true
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsDescendantOf(Workspace)
end

local screen = Ui.screen("Loading", player:WaitForChild("PlayerGui"))
screen.ScreenInsets = Enum.ScreenInsets.None
-- Above all other screens.
screen.DisplayOrder = 50
local cover = Instance.new("Frame")
cover.Size = UDim2.fromScale(1, 1)
cover.BackgroundColor3 = Ui.colors.panel
cover.BorderSizePixel = 0
cover.Parent = screen
local text = Ui.text("Getting the island ready...", 26, 1, cover)
text.AnchorPoint = Vector2.new(0.5, 0.5)
text.Position = UDim2.fromScale(0.5, 0.5)

local endsAt = os.clock() + LONGEST
while not isReady() and os.clock() < endsAt do
	task.wait(CHECK_SECONDS)
end
screen:Destroy()
