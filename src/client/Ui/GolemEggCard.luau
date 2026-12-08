-- The Titan Egg's card (the Golem Egg's, then the Giants Egg's, until 2 Dec 2026) at the top of the shop's Featured
-- section, and the show when bought eggs open (redesigned 29 Nov 2026: the owner asked to make "the Golem egg and its
-- shop UI 100x better"; the layout keeps their limited-time egg reference: sticker, big title, "Limited Time!", the
-- time left, a tile per titan with its chance, the rarest big, and four buy buttons with gift buttons).
--
-- The card is a little night scene: a sky from deep indigo to a warm glow, a moon with its halo, twinkling stars,
-- blocky mountains and ruined pillars on the skyline, and rune stones floating in the air. On the left the egg turns
-- slowly on a stone pedestal over turning golden rays; tap a golem's tile and the pedestal shows that golem instead
-- (tap again to go back). On the right "TITAN EGG" in gold with a light sweeping across it, a red "LIMITED TIME!"
-- ribbon, a line about the Divine titan and three small facts. Below, on a dark stone strip, the titans' tiles in
-- their rarities' colours with their chances, the Divine Fortress Titan biggest, turning, in a shimmering frame under
-- "DIVINE" with sparkles round it, as it is; beside it, as big, the Molten mutation's tile (decided 3 Dec 2026): every
-- titan in turn, Molten, under "MOLTEN" in a fiery frame with embers, its 1% in the corner (tap it to see the titan it
-- shows on the pedestal). The row is drawn a little smaller to fit (rowScale). Then the buttons, "SAVE 36%" on the 50.
--
-- When eggs are bought, the screen dims, the egg shakes harder and harder, there is a flash, and the best golem stands
-- turning in a burst of light with its name and rarity, the rest under it.
--
-- Everything that moves follows GolemEggCard.clock, which ShopController moves every frame only while the card is in
-- view in the open shop, or the show is up.

local Load = require(script.Parent.Parent.Load)
local GolemEgg = Load.shared("Config", "GolemEgg")
local Net = Load.shared("Net")
local NumberFormat = Load.shared("NumberFormat")

local CardBits = require(script.Parent.CardBits)
local PetPictures = require(script.Parent.PetPictures)
local StudPanel = require(script.Parent.StudPanel)
local Theme = require(script.Parent.Theme)
local TrailCards = require(script.Parent.TrailCards)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local GolemEggCard = {}

-- The card's moving parts read the clock every frame, and on every read Fusion checks that what is read lives at least
-- as long as what reads it, by looking through the scopes both were made in. So the clock and the card's other state
-- have a small scope of their own, and each part of the card and the show is built in a small scope of its own
-- (Fusion.innerScope, which the bigger scope round it cleans up). Built in the HUD's one big scope (until 4 Dec 2026),
-- every read looked through thousands of things, and the shop lost about 11 ms a frame while the card was in view.
local stateScope = Fusion.scoped(Fusion)

-- os.clock(), moved every frame while the shop or the opening show is up.
GolemEggCard.clock = stateScope:Value(0)
-- The golem shown on the pedestal instead of the egg (its design name), MUTATION_TILE for the titan the Molten tile
-- shows, or nil for the egg.
GolemEggCard.selected = stateScope:Value(nil :: string?)
-- The Molten tile's name, and what `selected` holds while it is picked.
GolemEggCard.MUTATION_TILE = "Mutation_" .. GolemEgg.SHOWN_MUTATION
-- The golems the last purchase opened into (the server's pets), and when the show began (os.clock()); nil when closed.
GolemEggCard.opened = stateScope:Value(nil :: { any }?)
GolemEggCard.openedAt = 0

-- The card's frame once built (GolemEggCard.card), to tell whether it is on screen (isLive).
local cardFrame: GuiObject? = nil

local CARD_HEIGHT = 556
local HERO_SIZE = 232
local EDGE = StudPanel.EDGE

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local SKY = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(14, 12, 44)),
	ColorSequenceKeypoint.new(0.42, rgb(46, 28, 96)),
	ColorSequenceKeypoint.new(0.62, rgb(112, 54, 120)),
	ColorSequenceKeypoint.new(1, rgb(46, 22, 52)),
})
local GOLD = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 246, 170)),
	ColorSequenceKeypoint.new(0.45, rgb(255, 206, 60)),
	ColorSequenceKeypoint.new(1, rgb(255, 140, 30)),
})
-- The title's gold with a band of white light in it, swept across by moving the gradient.
local GOLD_SHINE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 196, 50)),
	ColorSequenceKeypoint.new(0.4, rgb(255, 214, 70)),
	ColorSequenceKeypoint.new(0.48, rgb(255, 255, 236)),
	ColorSequenceKeypoint.new(0.56, rgb(255, 214, 70)),
	ColorSequenceKeypoint.new(1, rgb(255, 150, 34)),
})
-- Divine's shimmer: gold, white and rose, round and round.
local DIVINE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 214, 90)),
	ColorSequenceKeypoint.new(0.25, rgb(255, 255, 240)),
	ColorSequenceKeypoint.new(0.5, rgb(255, 150, 210)),
	ColorSequenceKeypoint.new(0.75, rgb(255, 255, 240)),
	ColorSequenceKeypoint.new(1, rgb(255, 214, 90)),
})
-- The Molten tile's fire: gold, orange and ember red, round and round.
local FIRE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 222, 100)),
	ColorSequenceKeypoint.new(0.25, rgb(255, 128, 40)),
	ColorSequenceKeypoint.new(0.5, rgb(214, 42, 20)),
	ColorSequenceKeypoint.new(0.75, rgb(255, 128, 40)),
	ColorSequenceKeypoint.new(1, rgb(255, 222, 100)),
})
local MOLTEN_TEXT = rgb(255, 196, 110)
local MOLTEN_HEX = "#FF9A3C"
local RIBBON = { rgb(255, 84, 84), rgb(196, 24, 52) }
local GIFT = { rgb(232, 110, 255), rgb(156, 40, 220) }
local BIG_BUY = { rgb(255, 80, 120), rgb(140, 56, 236) }
local STRIKE = rgb(255, 92, 92)
local RAY = rgb(255, 214, 120)
local MOUNTAIN_FAR = rgb(58, 34, 96)
local MOUNTAIN_NEAR = rgb(30, 18, 54)
local STONE = rgb(98, 94, 104)
local STONE_TOP = rgb(140, 134, 140)
local RUNE = rgb(255, 184, 60)

local function buy(itemId: string)
	Net.RequestPurchase:FireServer(itemId)
end

-- "4,950".
local function withCommas(amount: number): string
	local text = tostring(math.floor(amount))
	local done
	repeat
		text, done = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
	until done == 0
	return text
end

