--!strict
-- Guesses if this player is on a phone or tablet, which get fewer decorations.

local UserInputService = game:GetService("UserInputService")

local DeviceSpeed = {}

function DeviceSpeed.isPhone(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

return DeviceSpeed
