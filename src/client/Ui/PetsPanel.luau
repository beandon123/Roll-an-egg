-- The Pets panel on the right of the screen (the PETS tab opens it), drawn after the owner's reference (29 Nov 2026,
-- in the game's own art, its colours and button shapes measured off it): a purple-grey studded panel; "18/18 Active"
-- in big white lettering outlined in black at the top (pets in the pen, out of how many it holds) and "15 stored" on
-- the right (pets not in it); then near-black rows almost edge to edge, the pets in the pen first and the best
-- earners first: a 3D picture of the pet facing you (turned a little to the left), its name, little tags for its
-- rarity, its mutation (Gold, Diamond, Rainbow, Molten) and its size (Shared/Weight; none for a Normal size), what it
-- earns a second in big green figures, a rose-red Unequip button (take it out of the pen) or a green Equip one (put it
-- in), and under the row a line: a thin strip in the mutation's colours over a thicker one in the rarity's (a rainbow
-- for Eternal). A green Equip Best button hangs from the panel's bottom edge. Nothing else (decided 29 Nov 2026:
-- exactly like the reference): tapping a row rides that pet, and the pet you ride has a white outline; pets are sold
-- at the Sell stall. Its buttons are the reference's too (Ui/ChunkyButton).
--
-- Each row is built once per pet and kept while the pet is owned (Ui/KeyedList); the 3D pictures are built the first
-- time the panel opens. Like the rest of the HUD this only reads UiState; the buttons call UiState.actions.

local Load = require(script.Parent.Parent.Load)
local NumberFormat = Load.shared("NumberFormat")
local PetModels = Load.shared("PetModels")
local PetRig = Load.shared("PetRig")
local PetWorth = Load.shared("PetWorth")
local Rarities = Load.shared("Config", "Rarities")
local Weight = Load.shared("Weight")

local ChunkyButton = require(script.Parent.ChunkyButton)
local KeyedList = require(script.Parent.KeyedList)
local TrailCards = require(script.Parent.TrailCards)
local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local PetsPanel = {}

PetsPanel.WIDTH = 460
PetsPanel.HEIGHT = 480

-- A row: the part with the picture and lettering, then a black edge and the coloured line under it.
local ROW_HEIGHT = 80
local LINE_HEIGHT = 9

-- Colours measured off the owner's reference (29 Nov 2026).
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
-- The panel's dark rim and its purple-grey studded body, and the near-black rows on it.
local FRAME = Color3.fromRGB(30, 26, 36)
local BODY = Color3.fromRGB(72, 65, 80)
local ROW = Color3.fromRGB(23, 23, 28)
local INCOME = Color3.fromRGB(170, 255, 127)

local STYLES = ChunkyButton.STYLES

