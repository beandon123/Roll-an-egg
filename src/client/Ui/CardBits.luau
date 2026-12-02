-- Small pieces shared by the cards of the reference-style menus (the Sell stall, the fuse machine, the Index and the
-- Golem Egg's shop card): pet and egg names, colours for rarities, mutations and sizes that read on dark cards, the
-- row of small coloured words under a name ("MYTHIC  MOLTEN  HUGE"), and money as "$45B".

local Load = require(script.Parent.Parent.Load)
local EggModels = Load.shared("EggModels")
local NumberFormat = Load.shared("NumberFormat")
local PetModels = Load.shared("PetModels")
local Rarities = Load.shared("Config", "Rarities")

local Theme = require(script.Parent.Theme)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local CardBits = {}

local EDGE = Color3.fromRGB(18, 18, 22)

-- Mutations' colours (Normal has none).
CardBits.MUTATION_COLORS = {
	Gold = Color3.fromRGB(255, 212, 60),
	Diamond = Color3.fromRGB(130, 232, 255),
	Rainbow = Color3.fromRGB(255, 120, 230),
	Molten = Color3.fromRGB(255, 128, 36),
	Crystal = Color3.fromRGB(170, 240, 255),
} :: { [string]: Color3 }

-- Sizes' colours, from plain white for the small ones to fiery for the biggest (like the reference's BIG, HUGE,
-- GIANT, COLOSSAL).
CardBits.SIZE_COLORS = {
	Tiny = Color3.fromRGB(210, 214, 226),
	Small = Color3.fromRGB(210, 214, 226),
	Normal = Color3.fromRGB(236, 236, 244),
	Big = Color3.fromRGB(240, 236, 220),
	Huge = Color3.fromRGB(255, 176, 70),
	Giant = Color3.fromRGB(255, 214, 60),
	Colossal = Color3.fromRGB(255, 110, 54),
	Titanic = Color3.fromRGB(255, 60, 70),
} :: { [string]: Color3 }

function CardBits.petName(kind: string): string
	local about = PetModels.describe(kind)
	return if about then about.name else kind
end

function CardBits.eggName(kind: string): string
	local about = EggModels.describe(kind)
	return if about then about.name else "Egg"
end

-- A rarity's colour, lightened where it is too dark to read on a dark card (Secret's near-black).
function CardBits.rarityColor(rarity: string): Color3
	local info = Rarities.Info[rarity]
	if info == nil then
		return Theme.WHITE
	end
	local color = Color3.fromRGB(info.color[1], info.color[2], info.color[3])
	local light = 0.3 * color.R + 0.59 * color.G + 0.11 * color.B
	if light < 0.35 then
		return Color3.fromRGB(196, 190, 226)
	end
	return color
end

-- The rarity's own colour, as it is (for card faces).
function CardBits.rarityFace(rarity: string): Color3
	local info = Rarities.Info[rarity]
	return if info then Color3.fromRGB(info.color[1], info.color[2], info.color[3]) else Theme.CARD
end

-- What a name is written in: its mutation's colour, or white.
function CardBits.nameColor(variant: string?): Color3
	return CardBits.MUTATION_COLORS[variant or "Normal"] or Theme.WHITE
end

function CardBits.money(amount: number): string
	return "$" .. NumberFormat.abbreviate(amount)
end

-- What a pet earns a second: "$1.6/s", "$225M/s" (small amounts keep one decimal).
function CardBits.perSecond(amount: number): string
	return "$" .. NumberFormat.amount(amount) .. "/s"
end

function CardBits.hex(color: Color3): string
	return string.format("#%02X%02X%02X", color.R * 255 + 0.5, color.G * 255 + 0.5, color.B * 255 + 0.5)
end

-- The small coloured words under a card's name, as rich text: its rarity, its mutation (unless Normal) and its size.
function CardBits.tags(rarity: string?, variant: string?, size: string?): string
	local words = {}
	if rarity then
		table.insert(words, `<font color="{CardBits.hex(CardBits.rarityColor(rarity))}">{string.upper(rarity)}</font>`)
	end
	if variant and variant ~= "Normal" then
		local color = CardBits.MUTATION_COLORS[variant] or Theme.WHITE
		table.insert(words, `<font color="{CardBits.hex(color)}">{string.upper(variant)}</font>`)
	end
	if size then
		local color = CardBits.SIZE_COLORS[size] or Theme.WHITE
		table.insert(words, `<font color="{CardBits.hex(color)}">{string.upper(size)}</font>`)
	end
	return table.concat(words, "  ")
end

-- A text label for rich text, outlined in black. props: Name, Text, Position, Size, AnchorPoint, TextSize, Font,
-- TextColor3, TextXAlignment, TextYAlignment, Stroke, ZIndex, Visible, LayoutOrder, TextScaled, MaxTextSize.
function CardBits.label(scope, props)
	return scope:New("TextLabel")({
		Name = props.Name,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size or UDim2.fromScale(1, 1),
		LayoutOrder = props.LayoutOrder,
		Visible = props.Visible,
		ZIndex = props.ZIndex,
		BackgroundTransparency = 1,
		Font = props.Font or Theme.FONT,
		RichText = true,
		Text = props.Text,
		TextColor3 = props.TextColor3 or Theme.WHITE,
		TextSize = props.TextSize or 20,
		TextScaled = props.TextScaled,
		TextWrapped = props.TextWrapped,
		TextXAlignment = props.TextXAlignment,
		TextYAlignment = props.TextYAlignment,
		[Children] = {
			if props.Stroke ~= 0
				then scope:New("UIStroke")({ Color = props.StrokeColor or EDGE, Thickness = props.Stroke or 2 })
				else nil,
			if props.TextScaled and props.MaxTextSize
				then scope:New("UITextSizeConstraint")({ MaxTextSize = props.MaxTextSize })
				else nil,
		},
	})
end

-- A green tick in a round badge, outlined in black: on a picked card's corner.
function CardBits.tick(scope, props)
	return scope:New("Frame")({
		Name = props.Name or "Tick",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = props.Position,
		Size = UDim2.fromOffset(props.Size or 44, props.Size or 44),
		Visible = props.Visible,
		ZIndex = props.ZIndex or 4,
		BackgroundColor3 = Color3.fromRGB(92, 226, 40),
		[Children] = {
			Widgets.round(scope),
			scope:New("UIStroke")({ Color = EDGE, Thickness = 3 }),
			Widgets.text(scope, {
				Name = "Mark",
				Text = "✔",
				TextSize = math.floor((props.Size or 44) * 0.62),
				ZIndex = props.ZIndex or 4,
				Stroke = 2,
				StrokeColor = EDGE,
			}),
		},
	})
end

CardBits.EDGE = EDGE

return CardBits
