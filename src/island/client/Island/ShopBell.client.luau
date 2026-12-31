--!strict
-- Rings the big dog's bell when the merchant sets off from the hills after a storm, so everybody knows that the shop
-- comes back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Config"):WaitForChild("Sounds"))
local Ui = require(Shared:WaitForChild("Ui"))

local MODELS_WAIT = 180
local RINGS = { 0, 0.45, 0.9, 2, 2.45, 2.9 }
local MESSAGE_SECONDS = 7

local shared = ReplicatedStorage:WaitForChild("ShopPeople", MODELS_WAIT)
if shared == nil then
	return
end

local screen = Ui.screen("ShopBell", Players.LocalPlayer:WaitForChild("PlayerGui"))
local box = Ui.panel("Message", 420, screen)
box.AnchorPoint = Vector2.new(0.5, 0)
box.Position = UDim2.fromScale(0.5, 0.24)
box.Visible = false
Ui.scale(box)
Ui.text("A bell rings in the hills. The shop is coming back!", 18, 1, box)

local bell = Instance.new("Sound")
bell.SoundId = `rbxassetid://{Sounds.clips.Bell.ids[1]}`
bell.PlaybackSpeed = Sounds.clips.Bell.speed[1]
bell.Volume = Sounds.clips.Bell.volume
bell.Parent = SoundService

shared:GetAttributeChangedSignal("CameAt"):Connect(function()
	for _, after in RINGS do
		task.delay(after, function()
			bell:Play()
		end)
	end
	box.Visible = true
	task.wait(MESSAGE_SECONDS)
	box.Visible = false
end)
