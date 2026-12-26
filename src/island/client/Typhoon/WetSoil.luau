--!strict
-- Makes the bare soil of the island dark while it is wet. All soil shares one color, so this costs almost nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Island"))
local Weather = require(script.Parent:WaitForChild("Weather"))

local WetSoil = {}

local UPDATE_SECONDS = 0.25
-- In steps, so the color isn't set again when nobody could see the change.
local STEPS = 30
local MATERIALS = { Enum.Material.Ground, Enum.Material.Mud }

function WetSoil.start()
	local terrain = Workspace.Terrain
	task.spawn(function()
		local dry: { [Enum.Material]: Color3 } = {}
		local shown = 0
		while true do
			task.wait(UPDATE_SECONDS)
			-- Rounded up, so the soil isn't dry before the merchant thinks so.
			local step = math.ceil(Weather.wetness() * STEPS)
			if step == shown then
				continue
			end
			for _, material in MATERIALS do
				if shown == 0 then
					dry[material] = terrain:GetMaterialColor(material)
				end
				local color = dry[material]
				local left = 1 - (1 - Config.soil.wetBrightness) * step / STEPS
				terrain:SetMaterialColor(
					material,
					Color3.new(color.R * left, color.G * left, color.B * left)
				)
			end
			shown = step
		end
	end)
end

return WetSoil
