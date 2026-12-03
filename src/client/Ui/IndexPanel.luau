-- The Index: the collection book of every pet, opened from the Index tab on the left (decided 29 Nov 2026, built after
-- the owner's "Dino Index" reference). A sky blue title bar with "Pet Index", a grey "CLAIM ALL" button and the square
-- red "X"; under it, on a dark body of raised squares:
--     left     a page for each zone (and the Golem Egg), one under another (recomposed 30 Nov 2026 after the owner's
--              references): a tall picture card with the zone's name over a painted picture looking down a path into
--              the zone (Config/Index.PAINTINGS; decided 1 Dec 2026 over 3D views, which are shelved in
--              Ui/ZonePictures; the Golem Egg's, its sanctum) and, in a dark green box at its foot, what
--              completing the page pays ("COMPLETE: $8.5K +120"); beside it its pets' square cards, four to a row,
--              each in its rarity's colour criss-crossed with thin lines, with the pet's name and 3D picture (a dark
--              silhouette and "???" until found, a red "!" while its reward waits to be claimed); and under them a
--              green bar of how many are found ("8/8") with a bundle of cash at its end
--     right    the picked pet: its picture, name, rarity, what a typical one earns a second, and how many of its
--              mutations have been found ("MUTATIONS 1/4"); under it "Rewards:" (dollars and Max Stamina) and a button
--              to claim them ("CLAIM!", "CLAIMED!", or "NOT FOUND")
--     bottom   a book and a blue bar: "Unlocked: 65/71"
-- The pages, rewards and counts come from Shared/Collection, the same rules the server pays by. The server's state
-- (what the player has found and claimed) is kept here, in IndexPanel.state, by IndexController.

local Load = require(script.Parent.Parent.Load)
local Collection = Load.shared("Collection")
local Index = Load.shared("Config", "Index")
local NumberFormat = Load.shared("NumberFormat")
local Zones = Load.shared("Config", "Zones")
local Rarities = Load.shared("Config", "Rarities")
local Saddles = Load.shared("Config", "Saddles")

local CardBits = require(script.Parent.CardBits)
local PetPictures = require(script.Parent.PetPictures)
local StudPanel = require(script.Parent.StudPanel)
local Theme = require(script.Parent.Theme)
local TrailCards = require(script.Parent.TrailCards)
local UiState = require(script.Parent.UiState)
local Widgets = require(script.Parent.Widgets)
local ZonePictures = require(script.Parent.ZonePictures)

local Fusion = UiState.Fusion
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local WIDTH = 1000
local HEIGHT = 610
-- The picked pet's column on the right, a zone card's width, a pet card's height (four to a row, as wide as they are
-- tall at the panel's full width), the gap between cards, and the found bar under each page's pets.
local DETAIL_WIDTH = 286
local ZONE_WIDTH = 150
local COLUMNS = 4
local CARD_HEIGHT = 112
local GAP = 10
local PAGE_BAR = 44
local DARK_TEXT = Color3.fromRGB(28, 30, 40)
local GREEN_TEXT = Color3.fromRGB(96, 236, 60)
local BAR_BLUE = { Color3.fromRGB(120, 206, 255), Color3.fromRGB(40, 140, 236) }
local BAR_TRACK = Color3.fromRGB(38, 40, 46)
-- The zone card's "COMPLETE:" box, dark green with a black edge and a faint lighter rim inside it.
local BOX_GREEN = Color3.fromRGB(28, 48, 32)
local BOX_RIM = Color3.fromRGB(62, 98, 62)
local COMPLETE_HEIGHT = 94
local COMPLETE_MARGIN = 7
-- The zone saddle's picture beside the button in that box (pixels across, square).
local SADDLE_PICTURE = 34

local IndexPanel = {}

-- What the server says: { discovered = { ["Fox/Gold"] = true }, claimed = { ["pet:Fox"] = true },
-- saddles = { Forest = true }, saddle = "Forest" } (the zone saddles owned and the one ridden with, "" for none).
IndexPanel.state = UiState.scope:Value({ discovered = {}, claimed = {}, saddles = {}, saddle = "" })
-- How many rewards are waiting to be claimed (the Index tab's badge).
IndexPanel.claimableCount = UiState.scope:Computed(function(use)
	local state = use(IndexPanel.state)
	return #Collection.claimable(state.discovered, state.claimed)
end)
-- The pet picked on the right (its design name).
IndexPanel.selected = UiState.scope:Value(Collection.Pages[1].entries[1].kind)

-- Sets the server's state: lists of discovered keys and claimed keys.
function IndexPanel.setState(state: any)
	if typeof(state) ~= "table" then
		return
	end
	local discovered, claimed = {}, {}
	for _, key in (if typeof(state.discovered) == "table" then state.discovered else {}) :: { any } do
		if typeof(key) == "string" then
			discovered[key] = true
		end
	end
	for _, key in (if typeof(state.claimed) == "table" then state.claimed else {}) :: { any } do
		if typeof(key) == "string" then
			claimed[key] = true
		end
	end
	local saddles = {}
	for _, id in (if typeof(state.saddles) == "table" then state.saddles else {}) :: { any } do
		if typeof(id) == "string" then
			saddles[id] = true
		end
	end
	local saddle = if typeof(state.saddle) == "string" then state.saddle else ""
	IndexPanel.state:set({ discovered = discovered, claimed = claimed, saddles = saddles, saddle = saddle })
end

local function claim(key: string)
	UiState.actions.claimIndex(key)
end

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

-- "$8.5K" and "+120" side by side on one line, each with its icon.
local function rewardLine(scope, reward, props)
	return scope:New("Frame")({
		Name = props.Name or "Reward",
		Position = props.Position,
		Size = props.Size,
		BackgroundTransparency = 1,
		[Children] = {
			Widgets.text(scope, {
				Name = "CashIcon",
				Size = UDim2.new(0, 18, 1, 0),
				Text = "💵",
				TextSize = 14,
			}),
			CardBits.label(scope, {
				Name = "Dollars",
				Position = UDim2.fromOffset(19, 0),
				Size = UDim2.new(0.56, -19, 1, 0),
				Text = CardBits.money(reward.dollars),
				TextColor3 = GREEN_TEXT,
				TextScaled = true,
				MaxTextSize = 16,
				TextXAlignment = Enum.TextXAlignment.Left,
				Stroke = 2,
			}),
			Widgets.text(scope, {
				Name = "BoltIcon",
				Position = UDim2.fromScale(0.58, 0),
				Size = UDim2.new(0, 16, 1, 0),
				Text = "⚡",
				TextSize = 14,
			}),
			CardBits.label(scope, {
				Name = "Stamina",
				Position = UDim2.new(0.58, 16, 0, 0),
				Size = UDim2.new(0.42, -16, 1, 0),
				Text = `+{NumberFormat.abbreviate(reward.stamina)}`,
				TextScaled = true,
				MaxTextSize = 16,
				TextXAlignment = Enum.TextXAlignment.Left,
				Stroke = 2,
			}),
		},
	})
end

-- How far down a zone card its sky reaches the horizon's colour (the view covers the rest).
local HORIZON = 0.45

-- A page's picture card: the zone's name over a painted picture looking down a path into the zone (decided 29 Nov 2026,
-- in place of its egg; recomposed 30 Nov 2026 after the owner's references; painted, not 3D, decided 1 Dec 2026),
-- darkening towards its foot, where a dark green box says what completing it pays (or has a button to claim that).
-- With Config/Index.PICTURES set to "Views", or for a page with no painting, it shows the shelved 3D view instead
-- (Ui/ZonePictures, under the zone's sky).
local function zoneCard(scope, page, height: number)
	local zone = if page.zone then Zones.List[page.zone] else nil
	-- Until the scenes arrive from the server, the zone's own colours.
	local top = if zone then rgb(zone.ground) else Color3.fromRGB(150, 150, 160)
	local bottom = if zone then rgb(zone.accent) else Color3.fromRGB(70, 74, 92)
	local sky = scope:Computed(function(use)
		use(ZonePictures.ready)
		local skyTop, skyBottom = ZonePictures.skyOf(page.id)
		local horizon = skyBottom or bottom
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, skyTop or top),
			ColorSequenceKeypoint.new(HORIZON, horizon),
			ColorSequenceKeypoint.new(1, horizon),
		})
	end)
	-- Its painted picture, when it has one and paintings are shown; otherwise its 3D view.
	local painting = Index.PAINTINGS[page.id]
	local picture = if painting ~= nil and Index.PICTURES == "Painted"
		then scope:New("ImageLabel")({
			Name = "Painting",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = painting,
			ScaleType = Enum.ScaleType.Crop,
			ZIndex = 1,
			[Children] = { Widgets.corner(scope, 6) },
		})
		else ZonePictures.view(scope, {
			Name = "Scene",
			ZIndex = 1,
			Scene = page.id,
			Card = Vector2.new(ZONE_WIDTH, height),
			Bottom = COMPLETE_HEIGHT + COMPLETE_MARGIN,
		})
	local reward = Collection.pageReward(page)
	local key = Collection.pageKey(page.id)
	local saddle = if reward.saddle then Saddles.ById[reward.saddle] else nil
	-- Claimed, a zone page's button picks its saddle to ride with (decided 2 Dec 2026): "Equip" while another (or
	-- none) is on, "Equipped" while it is on.
	local status = scope:Computed(function(use)
		local state = use(IndexPanel.state)
		if state.claimed[key] then
			if saddle and state.saddles[saddle.id] then
				return if state.saddle == saddle.id then "Equipped" else "Equip"
			end
			return "Claimed"
		end
		return if Collection.isComplete(state.discovered, page) then "Ready" else "Locked"
	end)
	return scope:New("Frame")({
		Name = "ZoneCard",
		Size = UDim2.fromOffset(ZONE_WIDTH, height),
		BackgroundColor3 = Theme.WHITE,
		[Children] = {
			Widgets.corner(scope, 6),
			scope:New("UIGradient")({ Color = sky, Rotation = 90 }),
			Widgets.border(scope, 3, StudPanel.EDGE),
			picture,
			-- The picture darkening towards the card's foot, behind the box.
			scope:New("Frame")({
				Name = "Shade",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.fromScale(1, 0.6),
				BackgroundColor3 = Color3.new(0, 0, 0),
				ZIndex = 2,
				[Children] = {
					Widgets.corner(scope, 6),
					scope:New("UIGradient")({
						Rotation = 90,
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.5, 0.75),
							NumberSequenceKeypoint.new(1, 0.3),
						}),
					}),
				},
			}),
			CardBits.label(scope, {
				Name = "ZoneName",
				Position = UDim2.fromOffset(6, 8),
				Size = UDim2.new(1, -12, 0, 46),
				Text = page.name,
				TextScaled = true,
				TextWrapped = true,
				MaxTextSize = 30,
				Stroke = 3,
				ZIndex = 3,
			}),
			-- A zone page also gives its zone's saddle (Config/Saddles), named just over the box with its rarity (in
			-- that rarity's colour) and the Max Stamina boost it gives.
			if saddle
				then CardBits.label(scope, {
					Name = "Saddle",
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -(COMPLETE_MARGIN + COMPLETE_HEIGHT + 3)),
					Size = UDim2.new(1, -12, 0, 34),
					Text = `+ {saddle.name}\n{string.upper(saddle.rarity)} {Saddles.percent(saddle)} ⚡`,
					TextColor3 = rgb(Rarities.Info[saddle.rarity].color),
					TextScaled = true,
					TextWrapped = true,
					MaxTextSize = 15,
					Stroke = 2,
					ZIndex = 3,
				})
				else {},
			-- "COMPLETE:" and its reward, in a dark green box edged in black.
			scope:New("Frame")({
				Name = "Complete",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -COMPLETE_MARGIN),
				Size = UDim2.new(1, -14, 0, COMPLETE_HEIGHT),
				BackgroundColor3 = BOX_GREEN,
				ZIndex = 3,
				[Children] = {
					Widgets.corner(scope, 6),
					Widgets.border(scope, 3, StudPanel.EDGE),
					scope:New("Frame")({
						Name = "Rim",
						Position = UDim2.fromOffset(2, 2),
						Size = UDim2.new(1, -4, 1, -4),
						BackgroundTransparency = 1,
						[Children] = {
							Widgets.corner(scope, 5),
							Widgets.border(scope, 1.5, BOX_RIM),
						},
					}),
					CardBits.label(scope, {
						Name = "Heading",
						Position = UDim2.fromOffset(0, 6),
						Size = UDim2.new(1, 0, 0, 22),
						Font = StudPanel.BLACK_FONT,
						Text = "COMPLETE:",
						TextSize = 16,
						Stroke = 2,
					}),
					rewardLine(scope, reward, {
						Position = UDim2.fromOffset(12, 28),
						Size = UDim2.new(1, -20, 0, 20),
					}),
					-- A small 3D picture of the zone's saddle beside its button (decided 2 Dec 2026).
					if saddle
						then scope:New("Frame")({
							Name = "SaddlePicture",
							AnchorPoint = Vector2.new(0, 1),
							Position = UDim2.new(0, 6, 1, -5),
							Size = UDim2.fromOffset(SADDLE_PICTURE, SADDLE_PICTURE),
							BackgroundColor3 = Color3.fromRGB(24, 40, 30),
							[Children] = {
								Widgets.corner(scope, 5),
								Widgets.border(scope, 2, StudPanel.EDGE),
								PetPictures.view(scope, {
									Name = "Picture",
									Size = UDim2.fromScale(1, 1),
									Kind = saddle.id,
									Saddle = true,
								}),
							},
						})
						else {},
					StudPanel.button(scope, {
						Name = "Claim",
						AnchorPoint = Vector2.new(1, 1),
						Position = UDim2.new(1, -7, 1, -7),
						Size = if saddle then UDim2.new(1, -(SADDLE_PICTURE + 18), 0, 32) else UDim2.new(1, -14, 0, 32),
						Colors = scope:Computed(function(use)
							local now = use(status)
							return if now == "Ready" or now == "Equip"
								then StudPanel.GREEN
								elseif now == "Equipped" then StudPanel.GOLD
								else StudPanel.GREY
						end),
						Text = scope:Computed(function(use)
							local now = use(status)
							return if now == "Ready"
								then "CLAIM!"
								elseif now == "Equip" then "EQUIP!"
								elseif now == "Equipped" then "EQUIPPED!"
								elseif now == "Claimed" then "CLAIMED!"
								else "FIND ALL"
						end),
						TextColor3 = Theme.WHITE,
						Stroke = 2.5,
						TextSize = if saddle then 14 else 18,
						OnActivated = function()
							local now = Fusion.peek(status)
							if now == "Ready" then
								claim(key)
							elseif saddle and now == "Equip" then
								UiState.actions.equipSaddle(saddle.id)
							elseif now == "Equipped" then
								-- Tapping the one on takes it off.
								UiState.actions.equipSaddle("")
							end
						end,
					}),
				},
			}),
		},
	})
