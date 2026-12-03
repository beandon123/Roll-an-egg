--!nocheck
-- Builds a web page that stands a zone's pets on a Roblox-like stage (grass, sky, a player for scale, glowing
-- Neon and the pets' flames, sparkles and auras), so a zone's pets can be checked without opening Studio.
-- From the repository root:
--     lune run tools/pet-preview [zone] [out path] [--fragment]
-- writes tools/out/pet-preview.html with every pet, or only the pets of zone 1-6 if one is given. With --split, the
-- pets go beside it in pet-data.json, which the page loads (for hosts that serve the two together). Open it in a
-- browser. The page takes a few settings after a `?` in its address, for pictures of one view: `pet=Bear` (one pet
-- close up), `move=Idle`, `yaw=` and `pitch=` (radians), `zoom=`, `fy=` (the height looked at, in studs) and `t=`
-- (seconds into the animation; holds still). With --mutation=Gold (or Diamond, Rainbow, the pack-only Molten, or the
-- shelved Crystal), every pet is drawn in that mutation's colours, the way Shared/PetVariants paints it in the game.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local harness = require("../tests/harness")

local PetModels = harness.load("src/shared/PetModels")
local PetAnimations = harness.load("src/shared/PetAnimations")
local PetWorth = harness.load("src/shared/PetWorth")
local NumberFormat = harness.load("src/shared/NumberFormat")
local Rarities = harness.load("src/shared/Config/Rarities")
local Zones = harness.load("src/shared/Config/Zones")

local templatePath = "tools/pet-preview.html"
local outPath = "tools/out/pet-preview.html"
local zoneFilter = nil
local fragment = false
local split = false
local mutation = nil
for _, arg in process.args do
	if arg == "--fragment" then
		fragment = true
	elseif arg == "--split" then
		split = true
	elseif arg:match("^%-%-mutation=") then
		mutation = arg:match("^%-%-mutation=(.+)$")
	elseif tonumber(arg) then
		zoneFilter = tonumber(arg)
	else
		outPath = arg
	end
end

local function hex(color): string
	return string.format("#%02x%02x%02x", color[1], color[2], color[3])
end

local function round(value: number): number
	return math.round(value * 1000) / 1000
end

-- PetVariants works in Color3s, so it is loaded with Lune's own Roblox types.
local PetVariants = luau.load(fs.readFile("src/shared/PetVariants.luau"), {
	debugName = "src/shared/PetVariants",
	environment = { Color3 = roblox.Color3 },
})()

-- A box's colour, material and transparency in the chosen mutation. `along` is how far along the pet (tail to
-- nose) it is, worked out as PetRig does.
local function painted(box, along: number, plan)
	if mutation == nil then
		return hex(box.color), box.material, box.transparency
	end
	local color, material, transparency = PetVariants.paint(
		roblox.Color3.fromRGB(box.color[1], box.color[2], box.color[3]),
		box.material,
		box.transparency,
		mutation,
		along,
		plan
	)
	return "#" .. color:ToHex(), material, transparency
end

-- The pet's plan for the chosen mutation (PetVariants.plan, which Molten needs), from all its blocks, as PetRig does.
local function planFor(model)
	local survey = {}
	for _, limb in model.limbs do
		for _, box in limb.boxes do
			table.insert(survey, {
				color = roblox.Color3.fromRGB(box.color[1], box.color[2], box.color[3]),
				material = box.material,
				volume = box.sx * box.sy * box.sz,
			})
		end
	end
	return PetVariants.plan(mutation, survey)
end

local function exportBoxes(list, model, plan)
	local backZ = model.center[3] - model.size[3] / 2
	local boxes = {}
	for _, box in list do
		local color, material, transparency =
			painted(box, math.clamp((box.z - backZ) / math.max(1, model.size[3]), 0, 1), plan)
		local entry = {
			round(box.x),
			round(box.y),
			round(box.z),
			round(box.sx),
			round(box.sy),
			round(box.sz),
			color,
			material,
			transparency,
			box.shape or "Block",
			false,
		}
		if box.rotation then
			entry[11] = {}
			for index, value in box.rotation do
				entry[11][index] = round(value)
			end
		end
		table.insert(boxes, entry)
	end
	return boxes
end

local pets = {}
-- The pets in the game, then the new looks drawn for some of them (zone 0, beside the Golem Egg's golems).
local kinds = PetModels.all()
for _, kind in PetModels.alternates() do
	table.insert(kinds, kind)
end
for _, kind in kinds do
	local model = PetModels.get(kind)
	if zoneFilter == nil or model.zone == zoneFilter then
		local plan = mutation and planFor(model)
		local light, particles, aura = PetVariants.effects(mutation, model.light, model.particles, model.aura)
		local limbs = {}
		local parts = 0
		for _, limb in model.limbs do
			parts += #limb.boxes
			table.insert(limbs, {
				name = limb.name,
				parent = limb.parent,
				pivot = limb.pivot,
				boxes = exportBoxes(limb.boxes, model, plan),
			})
		end
		local fires = {}
		for _, fire in model.fires do
			table.insert(fires, {
				limb = fire.limb,
				position = fire.position,
				size = fire.size,
				color = hex(fire.color),
				secondary = hex(fire.secondary),
			})
		end
		local income = PetWorth.income({ zone = model.zone, rarity = model.rarity, variant = "Normal" })
		table.insert(pets, {
			kind = kind,
			name = model.name,
			zone = model.zone,
			rarity = model.rarity,
			rarityColor = hex(Rarities.Info[model.rarity].color),
			income = "$" .. NumberFormat.abbreviate(income) .. "/s",
			skeleton = model.skeleton,
			gait = model.gait,
			hover = model.hover,
			scale = model.scale,
			wingSpread = model.wingSpread,
			moveNames = PetAnimations.movesOf(model.skeleton),
			move = PetAnimations.defaultMove(model.skeleton, model.gait),
			blend = PetAnimations.blendTime(model.skeleton),
			size = model.size,
			center = model.center,
			seat = model.seat,
			parts = parts,
			limbs = limbs,
			fires = fires,
			aura = aura and { color = hex(aura.color), accent = hex(aura.accent) },
			light = light and { color = hex(light.color), brightness = light.brightness },
			particles = particles and { color = hex(particles.color), style = particles.style },
		})
	end
end

local zones = {}
for _, zone in Zones.List do
	table.insert(zones, { id = zone.id, name = zone.name, ground = hex(zone.ground), accent = hex(zone.accent) })
end

local data = serde.encode("json", { pets = pets, zones = zones, zone = zoneFilter, moves = PetAnimations.MOVES })
local template = fs.readFile(templatePath)
local zoneInfo = zoneFilter and Zones.List[zoneFilter]
local page = template
if not split then
	page = string.gsub(template, "/%*PET_DATA%*/null", function()
		return data
	end)
end
page = string.gsub(page, "/%*PET_TITLE%*/Pet Lineup", if zoneInfo then zoneInfo.name .. " Pets" else "Pet Lineup")
if not fragment then
	page = '<!doctype html>\n<html lang="en">\n<meta charset="utf-8">\n'
		.. '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">\n'
		.. page
		.. "\n</html>\n"
end
local folder = string.match(outPath, "^(.*)/[^/]+$")
if folder and not fs.isDir(folder) then
	fs.writeDir(folder)
end
fs.writeFile(outPath, page)
if split then
	fs.writeFile((folder or ".") .. "/pet-data.json", data)
end
print(`Wrote {#pets} pets to {outPath}`)
