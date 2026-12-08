--!nocheck
-- Builds a web page that plays every pet's moving animation in a loop, zone by zone, so they can be looked through
-- and judged without opening Studio: the move each pet plays when it is ridden (running flat out, flying low, swimming
-- hard: PetAnimations.runFor) and the one it plays walking about its pen (PetAnimations.defaultMove).
-- From the repository root:
--     lune run tools/pet-moves
-- writes tools/out/pet-moves/ (the page and one data file a zone) and serves it at http://localhost:8767/ until
-- stopped (Ctrl+C). Open that address in a browser. Pass --build to only write the files, without serving them, and
-- --port=<number> to serve on another port.
--
-- The moves are not worked out again in the page: this script asks Shared/PetAnimations itself where every limb is,
-- 30 times a second over a few seconds of each move, and writes those poses into the data, so the page shows exactly
-- what the game's PetAnimationController plays. Each move's few seconds are picked so its main rhythms (strides,
-- wingbeats, tail strokes) loop cleanly; slower drifts (a head looking about) are eased back to the start over the
-- last moment of the loop, so it never jumps.

local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local serde = require("@lune/serde")

local harness = require("../tests/harness")

local PetModels = harness.load("src/shared/PetModels")
local PetAnimations = harness.load("src/shared/PetAnimations")
local PetWorth = harness.load("src/shared/PetWorth")
local Rarities = harness.load("src/shared/Config/Rarities")
local Weight = harness.load("src/shared/Weight")
local Zones = harness.load("src/shared/Config/Zones")
local GolemEgg = harness.load("src/shared/Config/GolemEgg")

local templatePath = "tools/pet-moves.html"
local outDir = "tools/out/pet-moves"
local port = 8767
local serve = true
for _, arg in process.args do
	if arg == "--build" then
		serve = false
	elseif arg:match("^%-%-port=%d+$") then
		port = tonumber(arg:match("%d+"))
	end
end

-- Poses sampled per second of a move, and the shortest and longest loop (seconds).
local FPS = 30
local MIN_LOOP, MAX_LOOP = 3, 8
-- How long (seconds) the end of a loop eases back into its start.
local SEAM = 0.8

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

-- How long one loop of a move lasts: the length between MIN_LOOP and MAX_LOOP seconds over which its waves come
-- closest to finishing whole cycles, the big quick ones (strides, wingbeats) counting most. Slow waves (looking
-- about) can't loop in a few seconds and are left to the seam.
local function loopLength(waves): number
	local best, bestScore = MIN_LOOP, math.huge
	for step = 0, (MAX_LOOP - MIN_LOOP) * 100 do
		local length = MIN_LOOP + step / 100
		local score = 0
		for _, w in waves do
			local cycles = length * w.speed / (2 * math.pi)
			local off = math.abs(cycles - math.round(cycles))
			local weight = math.abs(w.size) * math.max(0, w.speed - 1.2)
			score += off * weight
		end
		-- A little nudge towards shorter loops, so equal fits pick the shortest.
		score += length * 1e-4
		if score < bestScore - 1e-9 then
			best, bestScore = length, score
		end
	end
	-- Whole frames.
	return math.round(best * FPS) / FPS
end

local CHANNEL_NAMES = { "rx", "ry", "rz", "px", "py", "pz" }

