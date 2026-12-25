--!strict
-- The tool or torch in a player's hand. A tool shows while they swing it. A lit torch stays until it burns out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Resources)
local PropModels = require(script.Parent.PropModels)

type Hand = {
	tool: Tool?,
	-- Which item `tool` shows.
	item: string?,
	swingingUntil: number,
	torchUntil: number,
}

local HeldItem = {}

local TORCH = "Sulo"
local TORCH_LIGHT = 32

local hands: { [number]: Hand } = {}

local function handOf(userId: number): Hand
	local hand = hands[userId]
	if hand == nil then
		local new: Hand = { tool = nil, item = nil, swingingUntil = 0, torchUntil = 0 }
		hands[userId] = new
		return new
	end
	return hand
end

local function show(userId: number, hand: Hand, item: string?)
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local current = hand.tool
	if current and current.Parent == character and hand.item == item then
		return
	end
	if current then
		current:Destroy()
	end
	hand.tool = nil
	hand.item = item
	if item == nil or character == nil then
		return
	end
	local tool = PropModels.hold(item)
	if item == TORCH then
		PropModels.addLight(tool, TORCH_LIGHT)
	end
	tool.Parent = character
	hand.tool = tool
end

local function update(userId: number, hand: Hand, now: number)
	if now < hand.torchUntil and now >= hand.swingingUntil then
		show(userId, hand, TORCH)
	elseif now >= hand.swingingUntil then
		show(userId, hand, nil)
	end
end

-- Shows the tool and swings it once. Nil is for bare hands.
function HeldItem.swing(userId: number, item: string?)
	if item == nil then
		return
	end
	local hand = handOf(userId)
	hand.swingingUntil = os.clock() + Config.toolSeconds
	show(userId, hand, item)
	local tool = hand.tool
	if tool then
		-- Roblox's own character animation plays a swing when it finds this in the tool, and removes it.
		local swing = Instance.new("StringValue")
		swing.Name = "toolanim"
		swing.Value = "Slash"
		swing.Parent = tool
		task.delay(1, swing.Destroy, swing)
	end
end

function HeldItem.hasTorch(userId: number): boolean
	return handOf(userId).torchUntil > os.clock()
end

function HeldItem.lightTorch(userId: number)
	local hand = handOf(userId)
	hand.torchUntil = os.clock() + Config.torchSeconds
	update(userId, hand, os.clock())
end

-- Puts out the torch and empties the hand.
function HeldItem.clear(userId: number)
	local hand = hands[userId]
	if hand then
		show(userId, hand, nil)
		hands[userId] = nil
	end
end

function HeldItem.start()
	PropModels.start()
	Players.PlayerRemoving:Connect(function(player)
		HeldItem.clear(player.UserId)
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local now = os.clock()
			for userId, hand in hands do
				update(userId, hand, now)
			end
		end
	end)
end

return HeldItem
