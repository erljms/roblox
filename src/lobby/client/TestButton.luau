--!strict
-- Free money for testing. Hidden until T is pressed, so the lobby looks like the real game.

local UserInputService = game:GetService("UserInputService")

local Paper = require(script.Parent:WaitForChild("Paper"))

local KEY = Enum.KeyCode.T

local TestButton = {}

function TestButton.start(screen: ScreenGui, onPress: () -> ())
	local button = Paper.button("Free money (test)", Paper.colors.red, 1, screen, onPress)
	button.AnchorPoint = Vector2.new(0, 1)
	button.Position = UDim2.new(0, 16, 1, -16)
	button.Size = UDim2.fromOffset(190, 44)
	button.Visible = false
	UserInputService.InputBegan:Connect(function(input, wasUsed)
		if not wasUsed and input.KeyCode == KEY then
			button.Visible = not button.Visible
		end
	end)
end

return TestButton
