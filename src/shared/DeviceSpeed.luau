--!strict
-- Guesses if this player is on a phone or tablet, which get fewer decorations.

local UserInputService = game:GetService("UserInputService")

local DeviceSpeed = {}

function DeviceSpeed.isPhone(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- Calls `update` when isPhone can have changed. Roblox can learn only later that a screen is touched.
function DeviceSpeed.changed(update: () -> ())
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(update)
	UserInputService:GetPropertyChangedSignal("MouseEnabled"):Connect(update)
end

return DeviceSpeed
