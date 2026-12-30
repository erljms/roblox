--!strict
-- One line in the store's list: two lines of text, with buttons at the right.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui"))

export type Button = {
	text: string,
	-- It can always be pressed, because then the server says what is wrong. This only changes the color.
	isReady: boolean,
	press: () -> (),
}

local StoreRow = {
	HEIGHT = 60,
}

local BUTTON_WIDTH = 78
local BUTTON_HEIGHT = 48
local GAP = 6

function StoreRow.add(list: Instance, order: number, text: string, buttons: { Button })
	local row = Ui.row(text, order, list)
	row.Size = UDim2.new(1, 0, 0, StoreRow.HEIGHT)
	local label = row:FindFirstChildOfClass("TextLabel")
	if label then
		label.Size = UDim2.new(1, -#buttons * (BUTTON_WIDTH + GAP) - 20, 1, 0)
		label.TextSize = 16
	end
	for index, button in buttons do
		local color = if button.isReady then Ui.colors.main else Ui.colors.quiet
		local made = Ui.button(button.text, color, index, row, button.press)
		made.TextSize = 16
		made.AnchorPoint = Vector2.new(1, 0.5)
		made.Size = UDim2.fromOffset(BUTTON_WIDTH, BUTTON_HEIGHT)
		local fromRight = (#buttons - index) * (BUTTON_WIDTH + GAP) + GAP
		made.Position = UDim2.new(1, -fromRight, 0.5, 0)
	end
end

return StoreRow
