-- How the mutations look (Gold, Diamond and Rainbow, rolled when a pet hatches): every block of the pet is
-- recoloured, keeping its light and shade so the pet's markings still show, and dark details (eyes, nostrils) stay dark. Gold is shiny gold; Diamond is bright icy white glass;
-- Rainbow runs through every colour from tail to nose (teal, blue, purple, red, then green at the head, like the
-- owner's reference). All three glint.
-- Molten, the packs' mutation, follows the owner's reference pictures of another game's molten pets (decided 27 Nov
-- 2026): the same pet, its hide turned jet black, its darker markings (stripes, bands, scutes) glowing hot red, its
-- other details (horns, claws, frills, spikes, trim, pale patches) glowing orange to gold, the lighter the yellower,
-- and whatever already glowed burning brightest, gold-yellow; a fiery light, a fiery aura and rising embers. Telling
-- hide from markings takes the whole pet, so PetRig asks for a `plan` first (PetVariants.plan).
-- Crystal (cyan glass, see-through a little, sparkling) is shelved (27 Nov 2026): nothing gives it any more, but a
-- pet that has it is still drawn that way.
-- PetRig uses this when it builds a pet of a variant.

local PetVariants = {}

-- Blocks darker than this keep their colour, so eyes stay eyes (on a Molten pet they join the black hide).
local KEEP_DARK = 0.12

local GOLD = Color3.fromRGB(255, 196, 58)
local DIAMOND = Color3.fromRGB(176, 226, 255)
-- Where a Rainbow pet's colours start at its tail (teal), and how far round the colour wheel they turn by its nose
-- (through blue, purple and red to green).
local RAINBOW_START = 0.5
local RAINBOW_TURN = 0.83
local CRYSTAL = Color3.fromRGB(110, 236, 255)
local CRYSTAL_TIP = Color3.fromRGB(196, 170, 255)

-- Molten. The black hide, faintly warm, a little lighter where the pet was lighter so its segments still read.
-- Neon draws much brighter than its colour, so the glows are set deeper than they look: these show as hot red,
-- orange, gold and yellow in game.
local OBSIDIAN = Color3.fromRGB(18, 12, 12)
-- The darker markings' red glow, deeper for the darkest of them.
local LAVA_RED = Color3.fromRGB(255, 40, 16)
local LAVA_DEEP = Color3.fromRGB(214, 20, 10)
-- The details' glow, from orange (darker details) to gold (the lightest: horns, claws, pale patches).
local LAVA_ORANGE = Color3.fromRGB(255, 84, 12)
local LAVA_GOLD = Color3.fromRGB(255, 138, 24)
-- What already glowed, the hottest: orange to bright gold-yellow, like the sun on the reference's frill.
local LAVA_HOT = Color3.fromRGB(255, 110, 16)
local LAVA_SUN = Color3.fromRGB(255, 180, 42)
-- How much of the pet (by volume, leaving out what glows and the darkest details) turns black: its colours from the
-- most used down, until they cover this much. The rest are its markings and details, and glow.
local MOLTEN_HIDE_SHARE = 0.75
-- A colour this close to a black one (straight-line distance, each of red, green and blue from 0 to 1) is a shade of
-- the hide (the top of the back, the chest) and turns black too, unless it is darker.
local MOLTEN_NEAR_HIDE = 0.2
-- A marking darker than this times the hide's lightness glows red, like the reference's dark stripes; lighter ones
-- glow orange to gold.
local MOLTEN_DARKER = 0.8
-- Dull dark details (beaks, hooves, dark claws): darker than this, and greyer than MOLTEN_DULL, stay black.
local MOLTEN_DIM = 0.25
local MOLTEN_DULL = 0.35
-- A detail at least this saturated whose hue is at least MOLTEN_HUE round the colour wheel from the hide's (a frill,
-- a crest, gold trim on a blue pet) is a colour of its own: it glows orange to gold even if it is darker than the
-- hide. Only darker shades of the hide's own colour (its stripes) glow red.
local MOLTEN_SATURATED = 0.3
local MOLTEN_HUE = 0.08