local function sequence(colors: { Color3 }): ColorSequence
	local keys = {}
	for index, color in colors do
		table.insert(keys, ColorSequenceKeypoint.new((index - 1) / (#colors - 1), color))
	end
	return ColorSequence.new(keys)
end

local RAINBOW = sequence({
	Color3.fromRGB(255, 76, 76),
	Color3.fromRGB(255, 170, 40),
	Color3.fromRGB(255, 240, 70),
	Color3.fromRGB(90, 232, 90),
	Color3.fromRGB(70, 176, 255),
	Color3.fromRGB(196, 96, 255),
})

-- Each mutation's tag: its colours across the letters.
local MUTATION_COLORS: { [string]: ColorSequence } = {
	Gold = sequence({ Color3.fromRGB(255, 240, 130), Color3.fromRGB(255, 176, 30) }),
	Diamond = sequence({ Color3.fromRGB(210, 252, 255), Color3.fromRGB(80, 200, 255) }),
	Rainbow = RAINBOW,
	Molten = sequence({ Color3.fromRGB(255, 214, 70), Color3.fromRGB(255, 84, 24) }),
	Crystal = sequence({ Color3.fromRGB(246, 206, 255), Color3.fromRGB(168, 120, 255) }),
}

-- Each size's tag colour (Config/Weights.SIZES); a Normal size has no tag.
local SIZE_COLORS: { [string]: Color3 } = {
	Tiny = Color3.fromRGB(150, 214, 255),
	Small = Color3.fromRGB(150, 214, 255),
	Big = Color3.fromRGB(255, 214, 80),
	Huge = Color3.fromRGB(255, 156, 40),
	Giant = Color3.fromRGB(255, 124, 40),
	Colossal = Color3.fromRGB(255, 98, 60),
	Titanic = Color3.fromRGB(255, 76, 150),
}

-- A rarity's colour, lightened for Secret (nearly black) so it reads on the dark rows.
local function rarityColor(rarity: string): Color3
	if rarity == "Secret" then
		return Color3.fromRGB(190, 170, 255)
	end
	local info = Rarities.Info[rarity]
	return if info then Color3.fromRGB(info.color[1], info.color[2], info.color[3]) else WHITE
end

-- The colours along a row's bottom line and across its rarity tag: a gold-to-white-to-pink shimmer for Divine, a
-- rainbow for Eternal, a purple-to-pink shimmer for Secret, otherwise the rarity's own colour.
local function rarityColors(rarity: string): ColorSequence
	if rarity == "Divine" then
		return sequence({
			Color3.fromRGB(255, 214, 110),
			Color3.fromRGB(255, 250, 235),
			Color3.fromRGB(255, 150, 210),
		})
	elseif rarity == "Eternal" then
		return RAINBOW
	elseif rarity == "Secret" then
		return sequence({ Color3.fromRGB(150, 90, 255), Color3.fromRGB(255, 110, 220), Color3.fromRGB(150, 90, 255) })
	end
	return ColorSequence.new(rarityColor(rarity))
end

local function petName(kind: string): string
	local design = PetModels.get(kind)
	return if design then design.name else kind
end

local function money(amount: number): string
	return "$" .. NumberFormat.abbreviate(amount)
end

local text = ChunkyButton.text
local button = ChunkyButton.button

----------------------------------------------------------------------------------------------------------------
-- The 3D pictures

-- The pictures' camera: its field of view (degrees), where it looks from, and how much room is left round the pet
-- (1 is none). Like the reference, the pet faces you, turned a little to the left of the picture and seen from a
-- little above: pets face -Z, so the camera stands in front of the pet and a little to its left (-X).
local FIELD_OF_VIEW = 40
local VIEW = Vector3.new(-0.25, 0.3, -1).Unit
local MARGIN = 1.02
-- The picture's size: a little wider than tall, as many pets spread their tails or wings out to the sides.
local PICTURE_SIZE = Vector2.new(80, 70)

-- Where a picture's camera goes to show `model` from `direction`: every corner of every visible part is put where
-- the camera sees it, the picture is centred on them, and the camera stands back just far enough for all of them to
-- fit. `aspect` is the picture's width over its height (1, square, if left out).
function PetsPanel.fitCamera(
	model: Model,
	direction: Vector3,
	fieldOfView: number,
	margin: number,
	aspect: number?
): CFrame
	local corners = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local half = part.Size / 2
			for _, x in { -1, 1 } do
				for _, y in { -1, 1 } do
					for _, z in { -1, 1 } do
						table.insert(corners, part.CFrame * Vector3.new(half.X * x, half.Y * y, half.Z * z))
					end
				end
			end
		end
	end
	local root = model.PrimaryPart
	if #corners == 0 and root then
		table.insert(corners, root.CFrame.Position)
	end
	-- The middle of them all.
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, corner in corners do
		low = Vector3.new(math.min(low.X, corner.X), math.min(low.Y, corner.Y), math.min(low.Z, corner.Z))
		high = Vector3.new(math.max(high.X, corner.X), math.max(high.Y, corner.Y), math.max(high.Z, corner.Z))
	end
	local center = (low + high) / 2
	local look = -direction.Unit
	local frame = CFrame.lookAt(Vector3.zero, look)
	local right, up = frame.RightVector, frame.UpVector
	-- Centred on what the camera sees, across and up.
	local minRight, maxRight, minUp, maxUp = math.huge, -math.huge, math.huge, -math.huge
	for _, corner in corners do
		local offset = corner - center
		minRight = math.min(minRight, offset:Dot(right))
		maxRight = math.max(maxRight, offset:Dot(right))
		minUp = math.min(minUp, offset:Dot(up))
		maxUp = math.max(maxUp, offset:Dot(up))
	end
	center += right * (minRight + maxRight) / 2 + up * (minUp + maxUp) / 2
	-- A corner `depth` beyond the middle (further from the camera) fits once the camera is far enough back that it is
	-- inside the field of view.
	-- The field of view is up and down; across, it is wider by the picture's aspect.
	local tanHalf = math.tan(math.rad(fieldOfView / 2))
	local tanAcross = tanHalf * (aspect or 1)
	local distance = 0
	for _, corner in corners do
		local offset = corner - center
		local depth = offset:Dot(look)
		distance = math.max(
			distance,
			math.abs(offset:Dot(right)) / tanAcross - depth,
			math.abs(offset:Dot(up)) / tanHalf - depth
		)
	end
	distance = math.max(distance * margin, 1)
	return CFrame.lookAt(center + direction.Unit * distance, center)
end

-- One model per kind, mutation and weight, built once and copied into each picture, with where its camera goes.
-- Effects that a ViewportFrame cannot show (particles, lights) are left out.
local templates: { [string]: { model: Model, view: CFrame } } = {}

local function template(kind: string, variant: string, kg: number)
	local key = `{kind}|{variant}|{kg}`
	if templates[key] == nil then
		local model = PetRig.build(kind, variant, kg)
		if model == nil then
			return nil
		end
		for _, item in model:GetDescendants() do
			if item:IsA("ParticleEmitter") or item:IsA("Light") or item:IsA("Beam") or item:IsA("Trail") then
				item:Destroy()
			end
		end
		templates[key] = {
			model = model,
			view = PetsPanel.fitCamera(model, VIEW, FIELD_OF_VIEW, MARGIN, PICTURE_SIZE.X / PICTURE_SIZE.Y),
		}
	end
	return templates[key]
end

-- A copy of the pet for a picture, with the picture's camera aimed at it so the pet fills the picture. The copy is
-- destroyed with `scope`.
function PetsPanel.pictureModel(scope, camera: Camera, kind: string, variant: string, kg: number): Model?
	local source = template(kind, variant, kg)
	if source == nil then
		return nil
	end
	local model = source.model:Clone()
	camera.CFrame = source.view
	table.insert(scope, model)
	return model
end

local function picture(scope, kind: string, variant: string, kg: number, shown)
	local camera = scope:New("Camera")({ Name = "Camera", FieldOfView = FIELD_OF_VIEW })
	return scope:New("ViewportFrame")({
		Name = "Icon",
		Position = UDim2.fromOffset(2, 1),
		Size = UDim2.fromOffset(PICTURE_SIZE.X, PICTURE_SIZE.Y),
		BackgroundTransparency = 1,
		CurrentCamera = camera,
		Ambient = Color3.fromRGB(150, 150, 162),
		LightColor = Color3.fromRGB(255, 252, 240),
		LightDirection = Vector3.new(-0.5, -1, 0.7),
		[Children] = {
			camera,
			-- Built the first time the panel is open.
			scope:Computed(function(use, innerScope)
				return if use(shown) then PetsPanel.pictureModel(innerScope, camera, kind, variant, kg) else nil
			end),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- A row

local function tag(scope, order: number, word: string, colors: ColorSequence)
	return text(scope, {
		Name = "Tag" .. order,
		LayoutOrder = order,
		Size = UDim2.fromOffset(0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		Font = Enum.Font.GothamBold,
		Text = string.upper(word),
		TextSize = 13,
		Colors = colors,
		Stroke = 1,
	})
end

-- The tags under a pet's name: its rarity, its mutation (if any) and its size (unless Normal).
function PetsPanel.tags(pet): { { word: string, colors: ColorSequence } }
	local list = { { word = pet.rarity, colors = rarityColors(pet.rarity) } }
	local variant = pet.variant or "Normal"
	if variant ~= "Normal" then
		table.insert(list, { word = variant, colors = MUTATION_COLORS[variant] or ColorSequence.new(WHITE) })
	end
	local size = Weight.sizeOf(pet.kg)
	if size ~= "Normal" then
		table.insert(list, { word = size, colors = ColorSequence.new(SIZE_COLORS[size] or WHITE) })
	end
	return list
end

-- A row for the pet with `uid`. What the pet is (kind, mutation, weight, rarity) never changes; whether it is in the
-- pen, what it earns, whether it is the pet you ride and where the row sits are read from UiState as they change.
local function petRow(scope, uid: string, shown, places)
	local first = nil
	for _, pet in peek(UiState.pets) do
		if pet.uid == uid then
			first = pet
		end
	end
	if first == nil then
		return nil
	end
	local kind, variant, kg, rarity = first.kind, first.variant or "Normal", first.kg, first.rarity

	local current = scope:Computed(function(use)
		for _, pet in use(UiState.pets) do
			if pet.uid == uid then
				return pet
			end
		end
		return first
	end)
	local inPen = scope:Computed(function(use)
		return use(current).inPen == true
	end)
	-- The pet the player rides (chosen with a tap; ridden until they jump off).
	local riding = scope:Computed(function(use)
		return use(UiState.mountChoice) == uid
	end)

	local tagLabels = {}
	for order, entry in PetsPanel.tags(first) do
		table.insert(tagLabels, tag(scope, order, entry.word, entry.colors))
	end

	-- The line under the row, like the reference's: a thin strip in the mutation's colours (the rarity's for a pet
	-- with none) over a thicker one in the rarity's.
	local function strip(name: string, top: number, height: number, colors: ColorSequence)
		return scope:New("Frame")({
			Name = name,
			Position = UDim2.fromOffset(0, top),
			Size = UDim2.new(1, 0, 0, height),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			[Children] = { scope:New("UIGradient")({ Color = colors }) },
		})
	end
	local mutationColors = if variant ~= "Normal" then MUTATION_COLORS[variant] else nil

	return scope:New("TextButton")({
		Name = "Pet_" .. uid,
		LayoutOrder = scope:Computed(function(use)
			return use(places)[uid] or 0
		end),
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		BackgroundColor3 = ROW,
		AutoButtonColor = false,
		Text = "",
		[OnEvent("Activated")] = function()
			-- Tapping a pet rides it. Getting off is done with the jump button (decided 23 Nov 2026), so tapping the
			-- pet you ride does nothing.
			if not peek(riding) or peek(UiState.riddenPet) ~= uid then
				UiState.actions.ridePet(uid)
			end
		end,
		[Children] = {
			scope:New("UICorner")({ CornerRadius = UDim.new(0, 2) }),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = scope:Computed(function(use)
					return if use(riding) then WHITE else BLACK
				end),
				Thickness = scope:Computed(function(use)
					return if use(riding) then 3 else 2.5
				end),
			}),
			picture(scope, kind, variant, kg, shown),
			text(scope, {
				Name = "Title",
				Position = UDim2.fromOffset(84, 6),
				Size = UDim2.new(1, -236, 0, 20),
				Font = Enum.Font.GothamBold,
				Text = petName(kind),
				TextSize = 16,
			}),
			scope:New("Frame")({
				Name = "Tags",
				Position = UDim2.fromOffset(84, 28),
				Size = UDim2.new(1, -236, 0, 16),
				BackgroundTransparency = 1,
				[Children] = {
					scope:New("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						Padding = UDim.new(0, 12),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					tagLabels,
				},
			}),
			text(scope, {
				Name = "Income",
				Position = UDim2.fromOffset(84, 42),
				Size = UDim2.new(1, -236, 0, 30),
				Text = scope:Computed(function(use)
					return `{money(PetWorth.income(use(current)))}/s`
				end),
				Color = INCOME,
				TextSize = 28,
				Stroke = 2.5,
			}),
			button(scope, {
				Name = "Equip",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0, (ROW_HEIGHT - LINE_HEIGHT) / 2),
				Size = UDim2.fromOffset(134, 52),
				Style = scope:Computed(function(use)
					return if use(inPen) then STYLES.Red else STYLES.Green
				end),
				Text = scope:Computed(function(use)
					return if use(inPen) then "Unequip" else "Equip"
				end),
				TextSize = 30,
				Activated = function()
					UiState.actions.setInPen(uid, not peek(inPen))
				end,
			}),
			-- The line under the row, set off by a black edge.
			scope:New("Frame")({
				Name = "Line",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, LINE_HEIGHT),
				BackgroundColor3 = BLACK,
				BorderSizePixel = 0,
				[Children] = {
					strip("Top", 2, 3, mutationColors or rarityColors(rarity)),
					strip("Bottom", 5, 4, rarityColors(rarity)),
				},
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The panel

-- Where each pet's row goes: the pets in the pen first, then the rest; within each, the best earners first, and the
-- newest first among equals. Returns uid -> place (1 is the top).
function PetsPanel.order(pets: { any }): { [string]: number }
	local sorted = table.clone(pets)
	table.sort(sorted, function(a, b)
		if (a.inPen == true) ~= (b.inPen == true) then
			return a.inPen == true
		end
		local incomeA, incomeB = PetWorth.income(a), PetWorth.income(b)
		if incomeA ~= incomeB then
			return incomeA > incomeB
		end
		return (a.hatchedAt or 0) > (b.hatchedAt or 0)
	end)
	local places = {}
	for place, pet in sorted do
		places[pet.uid] = place
	end
	return places
end

-- A panel's studded body inside its rim (`inset` pixels wide, 3 if not given): `size` is the panel's, in pixels.
function PetsPanel.studdedBody(scope, size: Vector2, color: Color3, inset: number?)
	local rim = inset or 3
	return scope:New("Frame")({
		Name = "Body",
		Position = UDim2.fromOffset(rim, rim),
		Size = UDim2.new(1, -2 * rim, 1, -2 * rim),
		BackgroundColor3 = color,
		[Children] = {
			scope:New("UICorner")({ CornerRadius = UDim.new(0, 4) }),
			TrailCards.grid(scope, size - Vector2.new(2 * rim, 2 * rim), 0.72, 0.94, 18),
		},
	})
end

function PetsPanel.build(scope)
	-- The pictures are built the first time the panel opens, and kept.
	local everShown = false
	local shown = scope:Computed(function(use)
		if use(UiState.panel) == "Pets" then
			everShown = true
		end
		return everShown
	end)

	-- One row per pet, kept for as long as the pet is owned: the key is its uid, and the value only says what the pet
	-- is (which never changes), so a row is rebuilt only for a new pet.
	local rowKeys = scope:Computed(function(use)
		local keys = {}
		for _, pet in use(UiState.pets) do
			keys[pet.uid] = `{pet.kind}|{pet.variant}|{pet.kg}`
		end
		return keys
	end)
	local places = scope:Computed(function(use)
		return PetsPanel.order(use(UiState.pets))
	end)
	local rows = KeyedList.build(scope, rowKeys, function(rowScope, uid, _key)
		return petRow(rowScope, uid, shown, places)
	end)

	local inPenCount = scope:Computed(function(use)
		local count = 0
		for _, pet in use(UiState.pets) do
			if pet.inPen then
				count += 1
			end
		end
		return count
	end)

	return scope:New("Frame")({
		Name = "Pets",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -106, 0.5, -14),
		Size = UDim2.fromOffset(PetsPanel.WIDTH, PetsPanel.HEIGHT),
		BackgroundColor3 = FRAME,
		Visible = scope:Computed(function(use)
			return use(UiState.panel) == "Pets"
		end),
		[Children] = {
			scope:New("UICorner")({ CornerRadius = UDim.new(0, 6) }),
			scope:New("UIStroke")({ ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = BLACK, Thickness = 3 }),
			PetsPanel.studdedBody(scope, Vector2.new(PetsPanel.WIDTH, PetsPanel.HEIGHT), BODY),
			text(scope, {
				Name = "Title",
				Position = UDim2.fromOffset(16, 6),
				Size = UDim2.fromOffset(280, 46),
				Text = scope:Computed(function(use)
					return `{use(inPenCount)}/{use(UiState.petCapacity)} Active`
				end),
				TextSize = 34,
				Stroke = 3,
			}),
			text(scope, {
				Name = "Stored",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -16, 0, 14),
				Size = UDim2.fromOffset(150, 26),
				Text = scope:Computed(function(use)
					return `{#use(UiState.pets) - use(inPenCount)} stored`
				end),
				TextSize = 20,
				Stroke = 2,
				XAlignment = Enum.TextXAlignment.Right,
			}),
			text(scope, {
				Name = "Empty",
				Position = UDim2.fromOffset(20, 70),
				Size = UDim2.new(1, -40, 0, 60),
				Text = "No pets yet: put eggs down in your pen and open them when they're ready!",
				TextSize = 18,
				Stroke = 2,
				XAlignment = Enum.TextXAlignment.Center,
				Visible = scope:Computed(function(use)
					return #use(UiState.pets) == 0
				end),
			}),
			scope:New("ScrollingFrame")({
				Name = "List",
				Position = UDim2.fromOffset(12, 56),
				Size = UDim2.new(1, -18, 1, -90),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 8,
				ScrollBarImageColor3 = Color3.fromRGB(130, 130, 140),
				VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				[Children] = {
					-- The rows sit almost edge to edge, as in the reference, their black edges meeting.
					scope:New("UIListLayout")({
						Padding = UDim.new(0, 3),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					scope:New("UIPadding")({
						PaddingTop = UDim.new(0, 3),
						PaddingBottom = UDim.new(0, 4),
						PaddingLeft = UDim.new(0, 3),
						PaddingRight = UDim.new(0, 6),
					}),
					rows,
				},
			}),
			-- Fills the pen with the best earners.
			button(scope, {
				Name = "EquipBest",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.fromOffset(196, 54),
				Style = scope:Computed(function(use)
					return if #use(UiState.pets) > 0 then STYLES.Green else STYLES.Grey
				end),
				Text = "Equip Best",
				TextSize = 32,
				ZIndex = 3,
				Activated = function()
					UiState.actions.equipBest()
				end,
			}),
		},
	})
end

return PetsPanel