-- "20d 13h", "5h 12m", "4m 09s".
local function timeLeft(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	if whole >= 86400 then
		return `{whole // 86400}d {(whole % 86400) // 3600}h`
	end
	return NumberFormat.duration(whole)
end

-- "<Robux> 720": the price from Roblox once loaded, Config/GolemEgg's until then.
local function priceText(scope, bundle)
	return scope:Computed(function(use)
		return `{Theme.ROBUX} {use(UiState.prices)[bundle.id] or bundle.robux}`
	end)
end

-- A wave from 0 to 1 and back, `period` seconds round, started `phase` seconds in.
local function pulse(scope, period: number, phase: number?)
	return scope:Computed(function(use)
		return 0.5 + 0.5 * math.sin((use(GolemEggCard.clock) + (phase or 0)) / period * math.pi * 2)
	end)
end

local function round(scope)
	return Widgets.round(scope)
end

-- A plain coloured block (for the scenery).
local function block(scope, props)
	return scope:New("Frame")({
		Name = props.Name or "Block",
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		Rotation = props.Rotation,
		BackgroundColor3 = props.Color,
		BackgroundTransparency = props.Transparency or 0,
		BorderSizePixel = 0,
		ZIndex = props.ZIndex,
		[Children] = props.Children,
	})
end

----------------------------------------------------------------------------------------------------------------
-- The scenery

local STARS = {
	{ 0.4, 0.05, 3, 0 },
	{ 0.47, 0.17, 2, 0.7 },
	{ 0.55, 0.08, 3, 1.3 },
	{ 0.62, 0.24, 2, 0.4 },
	{ 0.71, 0.04, 2, 1.9 },
	{ 0.78, 0.16, 3, 1.1 },
	{ 0.86, 0.27, 2, 0.2 },
	{ 0.93, 0.09, 3, 1.6 },
	{ 0.97, 0.34, 2, 0.9 },
	{ 0.05, 0.08, 2, 1.4 },
	{ 0.12, 0.03, 3, 0.5 },
	{ 0.24, 0.12, 2, 1.7 },
	{ 0.31, 0.04, 2, 0.3 },
	{ 0.36, 0.3, 2, 1.2 },
}

-- Blocky peaks along the skyline: { left, width, height } in fractions of the card.
local FAR_PEAKS = {
	{ 0, 0.09, 0.2 },
	{ 0.08, 0.07, 0.27 },
	{ 0.14, 0.1, 0.17 },
	{ 0.36, 0.08, 0.15 },
	{ 0.43, 0.11, 0.23 },
	{ 0.53, 0.07, 0.3 },
	{ 0.59, 0.09, 0.19 },
	{ 0.75, 0.08, 0.25 },
	{ 0.82, 0.1, 0.32 },
	{ 0.91, 0.09, 0.22 },
}
local NEAR_PEAKS = {
	{ 0, 0.14, 0.1 },
	{ 0.2, 0.12, 0.13 },
	{ 0.31, 0.1, 0.08 },
	{ 0.48, 0.15, 0.12 },
	{ 0.66, 0.11, 0.09 },
	{ 0.86, 0.14, 0.14 },
}
-- The ruins on the skyline: { left, width, height } in fractions of the card.
local PILLARS = { { 0.66, 0.018, 0.2 }, { 0.7, 0.018, 0.14 }, { 0.735, 0.018, 0.22 } }
-- Rune stones floating in the air: { x, y, size, phase }.
local ROCKS = { { 0.44, 0.33, 18, 0 }, { 0.93, 0.47, 14, 1.4 }, { 0.37, 0.48, 11, 2.6 } }

local SKYLINE = 0.56

local function scenery(scope)
	scope = Fusion.innerScope(scope)
	local items = {}
	-- A warm glow on the horizon behind the egg.
	table.insert(
		items,
		block(scope, {
			Name = "Glow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 126, SKYLINE, -40),
			Size = UDim2.fromOffset(420, 300),
			Color = rgb(255, 150, 70),
			Transparency = 0.55,
			Children = {
				round(scope),
				scope:New("UIGradient")({
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.5, 0.2),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			},
		})
	)
	-- The moon and its halo.
	for index, ring in { { 150, 0.88 }, { 112, 0.8 } } do
		table.insert(
			items,
			block(scope, {
				Name = "Halo" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -178, 0, 66),
				Size = UDim2.fromOffset(ring[1], ring[1]),
				Color = rgb(255, 236, 200),
				Transparency = ring[2],
				Children = { round(scope) },
			})
		)
	end
	table.insert(
		items,
		block(scope, {
			Name = "Moon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -178, 0, 66),
			Size = UDim2.fromOffset(74, 74),
			Color = rgb(255, 244, 214),
			Children = {
				round(scope),
				-- A couple of darker patches.
				block(scope, {
					Name = "Mare",
					Position = UDim2.fromScale(0.22, 0.28),
					Size = UDim2.fromScale(0.26, 0.22),
					Color = rgb(236, 220, 186),
					Children = { round(scope) },
				}),
				block(scope, {
					Name = "Mare2",
					Position = UDim2.fromScale(0.56, 0.58),
					Size = UDim2.fromScale(0.2, 0.16),
					Color = rgb(236, 220, 186),
					Children = { round(scope) },
				}),
			},
		})
	)
	for index, star in STARS do
		-- Made once, outside the Computed below: made inside it (until 4 Dec 2026), every frame added a new one
		-- that was never freed, so the shop got slower the longer it stayed open.
		local twinkle = pulse(scope, 2.4, star[4])
		table.insert(
			items,
			block(scope, {
				Name = "Star" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(star[1], star[2]),
				Size = UDim2.fromOffset(star[3], star[3]),
				Rotation = 45,
				Color = Theme.WHITE,
				Transparency = scope:Computed(function(use)
					return 0.1 + 0.75 * use(twinkle)
				end),
			})
		)
	end
	for index, peak in FAR_PEAKS do
		table.insert(
			items,
			block(scope, {
				Name = "Far" .. index,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(peak[1], SKYLINE),
				Size = UDim2.fromScale(peak[2] + 0.002, peak[3]),
				Color = MOUNTAIN_FAR,
			})
		)
	end
	for index, pillar in PILLARS do
		table.insert(
			items,
			block(scope, {
				Name = "Pillar" .. index,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(pillar[1], SKYLINE - 0.04),
				Size = UDim2.fromScale(pillar[2], pillar[3]),
				Color = rgb(44, 26, 74),
				Children = {
					block(scope, {
						Name = "Cap",
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.fromScale(0.5, 0),
						Size = UDim2.new(1, 8, 0, 6),
						Color = rgb(44, 26, 74),
					}),
				},
			})
		)
	end
	table.insert(
		items,
		block(scope, {
			Name = "Lintel",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0.655, SKYLINE - 0.18),
			Size = UDim2.fromScale(0.065, 0.02),
			Color = rgb(44, 26, 74),
		})
	)
	for index, peak in NEAR_PEAKS do
		table.insert(
			items,
			block(scope, {
				Name = "Near" .. index,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(peak[1], SKYLINE + 0.02),
				Size = UDim2.fromScale(peak[2] + 0.002, peak[3]),
				Color = MOUNTAIN_NEAR,
			})
		)
	end
	-- A band of mist along the skyline.
	table.insert(
		items,
		block(scope, {
			Name = "Mist",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, SKYLINE - 0.01),
			Size = UDim2.new(1, 0, 0, 34),
			Color = rgb(190, 140, 220),
			Transparency = 0.7,
			Children = {
				scope:New("UIGradient")({
					Rotation = 90,
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.5, 0.3),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			},
		})
	)
	for index, rock in ROCKS do
		local bob = pulse(scope, 3.2, rock[4])
		table.insert(
			items,
			block(scope, {
				Name = "Rock" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = scope:Computed(function(use)
					return UDim2.new(rock[1], 0, rock[2], -6 * use(bob))
				end),
				Size = UDim2.fromOffset(rock[3], rock[3] * 0.8),
				Rotation = 8 * (index - 2),
				Color = STONE,
				Children = {
					Widgets.corner(scope, 3),
					scope:New("UIStroke")({ Color = rgb(30, 24, 40), Thickness = 1.5 }),
					block(scope, {
						Name = "Rune",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(math.max(3, rock[3] * 0.3), math.max(3, rock[3] * 0.3)),
						Rotation = 45,
						Color = RUNE,
						Transparency = scope:Computed(function(use)
							return 0.4 * use(bob)
						end),
					}),
				},
			})
		)
	end
	return scope:New("Frame")({
		Name = "Scene",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		[Children] = {
			Widgets.corner(scope, 12),
			items,
			TrailCards.grid(scope, Vector2.new(720, CARD_HEIGHT), 0.94, 0.97, 22),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The pedestal

-- Golden rays fanning out behind whatever stands on the pedestal, turning slowly.
local function rays(scope, count: number, length: number, speed: number)
	scope = Fusion.innerScope(scope)
	local list = {}
	for index = 1, count do
		table.insert(
			list,
			block(scope, {
				Name = "Ray" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(length, if index % 2 == 0 then 14 else 26),
				Rotation = index * 180 / count,
				Color = RAY,
				Transparency = 0.45,
				Children = {
					scope:New("UIGradient")({
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.35, 0.55),
							NumberSequenceKeypoint.new(0.5, 0.15),
							NumberSequenceKeypoint.new(0.65, 0.55),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				},
			})
		)
	end
	return scope:New("Frame")({
		Name = "Rays",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(length, length),
		BackgroundTransparency = 1,
		Rotation = scope:Computed(function(use)
			return (use(GolemEggCard.clock) * speed) % 360
		end),
		[Children] = list,
	})
end

local function pedestal(scope)
	scope = Fusion.innerScope(scope)
	local selected = GolemEggCard.selected
	local mutationPicked = scope:Computed(function(use)
		return use(selected) == GolemEggCard.MUTATION_TILE
	end)
	-- The titan on the pedestal: the one picked, or the one the Molten tile shows now.
	local entry = scope:Computed(function(use)
		local kind = use(selected)
		if kind == GolemEggCard.MUTATION_TILE then
			return GolemEgg.shownAt(use(GolemEggCard.clock))
		end
		return if kind then GolemEgg.entryOf(kind) else nil
	end)
	local glow = pulse(scope, 2.2)
	return scope:New("TextButton")({
		Name = "Pedestal",
		Position = UDim2.fromOffset(8, 40),
		Size = UDim2.fromOffset(HERO_SIZE, HERO_SIZE + 24),
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Text = "",
		[OnEvent("Activated")] = function()
			selected:set(nil)
		end,
		[Children] = {
			rays(scope, 12, 330, 14),
			block(scope, {
				Name = "Halo",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.44),
				Size = UDim2.fromOffset(170, 170),
				Color = rgb(255, 210, 120),
				Transparency = scope:Computed(function(use)
					return 0.55 + 0.15 * use(glow)
				end),
				Children = {
					round(scope),
					scope:New("UIGradient")({
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 0),
							NumberSequenceKeypoint.new(1, 1),
						}),
						Rotation = 90,
					}),
				},
			}),
			-- The stone pedestal: a slab on a wider base, a line of runes glowing along its face.
			block(scope, {
				Name = "Base",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.fromOffset(178, 22),
				Color = STONE,
				Children = {
					Widgets.corner(scope, 4),
					scope:New("UIStroke")({ Color = EDGE, Thickness = 2.5 }),
				},
			}),
			block(scope, {
				Name = "Slab",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -18),
				Size = UDim2.fromOffset(148, 30),
				Color = STONE_TOP,
				Children = {
					Widgets.corner(scope, 4),
					scope:New("UIStroke")({ Color = EDGE, Thickness = 2.5 }),
					Widgets.gradient(scope, Theme.WHITE, rgb(150, 144, 156)),
					block(scope, {
						Name = "Runes",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.6),
						Size = UDim2.new(1, -26, 0, 5),
						Color = RUNE,
						Transparency = scope:Computed(function(use)
							return 0.5 * (1 - use(glow))
						end),
						Children = { Widgets.round(scope) },
					}),
				},
			}),
			PetPictures.view(scope, {
				Name = "Showcase",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -40),
				Size = UDim2.fromOffset(HERO_SIZE - 20, HERO_SIZE - 30),
				Kind = scope:Computed(function(use)
					local now = use(entry)
					return if now then now.pet else GolemEgg.EGG
				end),
				Egg = scope:Computed(function(use)
					return use(entry) == nil
				end),
				Variant = scope:Computed(function(use)
					return if use(mutationPicked) then GolemEgg.SHOWN_MUTATION else nil
				end),
				Spin = 0.7,
				Bob = 0.04,
				Zoom = 1.18,
				-- The egg, and the titans tapped (or cycled through by the Molten tile), are drawn once and kept.
				Keep = 2 * #GolemEgg.pets + 1,
			}),
			-- What a picked golem is, over the pedestal.
			scope:New("Frame")({
				Name = "Caption",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, -6),
				Size = UDim2.new(1, 0, 0, 52),
				Visible = scope:Computed(function(use)
					return use(entry) ~= nil
				end),
				BackgroundTransparency = 1,
				[Children] = {
					CardBits.label(scope, {
						Name = "GolemName",
						Size = UDim2.new(1, 0, 0, 28),
						Text = scope:Computed(function(use)
							local now = use(entry)
							if now == nil then
								return ""
							end
							local name = CardBits.petName(now.pet)
							return if use(mutationPicked) then `{GolemEgg.SHOWN_MUTATION} {name}` else name
						end),
						TextScaled = true,
						MaxTextSize = 26,
						Stroke = 3,
					}),
					CardBits.label(scope, {
						Name = "Odds",
						Position = UDim2.fromOffset(0, 28),
						Size = UDim2.new(1, 0, 0, 20),
						Font = StudPanel.BLACK_FONT,
						Text = scope:Computed(function(use)
							local now = use(entry)
							if now == nil then
								return ""
							end
							if use(mutationPicked) then
								local mutation = string.upper(GolemEgg.SHOWN_MUTATION)
								local chance = GolemEgg.percent(GolemEgg.mutationChance(GolemEgg.SHOWN_MUTATION))
								return `<font color="{MOLTEN_HEX}">{mutation}</font>  {chance}`
							end
							local color = CardBits.hex(CardBits.rarityColor(now.rarity))
							return `<font color="{color}">{string.upper(now.rarity)}</font>  {GolemEgg.percent(
								now.chance
							)}`
						end),
						TextSize = 17,
						Stroke = 2,
					}),
				},
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The header

-- The egg's name ("GIANTS EGG", Config/GolemEgg) in gold, a band of light sweeping across it every few seconds.
local function title(scope)
	scope = Fusion.innerScope(scope)
	return scope:New("TextLabel")({
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 48),
		Size = UDim2.new(1, 0, 0, 66),
		BackgroundTransparency = 1,
		Font = StudPanel.FONT,
		Text = string.upper(GolemEgg.NAME),
		TextColor3 = Theme.WHITE,
		TextSize = 64,
		[Children] = {
			scope:New("UIGradient")({
				Color = GOLD_SHINE,
				Rotation = 20,
				Offset = scope:Computed(function(use)
					local t = (use(GolemEggCard.clock) % 3) / 1.2
					return Vector2.new(if t <= 1 then -1 + t * 2 else 1, 0)
				end),
			}),
			scope:New("UIStroke")({ Color = rgb(70, 30, 8), Thickness = 4.5 }),
		},
	})