local function luminance(color: Color3): number
	return 0.2126 * color.R + 0.7152 * color.G + 0.0722 * color.B
end

local function distance(a: Color3, b: Color3): number
	return math.sqrt((a.R - b.R) ^ 2 + (a.G - b.G) ^ 2 + (a.B - b.B) ^ 2)
end

-- A colour as a table key.
local function keyOf(color: Color3): string
	return `{math.round(color.R * 255)},{math.round(color.G * 255)},{math.round(color.B * 255)}`
end

-- One block of a pet as a design draws it, for a plan: its colour, material (an Enum.Material name) and volume.
export type Block = { color: Color3, material: string, volume: number }
-- How a variant that looks at the whole pet paints it: for a Molten pet, what each of its colours becomes ("Black",
-- "Red" or "Glow", by colour key).
export type Plan = { roles: { [string]: string } }

-- The plan for painting a pet in `variant` from all its blocks, or nil for a variant that paints each block on its
-- own. A Molten pet's most used colours (MOLTEN_HIDE_SHARE of it), shades close to them and dull dark details are
-- black; its other colours are its markings and details and glow: red for darker shades of its hide (stripes,
-- bands), orange to gold for the rest.
function PetVariants.plan(variant: string?, blocks: { Block }): Plan?
	if variant ~= "Molten" then
		return nil
	end
	local volumes: { [string]: number } = {}
	local colors: { [string]: Color3 } = {}
	local order: { string } = {}
	local total = 0
	for _, block in blocks do
		if block.material ~= "Neon" and luminance(block.color) >= KEEP_DARK then
			local key = keyOf(block.color)
			if volumes[key] == nil then
				volumes[key] = 0
				colors[key] = block.color
				table.insert(order, key)
			end
			volumes[key] += block.volume
			total += block.volume
		end
	end
	table.sort(order, function(a, b)
		if volumes[a] ~= volumes[b] then
			return volumes[a] > volumes[b]
		end
		return a < b
	end)

	local hideColor = if order[1] then colors[order[1]] else Color3.new(0.5, 0.5, 0.5)
	local hide = luminance(hideColor)
	local hideHue, hideSaturation = hideColor:ToHSV()
	-- Whether a colour is dull and dark, a colour of its own, or a darker shade of the hide's.
	local function sort(color: Color3): string?
		local light = luminance(color)
		local hue, saturation = color:ToHSV()
		local hueOff = math.abs(hue - hideHue)
		hueOff = math.min(hueOff, 1 - hueOff)
		if light < MOLTEN_DIM and saturation < MOLTEN_DULL then
			return "Dull"
		elseif saturation >= MOLTEN_SATURATED and (hideSaturation < 0.12 or hueOff >= MOLTEN_HUE) then
			return "Own"
		elseif light < hide * MOLTEN_DARKER then
			return "Darker"
		end
		return nil
	end

	-- The most used colours: black, but for ones darker than the hide (broad bands, like the reference's), which
	-- glow red.
	local roles: { [string]: string } = {}
	local black: { Color3 } = {}
	local covered = 0
	for index, key in order do
		if covered >= MOLTEN_HIDE_SHARE * total then
			break
		end
		covered += volumes[key]
		if index > 1 and luminance(colors[key]) < hide * MOLTEN_DARKER and sort(colors[key]) ~= "Dull" then
			roles[key] = "Red"
		else
			roles[key] = "Black"
			table.insert(black, colors[key])
		end
	end
	-- The rest, the markings and details.
	for _, key in order do
		if roles[key] == nil then
			local color = colors[key]
			local kind = sort(color)
			local nearHide = false
			for _, other in black do
				if distance(color, other) < MOLTEN_NEAR_HIDE then
					nearHide = true
				end
			end
			if kind == "Darker" then
				roles[key] = "Red"
			elseif kind == "Dull" or (kind == nil and nearHide) then
				roles[key] = "Black"
			else
				roles[key] = "Glow"
			end
		end
	end
	return { roles = roles }
end

-- What a Molten pet's block of `color` becomes ("Black", "Red" or "Glow"). Without a plan (a lone block), only the
-- lightest blocks glow.
local function moltenRole(color: Color3, plan: Plan?): string
	local light = luminance(color)
	if light < KEEP_DARK then
		return "Black"
	end
	local role = plan and plan.roles[keyOf(color)]
	if role then
		return role
	end
	return if light >= 0.72 then "Glow" else "Black"
end

-- A Molten block's colour in its role.
local function molten(color: Color3, role: string): Color3
	local light = luminance(color)
	if role == "Red" then
		return LAVA_DEEP:Lerp(LAVA_RED, math.clamp(light / 0.5, 0, 1))
	elseif role == "Glow" then
		return LAVA_ORANGE:Lerp(LAVA_GOLD, math.clamp((light - 0.3) / 0.55, 0, 1))
	end
	local shade = 0.85 + 0.35 * light
	return Color3.new(OBSIDIAN.R * shade, OBSIDIAN.G * shade, OBSIDIAN.B * shade)
end

-- The colour a block of `color` takes in a variant. `along` is how far along the pet the block is, from 0 (tail)
-- to 1 (nose), which a Rainbow pet's stripes follow. `plan` is the pet's plan (PetVariants.plan), for Molten.
function PetVariants.tint(color: Color3, variant: string?, along: number, plan: Plan?): Color3
	if variant == nil or variant == "Normal" then
		return color
	end
	if variant == "Molten" then
		return molten(color, moltenRole(color, plan))
	end
	local light = luminance(color)
	if light < KEEP_DARK then
		return color
	end
	-- Light and shade from the original, from 0.55 (dark) to 1.15 (light).
	local shade = 0.55 + 0.6 * light
	if variant == "Gold" then
		return Color3.new(math.min(1, GOLD.R * shade), math.min(1, GOLD.G * shade), math.min(1, GOLD.B * shade))
	elseif variant == "Diamond" then
		-- Icy white-blue, its lightest blocks almost pure white, like facets catching the light.
		local ice = DIAMOND:Lerp(Color3.new(1, 1, 1), math.clamp(light - 0.55, 0, 0.45))
		return Color3.new(
			math.min(1, ice.R * (0.6 + 0.4 * shade)),
			math.min(1, ice.G * (0.6 + 0.4 * shade)),
			math.min(1, ice.B * (0.6 + 0.4 * shade))
		)
	elseif variant == "Rainbow" then
		return Color3.fromHSV((RAINBOW_START + along * RAINBOW_TURN) % 1, 0.86, math.clamp(0.5 + 0.5 * shade, 0, 1))
	elseif variant == "Crystal" then
		-- Cyan glass, turning lilac towards the nose.
		local glass = CRYSTAL:Lerp(CRYSTAL_TIP, along * 0.6)
		return Color3.new(
			math.min(1, glass.R * (0.6 + 0.5 * shade)),
			math.min(1, glass.G * (0.6 + 0.5 * shade)),
			math.min(1, glass.B * (0.6 + 0.5 * shade))
		)
	end
	return color
end

-- How shiny a variant's blocks are. A Molten pet's black is matte, like the reference's.
function PetVariants.reflectance(variant: string?): number
	if variant == "Gold" then
		return 0.25
	elseif variant == "Diamond" then
		return 0.35
	elseif variant == "Crystal" then
		return 0.3
	end
	return 0
end

-- How one block of a pet is drawn in a variant: its colour, material (an Enum.Material name) and transparency, from
-- how the design draws it. A Molten pet's markings and details glow (Neon), and whatever already glowed burns
-- hottest; a Crystal pet's blocks are a little see-through.
function PetVariants.paint(
	color: Color3,
	material: string,
	transparency: number,
	variant: string?,
	along: number,
	plan: Plan?
): (Color3, string, number)
	if variant == "Molten" then
		if material == "Neon" then
			return LAVA_HOT:Lerp(LAVA_SUN, math.clamp((luminance(color) - 0.35) / 0.5, 0, 1)), "Neon", transparency
		end
		local role = moltenRole(color, plan)
		return molten(color, role), if role == "Black" then material else "Neon", transparency
	elseif variant == "Crystal" then
		return PetVariants.tint(color, variant, along), material, math.max(transparency, 0.2)
	elseif variant == "Diamond" then
		-- Solid, unlike Crystal, but glassy; whatever already glowed keeps glowing.
		return PetVariants.tint(color, variant, along), if material == "Neon" then "Neon" else "Glass", transparency
	end
	return PetVariants.tint(color, variant, along), material, transparency
end

-- A colour in a design's { r, g, b } form.
local function rgb(color: Color3): { number }
	return { math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255) }
