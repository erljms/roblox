--!strict
-- A ring of dots above what a player hits, picks or catches. It fills up until the next hit is ready, and
-- then a circle flashes around it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Resources"))
local SwingPose = require(Shared:WaitForChild("Resources"):WaitForChild("SwingPose"))

local CooldownRing = {}

local rule = Config.swing.ring
-- How far the dots are from the middle, compared to the whole width.
local DOTS_OUT = 0.3
local WAITING = Color3.fromRGB(20, 24, 28)
local FILLED = Color3.fromRGB(255, 255, 255)
local READY = Color3.fromRGB(255, 214, 96)
-- Dots that aren't filled yet are see-through, so the ring hides as little as possible.
local FAINT = 0.55

local gui: BillboardGui
local ring: Frame
local dots: { Frame } = {}
local flash: Frame
local flashLine: UIStroke

-- Both are nil when nothing is showing.
local startedAt: number?
local readyAt: number?
local seconds = 1

local function circle(name: string, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function update()
	local now = os.clock()
	if startedAt then
		local share = (now - startedAt) / seconds
		for index, dot in dots do
			local filled = SwingPose.dotFilled(share, index, rule.dots)
			dot.BackgroundColor3 = WAITING:Lerp(FILLED, filled)
			dot.BackgroundTransparency = FAINT * (1 - filled)
		end
		if share >= 1 then
			startedAt = nil
			readyAt = now
		end
	end
	ring.Visible = startedAt ~= nil

	local share = if readyAt then (now - readyAt) / rule.flashSeconds else 1
	flash.Visible = share < 1
	if share < 1 then
		flash.Size = UDim2.fromScale(0.6 + 0.35 * share, 0.6 + 0.35 * share)
		flashLine.Transparency = share
	else
		readyAt = nil
	end
	gui.Enabled = startedAt ~= nil or readyAt ~= nil
end

-- Fills up above `target`. The wait began at `from` and takes `length` seconds.
function CooldownRing.show(target: BasePart, from: number, length: number)
	-- Above the place that is hit, so the chips stay in view.
	local bottom = -target.Size.Y / 2
	local height = math.min(target.Size.Y, rule.highestHit) + rule.above
	gui.Adornee = target
	gui.StudsOffsetWorldSpace = Vector3.new(0, bottom + height, 0)
	startedAt = from
	seconds = length
end

-- For when there is no next hit. A flash that has begun still ends normally.
function CooldownRing.hide()
	startedAt = nil
	if readyAt == nil then
		gui.Enabled = false
	end
end

function CooldownRing.start()
	gui = Instance.new("BillboardGui")
	gui.Name = "CooldownRing"
	gui.ResetOnSpawn = false
	gui.AlwaysOnTop = true
	gui.Active = false
	-- In pixels, so it is as easy to read on a phone.
	gui.Size = UDim2.fromOffset(rule.size, rule.size)
	gui.Enabled = false

	ring = circle("Ring", gui)
	ring.Size = UDim2.fromScale(1, 1)
	ring.BackgroundTransparency = 1
	for index = 1, rule.dots do
		-- Fills up like a clock, from the top.
		local angle = (index - 0.5) / rule.dots * 2 * math.pi
		local dot = circle("Dot", ring)
		dot.Size = UDim2.fromScale(0.12, 0.12)
		dot.Position =
			UDim2.fromScale(0.5 + DOTS_OUT * math.sin(angle), 0.5 - DOTS_OUT * math.cos(angle))
		table.insert(dots, dot)
	end

	flash = circle("Flash", gui)
	flash.BackgroundTransparency = 1
	flashLine = Instance.new("UIStroke")
	flashLine.Color = READY
	flashLine.Thickness = 5
	flashLine.Parent = flash

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	RunService.RenderStepped:Connect(function()
		if startedAt or readyAt then
			update()
		end
	end)
end

return CooldownRing