-- Every limb's pose through one loop of a move, as PetAnimations.pose gives it: for each limb and channel that
-- moves at all, its value at each frame, in thousandths (radians, or voxels for shifts).
local function bake(model, move: string)
	local waves = PetAnimations.MOVES[model.skeleton][move] or {}
	local length = loopLength(waves)
	local frames = math.round(length * FPS)
	local seam = math.min(SEAM, length / 3)
	local has = {}
	for _, limb in model.limbs do
		has[limb.name] = true
	end
	local tracks = {}
	local order = {}
	for frame = 0, frames - 1 do
		local t = frame / FPS
		local pose = PetAnimations.pose(model.skeleton, move, t, model.wingSpread, model.size[2])
		-- Over the last moment, ease into where the start of the loop is (the same pose a loop earlier).
		local into = length - t
		if into < seam then
			local before = PetAnimations.pose(model.skeleton, move, t - length, model.wingSpread, model.size[2])
			local k = 1 - into / seam
			pose = PetAnimations.blend(pose, before, k)
		end
		for limb, values in pose do
			if has[limb] then
				for channel = 1, 6 do
					local key = limb .. "." .. channel
					local track = tracks[key]
					if track == nil then
						track = { limb = limb, channel = CHANNEL_NAMES[channel], values = table.create(frames, 0) }
						tracks[key] = track
						table.insert(order, key)
					end
					track.values[frame + 1] = math.round(values[channel] * 1000)
				end
			end
		end
	end
	local list = {}
	table.sort(order)
	for _, key in order do
		local track = tracks[key]
		local moving = false
		for _, value in track.values do
			if value ~= 0 then
				moving = true
				break
			end
		end
		if moving then
			table.insert(list, { track.limb, track.channel, track.values })
		end
	end
	return { fps = FPS, length = length, frames = frames, tracks = list }
end

-- What a move looks like, in plain words, for the page.
local function describe(skeleton: string, move: string): (string, string)
	local flyer = skeleton == "Winged" or skeleton == "Dragon"
	if move == "HopRun" then
		return "Run", "Bounding in long, quick hops"
	elseif move == "HeavyRun" then
		return "Run", "Stomping along in a hurry"
	elseif move == "GallopRun" then
		return "Run", "Galloping (a true gallop)"
	elseif move == "FlyRun" then
		return "Fly", "Flying through the sky"
	elseif move == "Hop" then
		return "Hop", "Hopping"
	elseif move == "Hover" then
		return "Fly", "Hovering on the spot"
	elseif move == "Fly" then
		return "Fly", "Flying"
	elseif move == "Stomp" then
		return "Walk", "Stomping (a heavy walk)"
	elseif move == "Walk" then
		return "Walk", if skeleton == "ManyLegged" then "Scuttling" else "Walking"
	elseif move == "Swim" then
		return "Swim", "Swimming"
	elseif move == "Crawl" then
		return "Crawl", if skeleton == "Tentacled" then "Hauling along on its tentacles" else "Crawling"
	elseif move == "CrawlRun" then
		return "Crawl", "Crawling fast"
	elseif move == "Slither" then
		return "Slither", "Slithering"
	elseif move == "Run" then
		if flyer then
			return "Fly", "Flying low and fast"
		elseif skeleton == "Swimmer" or skeleton == "Serpent" then
			return "Swim", "Swimming hard"
		elseif skeleton == "Tentacled" then
			return "Crawl", "Hauling along fast on its tentacles"
		elseif skeleton == "Snake" then
			return "Slither", "Slithering fast"
		elseif skeleton == "ManyLegged" then
			return "Run", "Scuttling fast"
		elseif skeleton == "LowSlung" then
			return "Run", "Scuttling run"
		elseif skeleton == "Beast" or skeleton == "ThreeHeaded" or skeleton == "Strider" or skeleton == "Quadruped" then
			return "Run", "Galloping"
		end
		return "Run", "Running"
	end
	return move, move
end

local function exportPet(kind: string, shelved: boolean)
	local model = PetModels.get(kind)
	-- Studs per voxel at a typical weight, as Shared/PetRig draws it.
	local build = (model.size[1] * model.size[2] * model.size[3]) ^ (1 / 3) * model.scale
	local scale = model.scale * Weight.petScale(build, Weight.clean(nil))
	local limbs = {}
	local parts = 0
	for _, limb in model.limbs do
		parts += #limb.boxes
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
	local ridden = PetAnimations.runFor(model.skeleton, model.gait, model.run)
	local pen = PetAnimations.defaultMove(model.skeleton, model.gait)
	local moves = {}
	for _, entry in { { "ridden", ridden }, { "pen", pen } } do
		local kindName, label = describe(model.skeleton, entry[2])
		local baked = bake(model, entry[2])
		baked.move = entry[2]
		baked.kind = kindName
		baked.label = label
		moves[entry[1]] = baked
	end
	local rarity = model.rarity
	return {
		kind = kind,
		name = model.name,
		zone = model.zone,
		shelved = shelved,
		rarity = rarity,
		rarityColor = hex(Rarities.Info[rarity].color),
		rideSpeed = if shelved then nil else PetWorth.mountSpeed({ zone = model.zone, rarity = rarity }),
		skeleton = model.skeleton,
		gait = model.gait,
		hover = model.hover,
		scale = round(scale),
		size = model.size,
		center = model.center,
		seat = model.seat,
		seatLimb = model.seatLimb,
		parts = parts,
		limbs = limbs,
		fires = fires,
		aura = model.aura and { color = hex(model.aura.color), accent = hex(model.aura.accent) },
		light = model.light and { color = hex(model.light.color), brightness = model.light.brightness },
		particles = model.particles and { color = hex(model.particles.color), style = model.particles.style },
		moves = moves,
	}