end

-- The red "LIMITED TIME!" ribbon, with folded ends.
local function ribbon(scope)
	scope = Fusion.innerScope(scope)
	local ends = {}
	for index, side in { -1, 1 } do
		table.insert(
			ends,
			block(scope, {
				Name = "End" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(if side < 0 then 0 else 1, side * 10, 0.5, 6),
				Size = UDim2.fromOffset(30, 30),
				Rotation = 45,
				Color = RIBBON[2],
				ZIndex = 0,
				Children = { scope:New("UIStroke")({ Color = EDGE, Thickness = 2.5 }) },
			})
		)
	end
	return scope:New("Frame")({
		Name = "Ribbon",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 118),
		Size = UDim2.fromOffset(270, 38),
		BackgroundTransparency = 1,
		[Children] = {
			ends,
			block(scope, {
				Name = "Band",
				Size = UDim2.fromScale(1, 1),
				Color = Theme.WHITE,
				Children = {
					Widgets.corner(scope, 4),
					Widgets.gradient(scope, RIBBON[1], RIBBON[2]),
					scope:New("UIStroke")({
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = EDGE,
						Thickness = 3,
					}),
					CardBits.label(scope, {
						Name = "Label",
						Font = StudPanel.FONT,
						Text = "★ LIMITED TIME! ★",
						TextSize = 26,
						Stroke = 3,
					}),
				},
			}),
		},
	})
