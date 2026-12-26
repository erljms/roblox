--!strict
-- The day and the money at the top of the screen. On a phone they make room for the pieces while building.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Debug = require(Shared:WaitForChild("Config"):WaitForChild("Debug"))

local TopLabels = {}

-- In Studio the place readout covers the top of the screen.
TopLabels.TOP = if Debug.enabled and RunService:IsStudio() then 84 else 8

local labels: { GuiObject } = {}
local isHidden = false

function TopLabels.add(label: GuiObject)
	label.Visible = not isHidden
	table.insert(labels, label)
end

function TopLabels.setHidden(hidden: boolean)
	isHidden = hidden
	for _, label in labels do
		label.Visible = not hidden
	end
end

return TopLabels
