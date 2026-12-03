-- The Growing Eggs panel on the right of the screen (the EGGS tab opens it), drawn after the owner's reference
-- (29 Nov 2026, in the game's own art, its colours and button shapes measured off it): a tan title bar with "Growing
-- Eggs" in big white lettering outlined in black and a yellow-to-orange Grow All button (finishes every growing egg
-- for Robux; just the words, as on the reference, since Roblox's purchase box shows the price; hidden while none is
-- growing), over a blue-grey studded body with a row per egg in the pen. The panel, its title bar and each row have a
-- black edge with a thin blue-grey line inside it. Each row has a 3D picture of the egg on a burst of light rays
-- fanning out across the left of the row, then either a square-edged bar filling bright green as it grows, with the
-- time left on it, and a Skip button with its own Robux price, or, once it is ready, a lime Open button (decided:
-- hatching is manual). Ready eggs come first, then the eggs closest to ready. A last row shows the room left for more
-- eggs, with a button that takes an egg from the Roblox inventory into the player's hand to put down (eggs not yet put
-- down are only in the Roblox inventory, decided 29 Nov 2026).
--
-- Prices follow the time left (Config/Shop.skipGrowthPrice); the server works them out again when a button is
-- pressed. Like the rest of the HUD this only reads UiState; the buttons call UiState.actions.

local Load = require(script.Parent.Parent.Load)
local EggRig = Load.shared("EggRig")
local HatchMath = Load.shared("HatchMath")
local NumberFormat = Load.shared("NumberFormat")
local Shop = Load.shared("Config", "Shop")

local ChunkyButton = require(script.Parent.ChunkyButton)
local KeyedList = require(script.Parent.KeyedList)
local PetsPanel = require(script.Parent.PetsPanel)
local Theme = require(script.Parent.Theme)
local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local GrowingPanel = {}

GrowingPanel.WIDTH = 440
GrowingPanel.HEIGHT = 440

local HEADER_HEIGHT = 62
local ROW_HEIGHT = 80

-- Colours measured off the owner's reference (29 Nov 2026).
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
-- Everything (the panel, its title bar, each row) has a black edge with a thin blue-grey line just inside it.
local RIM = Color3.fromRGB(81, 81, 106)
local BODY = Color3.fromRGB(56, 56, 70)
local ROW = Color3.fromRGB(49, 49, 53)
local TRACK = Color3.fromRGB(23, 23, 27)
-- The tan title bar, deeper on the left and lighter on the right.
local TAN_DEEP = Color3.fromRGB(200, 152, 105)
local TAN = Color3.fromRGB(244, 198, 148)
-- The bar's fill: bright green, deepening at its end.
local FILL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 252, 72)),
	ColorSequenceKeypoint.new(0.65, Color3.fromRGB(70, 234, 62)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 172, 6)),
})

-- An egg in a picture is drawn at the size it has in the pen.
local PICTURE_EGG = { radius = 2.2, halfLength = 2.9 }
-- Where the middle of the egg's picture is in its row.
local PICTURE_CENTER = Vector2.new(44, 40)
-- Where the bar starts, and how much room is left after it for Skip.
local BAR_LEFT = 92
local BAR_RIGHT = 90

local text = ChunkyButton.text
local button = ChunkyButton.button
local STYLES = ChunkyButton.STYLES

-- A black edge round a frame with a thin blue-grey line just inside it, as on the reference.
local function rimmed(scope)
	return {
		scope:New("UIStroke")({ ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = BLACK, Thickness = 2 }),
		scope:New("Frame")({
			Name = "Rim",
			Position = UDim2.fromOffset(2, 2),
			Size = UDim2.new(1, -4, 1, -4),
			BackgroundTransparency = 1,
			[Children] = {
				scope:New("UIStroke")({ ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = RIM, Thickness = 2 }),
			},
		}),
	}
end

-- How long an egg has left to grow at `now` (0 once it is ready).
local function timeLeft(entry, now: number): number
	return HatchMath.timeLeft(entry.placedAt, entry.bonus or 0, entry.rarity, now)
end

-- Where each egg's row goes: ready eggs first (the longest waiting first), then the growing ones, the closest to
-- ready first. Returns uid -> place (1 is the top).
function GrowingPanel.order(hatching: { any }, now: number): { [string]: number }
	local sorted = table.clone(hatching)
	table.sort(sorted, function(a, b)
		local leftA, leftB = timeLeft(a, now), timeLeft(b, now)
		if leftA ~= leftB then
			return leftA < leftB
		end
		return a.placedAt < b.placedAt
	end)
	local places = {}
	for place, entry in sorted do
		places[entry.uid] = place
	end
	return places
end