end

-- A small fact on a dark pill: "🗿 6 GOLEMS".
local function chip(scope, order: number, text: string)
	return scope:New("Frame")({
		Name = "Chip" .. order,
		LayoutOrder = order,
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = rgb(16, 10, 34),
		BackgroundTransparency = 0.25,
		[Children] = {
			round(scope),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = rgb(255, 214, 120),
				Thickness = 1.5,
				Transparency = 0.3,
			}),
			Widgets.padding(scope, 0, 12, 0),
			scope:New("TextLabel")({
				Name = "Label",
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				Font = StudPanel.BLACK_FONT,
				Text = text,
				TextColor3 = Theme.WHITE,
				TextSize = 14,
				[Children] = { scope:New("UIStroke")({ Color = EDGE, Thickness = 1.5 }) },
			}),
		},
	})
end

local function header(scope)
	scope = Fusion.innerScope(scope)
	return scope:New("Frame")({
		Name = "Header",
		Position = UDim2.fromOffset(HERO_SIZE + 16, 0),
		Size = UDim2.new(1, -(HERO_SIZE + 26), 0, 250),
		BackgroundTransparency = 1,
		[Children] = {
			title(scope),
			ribbon(scope),
			CardBits.label(scope, {
				Name = "Tagline",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 166),
				Size = UDim2.new(1, -10, 0, 44),
				Font = StudPanel.BLACK_FONT,
				Text = `Ancient {GolemEgg.PETS_WORD} awaken! Hatch the <font color="#FFE38C">DIVINE</font> Fortress Titan, `
					.. `<font color="#FFE38C">1%</font>`,
				TextSize = 17,
				TextWrapped = true,
				Stroke = 2,
			}),
			scope:New("Frame")({
				Name = "Chips",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 212),
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundTransparency = 1,
				[Children] = {
					Widgets.list(scope, {
						FillDirection = Enum.FillDirection.Horizontal,
						Padding = 8,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
					}),
					chip(scope, 1, `🗿 {#GolemEgg.pets} {string.upper(GolemEgg.PETS_WORD)}`),
					chip(scope, 2, "⚡ OPENS AT ONCE"),
					chip(scope, 3, `✨ {#GolemEgg.MUTATIONS} MUTATIONS`),
				},
			}),
		},
	})
end

