--!strict
-- Copies a plant model, at another size, onto a place on the ground.

local PlantCopy = {}

function PlantCopy.make(template: PVInstance, place: CFrame, scale: number): PVInstance
	local copy = template:Clone()
	if copy:IsA("Model") then
		copy:ScaleTo(scale)
	elseif copy:IsA("BasePart") then
		-- The pivot is the bottom of the plant, so it has to move along with the size.
		local offset = copy.PivotOffset
		copy.Size *= scale
		copy.PivotOffset = CFrame.new(offset.Position * scale) * offset.Rotation
	end
	copy:PivotTo(place)
	return copy
end

return PlantCopy