end

-- Thin dark lines criss-crossing a card corner to corner, like the cards in the owner's references.
local function lattice(scope)
	local lines = {}
	for _, rotation in { 45, -45 } do
		for _, offset in { -0.5, 0, 0.5 } do
			table.insert(
				lines,
				scope:New("Frame")({
					Name = "Line",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5 + offset / 2, 0.5 + (if rotation > 0 then -offset else offset) / 2),
					Size = UDim2.new(1.5, 0, 0, 2),
					Rotation = rotation,
					BackgroundColor3 = Color3.new(0, 0, 0),
					BackgroundTransparency = 0.86,
					BorderSizePixel = 0,
				})
			)
		end
	end
	return scope:New("Frame")({
		Name = "Pattern",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		[Children] = lines,
	})
end

-- A pet's square card: in its rarity's colour, criss-crossed with thin lines, its name over its picture (a silhouette
-- and "???" until found).
local function petCard(scope, entry, order: number)
	local key = Collection.petKey(entry.kind)
	local found = scope:Computed(function(use)
		return Collection.isFound(use(IndexPanel.state).discovered, entry.kind)
	end)
	local waiting = scope:Computed(function(use)
		return use(found) and not use(IndexPanel.state).claimed[key]
	end)
	local picked = scope:Computed(function(use)
		return use(IndexPanel.selected) == entry.kind
	end)
	local face = CardBits.rarityFace(entry.rarity)
	return scope:New("TextButton")({
		Name = "Pet_" .. entry.kind,
		LayoutOrder = order,
		AutoButtonColor = false,
		BackgroundColor3 = Theme.WHITE,
		Text = "",
		[OnEvent("Activated")] = function()
			IndexPanel.selected:set(entry.kind)
		end,
		[Children] = {
			Widgets.corner(scope, 4),
			Widgets.gradient(scope, face:Lerp(Theme.WHITE, 0.3), face:Lerp(Color3.new(0, 0, 0), 0.08)),
			scope:New("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = scope:Computed(function(use)
					return if use(picked) then Theme.WHITE else StudPanel.EDGE
				end),
				Thickness = scope:Computed(function(use)
					return if use(picked) then 4 else 3
				end),
			}),
			lattice(scope),
			CardBits.label(scope, {
				Name = "PetName",
				Position = UDim2.fromOffset(4, 3),
				Size = UDim2.new(1, -8, 0, 22),
				Text = scope:Computed(function(use)
					return if use(found) then CardBits.petName(entry.kind) else "???"
				end),
				TextScaled = true,
				TextWrapped = true,
				MaxTextSize = 20,
				Stroke = 2.5,
				ZIndex = 2,
			}),
			PetPictures.view(scope, {
				Name = "Picture",
				Position = UDim2.fromOffset(4, 22),
				Size = UDim2.new(1, -8, 1, -24),
				Kind = entry.kind,
				Locked = scope:Computed(function(use)
					return not use(found)
				end),
			}),
			scope:New("Frame")({
				Name = "Waiting",
				-- In the bottom corner, clear of the pet's name.
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -8, 1, -8),
				Size = UDim2.fromOffset(26, 26),
				Visible = waiting,
				BackgroundColor3 = Color3.fromRGB(240, 56, 70),
				ZIndex = 3,
				[Children] = {
					Widgets.round(scope),
					scope:New("UIStroke")({ Color = StudPanel.EDGE, Thickness = 2.5 }),
					Widgets.text(scope, {
						Text = "!",
						Font = StudPanel.BLACK_FONT,
						TextSize = 20,
						ZIndex = 3,
						Stroke = 1.5,
						StrokeColor = StudPanel.EDGE,
					}),
				},
			}),
		},
	})
