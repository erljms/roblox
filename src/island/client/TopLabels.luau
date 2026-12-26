--!strict
-- The day and the money at the top of the screen. On a phone they make room for bigger panels.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))

local TopLabels = {}

-- In Studio the place readout covers the top of the screen.
TopLabels.TOP = if Debug.enabled and RunService:IsStudio() then 84 else 8

local labels: { GuiObject } = {}
local panels: { GuiObject } = {}

local function update()
	local isCovered = false
	if DeviceSpeed.isPhone() then
		for _, panel in panels do
			isCovered = isCovered or panel.Visible
		end
	end
	for _, label in labels do
		label.Visible = not isCovered
	end
end

function TopLabels.add(label: GuiObject)
	table.insert(labels, label)
	update()
end

-- The labels hide while this panel is open on a phone, where it reaches the top of the screen.
function TopLabels.makeRoomFor(panel: GuiObject)
	table.insert(panels, panel)
	panel:GetPropertyChangedSignal("Visible"):Connect(update)
	update()
end

return TopLabels