-- How many of the eggs are ready to open at `now`.
function GrowingPanel.readyCount(hatching: { any }, now: number): number
	local count = 0
	for _, entry in hatching do
		if timeLeft(entry, now) <= 0 then
			count += 1
		end
	end
	return count
end

-- Growth left on every growing egg, added up (what Grow All's price is worked out from).
local function totalLeft(hatching: { any }, now: number): number
	local total = 0
	for _, entry in hatching do
		total += timeLeft(entry, now)
	end
	return total
end

-- A price on a button's second line, a little smaller than the word above it (rich text).
local function robux(price: number, size: number): string
	return `<font size="{size}">{Theme.ROBUX}{price}</font>`
end

----------------------------------------------------------------------------------------------------------------
-- The egg's picture

-- One model per kind of egg, built once and copied into each picture.
local templates: { [string]: Model } = {}

local function eggModel(scope, camera: Camera, kind: string): Model?
	if templates[kind] == nil then
		local ok, model = pcall(EggRig.build, kind, PICTURE_EGG)
		if not ok then
			return nil
		end
		-- The egg is built lying with its top towards +X; stand it on end.
		local upright = CFrame.Angles(0, 0, math.pi / 2)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CFrame = upright * part.CFrame
			end
		end
		templates[kind] = model
	end
	local model = templates[kind]:Clone()
	-- From in front, a little to the side and above, the egg filling the picture.
	local distance = PICTURE_EGG.halfLength * 3.3
	camera.CFrame = CFrame.lookAt(Vector3.new(0.35, 0.3, -1).Unit * distance, Vector3.new(0, -0.1, 0))
	table.insert(scope, model)
	return model
end

-- The burst of light behind the egg, like the reference's: a soft grey glow, brightest round the egg, with long
-- light rays fanning out from it across the left of the row.
local function rays(scope)
	local pieces = {}
	-- The glow: rings of faint white one inside another, so it brightens towards the middle.
	for ring = 1, 8 do
		local size = 176 - ring * 17
		table.insert(
			pieces,
			scope:New("Frame")({
				Name = "Glow" .. ring,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.93,
				BorderSizePixel = 0,
				[Children] = { scope:New("UICorner")({ CornerRadius = UDim.new(0.5, 0) }) },
			})
		)
	end
	-- The rays: bars through the middle, each fading out towards both ends, wide and narrow in turn.
	for index = 0, 11 do
		local wide = index % 2 == 0
		table.insert(
			pieces,
			scope:New("Frame")({
				Name = "Ray" .. index,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(if wide then 13 else 6, if wide then 300 else 230),
				Rotation = index * 15 + 7,
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
				[Children] = {
					scope:New("UIGradient")({
						Rotation = 90,
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.5, if wide then 0.45 else 0.6),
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
		Position = UDim2.fromOffset(PICTURE_CENTER.X - 2, PICTURE_CENTER.Y - 2),
		Size = UDim2.fromOffset(300, 300),
		BackgroundTransparency = 1,
		[Children] = pieces,
	})
end

local function picture(scope, kind: string, shown)
	local camera = scope:New("Camera")({ Name = "Camera", FieldOfView = 40 })
	-- The burst is cut off at the row's edges and fades out before the bar.
	return scope:New("Frame")({
		Name = "Picture",
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(0, BAR_LEFT + 60, 1, -4),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		[Children] = {
			rays(scope),
			scope:New("ViewportFrame")({
				Name = "Icon",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(PICTURE_CENTER.X - 2, PICTURE_CENTER.Y - 2),
				Size = UDim2.fromOffset(70, 74),
				BackgroundTransparency = 1,
				CurrentCamera = camera,
				Ambient = Color3.fromRGB(160, 160, 172),
				LightColor = Color3.fromRGB(255, 252, 240),
				LightDirection = Vector3.new(-0.4, -1, 0.7),
				[Children] = {
					camera,
					scope:Computed(function(use, innerScope)
						return if use(shown) then eggModel(innerScope, camera, kind) else nil
					end),
				},
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- A row

local function eggRow(scope, uid: string, shown, places)
	local first = nil
	for _, entry in Fusion.peek(UiState.hatching) do
		if entry.uid == uid then
			first = entry
		end
	end
	if first == nil then
		return nil
	end
	local current = scope:Computed(function(use)
		for _, entry in use(UiState.hatching) do
			if entry.uid == uid then
				return entry
			end
		end
		return first
	end)
	local left = scope:Computed(function(use)
		return timeLeft(use(current), use(UiState.clock))
	end)
	local ready = scope:Computed(function(use)
		return use(left) <= 0
	end)

	return scope:New("Frame")({
		Name = "Egg_" .. uid,
		LayoutOrder = scope:Computed(function(use)
			return use(places)[uid] or 0
		end),
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		BackgroundColor3 = ROW,
		[Children] = {
			scope:New("UICorner")({ CornerRadius = UDim.new(0, 3) }),
			rimmed(scope),
			picture(scope, first.kind, shown),

			-- Growing: the bar and its time left, and Skip.
			scope:New("Frame")({
				Name = "Bar",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, BAR_LEFT, 0.5, 0),
				Size = UDim2.new(1, -(BAR_LEFT + BAR_RIGHT), 0, 34),
				BackgroundColor3 = TRACK,
				ZIndex = 2,
				Visible = scope:Computed(function(use)
					return not use(ready)
				end),
				[Children] = {
					scope:New("UICorner")({ CornerRadius = UDim.new(0, 2) }),
					scope:New("UIStroke")({
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = BLACK,
						Thickness = 2,
					}),
					scope:New("Frame")({
						Name = "Fill",
						Size = scope:Computed(function(use)
							local entry = use(current)
							return UDim2.fromScale(
								HatchMath.progress(entry.placedAt, entry.bonus or 0, entry.rarity, use(UiState.clock)),
								1
							)
						end),
						BackgroundColor3 = WHITE,
						BorderSizePixel = 0,
						ZIndex = 1,
						[Children] = {
							scope:New("UICorner")({ CornerRadius = UDim.new(0, 2) }),
							scope:New("UIGradient")({ Color = FILL }),
						},
					}),
					-- The fill's faint grid of little squares (too faint to see on the empty dark part).
					ChunkyButton.studs(scope, Vector2.new(300, 34), 9, 0.93),
					ChunkyButton.boldText(scope, {
						Name = "Time",
						Text = scope:Computed(function(use)
							return NumberFormat.duration(use(left))
						end),
						TextSize = 26,
						ZIndex = 3,
					}),
				},
			}),
			button(scope, {
				Name = "Skip",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(74, 46),
				Style = STYLES.Gold,
				Text = scope:Computed(function(use)
					return `Skip\n{robux(Shop.skipGrowthPrice(use(left)), 14)}`
				end),
				RichText = true,
				TextSize = 20,
				Stroke = 2.5,
				ZIndex = 2,
				Visible = scope:Computed(function(use)
					return not use(ready)
				end),
				Activated = function()
					UiState.actions.skipEgg(uid)
				end,
			}),

			-- Ready: Open, over where the bar was.
			button(scope, {
				Name = "Open",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, (BAR_LEFT - BAR_RIGHT) / 2, 0.5, 0),
				Size = UDim2.fromOffset(118, 42),
				Style = STYLES.Lime,
				Text = "Open",
				TextSize = 30,
				ZIndex = 2,
				Visible = ready,
				Activated = function()
					UiState.actions.openEgg(uid)
				end,
			}),
		},
	})
end

-- The last row: room for more eggs, and a button that takes one from the Roblox inventory into the player's hand (or,
-- with none to put down, a nudge to claim some).
local function roomRow(scope)
	local free = scope:Computed(function(use)
		return math.max(0, use(UiState.eggCapacity) - #use(UiState.hatching))
	end)
	-- Whether the player has eggs not yet put down.
	local holding = scope:Computed(function(use)
		return #use(UiState.eggs) > 0
	end)
	return scope:New("Frame")({
		Name = "Room",
		LayoutOrder = 10000,
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = ROW,
		BackgroundTransparency = 0.25,
		Visible = scope:Computed(function(use)
			return use(free) > 0
		end),
		[Children] = {
			scope:New("UICorner")({ CornerRadius = UDim.new(0, 3) }),
			rimmed(scope),
			text(scope, {
				Name = "Free",
				Position = UDim2.fromOffset(14, 0),
				Size = scope:Computed(function(use)
					return UDim2.new(1, if use(holding) then -170 else -24, 1, 0)
				end),
				Text = scope:Computed(function(use)
					local count = use(free)
					-- With no eggs to put down (they are in the Roblox inventory once claimed), say where to get some.
					if not use(holding) then
						return `Room for {count} more: claim eggs on the runway!`
					end
					if #use(UiState.hatching) == 0 then
						return `No eggs growing: room for {count}`
					end
					return `Room for {count} more egg{if count == 1 then "" else "s"}`
				end),
				TextSize = 17,
				Stroke = 2,
			}),
			-- Takes an egg out of the Roblox inventory into the player's hand, ready to click a spot in the pen.
			button(scope, {
				Name = "Plant",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(146, 40),
				Style = STYLES.Sky,
				Text = "Put one down",
				TextSize = 19,
				Stroke = 2.5,
				Visible = holding,
				Activated = function()
					UiState.actions.holdEgg(nil)
				end,
			}),
		},
	})
end

----------------------------------------------------------------------------------------------------------------
-- The panel

function GrowingPanel.build(scope)
	-- The pictures are built the first time the panel opens, and kept.
	local everShown = false
	local shown = scope:Computed(function(use)
		if use(UiState.panel) == "Growing" then
			everShown = true
		end
		return everShown
	end)

	-- One row per egg, kept while it is in the pen (the value only says what the egg is, which never changes).
	local rowKeys = scope:Computed(function(use)
		local keys = {}
		for _, entry in use(UiState.hatching) do
			keys[entry.uid] = entry.kind
		end
		return keys
	end)
	local places = scope:Computed(function(use)
		return GrowingPanel.order(use(UiState.hatching), use(UiState.clock))
	end)
	local rows = KeyedList.build(scope, rowKeys, function(rowScope, uid, _kind)
		return eggRow(rowScope, uid, shown, places)
	end)
	local growing = scope:Computed(function(use)
		return totalLeft(use(UiState.hatching), use(UiState.clock)) > 0
	end)

	return scope:New("Frame")({
		Name = "Growing",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -106, 0.5, 0),
		Size = UDim2.fromOffset(GrowingPanel.WIDTH, GrowingPanel.HEIGHT),
		BackgroundColor3 = RIM,
		Visible = scope:Computed(function(use)
			return use(UiState.panel) == "Growing"
		end),
		[Children] = {
			scope:New("UICorner")({ CornerRadius = UDim.new(0, 5) }),
			scope:New("UIStroke")({ ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = BLACK, Thickness = 2.5 }),
			PetsPanel.studdedBody(scope, Vector2.new(GrowingPanel.WIDTH, GrowingPanel.HEIGHT), BODY, 2),

			-- The tan title bar: deeper on the left, lighter on the right, with a faint grid, a slanting shine, and
			-- under it the blue-grey line and a black edge.
			scope:New("Frame")({
				Name = "Header",
				Position = UDim2.fromOffset(2, 2),
				Size = UDim2.new(1, -4, 0, HEADER_HEIGHT),
				BackgroundColor3 = WHITE,
				ClipsDescendants = true,
				[Children] = {
					scope:New("UICorner")({ CornerRadius = UDim.new(0, 3) }),
					scope:New("UIGradient")({ Color = ColorSequence.new(TAN_DEEP, TAN) }),
					ChunkyButton.studs(scope, Vector2.new(GrowingPanel.WIDTH - 4, HEADER_HEIGHT), 11, 0.95),
					scope:New("Frame")({
						Name = "Shine",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.68, 0.5),
						Size = UDim2.fromOffset(30, 160),
						Rotation = 32,
						BackgroundColor3 = WHITE,
						BackgroundTransparency = 0.82,
						BorderSizePixel = 0,
					}),
					scope:New("Frame")({
						Name = "Edge",
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.fromScale(0, 1),
						Size = UDim2.new(1, 0, 0, 4),
						BackgroundColor3 = BLACK,
						BorderSizePixel = 0,
						ZIndex = 2,
						[Children] = {
							scope:New("Frame")({
								Name = "Line",
								Size = UDim2.new(1, 0, 0, 2),
								BackgroundColor3 = RIM,
								BorderSizePixel = 0,
							}),
						},
					}),
					ChunkyButton.boldText(scope, {
						Name = "Title",
						Position = UDim2.fromOffset(14, 0),
						Size = UDim2.new(1, -160, 1, -4),
						Text = "Growing Eggs",
						TextSize = 36,
						XAlignment = Enum.TextXAlignment.Left,
						ZIndex = 2,
					}),
					-- Just the words, as on the reference: Roblox's purchase box shows the price.
					button(scope, {
						Name = "GrowAll",
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -14, 0.5, -2),
						Size = UDim2.fromOffset(124, 44),
						Style = STYLES.Gold,
						Text = "Grow All",
						TextSize = 25,
						ZIndex = 2,
						Visible = growing,
						Activated = function()
							UiState.actions.growAll()
						end,
					}),
				},
			}),

			scope:New("ScrollingFrame")({
				Name = "List",
				Position = UDim2.fromOffset(10, HEADER_HEIGHT + 10),
				Size = UDim2.new(1, -14, 1, -(HEADER_HEIGHT + 18)),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 8,
				ScrollBarImageColor3 = Color3.fromRGB(150, 150, 158),
				VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				[Children] = {
					scope:New("UIListLayout")({
						Padding = UDim.new(0, 8),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					scope:New("UIPadding")({
						PaddingTop = UDim.new(0, 3),
						PaddingBottom = UDim.new(0, 4),
						PaddingLeft = UDim.new(0, 3),
						PaddingRight = UDim.new(0, 6),
					}),
					rows,
					roomRow(scope),
				},
			}),
		},
	})
end

return GrowingPanel