end

-- Under a page's pets: how many of them are found ("8/8") on a green bar, with a bundle of cash at its end.
local function pageBar(scope, page, top: number)
	local total = #page.entries
	local found = scope:Computed(function(use)
		local discovered = use(IndexPanel.state).discovered
		local count = 0
		for _, entry in page.entries do
			if Collection.isFound(discovered, entry.kind) then
				count += 1
			end
		end
		return count
	end)
	return scope:New("Frame")({
		Name = "Bar",
		Position = UDim2.fromOffset(ZONE_WIDTH + GAP, top),
		Size = UDim2.new(1, -(ZONE_WIDTH + GAP), 0, PAGE_BAR),
		BackgroundColor3 = BAR_TRACK,
		[Children] = {
			Widgets.corner(scope, 4),
			Widgets.border(scope, 3, StudPanel.EDGE),
			scope:New("Frame")({
				Name = "Fill",
				Size = scope:Computed(function(use)
					return UDim2.fromScale(use(found) / math.max(total, 1), 1)
				end),
				Visible = scope:Computed(function(use)
					return use(found) > 0
				end),
				BackgroundColor3 = Theme.WHITE,
				[Children] = {
					Widgets.corner(scope, 4),
					Widgets.gradient(scope, StudPanel.GREEN[1], StudPanel.GREEN[2]),
				},
			}),
			CardBits.label(scope, {
				Name = "Label",
				Font = StudPanel.BLACK_FONT,
				Text = scope:Computed(function(use)
					return `{use(found)}/{total}`
				end),
				TextSize = 32,
				Stroke = 3,
				ZIndex = 2,
			}),
			Widgets.text(scope, {
				Name = "Cash",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 10, 0.5, -3),
				Size = UDim2.fromOffset(58, 58),
				Rotation = -16,
				Text = "💵",
				TextSize = 46,
				ZIndex = 3,
			}),
		},
	})
