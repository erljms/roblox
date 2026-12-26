--!strict
-- Every house and its pieces: adding, removing, health, and falling when support is gone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Building)
local Grid = require(ReplicatedStorage.Shared.Building.Grid)
local Health = require(ReplicatedStorage.Shared.Building.Health)
local PieceModels = require(ReplicatedStorage.Shared.Building.PieceModels)
local Rooms = require(ReplicatedStorage.Shared.Building.Rooms)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Site = require(ReplicatedStorage.Shared.Building.Site)
local Storage = require(ReplicatedStorage.Shared.Building.Storage)
local Support = require(ReplicatedStorage.Shared.Building.Support)

local Falling = require(script.Parent.Falling)

export type Piece = {
	key: string,
	slot: Grid.Slot,
	houseId: number,
	material: string,
	-- 0 to 1.
	share: number,
	isWet: boolean,
	isBraced: boolean,
	model: Model,
	cframe: CFrame,
	-- Doors
	isOpen: boolean,
	isLocked: boolean,
	-- Bauls
	storage: Storage.Storage?,
	-- A baul whose house fell. It lies on the ground and belongs to no square.
	isLoose: boolean,
}
export type House = Site.HouseState & {
	id: number,
	pieces: { [string]: Piece },
	count: number,
	folder: Folder,
	-- Rooms.indoors, as of the last update.
	indoors: { [string]: boolean },
}

local Houses = {}

Houses.pieceFell = Signal.new() :: Signal.Signal<Model>

-- A house's id is the lowest user id of its team.
local houses: { [number]: House } = {}
local pieceByModel: { [Model]: Piece } = {}
local loose: { [Piece]: boolean } = {}
-- Houses to look at in the next update, oldest first.
local changed: { House } = {}
-- What getPieces returns, or nil when it has to be made again.
local pieceList: { Model }?

local housesFolder = Instance.new("Folder")
housesFolder.Name = Site.HOUSES
local looseFolder = Instance.new("Folder")
looseFolder.Name = "LooseBauls"

function Houses.start()
	housesFolder.Parent = Workspace
	looseFolder.Parent = Workspace
end

local function markChanged(house: House)
	if table.find(changed, house) == nil then
		table.insert(changed, house)
	end
end

local function showHealth(piece: Piece)
	local max = Health.max(piece.material, piece.isWet)
	piece.model:SetAttribute("MaxHealth", max)
	-- Rounded up, so a piece that still stands never shows 0.
	piece.model:SetAttribute("Health", math.ceil(piece.share * max))
	piece.model:SetAttribute("Wet", piece.isWet)
end

function Houses.get(id: number): House?
	return houses[id]
end

function Houses.all(): { [number]: House }
	return houses
end

function Houses.pieceOf(model: Model): Piece?
	return pieceByModel[model]
end

function Houses.list(): { Model }
	if pieceList == nil then
		local list: { Model } = {}
		for model in pieceByModel do
			table.insert(list, model)
		end
		pieceList = list
	end
	-- A copy, because pieces can go away while the caller loops over it.
	return table.clone(pieceList :: { Model })
end

function Houses.create(id: number, place: Grid.HousePlace): House
	assert(houses[id] == nil, `Team {id} already has a house`)
	local folder = Instance.new("Folder")
	folder.Name = tostring(id)
	-- The client's preview needs to know where the grid is.
	folder:SetAttribute("X", place.x)
	folder:SetAttribute("Y", place.y)
	folder:SetAttribute("Z", place.z)
	folder:SetAttribute("Turn", place.turn)

	local house: House = {
		id = id,
		place = place,
		slots = {},
		claimed = {},
		onGround = {},
		pieces = {},
		count = 0,
		folder = folder,
		indoors = {},
	}
	houses[id] = house
	folder.Parent = housesFolder
	return house
end

-- `length` is from the bottom of the first floor to the ground, for posts under the house and ladders.
function Houses.add(house: House, slot: Grid.Slot, isOnGround: boolean, length: number?): Piece
	local key = Grid.key(slot)
	assert(house.slots[key] == nil, `{key} is taken`)
	local material = Config.pieces[slot.kind].material
	local model = PieceModels.build(house.place, slot, material, length)
	local piece: Piece = {
		key = key,
		slot = slot,
		houseId = house.id,
		material = material,
		share = 1,
		isWet = false,
		isBraced = false,
		model = model,
		cframe = PieceModels.cframe(house.place, slot, length),
		isOpen = false,
		isLocked = false,
		storage = if slot.kind == "Baul" then Storage.new(Config.baulLimit) else nil,
		isLoose = false,
	}

	model:SetAttribute("Kind", slot.kind)
	model:SetAttribute("Material", material)
	model:SetAttribute("HouseId", house.id)
	model:SetAttribute("Storey", slot.storey)
	model:SetAttribute("SquareX", slot.x)
	model:SetAttribute("SquareZ", slot.z)
	model:SetAttribute("Side", slot.side)
	model:SetAttribute("QuarterTurn", slot.turn)
	model:SetAttribute("OnGround", isOnGround)
	showHealth(piece)

	house.pieces[key] = piece
	house.slots[key] = slot
	house.count += 1
	for _, claim in Grid.claims(slot) do
		house.claimed[claim] = true
	end
	if isOnGround then
		house.onGround[key] = true
	end
	pieceByModel[model] = piece
	pieceList = nil
	markChanged(house)
	model.Parent = house.folder
	return piece