end

-- The groups the page offers: each zone's pets, the Golem Egg's, then the shelved pets (out of the game for now).
local function build()
	local groups = {}
	local byGroup = {}
	for _, zone in Zones.List do
		local entry = { id = "zone" .. zone.id, name = zone.name, pets = {} }
		table.insert(groups, entry)
		byGroup[zone.id] = entry
	end
	local golems = { id = "golems", name = GolemEgg.NAME, pets = {} }
	table.insert(groups, golems)
	byGroup[0] = golems
	for _, kind in PetModels.all() do
		local pet = exportPet(kind, false)
		table.insert((byGroup[pet.zone] or golems).pets, pet)
	end
	-- New looks drawn for pets, to compare with them until the owner picks.
	local alternates = PetModels.alternates()
	if #alternates > 0 then
		local looks = { id = "alternates", name = "New looks", pets = {} }
		table.insert(groups, looks)
		for _, kind in alternates do
			table.insert(looks.pets, exportPet(kind, false))
		end
	end
	local shelvedKinds = PetModels.shelved()
	if #shelvedKinds > 0 then
		local shelved = { id = "shelved", name = "Shelved", pets = {} }
		table.insert(groups, shelved)
		for _, kind in shelvedKinds do
			table.insert(shelved.pets, exportPet(kind, true))
		end
	end

	if not fs.isDir("tools/out") then
		fs.writeDir("tools/out")
	end
	if not fs.isDir(outDir) then
		fs.writeDir(outDir)
	end
	local index = {}
	local total, bytes = 0, 0
	for _, group in groups do
		if #group.pets > 0 then
			local names = {}
			for _, pet in group.pets do
				table.insert(names, { kind = pet.kind, name = pet.name, rarity = pet.rarity })
			end
			table.insert(index, { id = group.id, name = group.name, pets = names })
			local data = serde.encode("json", { id = group.id, name = group.name, pets = group.pets })
			fs.writeFile(`{outDir}/{group.id}.json`, data)
			total += #group.pets
			bytes += #data
		end
	end
	local template = fs.readFile(templatePath)
	local page = string.gsub(template, "/%*PET_GROUPS%*/null", function()
		return serde.encode("json", index)
	end)
	page = '<!doctype html>\n<html lang="en">\n<meta charset="utf-8">\n'
		.. '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">\n'
		.. page
		.. "\n</html>\n"
	fs.writeFile(`{outDir}/index.html`, page)
	print(`Wrote {total} pets in {#index} groups to {outDir} ({math.floor(bytes / 1024)} KB of data)`)
end

build()

if not serve then
	return
end

local TYPES = { html = "text/html; charset=utf-8", json = "application/json" }

net.serve(port, function(request)
	local path = string.gsub(request.path, "^/", "")
	if path == "" then
		path = "index.html"
	end
	local name, extension = string.match(path, "^([%w%-_]+)%.(%a+)$")
	if name == nil or TYPES[extension] == nil or not fs.isFile(`{outDir}/{path}`) then
		return { status = 404, body = "not found" }
	end
	return {
		status = 200,
		headers = { ["Content-Type"] = TYPES[extension], ["Cache-Control"] = "no-store" },
		body = fs.readFile(`{outDir}/{path}`),
	}
end)
print(`Serving the pet moves page at http://localhost:{port}/ (Ctrl+C to stop)`)