end

-- One page: its picture card on the left, its pets' cards in rows of four beside it, and the found bar under them.
local function pageSection(scope, page, order: number)
	local rows = math.ceil(#page.entries / COLUMNS)
	local grid = rows * CARD_HEIGHT + (rows - 1) * GAP
	local height = grid + GAP + PAGE_BAR
	local cards = {}
	for index, entry in page.entries do
		table.insert(cards, petCard(scope, entry, index))
	end
	return scope:New("Frame")({
		Name = "Page_" .. page.id,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		[Children] = {
			zoneCard(scope, page, height),
			scope:New("Frame")({
				Name = "Pets",
				Position = UDim2.fromOffset(ZONE_WIDTH + GAP, 0),
				Size = UDim2.new(1, -(ZONE_WIDTH + GAP), 0, grid),
				BackgroundTransparency = 1,
				[Children] = {
					scope:New("UIGridLayout")({
						CellSize = UDim2.new(1 / COLUMNS, -math.ceil(GAP * (COLUMNS - 1) / COLUMNS), 0, CARD_HEIGHT),
						CellPadding = UDim2.fromOffset(GAP, GAP),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					cards,
				},
			}),
			pageBar(scope, page, grid + GAP),
		},
	})
end

-- The picked pet, on the right.
local function detail(scope)
	local entry = scope:Computed(function(use)
		return Collection.EntriesByKind[use(IndexPanel.selected)] or Collection.Pages[1].entries[1]
	end)
	local found = scope:Computed(function(use)
		return Collection.isFound(use(IndexPanel.state).discovered, use(entry).kind)
	end)
	local status = scope:Computed(function(use)
		local state = use(IndexPanel.state)
		local key = Collection.petKey(use(entry).kind)
		if state.claimed[key] then
			return "Claimed"
		end
		return if use(found) then "Ready" else "Locked"
	end)
	local reward = scope:Computed(function(use)
		return Collection.petReward(use(entry))
	end)
	return scope:New("Frame")({
		Name = "Detail",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.new(0, DETAIL_WIDTH, 1, -20),
		BackgroundTransparency = 1,
		[Children] = {
			-- The pet itself, on a pale grey card.
			scope:New("Frame")({
				Name = "Card",
				Size = UDim2.new(1, 0, 0, 300),
				BackgroundColor3 = Color3.fromRGB(214, 216, 224),
				ClipsDescendants = true,
				[Children] = {
					Widgets.corner(scope, 6),
					Widgets.border(scope, 3, StudPanel.EDGE),
					TrailCards.grid(scope, Vector2.new(DETAIL_WIDTH, 300), 0.86, 0.6, 20),
					PetPictures.view(scope, {
						Name = "Picture",
						Position = UDim2.fromOffset(10, 8),
						Size = UDim2.new(1, -20, 0, 150),
						Kind = scope:Computed(function(use)
							return use(entry).kind
						end),
						Locked = scope:Computed(function(use)
							return not use(found)
						end),
					}),
					CardBits.label(scope, {
						Name = "PetName",
						Position = UDim2.fromOffset(8, 160),
						Size = UDim2.new(1, -16, 0, 34),
						Text = scope:Computed(function(use)
							return if use(found) then CardBits.petName(use(entry).kind) else "???"
						end),
						TextScaled = true,
						MaxTextSize = 32,
						Stroke = 3,
					}),
					CardBits.label(scope, {
						Name = "Rarity",
						Position = UDim2.fromOffset(8, 192),
						Size = UDim2.new(1, -16, 0, 26),
						Text = scope:Computed(function(use)
							return use(entry).rarity
						end),
						TextColor3 = scope:Computed(function(use)
							return CardBits.rarityColor(use(entry).rarity)
						end),
						TextSize = 24,
						Stroke = 2.5,
					}),
					CardBits.label(scope, {
						Name = "Income",
						Position = UDim2.fromOffset(8, 216),
						Size = UDim2.new(1, -16, 0, 30),
						Text = scope:Computed(function(use)
							return CardBits.perSecond(Collection.income(use(entry)))
						end),
						TextColor3 = GREEN_TEXT,
						TextSize = 28,
						Stroke = 3,
					}),
					scope:New("Frame")({
						Name = "Mutations",
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, -10),
						Size = UDim2.new(1, -40, 0, 36),
						BackgroundColor3 = Theme.WHITE,
						[Children] = {
							Widgets.corner(scope, 6),
							Widgets.gradient(scope, StudPanel.GREEN[1], StudPanel.GREEN[2]),
							Widgets.border(scope, 3, StudPanel.EDGE),
							CardBits.label(scope, {
								Name = "Count",
								Font = StudPanel.BLACK_FONT,
								Text = scope:Computed(function(use)
									local had, total =
										Collection.mutationsFound(use(IndexPanel.state).discovered, use(entry))
									return `MUTATIONS {had}/{total}`
								end),
								TextSize = 20,
								Stroke = 2.5,
							}),
						},
					}),
				},
			}),

			-- Its rewards, and the button to claim them.
			scope:New("Frame")({
				Name = "Rewards",
				Position = UDim2.fromOffset(0, 310),
				Size = UDim2.new(1, 0, 1, -310),
				BackgroundColor3 = Color3.fromRGB(26, 40, 32),
				[Children] = {
					Widgets.corner(scope, 6),
					Widgets.border(scope, 3, Color3.fromRGB(96, 210, 60)),
					CardBits.label(scope, {
						Name = "Heading",
						Position = UDim2.fromOffset(14, 6),
						Size = UDim2.new(1, -28, 0, 30),
						Text = "Rewards:",
						TextSize = 26,
						TextXAlignment = Enum.TextXAlignment.Left,
						Stroke = 2.5,
					}),
					scope:New("Frame")({
						Name = "Tiles",
						Position = UDim2.fromOffset(14, 40),
						Size = UDim2.new(1, -28, 0, 66),
						BackgroundTransparency = 1,
						[Children] = {
							Widgets.list(scope, {
								FillDirection = Enum.FillDirection.Horizontal,
								Padding = 12,
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
							}),
							scope:New("Frame")({
								Name = "Cash",
								LayoutOrder = 1,
								Size = UDim2.new(0.5, -6, 1, 0),
								BackgroundColor3 = Color3.fromRGB(40, 42, 50),
								[Children] = {
									Widgets.corner(scope, 6),
									Widgets.border(scope, 2.5, StudPanel.EDGE),
									Widgets.text(scope, {
										Name = "Icon",
										Size = UDim2.new(1, 0, 0, 34),
										Text = "💵",
										TextSize = 26,
									}),
									CardBits.label(scope, {
										Name = "Amount",
										Position = UDim2.fromOffset(4, 34),
										Size = UDim2.new(1, -8, 0, 28),
										Text = scope:Computed(function(use)
											return CardBits.money(use(reward).dollars)
										end),
										TextScaled = true,
										MaxTextSize = 20,
										Stroke = 2,
									}),
								},
							}),
							scope:New("Frame")({
								Name = "Stamina",
								LayoutOrder = 2,
								Size = UDim2.new(0.5, -6, 1, 0),
								BackgroundColor3 = Color3.fromRGB(40, 42, 50),
								[Children] = {
									Widgets.corner(scope, 6),
									Widgets.border(scope, 2.5, StudPanel.EDGE),
									Widgets.text(scope, {
										Name = "Icon",
										Size = UDim2.new(1, 0, 0, 34),
										Text = "⚡",
										TextSize = 26,
									}),
									CardBits.label(scope, {
										Name = "Amount",
										Position = UDim2.fromOffset(4, 34),
										Size = UDim2.new(1, -8, 0, 28),
										Text = scope:Computed(function(use)
											return `+{NumberFormat.abbreviate(use(reward).stamina)}`
										end),
										TextScaled = true,
										MaxTextSize = 20,
										Stroke = 2,
									}),
								},
							}),
						},
					}),
					StudPanel.button(scope, {
						Name = "Claim",
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, -12),
						Size = UDim2.new(1, -40, 0, 56),
						Colors = scope:Computed(function(use)
							return if use(status) == "Ready" then StudPanel.GREEN else StudPanel.GREY
						end),
						Text = scope:Computed(function(use)
							local now = use(status)
							return if now == "Ready"
								then "CLAIM!"
								elseif now == "Claimed" then "CLAIMED!"
								else "NOT FOUND"
						end),
						TextColor3 = scope:Computed(function(use)
							return if use(status) == "Ready" then Theme.WHITE else DARK_TEXT
						end),
						Stroke = scope:Computed(function(use)
							return if use(status) == "Ready" then 3 else 0
						end),
						TextSize = 30,
						OnActivated = function()
							if Fusion.peek(status) == "Ready" then
								claim(Collection.petKey(Fusion.peek(entry).kind))
							end
						end,
					}),
				},
			}),
		},
	})
end

function IndexPanel.build(scope)
	local sections = {}
	for order, page in Collection.Pages do
		table.insert(sections, pageSection(scope, page, order))
	end
	local counts = scope:Computed(function(use)
		local found, total = Collection.counts(use(IndexPanel.state).discovered)
		return { found = found, total = total }
	end)

	return StudPanel.frame(scope, {
		Name = "Index",
		Title = "Pet Index",
		Look = StudPanel.Looks.Index,
		Width = WIDTH,
		Height = HEIGHT,
		Visible = scope:Computed(function(use)
			return use(UiState.openPanel) == "Index"
		end),
		OnClose = function()
			UiState.openPanel:set(nil)
		end,
		BarExtra = StudPanel.button(scope, {
			Name = "ClaimAll",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -76, 0.5, 0),
			Size = UDim2.fromOffset(230, 52),
			Colors = StudPanel.GREY,
			Font = StudPanel.BLACK_FONT,
			Text = scope:Computed(function(use)
				local waiting = use(IndexPanel.claimableCount)
				return if waiting > 0 then `CLAIM ALL ({waiting})` else "CLAIM ALL"
			end),
			TextColor3 = DARK_TEXT,
			TextScaled = true,
			TextSize = 26,
			Stroke = 0,
			ZIndex = 3,
			OnActivated = function()
				if Fusion.peek(IndexPanel.claimableCount) > 0 then
					claim("All")
				end
			end,
		}),
		Body = {
			scope:New("ScrollingFrame")({
				Name = "Scroll",
				Position = UDim2.fromOffset(10, 10),
				Size = UDim2.new(1, -(DETAIL_WIDTH + 28), 1, -86),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ScrollBarThickness = 12,
				ScrollBarImageColor3 = BAR_BLUE[1],
				ScrollBarImageTransparency = 0,
				[Children] = {
					scope:New("UIPadding")({
						PaddingTop = UDim.new(0, 4),
						PaddingBottom = UDim.new(0, 4),
						PaddingLeft = UDim.new(0, 4),
						PaddingRight = UDim.new(0, 20),
					}),
					Widgets.list(scope, { Padding = 18 }),
					sections,
				},
			}),

			-- "Unlocked: 65/71", on a blue bar beside a book.
			scope:New("Frame")({
				Name = "Progress",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 10, 1, -12),
				Size = UDim2.new(1, -(DETAIL_WIDTH + 32), 0, 58),
				BackgroundTransparency = 1,
				[Children] = {
					Widgets.text(scope, {
						Name = "Book",
						Size = UDim2.fromOffset(64, 58),
						Text = "📘",
						TextSize = 50,
						ZIndex = 2,
					}),
					scope:New("Frame")({
						Name = "Track",
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, 44, 0.5, 0),
						Size = UDim2.new(1, -48, 0, 46),
						BackgroundColor3 = Color3.fromRGB(26, 28, 38),
						[Children] = {
							Widgets.corner(scope, 6),
							Widgets.border(scope, 3, StudPanel.EDGE),
							scope:New("Frame")({
								Name = "Fill",
								Size = scope:Computed(function(use)
									local now = use(counts)
									return UDim2.fromScale(if now.total > 0 then now.found / now.total else 0, 1)
								end),
								BackgroundColor3 = Theme.WHITE,
								[Children] = {
									Widgets.corner(scope, 6),
									Widgets.gradient(scope, BAR_BLUE[1], BAR_BLUE[2]),
								},
							}),
							CardBits.label(scope, {
								Name = "Label",
								Text = scope:Computed(function(use)
									local now = use(counts)
									return `Unlocked: {now.found}/{now.total}`
								end),
								TextSize = 30,
								ZIndex = 2,
								Stroke = 3,
							}),
						},
					}),
				},
			}),

			detail(scope),
		},
	})
end

return IndexPanel