end

-- Takes the piece out of its house, but leaves its model where it is.
local function detach(piece: Piece)
	if pieceByModel[piece.model] ~= piece then
		return
	end
	pieceByModel[piece.model] = nil
	pieceList = nil
	if piece.isLoose then
		loose[piece] = nil
		return
	end

	local house = houses[piece.houseId]
	house.pieces[piece.key] = nil
	house.slots[piece.key] = nil
	house.onGround[piece.key] = nil
	house.count -= 1
	for _, claim in Grid.claims(piece.slot) do
		house.claimed[claim] = nil
	end
	markChanged(house)
	if house.count == 0 then
		-- Gone right away, so the team can start a new one somewhere else.
		houses[house.id] = nil
		house.folder:Destroy()
	end
end

function Houses.remove(piece: Piece)
	detach(piece)
	piece.model:Destroy()
end

-- A baul whose floor is gone ends up on the ground with everything still in it.
local function drop(piece: Piece)
	local position = piece.cframe.Position
	local ground = Site.groundAt(position.X, position.Y, position.Z) or position.Y
	local down = Vector3.new(0, ground + 1.5 - position.Y, 0)
	for _, part in piece.model:GetChildren() do
		if part:IsA("BasePart") then
			part.CFrame += down
		end
	end
	piece.cframe += down
	piece.isLoose = true
	piece.model:SetAttribute("Storey", 0)
	piece.model.Parent = looseFolder
	loose[piece] = true
	pieceByModel[piece.model] = piece
	pieceList = nil
end

local function settle(house: House)
	local standing = Support.standing(house.slots, house.onGround)
	local falling: { Piece } = {}
	for key, piece in house.pieces do
		if not standing[key] then
			table.insert(falling, piece)
		end
	end
	for _, piece in falling do
		Houses.pieceFell:fire(piece.model)
		-- A listener may already have destroyed it.
		if pieceByModel[piece.model] ~= piece then
			continue
		end
		local storage = piece.storage
		if storage and storage:space() < Config.baulLimit then
			-- Out of the folder first: an empty house destroys its folder.
			piece.model.Parent = looseFolder
			detach(piece)
			drop(piece)
		else
			piece.model.Parent = looseFolder
			detach(piece)
			Falling.drop(piece.model)
		end
	end
	house.indoors = Rooms.indoors(house.slots)
end

-- Looks at houses that changed, as many as fit in the time.
function Houses.update()
	local deadline = os.clock() + Config.updateBudget
	while #changed > 0 and os.clock() < deadline do
		local house = table.remove(changed, 1) :: House
		if houses[house.id] == house then
			settle(house)
		end
	end
end

function Houses.damage(piece: Piece, amount: number)
	if pieceByModel[piece.model] ~= piece then
		return
	end
	piece.share = Health.damage(piece.share, amount, piece.material, piece.isWet)
	if piece.share > 0 then
		showHealth(piece)
		return
	end
	piece.model.Parent = looseFolder
	detach(piece)
	Falling.drop(piece.model)
end

function Houses.setWet(piece: Piece, isWet: boolean)
	local canBeWet = Config.materials[piece.material].weakWhenWet
	local wet = isWet and canBeWet
	if piece.isWet ~= wet then
		piece.isWet = wet
		showHealth(piece)
	end
end

function Houses.repair(piece: Piece)
	piece.share = Health.repair(piece.share)
	showHealth(piece)
end

-- Keeps the damage: a wall at half health is still at half after an upgrade.
function Houses.setMaterial(piece: Piece, material: string)
	piece.material = material
	piece.isWet = piece.isWet and Config.materials[material].weakWhenWet
	piece.model:SetAttribute("Material", material)
	PieceModels.paint(piece.model, material)
	showHealth(piece)
end

-- Stays on through repairs and upgrades.
function Houses.brace(piece: Piece)
	piece.isBraced = true
	piece.model:SetAttribute("Braced", true)
	PieceModels.addStraps(piece.model, piece.slot, piece.cframe)
end

-- The bauls of a team, in its house and on the ground.
function Houses.baulsOf(id: number): { Piece }
	local bauls: { Piece } = {}
	local house = houses[id]
	if house then
		for _, piece in house.pieces do
			if piece.storage then
				table.insert(bauls, piece)
			end
		end
	end
	for piece in loose do
		if piece.houseId == id then
			table.insert(bauls, piece)
		end
	end
	return bauls
end

return Houses