-- The time left, on a dark pill in the card's corner; it glows red in the last day.
local function timer(scope)
	scope = Fusion.innerScope(scope)
	local left = scope:Computed(function(use)
		return GolemEgg.secondsLeft(use(UiState.clock))
	end)
	local hurry = scope:Computed(function(use)
		return use(UiState.clock) > 0 and use(left) < 86400
	end)
	return scope:New("Frame")({
		Name = "Ends",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(222, 36),
		BackgroundColor3 = scope:Computed(function(use)
			return if use(hurry) then rgb(150, 20, 40) else rgb(16, 10, 34)
		end),
		BackgroundTransparency = 0.15,
		[Children] = {
			round(scope),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = rgb(255, 214, 120),
				Thickness = 2,
			}),
			CardBits.label(scope, {
				Name = "Label",
				Font = StudPanel.FONT,
				Text = scope:Computed(function(use)
					if use(UiState.clock) == 0 then
						return "⏰ Limited time"
					end
					return `⏰ Ends in {timeLeft(use(left))}`
				end),
				TextSize = 22,
				Stroke = 2.5,
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The golems

local SPARKLES = { { -0.06, 0.18, 0 }, { 1.05, 0.3, 0.8 }, { -0.04, 0.72, 1.6 }, { 1.06, 0.82, 2.3 } }
local EMBERS = { { 1.06, 0.16, 0 }, { 1.04, 0.5, 0.7 }, { 1.06, 0.84, 1.4 } }
-- The tiles' sizes: the Divine titan's and the Molten tile are the big ones.
local SMALL_TILE = UDim2.fromOffset(94, 124)
local BIG_TILE = UDim2.fromOffset(132, 160)

local function golemTile(scope, entry, order: number)
	scope = Fusion.innerScope(scope)
	local divine = entry.rarity == "Divine"
	local face = CardBits.rarityFace(entry.rarity)
	local picked = scope:Computed(function(use)
		return use(GolemEggCard.selected) == entry.pet
	end)
	local extras = {}
	if divine then
		table.insert(
			extras,
			scope:New("Frame")({
				Name = "Banner",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 0, -4),
				Size = UDim2.new(1, 24, 0, 26),
				BackgroundTransparency = 1,
				[Children] = {
					scope:New("TextLabel")({
						Name = "Label",
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						Font = StudPanel.FONT,
						Text = "★ DIVINE ★",
						TextColor3 = Theme.WHITE,
						-- 22 leaves room between it and "★ MOLTEN ★" over the tile beside it.
						TextSize = 22,
						[Children] = {
							scope:New("UIGradient")({
								Color = DIVINE,
								Offset = scope:Computed(function(use)
									return Vector2.new(math.sin(use(GolemEggCard.clock) * 1.5) * 0.5, 0)
								end),
							}),
							scope:New("UIStroke")({ Color = rgb(70, 30, 60), Thickness = 3 }),
						},
					}),
				},
			})
		)
		for index, sparkle in SPARKLES do
			local twinkle = pulse(scope, 1.4, sparkle[3])
			table.insert(
				extras,
				Widgets.text(scope, {
					Name = "Sparkle" .. index,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(sparkle[1], sparkle[2]),
					Size = UDim2.fromOffset(22, 22),
					Text = "★",
					TextColor3 = rgb(255, 240, 170),
					TextSize = scope:Computed(function(use)
						return 10 + 12 * use(twinkle)
					end),
					ZIndex = 3,
					Stroke = 1.5,
					StrokeColor = rgb(120, 70, 20),
				})
			)
		end
	end

	return scope:New("TextButton")({
		Name = "Golem_" .. entry.pet,
		LayoutOrder = order,
		Size = if divine then BIG_TILE else SMALL_TILE,
		AutoButtonColor = false,
		BackgroundColor3 = Theme.WHITE,
		Text = "",
		[OnEvent("Activated")] = function()
			local now = Fusion.peek(GolemEggCard.selected)
			GolemEggCard.selected:set(if now == entry.pet then nil else entry.pet)
		end,
		[Children] = {
			scope:New("UIScale")({
				Scale = scope:Computed(function(use)
					return if use(picked) then 1.06 else 1
				end),
			}),
			Widgets.corner(scope, 10),
			Widgets.gradient(scope, face:Lerp(Theme.WHITE, 0.4), face:Lerp(Color3.new(0, 0, 0), 0.3)),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = scope:Computed(function(use)
					return if use(picked) or divine then Theme.WHITE else EDGE
				end),
				Thickness = if divine then 5 else 3,
				[Children] = if divine
					then {
						scope:New("UIGradient")({
							Color = DIVINE,
							Rotation = scope:Computed(function(use)
								return (use(GolemEggCard.clock) * 90) % 360
							end),
						}),
					}
					else {},
			}),
			TrailCards.grid(scope, Vector2.new(140, 170), 0.88, 0.8, 14),
			PetPictures.view(scope, {
				Name = "Picture",
				Position = UDim2.fromOffset(4, 6),
				Size = UDim2.new(1, -8, 1, -34),
				Kind = entry.pet,
				Spin = if divine then 0.9 else 0,
				Zoom = 1.04,
			}),
			-- Its name on a dark band, and its chance on a tag in the corner.
			block(scope, {
				Name = "NameBand",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 28),
				Color = Color3.new(0, 0, 0),
				Transparency = 0.45,
				Children = {
					Widgets.corner(scope, 10),
					CardBits.label(scope, {
						Name = "GolemName",
						Position = UDim2.fromOffset(4, 0),
						Size = UDim2.new(1, -8, 1, 0),
						Text = CardBits.petName(entry.pet),
						TextColor3 = if divine then rgb(255, 232, 150) else Theme.WHITE,
						TextScaled = true,
						MaxTextSize = if divine then 18 else 14,
						Stroke = 2,
					}),
				},
			}),
			scope:New("Frame")({
				Name = "Chance",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -4, 0, 4),
				Size = UDim2.fromOffset(if divine then 50 else 44, 24),
				BackgroundColor3 = if divine then rgb(255, 214, 80) else rgb(20, 18, 32),
				BackgroundTransparency = if divine then 0 else 0.15,
				[Children] = {
					Widgets.corner(scope, 6),
					scope:New("UIStroke")({
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = EDGE,
						Thickness = 2,
					}),
					CardBits.label(scope, {
						Name = "Label",
						Font = StudPanel.BLACK_FONT,
						Text = GolemEgg.percent(entry.chance),
						TextColor3 = if divine then rgb(90, 40, 0) else Theme.WHITE,
						TextSize = 16,
						Stroke = if divine then 0 else 1.5,
					}),
				},
			}),
			extras,
		},
	})
end

-- The Molten mutation's tile, as big as the Divine titan's and beside it: every titan in turn, Molten and turning,
-- its name under it, in a fiery frame under "MOLTEN" with embers round it and the mutation's chance in the corner.
local function mutationTile(scope, order: number)
	scope = Fusion.innerScope(scope)
	local key = GolemEggCard.MUTATION_TILE
	local mutation = GolemEgg.SHOWN_MUTATION
	local shown = scope:Computed(function(use)
		return GolemEgg.shownAt(use(GolemEggCard.clock))
	end)
	local picked = scope:Computed(function(use)
		return use(GolemEggCard.selected) == key
	end)
	-- Embers down its outer side only: the Divine tile's sparkles are on the other.
	local embers = {}
	for index, ember in EMBERS do
		local flicker = pulse(scope, 1.1, ember[3])
		table.insert(
			embers,
			Widgets.text(scope, {
				Name = "Ember" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(ember[1], ember[2]),
				Size = UDim2.fromOffset(22, 22),
				Text = "✦",
				TextColor3 = rgb(255, 170, 60),
				TextSize = scope:Computed(function(use)
					return 10 + 12 * use(flicker)
				end),
				ZIndex = 3,
				Stroke = 1.5,
				StrokeColor = rgb(110, 24, 8),
			})
		)
	end

	return scope:New("TextButton")({
		Name = key,
		LayoutOrder = order,
		Size = BIG_TILE,
		AutoButtonColor = false,
		BackgroundColor3 = Theme.WHITE,
		Text = "",
		[OnEvent("Activated")] = function()
			local now = Fusion.peek(GolemEggCard.selected)
			GolemEggCard.selected:set(if now == key then nil else key)
		end,
		[Children] = {
			scope:New("UIScale")({
				Scale = scope:Computed(function(use)
					return if use(picked) then 1.06 else 1
				end),
			}),
			Widgets.corner(scope, 10),
			Widgets.gradient(scope, rgb(255, 150, 64), rgb(110, 22, 12)),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.WHITE,
				Thickness = 5,
				[Children] = {
					scope:New("UIGradient")({
						Color = FIRE,
						Rotation = scope:Computed(function(use)
							return (use(GolemEggCard.clock) * 90) % 360
						end),
					}),
				},
			}),
			TrailCards.grid(scope, Vector2.new(140, 170), 0.88, 0.8, 14),
			PetPictures.view(scope, {
				Name = "Picture",
				Position = UDim2.fromOffset(4, 6),
				Size = UDim2.new(1, -8, 1, -34),
				Kind = scope:Computed(function(use)
					return use(shown).pet
				end),
				Variant = mutation,
				Spin = 0.9,
				Zoom = 1.04,
				-- Every titan it shows in turn is drawn once and kept, not drawn again every 2.5 seconds.
				Keep = #GolemEgg.pets,
			}),
			-- "★ MOLTEN ★" over it, the fire running through the letters.
			scope:New("Frame")({
				Name = "Banner",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 0, -4),
				Size = UDim2.new(1, 24, 0, 26),
				BackgroundTransparency = 1,
				[Children] = {
					scope:New("TextLabel")({
						Name = "Label",
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						Font = StudPanel.FONT,
						Text = `★ {string.upper(mutation)} ★`,
						TextColor3 = Theme.WHITE,
						TextSize = 22,
						[Children] = {
							scope:New("UIGradient")({
								Color = FIRE,
								Offset = scope:Computed(function(use)
									return Vector2.new(math.sin(use(GolemEggCard.clock) * 1.5) * 0.5, 0)
								end),
							}),
							scope:New("UIStroke")({ Color = rgb(70, 16, 6), Thickness = 3 }),
						},
					}),
				},
			}),
			-- The titan it shows now, on a dark band.
			block(scope, {
				Name = "NameBand",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 28),
				Color = Color3.new(0, 0, 0),
				Transparency = 0.45,
				Children = {
					Widgets.corner(scope, 10),
					CardBits.label(scope, {
						Name = "GolemName",
						Position = UDim2.fromOffset(4, 0),
						Size = UDim2.new(1, -8, 1, 0),
						Text = scope:Computed(function(use)
							return CardBits.petName(use(shown).pet)
						end),
						TextColor3 = MOLTEN_TEXT,
						TextScaled = true,
						MaxTextSize = 18,
						Stroke = 2,
					}),
				},
			}),
			scope:New("Frame")({
				Name = "Chance",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -4, 0, 4),
				Size = UDim2.fromOffset(50, 24),
				BackgroundColor3 = rgb(255, 150, 56),
				[Children] = {
					Widgets.corner(scope, 6),
					scope:New("UIStroke")({
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = EDGE,
						Thickness = 2,
					}),
					CardBits.label(scope, {
						Name = "Label",
						Font = StudPanel.BLACK_FONT,
						Text = GolemEgg.percent(GolemEgg.mutationChance(mutation)),
						TextColor3 = rgb(90, 24, 0),
						TextSize = 16,
						Stroke = 0,
					}),
				},
			}),
			embers,
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The buttons

