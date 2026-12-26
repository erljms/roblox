--!strict
-- What the "Low" graphics button takes away. Only looks: never put anything here that helps someone survive, like
-- how high the flood is, how strong the wind pushes, warnings, fog or landslides.

return {
	low = {
		-- Share of the raindrops and their rings that is left.
		rain = 0.4,
		-- Share of the foam on windy water, and of the trees and plants that sway.
		foam = 0.15,
		sway = 0.4,
		-- Share of the chips, leaves and bits that fly and fall while gathering.
		bits = 0.34,
		-- Share of the sparkles above the carnation. Never none, because they show where it is.
		sparkles = 0.5,
	},
	-- A slow device starts in the low mode by itself, until its player presses the button.
	check = {
		-- Loading makes every device slow, so wait this long first.
		waitSeconds = 45,
		-- Then measure this many times for this many seconds.
		rounds = 6,
		roundSeconds = 10,
		-- It is slow when this many rounds in a row stay below this many frames a second.
		slowRounds = 2,
		slowFrames = 24,
	},
}
