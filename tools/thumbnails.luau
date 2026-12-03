--!nocheck
-- Builds the thumbnail studio: a web page that stages the game's own eggs and pets (built by the same code the game
-- uses) with a blocky rider, in big bright scenes for the game's icon and thumbnails, with each scene's title drawn
-- on top, and saves each one as a PNG ready to upload to Roblox.
-- From the repository root:
--     lune run tools/thumbnails
-- writes tools/out/thumbnails.html and serves it at http://localhost:8766/thumbnails.html until stopped (Ctrl+C).
-- Open that address in a browser: the page draws every scene and its Save buttons write the PNGs into
-- thumbnails/ (pass another folder as the first argument). Add `?scene=<id>` to the address to see one scene
-- large, and `&save=1` to save it as soon as it is drawn. Pass --build to only write the page, without serving it.

local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local serde = require("@lune/serde")

local harness = require("../tests/harness")

local EggModels = harness.load("src/shared/EggModels")
local PetModels = harness.load("src/shared/PetModels")
local PetAnimations = harness.load("src/shared/PetAnimations")
local Rarities = harness.load("src/shared/Config/Rarities")
local Zones = harness.load("src/shared/Config/Zones")

local PORT = 8766
local templatePath = "tools/thumbnails.html"
local pagePath = "tools/out/thumbnails.html"

local saveDir = "thumbnails"
local serve = true
for _, arg in process.args do
	if arg == "--build" then
		serve = false
	else
		saveDir = arg
	end
end

-- The pets the scenes use (the page picks eggs by name from every egg in the game).
local PETS = { "TRex", "LavaDragon", "LunarDragon", "Velociraptor", "Kraken", "Treant", "Yeti", "Cerberus" }

local function hex(color): string
	return string.format("#%02x%02x%02x", color[1], color[2], color[3])
end

local function round(value: number): number
	return math.round(value * 1000) / 1000
end

local function exportBoxes(list)
	local boxes = {}
	for _, box in list do
		local entry = {
			round(box.x),
			round(box.y),
			round(box.z),
			round(box.sx),
			round(box.sy),
			round(box.sz),
			hex(box.color),
			box.material,
			box.transparency,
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

local function effects(model)
	return {
		light = model.light and { color = hex(model.light.color), brightness = model.light.brightness },
		particles = model.particles and { color = hex(model.particles.color), style = model.particles.style },
	}
end

local eggs = {}
for _, entry in EggModels.lineup() do
	local model = EggModels.get(entry.kind)
	local extra = effects(model)
	eggs[entry.kind] = {
		kind = entry.kind,
		name = model.name,
		zone = model.zone,
		rarity = model.rarity,
		rarityColor = hex(Rarities.Info[model.rarity].color),
		boxes = exportBoxes(model.boxes),
		light = extra.light,
		particles = extra.particles,
	}
end

local pets = {}
for _, kind in PETS do
	local model = PetModels.get(kind)
	assert(model, `no pet called {kind}`)
	local limbs = {}
	for _, limb in model.limbs do
		table.insert(limbs, {
			name = limb.name,
			parent = limb.parent,
			pivot = limb.pivot,
			boxes = exportBoxes(limb.boxes),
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
	local extra = effects(model)
	pets[kind] = {
		kind = kind,
		name = model.name,
		zone = model.zone,
		rarity = model.rarity,
		skeleton = model.skeleton,
		gait = model.gait,
		hover = model.hover,
		scale = model.scale,
		wingSpread = model.wingSpread,
		move = PetAnimations.defaultMove(model.skeleton, model.gait),
		size = model.size,
		center = model.center,
		seat = model.seat,
		limbs = limbs,
		fires = fires,
		aura = model.aura and { color = hex(model.aura.color), accent = hex(model.aura.accent) },
		light = extra.light,
		particles = extra.particles,
	}
end

local zones = {}
for _, zone in Zones.List do
	table.insert(zones, { id = zone.id, name = zone.name, ground = hex(zone.ground), accent = hex(zone.accent) })
end

local rarities = {}
for name, info in Rarities.Info do
	rarities[name] = hex(info.color)
end

local data = serde.encode("json", {
	eggs = eggs,
	pets = pets,
	zones = zones,
	rarities = rarities,
	eggRadius = EggModels.RADIUS,
	moves = PetAnimations.MOVES,
})
-- The page, read afresh each time so changes to the template show on a reload.
local function build(): string
	local page = string.gsub(fs.readFile(templatePath), "/%*THUMB_DATA%*/null", function()
		return data
	end)
	if not fs.isDir("tools/out") then
		fs.writeDir("tools/out")
	end
	fs.writeFile(pagePath, page)
	return page
end
local first = build()
print(`Wrote {pagePath} ({math.floor(#first / 1024)} KB)`)

if not serve then
	return
end

if not fs.isDir(saveDir) then
	fs.writeDir(saveDir)
end

-- Serves the page, and takes each finished picture as a POST to /save/<name>.png.
net.serve(PORT, function(request)
	local path = string.gsub(request.path, "^/", "")
	if request.method == "POST" then
		local name = string.match(path, "^save/([%w%-_]+%.png)$")
		if name == nil then
			return { status = 400, body = "bad name" }
		end
		-- Pictures for checking (the egg and pet line-ups) go with the other tool output, not beside the thumbnails.
		local folder = if string.match(name, "^debug%-") then "tools/out" else saveDir
		fs.writeFile(folder .. "/" .. name, request.body)
		print(`Saved {folder}/{name} ({math.floor(#request.body / 1024)} KB)`)
		return { status = 200, body = "saved" }
	end
	-- The rider's hair (Roblox's own Pal Hair: tools/thumbnail-assets/README.md says where it came from).
	local asset = string.match(path, "^thumbnail%-assets/([%w%-]+%.%a+)$")
	if asset and fs.isFile("tools/thumbnail-assets/" .. asset) then
		local kind = if string.match(asset, "%.png$") then "image/png" else "application/json"
		return {
			status = 200,
			headers = { ["Content-Type"] = kind },
			body = fs.readFile("tools/thumbnail-assets/" .. asset),
		}
	end
	if path == "thumbnail-scenes.js" then
		return {
			status = 200,
			headers = { ["Content-Type"] = "text/javascript; charset=utf-8", ["Cache-Control"] = "no-store" },
			body = fs.readFile("tools/thumbnail-scenes.js"),
		}
	end
	if path == "" or path == "thumbnails.html" then
		return {
			status = 200,
			headers = { ["Content-Type"] = "text/html; charset=utf-8", ["Cache-Control"] = "no-store" },
			body = build(),
		}
	end
	return { status = 404, body = "not found" }
end)
print(`Serving the thumbnail studio at http://localhost:{PORT}/thumbnails.html (Ctrl+C to stop)`)