end

-- The light, particles and aura a pet gives off in a variant, from its design's (PetModels' plain tables, any of
-- them nil). A Molten pet's are fiery whatever the design's were: no light of its own (a light inside it turns its
-- black hide brown; its halo comes from its glowing parts blooming, like the reference's), its sparkles turned to
-- embers, and its aura (if it has one) turned to fire. Other variants keep the design's.
function PetVariants.effects(variant: string?, light: any, particles: any, aura: any): (any, any, any)
	if variant ~= "Molten" then
		return light, particles, aura
	end
	light = nil
	if particles then
		particles = { color = rgb(LAVA_GOLD), style = "Embers", rate = math.max(10, particles.rate) }
	end
	if aura then
		aura = { color = rgb(LAVA_RED), accent = rgb(LAVA_SUN) }
	end
	return light, particles, aura
end

-- The variants that glint.
local GLINTS = { Gold = true, Diamond = true, Rainbow = true, Molten = true, Crystal = true }

-- Gives the mutations and the pack-only pets a glint of sparkles from their root. A Molten pet's are glowing sparks
-- rising off all of it, sized to the pet.
function PetVariants.addGlint(root: BasePart, variant: string?)
	if variant == nil or not GLINTS[variant] then
		return
	end
	local glint = Instance.new("ParticleEmitter")
	glint.Name = "VariantGlint"
	glint.LightEmission = 1
	glint.Size = NumberSequence.new(0.5, 0)
	glint.Lifetime = NumberRange.new(0.6, 1.2)
	glint.Rate = if variant == "Crystal" or variant == "Diamond" then 14 else 6
	glint.Speed = NumberRange.new(1, 3)
	glint.SpreadAngle = Vector2.new(180, 180)
	if variant == "Gold" then
		glint.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
	elseif variant == "Molten" then
		local span = math.max(root.Size.X, root.Size.Y, root.Size.Z)
		glint.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, LAVA_SUN),
			ColorSequenceKeypoint.new(0.5, LAVA_ORANGE),
			ColorSequenceKeypoint.new(1, LAVA_DEEP),
		})
		glint.Shape = Enum.ParticleEmitterShape.Box
		glint.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		glint.EmissionDirection = Enum.NormalId.Top
		glint.Size = NumberSequence.new(math.clamp(span * 0.03, 0.25, 3), 0)
		glint.Lifetime = NumberRange.new(0.8, 1.6)
		glint.Speed = NumberRange.new(span * 0.08, span * 0.2)
		glint.Acceleration = Vector3.new(0, span * 0.15, 0)
		glint.SpreadAngle = Vector2.new(35, 35)
		glint.Rate = 18
	elseif variant == "Crystal" then
		glint.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), CRYSTAL)
	elseif variant == "Diamond" then
		glint.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), DIAMOND)
	else
		glint.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 255, 140)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 150, 255)),
		})
	end
	glint.Parent = root
end

return PetVariants
