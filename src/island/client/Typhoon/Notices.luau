--!strict
-- The day at the top of the screen, and big messages when the weather changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Messages = require(Shared:WaitForChild("Typhoon"):WaitForChild("Messages"))
local Ui = require(Shared:WaitForChild("Ui"))
local Wind = require(Shared:WaitForChild("Typhoon"):WaitForChild("Wind"))
local TopLabels = require(script.Parent.Parent:WaitForChild("TopLabels"))
local Weather = require(script.Parent:WaitForChild("Weather"))

type Message = { title: string, text: string, isDanger: boolean }

local Notices = {}

local SECONDS = 7
local SHORT_SECONDS = 4
-- Narrower on a phone, where the radio and the martilyo are beside it.
local WIDTH, PHONE_WIDTH = 460, 390

local function messageFor(state: Messages.State): Message?
	if state == "Siren" then
		return {
			title = "SIREN",
			text = "The watchman on the siren tower sees a typhoon. It comes in 1 minute. Get off the beach, the sea is coming back!",
			isDanger = true,
		}
	elseif state == "Typhoon" then
		local slowest, fastest = Wind.kph(Weather.signal())
		return {
			title = `TYPHOON: SIGNAL NO. {Weather.signal()}`,
			text = `Wind of {slowest} to {fastest} kph up high. Rising water down low.`,
			isDanger = true,
		}
	elseif state == "Eye" then
		return {
			title = "THE EYE OF THE TYPHOON",
			text = "It is calm for 30 seconds. Then the wind comes from the other side.",
			isDanger = true,
		}
	elseif state == "Receding" then
		return {
			title = "The rain has stopped",
			text = "The water goes down in about 2 minutes.",
			isDanger = false,
		}
	elseif state == "DroughtWarning" then
		return {
			title = "A drought is coming",
			text = "Kogon and kahoy will be dry and can catch fire. Fill a balde at the river.",
			isDanger = true,
		}
	elseif state == "Drought" then
		return {
			title = "DROUGHT",
			text = "Dry houses can catch fire. Keep a balde of water ready.",
			isDanger = true,
		}
	end
	return nil
end

local function addDay(screen: ScreenGui)
	local label = Ui.text("", 18, 1, screen)
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, TopLabels.TOP)
	label.Size = UDim2.fromOffset(120, 28)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.BackgroundColor3 = Ui.colors.panel
	label.BackgroundTransparency = 0.25
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	Ui.scale(label)
	TopLabels.add(label)
	local function update()
		label.Text = `Day {Weather.day()}`
	end
	Workspace:GetAttributeChangedSignal(Messages.day):Connect(update)
	update()
end

function Notices.start(screen: ScreenGui)
	addDay(screen)

	local box =
		Ui.panel("WeatherNotice", if DeviceSpeed.isPhone() then PHONE_WIDTH else WIDTH, screen)
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, TopLabels.TOP + 40)
	box.Visible = false
	Ui.scale(box)
	local title = Ui.text("", 24, 1, box)
	title.Font = Enum.Font.GothamBold
	local text = Ui.text("", 17, 2, box)

	local latest = 0
	local function show(message: Message, seconds: number)
		latest += 1
		local mine = latest
		title.Text = message.title
		title.Visible = message.title ~= ""
		text.Text = message.text
		box.BackgroundColor3 = if message.isDanger then Ui.colors.warning else Ui.colors.panel
		box.Visible = true
		task.wait(seconds)
		if latest == mine then
			box.Visible = false
		end
	end

	local function onState()
		local message = messageFor(Weather.state())
		if message then
			show(message, SECONDS)
		end
	end
	Workspace:GetAttributeChangedSignal(Messages.state):Connect(onState)
	task.spawn(onState)
	Remotes.get(Messages.notice).OnClientEvent:Connect(function(words: string)
		show({ title = "", text = words, isDanger = false }, SHORT_SECONDS)
	end)
end

return Notices
