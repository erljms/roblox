--!strict
-- Makes the parts that the lobby is built from. They stand still, and only solid ones get in the way of players.

local Parts = {}

export type Look = {
	material: Enum.Material?,
	shape: Enum.PartType?,
	isSolid: boolean?,
	-- Small things cast no shadow, which is lighter for phones.
	hasShadow: boolean?,
	transparency: number?,
}

function Parts.make(
	name: string,
	size: Vector3,
	place: CFrame,
	color: Color3,
	parent: Instance,
	look: Look?
): Part
	local settings: Look = look or {}
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Shape = settings.shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = place
	part.Color = color
	part.Material = settings.material or Enum.Material.SmoothPlastic
	part.CanCollide = settings.isSolid == true
	part.CanQuery = settings.isSolid == true
	part.CanTouch = false
	part.CastShadow = settings.hasShadow == true
	part.Transparency = settings.transparency or 0
	part.Parent = parent
	return part
end

-- A flat round plate, `width` across, with its middle at `at`.
function Parts.disc(
	name: string,
	width: number,
	height: number,
	at: Vector3,
	color: Color3,
	parent: Instance,
	look: Look?
): Part
	local settings: Look = table.clone(look or {} :: Look)
	settings.shape = Enum.PartType.Cylinder
	return Parts.make(
		name,
		Vector3.new(height, width, width),
		CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		parent,
		settings
	)
end

return Parts
