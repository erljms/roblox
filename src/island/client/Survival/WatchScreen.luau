--!strict
-- What a dead player sees: another player, or the place where they died.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Ui = require(Shared:WaitForChild("Ui"))

local WatchScreen = {}

local UPDATE_SECONDS = 0.2
-- From here the camera looks at the place where the player died.
local CAMERA_OFFSET = Vector3.new(0, 14, 22)

local player = Players.LocalPlayer

local function isWatching(): boolean
	return player:GetAttribute("LifeState") == "Out"
end

local function watched(): Player?
	local userId = player:GetAttribute("Watching")
	return if type(userId) == "number" and userId ~= 0
		then Players:GetPlayerByUserId(userId)
		else nil
end

local function humanoidOf(someone: Player?): Humanoid?
	local character = someone and someone.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function moveCamera()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	-- Their character may still be loading.
	local subject = humanoidOf(watched())
	if subject then
		camera.CameraType = Enum.CameraType.Custom
		if camera.CameraSubject ~= subject then
			camera.CameraSubject = subject
		end
		return
	end
	local diedAt = player:GetAttribute("DiedAt")
	if typeof(diedAt) == "Vector3" then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(diedAt + CAMERA_OFFSET, diedAt)
	end
end

function WatchScreen.start(screen: ScreenGui)
	local request = Remotes.get("SurvivalRequest")
	local card = Ui.panel("Watch", 420, screen)
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -12)
	card.Visible = false
	Ui.scale(card)
	Ui.text("You're out", 24, 1, card)
	Ui.text("You can keep watching, or go back to the lobby.", 17, 2, card)

	local row = Ui.row("", 3, card)
	local name = row:FindFirstChildOfClass("TextLabel") :: TextLabel
	name.Position = UDim2.fromOffset(60, 0)
	name.Size = UDim2.new(1, -120, 1, 0)
	name.TextXAlignment = Enum.TextXAlignment.Center
	for _, side in { { text = "<", step = -1, x = 0 }, { text = ">", step = 1, x = 1 } } do
		local button = Ui.button(side.text, Ui.colors.quiet, 1, row, function()
			request:FireServer("Watch", side.step)
		end)
		button.Size = UDim2.new(0, 52, 1, 0)
		button.AnchorPoint = Vector2.new(side.x, 0)
		button.Position = UDim2.fromScale(side.x, 0)
	end

	task.spawn(function()
		while true do
			local isNow = isWatching()
			card.Visible = isNow
			if isNow then
				local other = watched()
				row.Visible = other ~= nil
				name.Text = if other then `Watching {other.DisplayName}` else ""
				moveCamera()
			end
			task.wait(UPDATE_SECONDS)
		end
	end)
end

return WatchScreen
