--!strict
-- The picture of each class. They are emoji, like the island's buttons, so nothing has to be uploaded.

local PICTURES: { [string]: string } = {
	Survivor = "🎒",
	Medic = "💊",
	WeatherWatcher = "📻",
	Mangingisda = "🎣",
	Minero = "⛏️",
	Mountaineer = "⛰️",
	Karpintero = "🔨",
}

local ClassPictures = {}

function ClassPictures.of(class: string): string
	return PICTURES[class] or "🎒"
end

return ClassPictures