local function buyGroup(scope, bundle)
	scope = Fusion.innerScope(scope)
	local big = bundle.was ~= nil
	local save = if bundle.was then math.floor((1 - bundle.robux / bundle.was) * 100 + 0.5) else 0
	return scope:New("Frame")({
		Name = bundle.id,
		LayoutOrder = bundle.order,
		Size = UDim2.fromOffset(152, 66),
		-- The big bundle's sticker pokes over its neighbour, so it is drawn above the others.
		ZIndex = if big then 3 else 1,
		BackgroundTransparency = 1,
		[Children] = {
			StudPanel.button(scope, {
				Name = "Gift",
				Size = UDim2.fromOffset(40, 64),
				Colors = GIFT,
				Content = Widgets.text(scope, { Name = "Icon", Text = "🎁", TextSize = 24 }),
				OnActivated = function()
					UiState.showToast("Gifting is coming soon!", Color3.fromRGB(255, 200, 90))
				end,
			}),
			StudPanel.button(scope, {
				Name = "Buy",
				Position = UDim2.fromOffset(44, 0),
				Size = UDim2.fromOffset(108, 64),
				Colors = if big then BIG_BUY else StudPanel.GREEN,
				OnActivated = function()
					buy(bundle.id)
				end,
				Content = {
					CardBits.label(scope, {
						Name = "Count",
						Position = UDim2.fromOffset(0, 6),
						Size = UDim2.new(1, 0, 0, 18),
						Font = StudPanel.BLACK_FONT,
						Text = if bundle.count == 1 then "1 EGG" else `{bundle.count} EGGS`,
						TextSize = 15,
						Stroke = 2,
					}),
					CardBits.label(scope, {
						Name = "Label",
						Position = UDim2.fromOffset(0, 24),
						Size = UDim2.new(1, 0, 0, 34),
						Font = StudPanel.FONT,
						Text = priceText(scope, bundle),
						TextScaled = true,
						MaxTextSize = 28,
						Stroke = 2.5,
					}),
				},
			}),
			if big
				then CardBits.label(scope, {
					Name = "Was",
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.fromOffset(66, -2),
					Size = UDim2.fromOffset(84, 20),
					Font = StudPanel.BLACK_FONT,
					Text = `<s>{Theme.ROBUX}{withCommas(bundle.was :: number)}</s>`,
					TextColor3 = STRIKE,
					TextSize = 17,
					Stroke = 2,
				})
				else nil,
			if big
				then Widgets.tag(scope, {
					Name = "Save",
					Text = `SAVE {save}%`,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(1, 6, 0, -8),
					Size = UDim2.fromOffset(80, 24),
					Rotation = 10,
					Color = Theme.YOLK,
					Deep = Theme.YOLK_DEEP,
					TextSize = 15,
					ZIndex = 4,
				})
				else nil,
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The card

-- How wide the row of tiles may be: the six it was laid out for (29 Nov 2026), five tiles and the Divine one, 8 apart.
local ROW_FITS = 5 * 94 + 132 + 5 * 8

-- How much smaller the row of tiles is drawn so it fits the card: the six titans' and the Molten tile (since 3 Dec
-- 2026) each keep their look, a little smaller.
function GolemEggCard.rowScale(): number
	-- The Molten tile.
	local width = BIG_TILE.X.Offset
	for _, entry in GolemEgg.pets do
		width += (if entry.rarity == "Divine" then BIG_TILE else SMALL_TILE).X.Offset + 8
	end
	return math.min(1, ROW_FITS / width)
end

function GolemEggCard.card(scope, layoutOrder: number)
	scope = Fusion.innerScope(scope)
	local tiles = {}
	for order, entry in GolemEgg.pets do
		table.insert(tiles, golemTile(scope, entry, order))
	end
	table.insert(tiles, mutationTile(scope, #GolemEgg.pets + 1))
	local buttons = {}
	for _, bundle in GolemEgg.bundles do
		table.insert(buttons, buyGroup(scope, bundle))
	end
	local newPulse = pulse(scope, 0.9)

	local frame = scope:New("Frame")({
		Name = "GolemEgg",
		LayoutOrder = layoutOrder,
		Size = UDim2.new(1, -8, 0, CARD_HEIGHT),
		-- Keeps the turning rays inside the card.
		ClipsDescendants = true,
		-- Gone once its time is up (the clock reads 0 until the first tick, so it shows from the start).
		Visible = scope:Computed(function(use)
			return use(UiState.clock) == 0 or GolemEgg.onSale(use(UiState.clock))
		end),
		BackgroundColor3 = Theme.WHITE,
		[Children] = {
			Widgets.corner(scope, 12),
			scope:New("UIGradient")({ Color = SKY, Rotation = 90 }),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.WHITE,
				Thickness = 4,
				[Children] = { scope:New("UIGradient")({ Color = GOLD, Rotation = 30 }) },
			}),
			scenery(scope),
			-- The dark stone strip the golems and buttons stand on.
			block(scope, {
				Name = "Ground",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, CARD_HEIGHT - 290),
				Color = rgb(12, 8, 26),
				Transparency = 0.28,
				Children = {
					Widgets.corner(scope, 12),
					block(scope, {
						Name = "Edge",
						Size = UDim2.new(1, 0, 0, 3),
						Color = rgb(255, 196, 90),
						Transparency = 0.45,
					}),
				},
			}),
			pedestal(scope),
			header(scope),
			timer(scope),
			Widgets.tag(scope, {
				Name = "New",
				Text = "NEW!",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(56, 24),
				Size = UDim2.fromOffset(92, 36),
				Rotation = -8,
				Color = Theme.CORAL,
				Deep = Theme.CORAL_DEEP,
				TextSize = 24,
				ZIndex = 5,
			}),
			-- Drawn smaller round its bottom middle when there are more tiles than fit (rowScale).
			scope:New("Frame")({
				Name = "Golems",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 0, 262 + 168),
				Size = UDim2.new(1, -16, 0, 168),
				BackgroundTransparency = 1,
				[Children] = {
					scope:New("UIScale")({ Scale = GolemEggCard.rowScale() }),
					Widgets.list(scope, {
						FillDirection = Enum.FillDirection.Horizontal,
						Padding = 8,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Bottom,
					}),
					tiles,
				},
			}),
			scope:New("Frame")({
				Name = "Buy",
				Position = UDim2.fromOffset(4, 466),
				Size = UDim2.new(1, -8, 0, 66),
				BackgroundTransparency = 1,
				[Children] = {
					Widgets.list(scope, {
						FillDirection = Enum.FillDirection.Horizontal,
						Padding = 6,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
					}),
					buttons,
				},
			}),
			CardBits.label(scope, {
				Name = "Footnote",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -4),
				Size = UDim2.new(1, -20, 0, 16),
				Font = Theme.SMALL_FONT,
				Text = `Tap a {GolemEgg.PET_WORD} to see it up close • Every {GolemEgg.PET_WORD} can hatch Gold 8%, Diamond 4%, `
					.. "Rainbow 1% or Molten 1%",
				TextColor3 = rgb(214, 204, 236),
				TextScaled = true,
				MaxTextSize = 13,
				Stroke = 1.5,
			}),
			-- The "NEW!" sticker throbs gently.
			scope:New("Frame")({
				Name = "NewGlow",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(56, 24),
				Size = scope:Computed(function(use)
					local grow = 10 * use(newPulse)
					return UDim2.fromOffset(100 + grow, 44 + grow)
				end),
				Rotation = -8,
				BackgroundColor3 = rgb(255, 120, 120),
				BackgroundTransparency = scope:Computed(function(use)
					return 0.55 + 0.4 * use(newPulse)
				end),
				ZIndex = 4,
				[Children] = { Widgets.corner(scope, 10) },
			}),
		},
	})
	cardFrame = frame
	return frame
