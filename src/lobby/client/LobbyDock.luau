--!strict
-- The picture buttons at the bottom of the lobby: Team and Classes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeviceSpeed = require(Shared:WaitForChild("DeviceSpeed"))
local PhoneLayout = require(Shared:WaitForChild("PhoneLayout"))
local Ui = require(Shared:WaitForChild("Ui"))
local Paper = require(script.Parent:WaitForChild("Paper"))

export type LobbyDock = {
	-- Returns a function that changes the picture.
	add: (picture: string, name: string, press: () -> ()) -> (picture: string) -> (),
	setShown: (isShown: boolean) -> (),
}

local LobbyDock = {}

type Made = { button: TextButton, picture: TextLabel, name: TextLabel }

local function label(text: string, height: number, y: number, parent: Instance): TextLabel
	local made = Paper.text(text, 16, 0, parent)
	made.AutomaticSize = Enum.AutomaticSize.None
	made.Size = UDim2.fromScale(1, height)
	made.Position = UDim2.fromScale(0, y)
	made.TextWrapped = false
	return made
end

function LobbyDock.new(screen: ScreenGui): LobbyDock
	local row = Instance.new("Frame")
	row.Name = "Dock"
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0.5, 1)
	row.AutomaticSize = Enum.AutomaticSize.XY
	row.Parent = screen
	Ui.scale(row)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row

	local all: { Made } = {}
	local function arrange()
		local isPhone = DeviceSpeed.isPhone()
		local size = PhoneLayout.dock(isPhone)
		row.Position = UDim2.new(0.5, 0, 1, -size.bottom)
		list.Padding = UDim.new(0, size.gap)
		for _, made in all do
			made.button.Size = UDim2.fromOffset(size.slot, size.slot)
			made.picture.TextSize = if isPhone then 28 else 36
			made.name.TextSize = if isPhone then 15 else 18
		end
	end
	DeviceSpeed.changed(arrange)
	arrange()

	return {
		add = function(picture, name, press)
			local button = Paper.button("", Paper.colors.card, #all + 1, row, press)
			button.Name = name
			local stroke = button:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = Paper.colors.wood
				stroke.Thickness = 4
			end
			local made = {
				button = button,
				picture = label(picture, 0.62, 0.04, button),
				name = label(name, 0.3, 0.66, button),
			}
			table.insert(all, made)
			arrange()
			return function(new)
				made.picture.Text = new
			end
		end,

		setShown = function(isShown)
			row.Visible = isShown
		end,
	}
end

return LobbyDock
