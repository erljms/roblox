--!strict
-- Names that the server and the players' screens share about the weather.

export type State =
	"Calm"
	| "Signs"
	| "Siren"
	| "Typhoon"
	| "Eye"
	| "Receding"
	| "DroughtWarning"
	| "Drought"

return {
	-- Attributes on Workspace, written only by the server.
	day = "WeatherDay",
	-- How much of the day was over at the server time in dayShareAt, from 0 to 1, and how much more each second.
	-- Days follow each other at the same speed, so above 1 it is the next day.
	dayShare = "WeatherDayShare",
	dayShareSpeed = "WeatherDayShareSpeed",
	dayShareAt = "WeatherDayShareAt",
	-- One of State.
	state = "Weather",
	-- 0 until a typhoon starts, so nobody can look up a coming one.
	signal = "WeatherSignal",
	-- The height of the water at the server time in floodAt, and how fast it changes. No height means no flood.
	floodY = "FloodY",
	floodSpeed = "FloodSpeed",
	floodAt = "FloodAt",
	-- How far the sea has sunk before a typhoon, in the same way. Nothing means the normal sea.
	seaDrop = "SeaDrop",
	seaDropSpeed = "SeaDropSpeed",
	seaDropAt = "SeaDropAt",
	-- Where the wind blows to, as a direction.
	windX = "WindX",
	windZ = "WindZ",

	-- An attribute on each player: the strength of the wind they walk in. 0 indoors.
	windFelt = "WindFelt",
	-- An attribute on each player: the server time when the wind last made them stumble.
	stumbledAt = "StumbledAt",
	-- An attribute on each player: the server time when the sea that came back last caught them.
	sweptAt = "SweptAt",

	-- A tag on fish that lie on the bare sand.
	strandedFish = "StrandedFish",
	-- A tag on pieces of houses that burn.
	burning = "BurningPiece",

	-- Remotes
	notice = "WeatherNotice",
	landslide = "Landslide",
	test = "WeatherTest",
}