end

----------------------------------------------------------------------------------------------------------------
-- The show when bought eggs open

local SHAKE_TIME = 1.5
local FLASH_TIME = 0.45

-- The golems grouped by kind and mutation, rarest first: { kind, variant, rarity, chance, count, order }.
local function grouped(golems: { any }): { any }
	local byKey, list = {}, {}
	for _, golem in golems do
		if typeof(golem) == "table" and typeof(golem.kind) == "string" then
			local variant = if typeof(golem.variant) == "string" then golem.variant else "Normal"
			local key = `{golem.kind}/{variant}`
			local group = byKey[key]
			if group == nil then
				local entry = GolemEgg.entryOf(golem.kind)
				group = {
					key = key,
					kind = golem.kind,
					variant = variant,
					rarity = if entry then entry.rarity else golem.rarity,
					chance = if entry then entry.chance else 1,
					count = 0,
				}
				byKey[key] = group
				table.insert(list, group)
			end
			group.count += 1
		end
	end
	table.sort(list, function(a, b)
		if a.chance ~= b.chance then
			return a.chance < b.chance
		end
		if (a.variant == "Normal") ~= (b.variant == "Normal") then
			return b.variant == "Normal"
		end
		return a.key < b.key
	end)
	for order, group in list do
		group.order = order
	end
	return list
end

