--!strict
-- The flashlight: "Use" in the bag switches it on and off. It shines from the chest, so the hands stay free, and it
-- never burns out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Money)

local Inventory = require(script.Parent.Parent.Inventory)
local Survival = require(script.Parent.Parent.Survival)

local Flashlight = {}

local rule = Config.flashlight
local NAME = "Flashlight"
-- In front of the chest, so the body doesn't stand in the light.
local PLACE = CFrame.new(0, 0.6, -0.8)

-- The light is the only thing that remembers whether it is on, so a new body starts with it off.
local function switch(root: Instance)
	local existing = root:FindFirstChild(NAME)
	if existing then
		existing:Destroy()
		return
	end
	local holder = Instance.new("Attachment")
	holder.Name = NAME
	holder.CFrame = PLACE
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Color = Color3.fromRGB(255, 244, 214)
	light.Range = rule.range
	light.Angle = rule.angle
	light.Brightness = rule.brightness
	-- Shadows from many moving lights are too much for a phone.
	light.Shadows = false
	light.Parent = holder
	holder.Parent = root
end

function Flashlight.start()
	Inventory.itemUsed:connect(function(used)
		if used.itemId ~= rule.item or not Survival.isAlive(used.userId) then
			return
		end
		local player = Players:GetPlayerByUserId(used.userId)
		local character = player and player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			switch(root)
		end
	end)
end

return Flashlight