function GolemEggCard.opening(scope)
	scope = Fusion.innerScope(scope)
	local groups = scope:Computed(function(use)
		return grouped(use(GolemEggCard.opened) or {})
	end)
	local best = scope:Computed(function(use)
		return use(groups)[1]
	end)
	local total = scope:Computed(function(use)
		local golems = use(GolemEggCard.opened)
		return if golems then #golems else 0
	end)
	local elapsed = scope:Computed(function(use)
		return use(GolemEggCard.clock) - GolemEggCard.openedAt
	end)
	local shaking = scope:Computed(function(use)
		return use(elapsed) < SHAKE_TIME
	end)
	local revealed = scope:Computed(function(use)
		return not use(shaking)
	end)
	local close = function()
		GolemEggCard.opened:set(nil)
	end

	return scope:New("Frame")({
		Name = "GolemEggsOpened",
		Size = UDim2.fromScale(1, 1),
		Visible = scope:Computed(function(use)
			return use(GolemEggCard.opened) ~= nil
		end),
		BackgroundColor3 = rgb(6, 4, 18),
		BackgroundTransparency = 0.08,
		ZIndex = 40,
		[Children] = {
			-- Light bursting out behind the egg, then the golem.
			scope:New("Frame")({
				Name = "Burst",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.38),
				Size = UDim2.fromOffset(10, 10),
				BackgroundTransparency = 1,
				ZIndex = 40,
				[Children] = { rays(scope, 16, 700, 20) },
			}),
			-- The egg, shaking harder and harder.
			PetPictures.view(scope, {
				Name = "Egg",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.42),
				Size = UDim2.fromOffset(300, 300),
				Visible = shaking,
				Kind = GolemEgg.EGG,
				Egg = true,
				ZIndex = 41,
				Rotation = scope:Computed(function(use)
					local t = use(elapsed)
					return math.sin(t * 38) * math.min(t / SHAKE_TIME, 1) * 14
				end),
			}),
			CardBits.label(scope, {
				Name = "Opening",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.7),
				Size = UDim2.fromOffset(500, 50),
				Visible = shaking,
				Font = StudPanel.FONT,
				Text = scope:Computed(function(use)
					local count = use(total)
					return if count == 1
						then `Opening your {GolemEgg.NAME}...`
						else `Opening {count} {GolemEgg.NAME}s...`
				end),
				TextColor3 = rgb(255, 226, 120),
				TextSize = 36,
				ZIndex = 41,
				Stroke = 3.5,
			}),
			-- What came out.
			scope:New("Frame")({
				Name = "Card",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(660, 560),
				Visible = revealed,
				BackgroundTransparency = 1,
				ZIndex = 41,
				[Children] = {
					scope:New("UIScale")({
						Scale = scope:Computed(function(use)
							local t = math.clamp((use(elapsed) - SHAKE_TIME) / 0.35, 0, 1)
							return 0.6 + 0.4 * (1 - (1 - t) ^ 3)
						end),
					}),
					CardBits.label(scope, {
						Name = "Heading",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.fromScale(0.5, 0),
						Size = UDim2.new(1, 0, 0, 50),
						Font = StudPanel.FONT,
						Text = scope:Computed(function(use)
							local count = use(total)
							return if count == 1
								then "YOU HATCHED"
								else `{count} {string.upper(GolemEgg.NAME)}S OPENED!`
						end),
						TextColor3 = rgb(255, 226, 120),
						TextSize = 42,
						ZIndex = 42,
						Stroke = 4,
					}),
					PetPictures.view(scope, {
						Name = "Best",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.new(0.5, 0, 0, 50),
						Size = UDim2.fromOffset(280, 230),
						ZIndex = 42,
						Kind = scope:Computed(function(use)
							local group = use(best)
							return if group then group.kind else nil
						end),
						Variant = scope:Computed(function(use)
							local group = use(best)
							return if group then group.variant else nil
						end),
						Spin = 0.8,
						Bob = 0.03,
					}),
					CardBits.label(scope, {
						Name = "BestName",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.new(0.5, 0, 0, 282),
						Size = UDim2.new(1, 0, 0, 40),
						Font = StudPanel.FONT,
						Text = scope:Computed(function(use)
							local group = use(best)
							if group == nil then
								return ""
							end
							local name = CardBits.petName(group.kind)
							return if group.variant == "Normal" then name else `{group.variant} {name}`
						end),
						TextColor3 = scope:Computed(function(use)
							local group = use(best)
							return if group then CardBits.nameColor(group.variant) else Theme.WHITE
						end),
						TextSize = 38,
						ZIndex = 42,
						Stroke = 4,
					}),
					scope:New("TextLabel")({
						Name = "BestRarity",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.new(0.5, 0, 0, 322),
						Size = UDim2.new(1, 0, 0, 34),
						BackgroundTransparency = 1,
						Font = StudPanel.FONT,
						Text = scope:Computed(function(use)
							local group = use(best)
							return if group then `{string.upper(group.rarity)}!` else ""
						end),
						TextColor3 = scope:Computed(function(use)
							local group = use(best)
							if group == nil or group.rarity == "Divine" then
								return Theme.WHITE
							end
							return CardBits.rarityColor(group.rarity)
						end),
						TextSize = 32,
						ZIndex = 42,
						[Children] = {
							scope:New("UIGradient")({
								Enabled = scope:Computed(function(use)
									local group = use(best)
									return group ~= nil and group.rarity == "Divine"
								end),
								Color = DIVINE,
								Offset = scope:Computed(function(use)
									return Vector2.new(math.sin(use(GolemEggCard.clock) * 2) * 0.5, 0)
								end),
							}),
							scope:New("UIStroke")({ Color = EDGE, Thickness = 3.5 }),
						},
					}),
					-- Everything that came out, when there was more than one egg.
					scope:New("ScrollingFrame")({
						Name = "Golems",
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.new(0.5, 0, 0, 362),
						Size = UDim2.new(1, 0, 0, 118),
						Visible = scope:Computed(function(use)
							return #use(groups) > 1 or use(total) > 1
						end),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						AutomaticCanvasSize = Enum.AutomaticSize.X,
						CanvasSize = UDim2.new(),
						ScrollingDirection = Enum.ScrollingDirection.X,
						ScrollBarThickness = 6,
						ZIndex = 42,
						[Children] = {
							Widgets.list(scope, {
								FillDirection = Enum.FillDirection.Horizontal,
								Padding = 8,
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
							}),
							scope:ForValues(groups, function(_use, tileScope, group)
								local face = CardBits.rarityFace(group.rarity)
								return tileScope:New("Frame")({
									Name = "Golem_" .. group.key,
									LayoutOrder = group.order,
									Size = UDim2.fromOffset(92, 110),
									BackgroundColor3 = Theme.WHITE,
									ZIndex = 42,
									[Children] = {
										Widgets.corner(tileScope, 10),
										Widgets.gradient(
											tileScope,
											face:Lerp(Theme.WHITE, 0.4),
											face:Lerp(Color3.new(0, 0, 0), 0.3)
										),
										Widgets.border(tileScope, 3, EDGE),
										PetPictures.view(tileScope, {
											Name = "Picture",
											Position = UDim2.fromOffset(4, 4),
											Size = UDim2.new(1, -8, 1, -30),
											ZIndex = 42,
											Kind = group.kind,
											Variant = group.variant,
										}),
										CardBits.label(tileScope, {
											Name = "PetName",
											AnchorPoint = Vector2.new(0.5, 1),
											Position = UDim2.new(0.5, 0, 1, -4),
											Size = UDim2.new(1, -6, 0, 20),
											Text = CardBits.petName(group.kind),
											TextColor3 = CardBits.nameColor(group.variant),
											TextScaled = true,
											MaxTextSize = 14,
											ZIndex = 42,
											Stroke = 2,
										}),
										CardBits.label(tileScope, {
											Name = "Count",
											AnchorPoint = Vector2.new(1, 0),
											Position = UDim2.new(1, -4, 0, 2),
											Size = UDim2.fromOffset(44, 22),
											Visible = group.count > 1,
											Font = StudPanel.BLACK_FONT,
											Text = `x{group.count}`,
											TextSize = 20,
											TextXAlignment = Enum.TextXAlignment.Right,
											ZIndex = 43,
											Stroke = 2.5,
										}),
									},
								})
							end),
						},
					}),
					StudPanel.button(scope, {
						Name = "Awesome",
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.fromScale(0.5, 1),
						Size = UDim2.fromOffset(260, 66),
						Text = "AWESOME!",
						TextSize = 36,
						ZIndex = 42,
						Stroke = 3,
						OnActivated = close,
					}),
				},
			}),
			-- The flash as it opens.
			scope:New("Frame")({
				Name = "Flash",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Theme.WHITE,
				BackgroundTransparency = scope:Computed(function(use)
					local t = use(elapsed) - SHAKE_TIME
					if t < 0 or t > FLASH_TIME then
						return 1
					end
					return t / FLASH_TIME
				end),
				ZIndex = 45,
			}),
		},
	})
end

-- Starts the show for golems the server says just opened.
function GolemEggCard.show(golems: { any })
	GolemEggCard.openedAt = os.clock()
	GolemEggCard.clock:set(os.clock())
	GolemEggCard.opened:set(golems)
end

-- Whether anything on the card or the show is moving now (ShopController moves the clock only then): the show is up,
-- or the shop is open with the card in view. Scrolled away to another section, the card stands still (4 Dec 2026:
-- its animations, run every frame the shop was open, were most of the shop's lag).
function GolemEggCard.isLive(): boolean
	if Fusion.peek(GolemEggCard.opened) ~= nil then
		return true
	end
	if Fusion.peek(UiState.openPanel) ~= "Shop" then
		return false
	end
	local frame = cardFrame
	if frame == nil or frame.Parent == nil then
		return true
	end
	-- Without a layout engine (the tests) nothing has a size; the card counts as in view there.
	local ok, visible = pcall(function()
		return frame.AbsoluteSize.X == 0 or PetPictures.onScreen(frame)
	end)
	return not ok or visible
end

return GolemEggCard
