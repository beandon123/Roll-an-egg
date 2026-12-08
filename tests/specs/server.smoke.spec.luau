--!nocheck
-- Runs the real server script from the built place file against the stand-in for Roblox Studio (tests/studio).
-- These catch misspelled properties, wrong wiring between services, and mistakes in how the server talks to
-- players. They cannot check physics or anything else that needs the real engine.

local roblox = require("@lune/roblox")
local task = require("@lune/task")

local Studio = require("../studio")

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect
	-- Each test opens its own worlds; free them when it is done.
	harness.afterEach(Studio.closeAll)

	local place, reason = Studio.buildPlace()
	if place == nil then
		print(`SKIPPED server smoke tests: {reason}`)
		return
	end

	-- A running server with the save system replaced by an in-memory stand-in. Options:
	--     live      run as a live game rather than in Studio
	--     admins    user IDs listed as admins (Server/Config/Admins)
	--     clock     the shared server clock to start at
	--     before    called with the session just before the server script runs (to add imported models, say)
	--     weighed   roll eggs' weights as the game does (Shared/Weight); otherwise every egg and pet is of a typical
	--               weight, so the tests know how big each egg is and what it needs
	local function startServer(options)
		options = options or {}
		local session = Studio.open(place, { isServer = true, isStudio = not options.live })
		session:useFakeProfileStore()
		local server = session:service("ServerScriptService").Server
		if not options.weighed then
			local module = session:service("ReplicatedStorage").Shared.Config.Weights
			local typical = table.clone(session:require(module))
			typical.RUNWAY_ROLL = { { from = typical.TYPICAL_KG, to = typical.TYPICAL_KG, chance = 1 } }
			session:override(module, typical)
		end
		if not options.tutorial then
			-- Every player these tests start is brand new, so each would start the tutorial (Config/Tutorial): it is off
			-- unless a test asks for it.
			local module = session:service("ReplicatedStorage").Shared.Config.Tutorial
			local config = table.clone(session:require(module))
			config.ENABLED = false
			session:override(module, config)
		end
		if options.admins then
			session:override(server.Config.Admins, { UserIds = options.admins, GROUP_RANK = 255 })
		end
		if options.clock then
			session.clock = options.clock
		end
		if options.before then
			options.before(session)
		end
		session:run(server)
		return session
	end

	-- Sends an admin panel command as `player`, then lets the server run a frame (it sends what happened to the
	-- runway on its next frame). Returns the server's answer (ok, message, data).
	local function admin(session, player, command, args)
		local ok, message, data = session:remote("AdminCommand").OnServerInvoke(player, command, args)
		session:heartbeat(1 / 60)
		return ok, message, data
	end

	-- The last egg of a kind announced as dropped, or nil.
	local function lastDropped(session, kind)
		local found = nil
		for _, entry in session:sent("EggSpawned", "all") do
			if entry.args[1].kind == kind then
				found = entry.args[1]
			end
		end
		return found
	end

	local function shared(session)
		local folder = session:service("ReplicatedStorage").Shared
		return {
			EggSpec = session:require(folder.EggSpec),
			EggMotion = session:require(folder.EggMotion),
			Obstacles = session:require(folder.Obstacles),
			CycleClock = session:require(folder.CycleClock),
			Runway = session:require(folder.Runway),
			StaminaMath = session:require(folder.StaminaMath),
			Tuning = session:require(folder.Config.Tuning),
			Zones = session:require(folder.Config.Zones),
		}
	end

	local function runwayService(session)
		return session:require(session:service("ServerScriptService").Server.Services.RunwayService)
	end

	-- The server's own copy of Config/Shop: changing it (to give an item a product ID) changes the running game.
	local function shopConfig(session)
		return session:require(session:service("ReplicatedStorage").Shared.Config.Shop)
	end

	local function dataOf(session, userId)
		return session.profiles["Player_" .. userId].Data
	end

	-- The last purchase result sent to a player: { itemId, ok, message }.
	local function purchaseResult(session, player)
		local entry = session:lastSent("PurchaseResult", player)
		return entry and entry.args
	end

	local function processReceipt(session, receipt)
		return session:service("MarketplaceService").ProcessReceipt(receipt)
	end

	-- The shop ignores requests closer together than this (seconds of real time).
	local SHOP_COOLDOWN = 0.55

	-- The path a riderless egg (as described in an EggSpawned message) follows round the obstacles, and its spec.
	local function eggPath(session, egg)
		local modules = shared(session)
		local spec = modules.EggSpec.get(egg.zone, egg.rarity, egg.kg)
		local startZ = egg.startZ or spec.startZ
		local fadeZ = modules.EggSpec.fadeZ(egg.zone, startZ)
		local path = modules.Obstacles.planPath(egg.lateral, startZ, fadeZ, spec.halfLength, spec.radius, spec.tramples)
		return path, spec, startZ
	end

	-- Where an egg (as described in an EggSpawned message) is right now in the world, if nobody has steered it. (Eggs
	-- are steered in runway space; the runway winds, so world x is its centre line there plus the egg's lateral.)
	local function eggPosition(session, egg)
		local modules = shared(session)
		local path, spec, startZ = eggPath(session, egg)
		local z = modules.Runway.wrapZ(modules.EggMotion.zAt(egg.spawnTime, startZ, spec.rollSpeed, session.clock))
		local x = modules.Runway.worldX(modules.Obstacles.lateralAt(path, z), z)
		return roblox.Vector3.new(x, modules.Runway.surfaceY(z) + spec.radius, z)
	end

	-- Rides an egg for a while, steering it round every obstacle, the way a careful rider would.
	local function rideAlongPath(session, player, egg, seconds)
		local modules = shared(session)
		local _, spec, startZ = eggPath(session, egg)
		-- Eggs nobody rides roll straight through obstacles (decided 2 Dec 2026), so the rider steers round them the way
		-- riderless eggs used to (the shelved rule), or a hit would cost stamina and slow the egg.
		local config = modules.Obstacles.Config
		local passThrough = config.RIDERLESS_PASS_THROUGH
		config.RIDERLESS_PASS_THROUGH = false
		local fadeZ = modules.EggSpec.fadeZ(egg.zone, startZ)
		local path = modules.Obstacles.planPath(egg.lateral, startZ, fadeZ, spec.halfLength, spec.radius, spec.tramples)
		config.RIDERLESS_PASS_THROUGH = passThrough
		for _ = 1, math.ceil(seconds * 30) do
			session:heartbeat(1 / 30)
			local z = modules.Runway.wrapZ(modules.EggMotion.zAt(egg.spawnTime, startZ, spec.rollSpeed, session.clock))
			session:fromClient("RideLateral", player, modules.Obstacles.lateralAt(path, z))
		end
	end

	-- Drops an egg of a chosen rarity and returns its EggSpawned message.
	-- `placement` ({ z, lateral }) puts it somewhere other than a random spot at the start of its zone.
	local function dropEgg(session, zone, rarity, placement)
		session:clearSent()
		expect.truthy(runwayService(session).DropEgg(zone, rarity, nil, placement), "DropEgg")
		session:heartbeat(1 / 60)
		for _, entry in session:sent("EggSpawned", "all") do
			local egg = entry.args[1]
			if egg.zone == zone and egg.rarity == rarity then
				return egg
			end
		end
		error("the dropped egg was not announced")
	end

	-- Drops an egg, stands the player on it, and asks to mount.
	local function mount(session, player, root, zone, rarity)
		local egg = dropEgg(session, zone, rarity)
		root.Position = eggPosition(session, egg) + roblox.Vector3.new(0, 2, 0)
		session:fromClient("RequestMount", player, egg.id)
		session:heartbeat(1 / 60)
		return egg
	end

	describe("Server: starting up", function()
		it("builds no 3D views for the Index, which shows paintings, but can still build the shelved ones", function()
			local session = startServer()
			expect.falsy(
				session:service("ReplicatedStorage"):FindFirstChild("IndexScenes"),
				"the cards show painted pictures (Config/Index.PICTURES, decided 1 Dec 2026)"
			)
			-- The shelved views (Map/IndexScenes, shown with Config/Index.PICTURES = "Views"): one down a path into
			-- every zone, and the Golem Egg's sanctum.
			local IndexScenes = session:require(session:service("ServerScriptService").Server.Map.IndexScenes)
			local scenes = IndexScenes.buildAll()
			expect.equal(scenes.Parent, session:service("ReplicatedStorage"))
			local Collection = session:require(session:service("ReplicatedStorage").Shared.Collection)
			expect.equal(#scenes:GetChildren(), #Collection.Pages, "one for each Index page")
			for _, page in Collection.Pages do
				local scene = scenes:FindFirstChild(page.id)
				expect.truthy(scene and scene:IsA("Model"), page.id)
				-- How to show it: its sky, its light, and the shot: standing on the path, looking down it into the zone.
				expect.equal(typeof(scene:GetAttribute("SkyTop")), "Color3", `{page.id} sky`)
				expect.equal(typeof(scene:GetAttribute("SkyBottom")), "Color3")
				expect.equal(typeof(scene:GetAttribute("Ambient")), "Color3")
				local eye, target = scene:GetAttribute("Eye"), scene:GetAttribute("Target")
				expect.equal(typeof(eye), "Vector3")
				expect.equal(typeof(target), "Vector3")
				expect.truthy((target - eye).Unit.Z > 0.95, `{page.id} looks down the path`)
				expect.truthy(scene:GetAttribute("FieldOfView") > 20)
				-- Its ground, its cliffs and its props, every part fixed in place and
				-- out of the way; nothing a picture cannot show, and not too many parts for a picture. Far things fade
				-- into the haze: the ground far off is nearer the horizon's colour than the ground at the camera's feet.
				local count = 0
				local nearest, furthest
				for _, item in scene:GetDescendants() do
					expect.falsy(item:IsA("ParticleEmitter") or item:IsA("Light"), `{page.id}: {item.ClassName}`)
					if item:IsA("BasePart") then
						count += 1
						expect.truthy(item.Anchored and not item.CanCollide and not item.CanQuery, item:GetFullName())
						if item.Size.Y == 2 and item.Size.X >= 120 then
							if nearest == nil or item.CFrame.Position.Z < nearest.CFrame.Position.Z then
								nearest = item
							end
							if furthest == nil or item.CFrame.Position.Z > furthest.CFrame.Position.Z then
								furthest = item
							end
						end
					end
				end
				local horizon = scene:GetAttribute("SkyBottom")
				local function away(part)
					local color = part.Color
					return math.abs(color.R - horizon.R) + math.abs(color.G - horizon.G) + math.abs(color.B - horizon.B)
				end
				expect.truthy(furthest.CFrame.Position.Z > 200, `{page.id}: the ground reaches far off`)
				expect.truthy(away(furthest) < away(nearest), `{page.id}: far off fades into the haze`)
				expect.truthy(count >= 40 and count <= 700, `{page.id}: {count} parts`)
				expect.truthy(#scene:GetChildren() >= 20, `{page.id}: ground, cliffs and props`)
			end
			-- The Golem Egg's sanctum: a golem's heart over the dais, glowing runes and a halo, and no golem (the owner
			-- had the Fortress Golem taken out, 30 Nov 2026).
			local sanctum = scenes.GolemEgg
			expect.truthy(sanctum:FindFirstChild("Heart"), "the golem's heart")
			expect.falsy(sanctum:FindFirstChild("FortressGolem"), "no golem")
			local glowing = 0
			for _, part in sanctum:GetChildren() do
				if part:IsA("BasePart") and part.Material == roblox.Enum.Material.Neon then
					glowing += 1
				end
			end
			expect.truthy(glowing >= 60, `runes, halo, crystals and stars glow ({glowing})`)
		end)

		it("builds the map: zones with banks and gates, and every obstacle", function()
			local session = startServer()
			local map = session:service("Workspace"):FindFirstChild("Map")
			expect.truthy(map, "Workspace.Map")
			expect.truthy(map.Hub:IsA("Part"))
			expect.truthy(map.Spawn:IsA("SpawnLocation"))
			expect.equal(#map.Plots:GetChildren(), 8, "plots")
			local runway = shared(session).Runway
			for zoneId, zoneName in { "Forest", "Desert", "Snow", "Jungle", "Ocean", "Volcano", "Prehistoric" } do
				local zone = map:FindFirstChild(zoneName)
				expect.truthy(zone, zoneName)
				-- A level runway of studded plastic, checkered in 20-stud squares like the owner's references: a row
				-- of ground every 20 studs, its top at the runway's height, centred on the runway where it is (it
				-- winds) and reaching half a square under the banks each side, with thin squares of the second
				-- colour on every other square.
				local columns = runway.zoneWidth(zoneId) / 20 + 1
				local rows, squares = 0, 0
				for _, part in zone.Ground:GetChildren() do
					local position = part.CFrame.Position
					if part.Name == "Row" then
						rows += 1
						expect.near(position.Y + part.Size.Y / 2, runway.BASE_Y, 1e-6)
						-- Half a square past each edge (under the banks), or just to the edge where a gap drops away.
						local offset = runway.lateralOf(position.X, position.Z)
						for _, side in { -1, 1 } do
							local past = side * offset + part.Size.X / 2 - runway.zoneWidth(zoneId) / 2
							expect.truthy(
								math.abs(past - 10) < 1e-3 or math.abs(past) < 1e-3,
								`{zoneName} row past {past}`
							)
						end
						expect.truthy(part.Size.X <= columns * 20 + 1e-6, "no wider than the runway and a square")
						expect.equal(part.Material, roblox.Enum.Material.Plastic)
						expect.equal(part.TopSurface, roblox.Enum.SurfaceType.Studs)
					elseif part.Name == "Square" then
						squares += 1
						expect.near(position.Y - part.Size.Y / 2, runway.BASE_Y, 1e-6)
						expect.equal(part.CanCollide, false)
						expect.truthy(
							math.abs(runway.lateralOf(position.X, position.Z)) <= runway.zoneWidth(zoneId) / 2 + 1e-3,
							`{zoneName} square`
						)
					end
				end
				expect.equal(rows, runway.zoneLength(zoneId) / 20, zoneName .. " rows")
				expect.equal(squares, math.floor(rows * columns / 2), zoneName .. " squares")
				expect.truthy(#zone.Banks:GetChildren() > 50, zoneName .. " banks")
				expect.truthy(#zone.Backdrop:GetChildren() > 0, zoneName .. " backdrop")
				-- The arches with signs over each zone's start are shelved (Zones.GATES): a pop-up says it instead.
				expect.equal(zone:FindFirstChild("Sign"), nil, zoneName .. " has no gate")
				expect.equal(zone:FindFirstChild("SignPost"), nil, zoneName .. " has no gate posts")
			end
			-- Turned back on, the gate stands over the zone's start again, as wide as the zone, with its name and the
			-- stamina its eggs need on both faces.
			local zonesConfig = shared(session).Zones
			zonesConfig.GATES = true
			local scenery = session:require(session:service("ServerScriptService").Server.Map.Scenery)
			local shelf = roblox.Instance.new("Folder")
			scenery.buildZone(shelf, 1)
			zonesConfig.GATES = false
			local gate = shelf.Forest.Sign
			expect.equal(#gate:GetChildren(), 2, "sign faces")
			expect.equal(gate.SurfaceGui.TextLabel.Text, "FOREST")
			expect.near(gate.Size.X, runway.zoneWidth(1) + 12, 1e-6)
			shelf:Destroy()
			-- The hub stands above the runway, flat right to its front edge, and the runway begins with a short ramp
			-- down from it, as wide as the runway (decided 4 Dec 2026, from the owner's references).
			expect.near(map.Hub.CFrame.Position.Y + map.Hub.Size.Y / 2, runway.HUB_Y, 1e-6)
			expect.near(map.Hub.CFrame.Position.Z + map.Hub.Size.Z / 2, 0, 1e-6, "the hub reaches the runway")
			expect.equal(map:FindFirstChild("HubLeft"), nil, "one block of hub, no gap in it for a ramp")
			local ramp = map.Ramp
			expect.near(ramp.Size.X, runway.START_WIDTH, 1e-6)
			expect.equal(ramp.TopSurface, roblox.Enum.SurfaceType.Studs)
			local rampTop = ramp.CFrame.Position + ramp.CFrame.UpVector * ramp.Size.Y / 2
			expect.near(rampTop.Y, runway.surfaceY(rampTop.Z), 1e-3, "its slope runs from the hub to the runway")
			expect.truthy(ramp.CFrame.UpVector.Z > 0, "sloping down toward the runway")
			for _, z in { 0, runway.RAMP_LENGTH } do
				local along = (z - rampTop.Z) / ramp.CFrame.LookVector.Z
				local point = rampTop + ramp.CFrame.LookVector * along
				expect.near(point.Y, runway.surfaceY(z), 1e-3, `ramp at z = {z}`)
				expect.truthy(math.abs(along) <= ramp.Size.Z / 2 + 1e-3, `the ramp reaches z = {z}`)
			end
			-- Checkered like the runway's first row, its squares laid on the slope.
			local rampSquares = map.RampSquares:GetChildren()
			expect.truthy(#rampSquares >= 3, "checkered")
			for _, square in rampSquares do
				local position = square.CFrame.Position
				expect.truthy(runway.onRamp(position.X, position.Z), "a square on the ramp")
				expect.near(square.CFrame.UpVector.Z, ramp.CFrame.UpVector.Z, 1e-6, "lying on the slope")
				expect.equal(square.CanCollide, false)
			end
			-- The pale kerb along the hub's edge at its top, and stone under it so no gap shows from the side.
			local kerb = map.StartKerb
			expect.near(kerb.CFrame.Position.Y - kerb.Size.Y / 2, runway.HUB_Y, 1e-6)
			expect.near(kerb.CFrame.Position.Z + kerb.Size.Z / 2, 0, 1e-6, "kerb at the hub's edge")
			expect.equal(kerb.CanCollide, false)
			expect.truthy(map.RampFill:IsA("WedgePart"), "a wedge of stone under the ramp")
			-- And nothing lies over it: no part fills the space above it, from just above the paint to over the hub
			-- (the scenery ground under the cliffs once did over the first ramp, 4 Dec 2026).
			local probes = {}
			for _, x in { -runway.START_WIDTH / 2 + 4, 0, runway.START_WIDTH / 2 - 4 } do
				for _, z in { 4, runway.RAMP_LENGTH / 2, runway.RAMP_LENGTH - 4 } do
					for _, lift in { 1, 4, runway.HUB_Y + 2 - runway.surfaceY(z) } do
						table.insert(probes, roblox.Vector3.new(x, runway.surfaceY(z) + lift, z))
					end
				end
			end
			for _, part in map:GetDescendants() do
				if part:IsA("BasePart") then
					local half = part.Size / 2
					for _, probe in probes do
						local inside = part.CFrame:PointToObjectSpace(probe)
						local within = math.abs(inside.X) < half.X
							and math.abs(inside.Y) < half.Y
							and math.abs(inside.Z) < half.Z
						if within and part:IsA("WedgePart") then
							-- A wedge fills only the half of its box under its slope, which rises from its front
							-- (-Z) at the bottom to its back (+Z) at the top (as Map/Parts.triangle draws them).
							within = (inside.Y + half.Y) / part.Size.Y < (inside.Z + half.Z) / part.Size.Z
						end
						expect.falsy(within, `{part:GetFullName()} lies over the ramp at {probe}`)
					end
				end
			end

			-- One model per obstacle, tagged for the client; the ones that go off carry the parts it animates.
			local Obstacles = shared(session).Obstacles
			expect.equal(#map.Obstacles:GetChildren(), #Obstacles.all())
			-- Solid to nobody (decided 26 Nov 2026): a pet must never climb onto one or be thrown up off it.
			local solid = 0
			for _, part in map.Obstacles:GetDescendants() do
				if part:IsA("BasePart") and (part.CanCollide or part.CanQuery or part.CanTouch) then
					solid += 1
				end
			end
			expect.equal(solid, 0, "solid obstacle parts")
			for _, model in map.Obstacles:GetChildren() do
				local obstacle = Obstacles.get(model:GetAttribute("ObstacleId"))
				expect.equal(model:GetAttribute("Kind"), obstacle.kind)
				expect.truthy(#model:GetChildren() > 0, obstacle.kind .. " has parts")
				if obstacle.kind == "SandGeyser" or obstacle.kind == "LavaVent" then
					expect.truthy(model:FindFirstChild("Burst"), obstacle.kind .. " burst")
					expect.truthy(model.Vent.WarnPoint.Warn:IsA("ParticleEmitter"), obstacle.kind .. " warning")
				elseif obstacle.kind == "Flytrap" then
					expect.truthy(model:FindFirstChild("Lid") and model:FindFirstChild("Shell"), "flytrap")
				elseif obstacle.kind == "GiantTree" then
					-- Giant trees are tall (decided 25 Nov 2026: "giant trees that can be wide and tall").
					local top = 0
					for _, part in model:GetDescendants() do
						if part:IsA("BasePart") then
							top = math.max(top, part.CFrame.Position.Y + part.Size.Y / 2 - runway.BASE_Y)
						end
					end
					expect.truthy(top >= 60, `a giant tree {top} studs tall`)
				end
			end
			-- The hub: bright studded grass, checkered in squares lined up with the world grid, none of them hidden
			-- under a plot's grass.
			expect.equal(map.Hub.Material, roblox.Enum.Material.Plastic)
			expect.equal(map.Hub.TopSurface, roblox.Enum.SurfaceType.Studs)
			expect.falsy(map:FindFirstChild("Path"), "no paved path: the plaza is all grass")
			local squares = map.HubSquares:GetChildren()
			expect.truthy(#squares > 400, "checkered")
			local plotsLayout = session:require(session:service("ReplicatedStorage").Shared.Plots)
			for _, square in squares do
				local position = square.CFrame.Position
				expect.equal(square.CanCollide, false)
				expect.near(position.Y - square.Size.Y / 2, runway.HUB_Y, 1e-6)
				expect.truthy(position.Z + square.Size.Z / 2 <= 1e-6, "a square past the hub's edge")
				for index = 1, plotsLayout.COUNT do
					local x, z, sizeX, sizeZ = plotsLayout.rect(index)
					local inside = math.abs(position.X - x) + square.Size.X / 2 <= sizeX / 2 + 1e-6
						and math.abs(position.Z - z) + square.Size.Z / 2 <= sizeZ / 2 + 1e-6
					expect.falsy(inside, "a square hidden under a plot")
				end
			end
			-- Fog, set in studs: the hub crisp and clear, the runway far ahead lost in pale white-blue (no Atmosphere,
			-- which would hide it).
			local lighting = session:service("Lighting")
			expect.equal(lighting:FindFirstChildOfClass("Atmosphere"), nil)
			expect.truthy(lighting.FogStart >= 200 and lighting.FogStart <= 320, "fog starts past the hub's middle")
			expect.truthy(lighting.FogEnd >= 1200 and lighting.FogEnd <= 1800, "and hides what is far off")
			expect.truthy(lighting.FogColor.R > 0.8 and lighting.FogColor.B > 0.9, "pale white-blue")
			-- Bloom, so Neon glows; only light brighter than everyday sunlit ground blooms.
			local bloom = lighting:FindFirstChild("Bloom")
			expect.truthy(bloom and bloom:IsA("BloomEffect"), "Lighting.Bloom")
			expect.truthy(bloom.Threshold > 1, "only bright light blooms")
			-- The bright, saturated look of the owner's references: sky light in the shade, richer colours.
			expect.truthy(lighting.EnvironmentDiffuseScale > 0, "sky fills the shade")
			local grade = lighting:FindFirstChild("ColorGrade")
			expect.truthy(grade and grade:IsA("ColorCorrectionEffect"), "Lighting.ColorGrade")
			expect.truthy(grade.Saturation > 0 and grade.Saturation < 0.3, "a little more colour")
			expect.equal(session:service("Players").RespawnTime, 2)
			expect.equal(#session.warnings, 0, "warnings: " .. table.concat(session.warnings, "; "))
		end)

		it("lets only map parts big enough to notice cast shadows", function()
			-- Decided 30 Nov 2026: nine map parts in ten cast a shadow, studs and floor tiles included.
			local session = startServer()
			local Performance = session:require(session:service("ReplicatedStorage").Shared.Config.Performance)
			local map = session:service("Workspace").Map
			local parts, casting, small = 0, 0, {}
			for _, part in map:GetDescendants() do
				if part:IsA("BasePart") then
					parts += 1
					if part.CastShadow then
						casting += 1
						local size = part.Size
						if not Performance.castsShadow(size.X, size.Y, size.Z) then
							local top = part
							while top.Parent ~= map do
								top = top.Parent
							end
							small[top.Name] = (small[top.Name] or 0) + 1
						end
					end
				end
			end
			local where = {}
			for name, count in small do
				table.insert(where, `{name} {count}`)
			end
			expect.equal(#where, 0, "small parts casting shadows: " .. table.concat(where, ", "))
			expect.truthy(casting < parts * 0.6, `{casting} of {parts} parts cast shadows`)
			expect.truthy(casting > parts * 0.2, "the big ones still do")
			-- The hub's floor tiles cast none.
			expect.equal(map.HubSquares:GetChildren()[1].CastShadow, false)
		end)

		it("rolls a lineup at sunrise, and tells everyone about its Secret and rarer eggs only", function()
			for _ = 1, 4 do
				local session = startServer()
				session:heartbeat(1 / 60)
				local spawned = session:sent("EggSpawned", "all")
				expect.equal(#spawned, 7, "the first egg of each zone's lineup")
				for _, entry in session:sent("Announce", "all") do
					local text = entry.args[1]
					expect.truthy(string.find(text, "^Sunrise! Rolling today: "), text)
					expect.truthy(string.find(text, "Secret") or string.find(text, "Eternal"), text)
				end
			end
		end)

		it("creates every remote", function()
			local session = startServer()
			local remotes = session:service("ReplicatedStorage").Remotes
			for _, name in { "EggSpawned", "EggRemoved", "RideStarted", "RideEnded", "StaminaChanged", "RequestMount" } do
				expect.equal(remotes[name].ClassName, "RemoteEvent", name)
			end
			expect.equal(remotes.RideLateral.ClassName, "UnreliableRemoteEvent")
			expect.equal(remotes.GetSnapshot.ClassName, "RemoteFunction")
		end)

		it("drops eggs in every zone", function()
			local session = startServer()
			session:heartbeat(0.1, 300)
			local zonesSeen = {}
			for _, entry in session:sent("EggSpawned", "all") do
				zonesSeen[entry.args[1].zone] = true
			end
			-- Every zone but the last (its eggs take longer to come round), except the Jungle, which has no eggs until
			-- its creatures are chosen.
			local Zones = shared(session).Zones
			for zoneId = 1, #Zones.List - 1 do
				if #Zones.List[zoneId].eggs > 0 then
					expect.truthy(zonesSeen[zoneId], "zone " .. zoneId)
				else
					expect.falsy(zonesSeen[zoneId], "no eggs yet in zone " .. zoneId)
				end
			end
		end)

		it("clears eggs without riders when the runway closes", function()
			local session = startServer()
			session:heartbeat(0.1, 300)
			session:clearSent()
			-- The session starts 5 s into a cycle and the runway closes at 290 s.
			session:heartbeat(0.5, 520)
			local closures = 0
			for _, entry in session:sent("EggRemoved", "all") do
				if entry.args[2] == "Closure" then
					closures += 1
				end
			end
			expect.truthy(closures >= 10, "eggs removed by the closure: " .. closures)
		end)
	end)

	describe("Server: players", function()
		it("loads a player's data and tells them their stamina", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			local stamina = session:lastSent("StaminaChanged", player)
			expect.truthy(stamina, "StaminaChanged")
			expect.equal(stamina.args[1], 100, "value")
			expect.near(stamina.args[3], 12, 1e-6, "regen per second")
			expect.equal(stamina.args[4], 100, "max")

			local snapshot = session:remote("GetSnapshot").OnServerInvoke(player)
			expect.equal(type(snapshot.eggs), "table")
			expect.equal(snapshot.stamina.max, 100)
			expect.equal(#snapshot.inventory.eggs, 0)
			expect.equal(snapshot.inventory.eggCapacity, 2)
			expect.equal(snapshot.dollars, 0)
			expect.equal(#session.kicks, 0)
		end)

		it("gives every player a streaming focus that follows them", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			root.Position = roblox.Vector3.new(5, 13, 250)
			session:heartbeat(1 / 60)
			local focus = player.ReplicationFocus
			expect.truthy(focus and focus:IsA("Part"), "ReplicationFocus")
			expect.equal(focus.Position, root.Position)
		end)

		it("kills a character that falls off the runway", function()
			local session = startServer()
			local _, humanoid, root = session:addPlayer(1, "Tester")
			root.Position = roblox.Vector3.new(80, -200, 300)
			-- The fall check runs on its own loop four times a second.
			task.wait(0.8)
			expect.equal(humanoid.Health, 0)
		end)
	end)

	describe("Server: riding", function()
		it("lets a player ride an egg to a claim and saves it", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			local egg = mount(session, player, root, 1, "Common")
			local started = session:lastSent("RideStarted", player)
			expect.truthy(started, "RideStarted")
			expect.equal(started.args[1], egg.id)
			expect.equal(started.args[2].claimTime, 5)
			expect.near(started.args[2].drain, 8)
			expect.equal(session:lastSent("EggMounted", "all").args[2], 1)

			-- While riding, the streaming focus rides the egg, not the character the server last saw.
			root.Position = roblox.Vector3.new(0, 13, -100)
			session:heartbeat(0.5)
			expect.near(player.ReplicationFocus.Position.Z, eggPosition(session, egg).Z, 1e-3)

			-- The claim: the egg is saved straight away, and everyone is told it is taken.
			rideAlongPath(session, player, egg, 5)
			local claimed = session:lastSent("EggClaimed", "all")
			expect.truthy(claimed, "EggClaimed")
			expect.equal(claimed.args[1], egg.id)
			expect.equal(claimed.args[2], 1, "claimed by")
			expect.equal(claimed.args[3], "Common")
			expect.equal(claimed.args[4], egg.kind)

			-- The player is still on the egg, rolling, and pays no stamina for it, so they do not look tired.
			expect.equal(#session:sent("RideEnded", player), 0)
			expect.truthy(session:lastSent("StaminaChanged", player).args[3] > 0, "stamina regenerates")
			expect.equal(player:GetAttribute(shared(session).StaminaMath.RUNS_OUT_AT), nil)
			rideAlongPath(session, player, egg, 3)
			expect.equal(#session:sent("RideEnded", player), 0)

			-- Jumping off: the egg disappears at once.
			session:fromClient("RequestDismount", player)
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("RideEnded", player).args[1], "Dismount")
			local removed
			for _, entry in session:sent("EggRemoved", "all") do
				if entry.args[1] == egg.id then
					removed = entry
				end
			end
			expect.equal(removed.args[2], "Claimed")
			expect.equal(removed.args[3], 1, "claimed by")
			local inventory = session:lastSent("InventoryChanged", player).args[1]
			expect.equal(#inventory.eggs, 1)
			expect.equal(inventory.eggs[1].kind, egg.kind)

			local data = session.profiles.Player_1.Data
			expect.equal(#data.Eggs, 1)
			expect.equal(data.Eggs[1].zone, 1)
			expect.equal(data.Eggs[1].rarity, "Common")
			expect.equal(data.Eggs[1].kind, egg.kind)
			expect.truthy(egg.kind == "Leafy" or egg.kind == "Cottontail", "a Forest Common egg: " .. egg.kind)
			expect.truthy(data.Eggs[1].uid, "uid")
			expect.equal(data.Stats.EggsClaimed, 1)

			-- Leaving saves the data.
			session:fire(session:service("Players"), "PlayerRemoving", player)
			expect.equal(#session.saved.Player_1.Eggs, 1)
		end)

		it("ignores mount requests from far away and nonsense arguments", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local egg = dropEgg(session, 3, "Uncommon")

			-- The player is still at the hub, 1,300 studs from a Snow egg.
			session:fromClient("RequestMount", player, egg.id)
			session:fromClient("RequestMount", player, "abc")
			session:fromClient("RequestMount", player, nil)
			session:fromClient("RequestMount", player, 0 / 0)
			session:fromClient("RequestMount", player, {})
			session:fromClient("RideLateral", player, "left")
			session:fromClient("RideLateral", player, 5)
			session:fromClient("RequestDismount", player)
			admin(session, player, 42)
			admin(session, player, "DropEgg", "MossStag")
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("RideStarted"), 0)
			expect.equal(#session:sent("EggLateral"), 0)
		end)

		it("throws off a rider who runs out of stamina; the egg bounces, cracks, and comes back", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local egg = mount(session, player, root, 1, "Epic") -- needs 200 stamina; the player has 100
			expect.truthy(session:lastSent("RideStarted", player), "RideStarted")

			-- Every device is told when the stamina will run out, to show the rider tiring.
			local runsOutAt = shared(session).StaminaMath.RUNS_OUT_AT
			expect.near(
				player:GetAttribute(runsOutAt),
				session:lastSent("RideStarted", player).args[2].startTime + 7.5,
				1e-6
			)

			-- Steering clear of the obstacles, the stamina runs out after 7.5 s.
			rideAlongPath(session, player, egg, 8)
			expect.equal(session:lastSent("RideEnded", player).args[1], "ThrownOff")
			expect.equal(player:GetAttribute(runsOutAt), nil)
			local left = session:lastSent("EggLeft", "all")
			expect.equal(left.args[1], egg.id)
			expect.equal(left.args[4], true, "cracking")
			expect.equal(#session.profiles.Player_1.Data.Eggs, 0)

			local tuning = shared(session).Tuning
			session:clearSent()
			session:heartbeat(0.1, math.ceil((tuning.CRACK_BOUNCE_TIME + tuning.EGG_RESPAWN_DELAY) * 10) + 2)
			local cracked
			for _, entry in session:sent("EggRemoved", "all") do
				if entry.args[1] == egg.id then
					cracked = entry
				end
			end
			expect.equal(cracked.args[2], "Cracked")
			expect.truthy(lastDropped(session, egg.kind), "the same egg is back at the start of the Forest")
		end)

		it("relays steering to everyone", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local egg = mount(session, player, root, 1, "Common")

			session:heartbeat(0.5)
			session:fromClient("RideLateral", player, egg.lateral * 0.9)
			local first = session:lastSent("EggLateral", "all")
			expect.truthy(first, "EggLateral")
			expect.equal(first.args[1], egg.id)

			-- A move towards the middle, well within the rider's Agility, is relayed exactly.
			session:heartbeat(0.5)
			local target = first.args[2] - 3 * (if first.args[2] >= 0 then 1 else -1)
			session:fromClient("RideLateral", player, target)
			expect.near(session:lastSent("EggLateral", "all").args[2], target, 1e-6)

			-- Reports arriving faster than 30 a second are dropped.
			session:fromClient("RideLateral", player, target + 1)
			expect.equal(#session:sent("EggLateral", "all"), 2)
		end)

		it("checks the obstacle hits a rider reports, and only slows riders who hit lava", function()
			local session = startServer()
			local player, humanoid, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			runwayService(session).SetMaxStamina(player, 1e9)
			local modules = shared(session)
			-- A lava pool well into the Volcano zone, with a row of obstacles before it.
			local lava
			for _, obstacle in modules.Obstacles.all() do
				if obstacle.kind == "LavaPool" and obstacle.z > modules.Runway.zoneStartZ(6) + 200 then
					lava = obstacle
					break
				end
			end
			local rowsBefore = modules.Obstacles.rowsBetween(lava.z - 200, lava.row.zMin - 0.01)
			local before = rowsBefore[#rowsBefore]
			if before == lava.row then
				before = rowsBefore[#rowsBefore - 1]
			end

			-- Get on a Volcano egg a few seconds before it reaches the lava pool. It starts in the pool's lane, so
			-- however wide the zone, the rider has only a short way to steer once past the row before it.
			local egg = dropEgg(session, 6, "Rare", { lateral = lava.x })
			local path, spec, startZ = eggPath(session, egg)
			local arrive = egg.spawnTime + (lava.z - startZ) / spec.rollSpeed
			while session.clock < arrive - 3 do
				session:heartbeat(1 / 10)
			end
			root.Position = eggPosition(session, egg) + roblox.Vector3.new(0, 2, 0)
			session:fromClient("RequestMount", player, egg.id)
			session:heartbeat(1 / 60)
			expect.truthy(session:lastSent("RideStarted", player), "riding")

			-- A report from far away, or of nonsense, is ignored.
			session:fromClient("ReportHit", player, lava.id)
			session:fromClient("ReportHit", player, "nonsense")
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("ObstacleHit", player), 0)

			-- Eggs nobody rides roll straight through obstacles (decided 2 Dec 2026), so this one may be in the row
			-- before the pool: the rider steers round what is still ahead of it there, as riderless eggs used to.
			local mountZ = modules.EggMotion.zAt(egg.spawnTime, startZ, spec.rollSpeed, session.clock)
			local passThrough = modules.Obstacles.Config.RIDERLESS_PASS_THROUGH
			modules.Obstacles.Config.RIDERLESS_PASS_THROUGH = false
			local dodge = modules.Obstacles.planPath(path.lane, mountZ, lava.z, spec.halfLength, spec.radius)
			modules.Obstacles.Config.RIDERLESS_PASS_THROUGH = passThrough

			-- Steer into the pool once past the row before it (the server only lets the egg move as fast as the
			-- rider's Agility allows), and report the hit as soon as the egg touches it.
			local clearZ = before.zMax + spec.radius + 0.5
			while session.clock < arrive - 0.3 do
				session:heartbeat(1 / 30)
				local z = modules.EggMotion.zAt(egg.spawnTime, startZ, spec.rollSpeed, session.clock)
				local steer = if z > clearZ then lava.x else modules.Obstacles.lateralAt(dodge, z)
				session:fromClient("RideLateral", player, steer)
			end
			session:fromClient("ReportHit", player, lava.id)
			session:heartbeat(1 / 60)
			local hit = session:lastSent("ObstacleHit", player)
			expect.truthy(hit, "ObstacleHit")
			expect.equal(hit.args[1], lava.id)
			expect.equal(hit.args[2], "Slow")
			expect.equal(session:lastSent("RideEnded", player), nil, "still riding")
			expect.equal(humanoid.Health, 100)
			-- Everyone is told the egg slows down, so every device draws it in the same place.
			local slowed = session:lastSent("EggSlowed", "all")
			expect.truthy(slowed, "EggSlowed")
			expect.equal(slowed.args[1], egg.id)
			expect.near(slowed.args[2].duration, modules.Tuning.HIT_EFFECTS.Slow.slow)
			-- And that the pool sinks away, for everyone (decided 26 Nov 2026).
			local knocked = session:lastSent("ObstacleKnocked", "all")
			expect.truthy(knocked, "ObstacleKnocked")
			expect.equal(knocked.args[1], lava.original)
		end)

		it("never kills a player standing in lava", function()
			local session = startServer()
			local _, humanoid, root = session:addPlayer(1, "Tester")
			local modules = shared(session)
			local lava
			for _, obstacle in modules.Obstacles.all() do
				if obstacle.kind == "LavaPool" then
					lava = obstacle
					break
				end
			end
			root.Position = roblox.Vector3.new(modules.Runway.worldX(lava.x, lava.z), modules.Runway.BASE_Y + 3, lava.z)
			task.wait(0.6)
			expect.equal(humanoid.Health, 100)
		end)

		it("frees the egg when its rider dies or hops off", function()
			local session = startServer()
			local player, humanoid, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			local first = mount(session, player, root, 1, "Rare")
			session:fire(humanoid, "Died")
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("RideEnded", player).args[1], "Died")
			expect.equal(session:lastSent("EggLeft", "all").args[1], first.id)

			-- The server ignores mount requests that come less than 0.2 s apart.
			session:heartbeat(0.5)
			local second = mount(session, player, root, 1, "Rare")
			session:fromClient("RequestDismount", player)
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("RideEnded", player).args[1], "Dismount")
			expect.equal(session:lastSent("EggLeft", "all").args[1], second.id)
		end)

		-- Rides a Forest egg into the side of the runway once it is a few studs into the stretch `pick` returns (a
		-- bank, or a gap), steering toward the side the egg is already nearer. Returns what happened first: "Edge"
		-- (it bounced off the side), "Obstacle" (something got in the way first), or a RideEnded reason.
		local function steerIntoSide(session, player, root, pick)
			local modules = shared(session)
			runwayService(session).SetMaxStamina(player, 1e9)
			local egg = dropEgg(session, 1, "Legendary")
			local side = if egg.lateral >= 0 then 1 else -1
			local startZ = pick(modules.Runway, side)
			while eggPosition(session, egg).Z < startZ + 8 do
				session:heartbeat(0.1)
			end
			root.Position = eggPosition(session, egg) + roblox.Vector3.new(0, 2, 0)
			session:fromClient("RequestMount", player, egg.id)
			session:heartbeat(1 / 60)
			expect.truthy(session:lastSent("RideStarted", player), "on the egg")
			for _ = 1, 100 do
				session:heartbeat(0.05)
				session:fromClient("RideLateral", player, side * 999)
				local ended = session:lastSent("RideEnded", player)
				if ended then
					return ended.args[1]
				elseif session:lastSent("EdgeHit", player) then
					return "Edge"
				elseif session:lastSent("ObstacleHit", player) then
					return "Obstacle"
				end
			end
			error("never reached the side")
		end

		local function firstGapStart(runway, side)
			for _, gap in runway.wallGaps(1) do
				if gap.side == side then
					return gap.startZ
				end
			end
			error("no gap")
		end

		it("bounces a rider's egg off a bank, and never kills them", function()
			local session = startServer()
			local player, humanoid, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			-- The banks in front of the first gap.
			local happened = steerIntoSide(session, player, root, function(runway, side)
				return firstGapStart(runway, side) - 60
			end)
			expect.truthy(happened == "Edge" or happened == "Obstacle", happened)
			if happened == "Edge" then
				local edge = session:lastSent("EdgeHit", player)
				expect.equal(typeof(edge.args[1]), "number")
				expect.truthy(session:lastSent("EggLateral", "all"), "everyone sees it bounce")
			end
			task.wait(0.5)
			expect.equal(humanoid.Health, 100)
			expect.truthy(runwayService(session).IsRiding(player), "still riding")
		end)

		it("sends a rider's egg over the edge at a gap: the ride ends, and everyone sees the egg fall", function()
			-- Decided 25 Nov 2026: no railings; "player should be able to fall off and die". (The rider's own device
			-- throws them out over the drop: see the client's tests.)
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			-- The widest gap on that side, so the egg reaches the edge before it is past it.
			local happened = steerIntoSide(session, player, root, function(runway, side)
				local widest
				for _, gap in runway.wallGaps(1) do
					if gap.side == side and (widest == nil or gap.endZ - gap.startZ > widest.endZ - widest.startZ) then
						widest = gap
					end
				end
				return widest.startZ
			end)
			expect.truthy(happened == "FellOff" or happened == "Obstacle", happened)
			if happened == "FellOff" then
				expect.equal(session:lastSent("EggRemoved", "all").args[2], "Fell")
				expect.falsy(runwayService(session).IsRiding(player), "off the egg")
			end
		end)

		it("checks the side-of-the-runway hits a rider's device reports", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			mount(session, player, root, 1, "Common")
			expect.truthy(session:lastSent("RideStarted", player), "riding")
			-- Steered to the middle of the runway (the server only lets it move as fast as the rider can steer), then
			-- a report of the side: not believed.
			for _ = 1, 30 do
				session:heartbeat(0.1)
				session:fromClient("RideLateral", player, 0)
			end
			session:fromClient("ReportEdge", player)
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("EdgeHit", player), nil)
		end)

		it("keeps a rider going far past where the runway used to end", function()
			local session = startServer()
			local player, humanoid, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			runwayService(session).SetMaxStamina(player, 1e9)
			local egg = mount(session, player, root, 7, "Eternal")
			expect.truthy(session:lastSent("RideStarted", player), "on the egg")
			-- 100 s on the fastest egg: from the start of the last zone right through it and past the end of the loop,
			-- where the rider is carried back. This test is about the loop, so the obstacles are moved out of the way
			-- (dodging them is tested elsewhere: a path planned for an egg nobody rides swerves faster than a rider
			-- can steer); the rider just holds their lane, keeping well clear of the walls where they bend in.
			local seconds = 100
			local modules = shared(session)
			modules.Obstacles.hitAt = function()
				return nil
			end
			modules.Obstacles.activeAround = function()
				return false
			end
			local spec = modules.EggSpec.get(7, "Eternal")
			local function rolledZ()
				return modules.EggMotion.zAt(egg.spawnTime, egg.startZ, spec.rollSpeed, session.clock)
			end
			local fromZ = rolledZ()
			local at = eggPosition(session, egg)
			local lane = modules.Runway.mountLateral(modules.Runway.lateralOf(at.X, at.Z), spec.halfLength, at.Z)
			expect.truthy(fromZ + spec.rollSpeed * seconds > modules.Runway.LOOP_END, "past the end of the loop")
			local carriedBack = false
			local lastZ = fromZ
			for _ = 1, seconds * 30 do
				local z = modules.Runway.wrapZ(rolledZ())
				carriedBack = carriedBack or z < lastZ
				lastZ = z
				local low, high = modules.Runway.lateralRange(spec.halfLength, z)
				session:fromClient("RideLateral", player, math.clamp(lane, low + 3, high - 3))
				session:heartbeat(1 / 30)
			end
			expect.truthy(carriedBack, "carried back one loop")
			local ended = session:lastSent("RideEnded", player)
			expect.equal(ended, nil, if ended then "ride ended: " .. ended.args[1] else "")
			expect.equal(humanoid.Health, 100)
			local runway = shared(session).Runway
			local z = player.ReplicationFocus.Position.Z
			expect.truthy(
				z >= runway.FINAL_ZONE_START and z < runway.LOOP_END,
				"the focus follows the egg round the loop"
			)
			expect.equal(session:lastSent("EggClaimed", "all").args[1], egg.id, "claimed on the way")
		end)

		it("kills a player left on the runway on foot without an egg, but not one riding a pet", function()
			local session = startServer()
			local tuning = shared(session).Tuning
			local _, leaper, leaperRoot = session:addPlayer(1, "Leaper")
			local _, idler, idlerRoot = session:addPlayer(2, "Idler")
			session:heartbeat(1 / 60)
			leaperRoot.Position = roblox.Vector3.new(0, 40, 60)
			idlerRoot.Position = roblox.Vector3.new(0, 13, -100) -- at the hub
			session:heartbeat(0.5, math.floor(tuning.LEAP_TIME * 2))
			expect.equal(leaper.Health, 100, "still has time to land")
			session:heartbeat(0.5, math.ceil(tuning.LEAP_SERVER_GRACE * 2) + 2)
			expect.equal(leaper.Health, 0)
			expect.equal(idler.Health, 100)
		end)
	end)

	describe("Server: revives", function()
		-- A player in the air over the runway who has just missed their leap.
		local function missed(session, revives)
			local player, humanoid, root = session:addPlayer(1, "Faller")
			session:heartbeat(1 / 60)
			dataOf(session, 1).Revives = revives
			root.Position = roblox.Vector3.new(0, 14, 60)
			session:fromClient("MissedLeap", player)
			return player, humanoid, root
		end

		it("holds a player who missed their leap while they decide, and uses a revive when they say yes", function()
			local session = startServer()
			local tuning = shared(session).Tuning
			local start = session.clock
			local player, humanoid = missed(session, 2)
			local offer = session:lastSent("ReviveOffer", player)
			expect.near(offer.args[1], start + 1 / 60 + tuning.REVIVE_OFFER_TIME, 0.05)

			-- Longer than a leap would be allowed: still there, waiting for an answer.
			session:heartbeat(0.5, math.floor(tuning.REVIVE_OFFER_TIME * 2) - 1)
			expect.equal(humanoid.Health, 100)

			session:fromClient("UseRevive", player)
			expect.equal(dataOf(session, 1).Revives, 1)
			expect.equal(session:lastSent("Revived", player).args[1], 1)
			-- A fresh leap: the usual time to land, then back to the hub.
			session:heartbeat(0.5, math.floor(tuning.LEAP_TIME * 2))
			expect.equal(humanoid.Health, 100)
			session:heartbeat(0.5, math.ceil(tuning.LEAP_SERVER_GRACE * 2) + 2)
			expect.equal(humanoid.Health, 0)
		end)

		it("sends a player back to the hub who has no revive, says no, or lets the time run out", function()
			local session = startServer()
			local player, humanoid = missed(session, 0)
			expect.equal(session:lastSent("ReviveOffer", player).args[1], nil, "nothing to offer")
			session:fromClient("UseRevive", player)
			expect.falsy(session:lastSent("Revived", player), "nothing used")

			session = startServer()
			player, humanoid = missed(session, 1)
			session:fromClient("DeclineRevive", player)
			expect.equal(humanoid.Health, 0)
			expect.equal(dataOf(session, 1).Revives, 1, "kept for next time")

			session = startServer()
			local tuning = shared(session).Tuning
			player, humanoid = missed(session, 1)
			session:heartbeat(0.5, math.ceil((tuning.REVIVE_OFFER_TIME + tuning.LEAP_SERVER_GRACE) * 2) + 1)
			expect.equal(humanoid.Health, 0)
			session:fromClient("UseRevive", player)
			expect.equal(dataOf(session, 1).Revives, 1, "too late")
		end)

		it("offers a revive to a player who fell off the edge into the chasm at a gap", function()
			-- Decided 25 Nov 2026: anyone can fall off the edge at a gap; it is like a missed leap.
			local session = startServer()
			local runway = shared(session).Runway
			local tuning = shared(session).Tuning
			local player, humanoid, root = session:addPlayer(1, "Faller")
			session:heartbeat(1 / 60)
			dataOf(session, 1).Revives = 1
			local gap = runway.wallGaps(1)[1]
			local z = (gap.startZ + gap.endZ) / 2
			local lateral = gap.side * (runway.zoneWidth(1) / 2 + 20)
			root.Position = roblox.Vector3.new(runway.worldX(lateral, z), runway.BASE_Y - tuning.FALL_OFF_DROP - 1, z)
			session:fromClient("MissedLeap", player)
			expect.equal(typeof(session:lastSent("ReviveOffer", player).args[1]), "number", "offered")
			session:fromClient("UseRevive", player)
			expect.equal(dataOf(session, 1).Revives, 0)
			expect.equal(humanoid.Health, 100)
		end)

		it("sends a player who falls into a chasm back to the hub, if their own device has not", function()
			local session = startServer()
			local runway = shared(session).Runway
			local tuning = shared(session).Tuning
			local _, humanoid, root = session:addPlayer(1, "Faller")
			session:heartbeat(1 / 60)
			local gap = runway.wallGaps(1)[1]
			local z = (gap.startZ + gap.endZ) / 2
			local lateral = gap.side * (runway.zoneWidth(1) / 2 + 20)
			root.Position = roblox.Vector3.new(runway.worldX(lateral, z), runway.BASE_Y - tuning.FALL_KILL_DEPTH - 5, z)
			-- MapService looks every quarter of a second (of real time, in the stand-in).
			task.wait(0.6)
			session:heartbeat(1 / 60)
			expect.equal(humanoid.Health, 0)
		end)

		it("offers nothing to a player in the hub", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Walker")
			session:heartbeat(1 / 60)
			dataOf(session, 1).Revives = 3
			root.Position = roblox.Vector3.new(0, 13, -100)
			session:fromClient("MissedLeap", player)
			expect.equal(session:lastSent("ReviveOffer", player).args[1], nil)
			session:fromClient("UseRevive", player)
			expect.equal(dataOf(session, 1).Revives, 3)
		end)
	end)

	describe("Server: plots, pens and pets", function()
		local function services(session)
			local folder = session:service("ServerScriptService").Server.Services
			return session:require(folder.InventoryService),
				session:require(folder.PlotService),
				session:require(folder.MountService)
		end

		local function plotModel(session, index)
			return session:service("Workspace").Map.Plots["Plot" .. index]
		end

		local function plots(session)
			return session:require(session:service("ReplicatedStorage").Shared.Plots)
		end

		-- Stands the player's character in their pen, at (inward, along), facing up the plot.
		local function lastNotice(session, player)
			local notice = session:lastSent("Notice", player)
			return if notice then notice.args[1] else ""
		end

		it("gives each player a plot with an open pen and an upgrade button, and frees it when they leave", function()
			local session = startServer()
			local first = session:addPlayer(1, "Tester")
			local second = session:addPlayer(2, "Other")
			session:heartbeat(1 / 60)
			local _, PlotService = services(session)
			expect.equal(PlotService.GetPlot(first), 1)
			expect.equal(PlotService.GetPlot(second), 2)
			local plot = plotModel(session, 1)
			expect.equal(plot:GetAttribute("Owner"), 1)
			expect.equal(plot:GetAttribute("OwnerName"), "Tester")
			expect.equal(plot:GetAttribute("PenLevel"), 1)
			-- No name board over the gate (taken off at the owner's request, 5 Dec 2026): just the two posts.
			expect.equal(plot:FindFirstChild("Sign"), nil)
			local posts = 0
			for _, child in plot:GetChildren() do
				if child.Name == "GatePost" then
					posts += 1
				end
			end
			expect.equal(posts, 2)
			expect.near(plot.Pen.Floor.Size.X, plots(session).penWidth(1))
			expect.equal(plot:GetAttribute("PenLook"), "Starter Pen")
			expect.equal(plot.Pen.Floor.Material, roblox.Enum.Material.Plastic, "a sandy, studded floor")
			expect.equal(plot.UpgradeButton.Board.Price.Look.Text, "Next: Farm Pen")
			expect.falsy(plot:FindFirstChild("Nests"), "no nests: eggs go anywhere")
			local prompt = plot.UpgradeButton.Pad.Upgrade
			expect.truthy(prompt:IsA("ProximityPrompt"))
			expect.equal(plot.UpgradeButton.Pad.Material, roblox.Enum.Material.Neon)
			expect.equal(prompt.ObjectText, "$750")
			expect.equal(plotModel(session, 3):GetAttribute("Owner"), 0)

			session:fire(session:service("Players"), "PlayerRemoving", first)
			expect.equal(plot:GetAttribute("Owner"), 0)
			expect.equal(plot:GetAttribute("OwnerName"), "")
		end)

		it(
			"puts on a show for a pen that grows while its owner plays, not for the one put up as they arrive",
			function()
				local session = startServer({
					before = function(opened)
						opened.saved.Player_1 = { PenLevel = 4, Dollars = 250000 }
					end,
				})
				local player = session:addPlayer(1, "Tester")
				session:heartbeat(1 / 60)
				local plot = plotModel(session, 1)
				expect.equal(plot:GetAttribute("PenLevel"), 4)
				expect.equal(plot:GetAttribute("PenUpgradedAt"), nil, "their saved pen, put up as they arrive")

				session:fire(plot.UpgradeButton.Pad.Upgrade, "Triggered", player)
				expect.equal(plot:GetAttribute("PenLevel"), 5)
				expect.equal(plot:GetAttribute("PenUpgradedAt"), session.clock)

				-- Handed back when they leave: the mark goes with them.
				session:fire(session:service("Players"), "PlayerRemoving", player)
				expect.equal(plot:GetAttribute("PenUpgradedAt"), nil)
			end
		)

		it("sends players to their plot when they respawn", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local character = roblox.Instance.new("Model")
			local humanoid = roblox.Instance.new("Humanoid")
			humanoid.Parent = character
			local root = roblox.Instance.new("Part")
			root.Name = "HumanoidRootPart"
			root.Parent = character
			character.Parent = session:service("Workspace")
			session:fire(player, "CharacterAdded", character)
			task.wait()
			local x, z = plots(session).spawnPoint(1)
			expect.near(root.CFrame.Position.X, x, 1e-3)
			expect.near(root.CFrame.Position.Z, z, 1e-3)
		end)

		it(
			"puts an egg down at the spot the player clicks in their pen, where it grows, waits and is opened",
			function()
				local session = startServer()
				local player = session:addPlayer(1, "Tester")
				session:heartbeat(1 / 60)
				local InventoryService = services(session)
				InventoryService.AddEgg(player, 1, "Common", "Leafy", nil, 50000)
				local data = session.profiles.Player_1.Data
				local uid = data.Eggs[1].uid

				-- A spot outside their pen (another player's plot), or no spot at all: nothing happens but a hint.
				local otherX, otherZ = plots(session).point(2, 30, 10)
				session:fromClient("PlaceEgg", player, uid, otherX, otherZ)
				expect.equal(#data.Hatching, 0)
				expect.truthy(string.find(lastNotice(session, player), "inside your pen"), lastNotice(session, player))
				session:heartbeat(0.3)
				session:fromClient("PlaceEgg", player, uid)
				session:fromClient("PlaceEgg", player, uid, 0 / 0, 5)
				expect.equal(#data.Hatching, 0)

				-- A spot in their own pen: it goes down there, wherever the player is standing.
				local spotX, spotZ = plots(session).point(1, 30, 10)
				session:heartbeat(0.3)
				session:fromClient("PlaceEgg", player, uid, spotX, spotZ)
				expect.equal(#data.Eggs, 0)
				local entry = data.Hatching[1]
				expect.near(entry.along, 10, 1e-6)
				expect.near(entry.inward, 30, 1e-6)
				local egg = plotModel(session, 1).Eggs["Egg_" .. uid]
				expect.equal(egg:GetAttribute("EggKind"), "Leafy")
				expect.equal(egg:GetAttribute("EggName"), "Leafy Egg")
				-- Skip Growth at the egg: there, but off until the owner's device turns it on (HatchController).
				local skip = egg.Bed:FindFirstChild("Skip")
				expect.truthy(skip and skip:IsA("ProximityPrompt"), "a Skip Growth prompt")
				expect.equal(skip.Enabled, false)
				local x, z = plots(session).point(1, entry.inward, entry.along)
				expect.near(egg.Bed.CFrame.Position.X, x, 1e-3)
				expect.near(egg.Bed.CFrame.Position.Z, z, 1e-3)
				expect.equal(#session:lastSent("InventoryChanged", player).args[1].hatching, 1)

				-- A typical Forest Common egg takes 10 seconds to grow; opening it before then does nothing but a hint.
				session:heartbeat(1, 9)
				session:fromClient("OpenEgg", player, uid)
				expect.equal(#data.Pets, 0)
				expect.equal(lastNotice(session, player), "This egg is still growing")
				-- Once grown it waits, ready, until the player opens it (hatching is manual).
				session:heartbeat(1, 2)
				task.wait(0.6)
				expect.equal(#data.Pets, 0, "not by itself")
				expect.equal(#data.Hatching, 1)
				-- The Open prompt at the egg works for its owner only.
				local other = session:addPlayer(2, "Other")
				session:heartbeat(1 / 60)
				session:fire(egg.Bed.Open, "Triggered", other)
				expect.equal(#data.Pets, 0, "not someone else's")
				session:fire(egg.Bed.Open, "Triggered", player)
				expect.equal(#data.Pets, 1)
				expect.equal(#data.Hatching, 0)
				local pet = data.Pets[1]
				expect.equal(pet.kind, "Squirrel")
				expect.truthy(pet.variant, "a variant")
				expect.equal(pet.inPen, true)
				expect.equal(session:lastSent("PetHatched", player).args[1].kind, "Squirrel")
				expect.truthy(egg:GetAttribute("HatchedAt"), "hatching where it lies")
				expect.equal(egg:GetAttribute("HatchedPet"), `Squirrel:{pet.variant}:{pet.kg}`, "with its pet")
				expect.equal(egg:GetAttribute("HatchedRarity"), pet.rarity)
				expect.equal(plotModel(session, 1):GetAttribute("Pets"), `Squirrel:{pet.variant}:{pet.kg}`)
			end
		)

		it("puts claimed eggs in the player's Roblox inventory, one tool per stack of eggs exactly the same", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local InventoryService = services(session)
			local backpack = player:FindFirstChildOfClass("Backpack")
			-- The egg tools, by name.
			local function eggTools()
				local tools = {}
				for _, tool in backpack:GetChildren() do
					if tool:IsA("Tool") and tool:GetAttribute("EggKind") then
						tools[tool.Name] = tool
					end
				end
				return tools
			end
			expect.equal(next(eggTools()), nil, "no eggs, no tools")

			InventoryService.AddEgg(player, 1, "Common", "Leafy", nil, 50000)
			InventoryService.AddEgg(player, 1, "Rare", "Toadstool", nil, 1200)
			InventoryService.AddEgg(player, 1, "Rare", "Toadstool", nil, 1200)
			-- Another weight, or a mutation, makes a stack of its own (decided 5 Dec 2026).
			InventoryService.AddEgg(player, 1, "Rare", "Toadstool", nil, 5_000_000)
			InventoryService.AddEgg(player, 1, "Rare", "Toadstool", nil, 1200, "Molten")
			local tools = eggTools()
			local count = 0
			for _ in tools do
				count += 1
			end
			expect.equal(count, 4, "four stacks")
			local leafyTool = tools["Leafy Egg (50K kg)"]
			local pair = tools["Mushroom Egg (1.2K kg) x2"]
			local giant = tools["Mushroom Egg (5M kg)"]
			local molten = tools["Molten Mushroom Egg (1.2K kg)"]
			expect.truthy(leafyTool and pair and giant and molten, "each stack's tool, named for it")
			expect.equal(pair:GetAttribute("EggCount"), 2)
			expect.equal(pair:GetAttribute("EggKind"), "Toadstool")
			expect.equal(pair:GetAttribute("EggKg"), 1200)
			expect.equal(molten:GetAttribute("EggVariant"), "Molten")
			expect.equal(pair:GetAttribute("EggVariant"), "")
			expect.equal(leafyTool.CanBeDropped, false)
			-- Held upright: the egg's top (its model's +X) points up out of the fist (+Y in the grip's frame), and its
			-- bottom sits in the palm.
			for _, tool in tools do
				local held = tool.Grip:Inverse()
				expect.near(held.RightVector.Y, 1, 1e-6, `{tool.Name} upright`)
				expect.truthy(held.Position.Y > 0, `{tool.Name} above the fist`)
			end
			-- As big as its weight makes it: the giant egg's blocks spread wider than the light one's.
			local function spread(tool)
				local root = tool:FindFirstChild("Handle")
				local far = 0
				for _, part in root:GetChildren() do
					if part:IsA("BasePart") then
						far = math.max(far, (part.CFrame.Position - root.CFrame.Position).Magnitude)
					end
				end
				return far
			end
			expect.truthy(spread(giant) > spread(pair) * 1.3, "a giant egg is a handful")
			-- The egg itself is in the player's hand: its model, welded to the handle.
			local handle = leafyTool:FindFirstChild("Handle")
			expect.truthy(handle and handle:IsA("BasePart"), "a handle")
			expect.equal(handle.Anchored, false)
			local blocks, welded = 0, 0
			for _, part in handle:GetChildren() do
				if part:IsA("BasePart") then
					blocks += 1
					expect.equal(part.Anchored, false)
					local weld = part:FindFirstChildOfClass("WeldConstraint")
					if weld and weld.Part0 == handle and weld.Part1 == part then
						welded += 1
					end
				end
			end
			expect.truthy(blocks > 10, "the egg's blocks")
			expect.equal(welded, blocks, "every block welded to the handle")

			-- Putting one down takes one away; putting the last one down takes the tool away.
			local data = session.profiles.Player_1.Data
			local x, z = plots(session).point(1, 30, 0)
			local leafy
			for _, egg in data.Eggs do
				if egg.kind == "Leafy" then
					leafy = egg.uid
				end
			end
			session:fromClient("PlaceEgg", player, leafy, x, z)
			tools = eggTools()
			expect.equal(tools["Leafy Egg (50K kg)"], nil)
			expect.truthy(tools["Mushroom Egg (1.2K kg) x2"], "the others stay")
			-- Putting one of a pair down leaves one, named without a count.
			local pairUid
			for _, egg in data.Eggs do
				if egg.kind == "Toadstool" and egg.kg == 1200 and egg.variant == nil then
					pairUid = egg.uid
				end
			end
			session:heartbeat(0.5)
			local x2, z2 = plots(session).point(1, 30, 12)
			session:fromClient("PlaceEgg", player, pairUid, x2, z2)
			tools = eggTools()
			expect.equal(tools["Mushroom Egg (1.2K kg) x2"], nil)
			expect.truthy(tools["Mushroom Egg (1.2K kg)"], "one left")
			expect.equal(tools["Mushroom Egg (1.2K kg)"]:GetAttribute("EggCount"), 1)

			-- Respawning empties the Backpack in Roblox; the eggs come back.
			for _, tool in backpack:GetChildren() do
				tool:Destroy()
			end
			session:fire(player, "CharacterAdded", player.Character)
			task.wait()
			expect.truthy(eggTools()["Mushroom Egg (5M kg)"], "back after respawning")
		end)

		it("hatches only as many eggs at once as the pen allows, spaced apart", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local InventoryService = services(session)
			for _ = 1, 3 do
				InventoryService.AddEgg(player, 1, "Rare", "Toadstool")
			end
			local data = session.profiles.Player_1.Data
			-- Three clicks on the same spot.
			local x, z = plots(session).point(1, 30, 0)
			session:fromClient("PlaceEgg", player, "not-an-egg", x, z)
			session:fromClient("PlaceEgg", player, 42, x, z)
			expect.equal(#data.Hatching, 0)
			for index = 1, 3 do
				session:heartbeat(0.3)
				session:fromClient("PlaceEgg", player, data.Eggs[1].uid, x, z)
				expect.equal(#data.Hatching, math.min(index, 2))
			end
			expect.equal(#data.Eggs, 1, "the third egg waits in the inventory")
			expect.truthy(string.find(lastNotice(session, player), "only hatch 2 eggs"), lastNotice(session, player))
			local a, b = data.Hatching[1], data.Hatching[2]
			local dx, dz = a.inward - b.inward, a.along - b.along
			expect.truthy(math.sqrt(dx * dx + dz * dz) >= 8 - 1e-6, "spaced apart")
		end)

		it("keeps eggs that finished while the player was away ready to open, from an old save too", function()
			local session = startServer()
			local now = session.clock
			session.saved.Player_1 = {
				Eggs = {},
				Nests = {
					{
						slot = 1,
						uid = "x",
						zone = 1,
						rarity = "Epic",
						kind = "Bear",
						placedAt = now - 3600,
						bonus = 0,
					},
				},
				NestCount = 2,
				Coins = 5,
				Pets = {},
			}
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			expect.equal(#data.Pets, 0, "waiting to be opened")
			expect.equal(#data.Hatching, 1)
			expect.equal(data.Nests, nil, "moved over")
			expect.equal(data.SchemaVersion, 3)
			expect.truthy(data.Dollars >= 5)
			-- Opened from the Growing Eggs panel.
			session:fromClient("OpenEgg", player, "x")
			expect.equal(#data.Pets, 1)
			expect.equal(data.Pets[1].kind, "Bear")
			expect.equal(session:lastSent("PetHatched", player).args[1].kind, "Bear")
		end)

		it("banks the closure's 30x hatching when the next cycle starts", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			task.wait(0.1)
			local InventoryService = services(session)
			InventoryService.AddEgg(player, 1, "Epic", "Bear")
			local data = session.profiles.Player_1.Data
			local x, z = plots(session).point(1, 30, 0)
			-- Put down shortly before the runway closes, then through to the next cycle.
			local cycleLength = shared(session).CycleClock.CYCLE_LENGTH
			local cycleStart = (math.floor(session.clock / cycleLength) + 1) * cycleLength
			session.clock = cycleStart - 25
			session:fromClient("PlaceEgg", player, data.Eggs[1].uid, x, z)
			session.clock = cycleStart + 1
			task.wait(0.6)
			expect.near(data.Hatching[1].bonus, 29 * 10)
		end)

		it("pays dollars every second for the pets in the pen", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			for index = 1, 2 do
				table.insert(data.Pets, {
					uid = "p" .. index,
					kind = "Bear",
					egg = "Bear",
					zone = 1,
					rarity = "Epic",
					variant = "Normal",
					inPen = index == 1,
					hatchedAt = 0,
				})
			end
			task.wait(0.6)
			local before = data.Dollars
			session:heartbeat(2)
			task.wait(0.6)
			-- One Forest Epic pet in the pen earns $4 a second; the other is not in the pen.
			expect.near(data.Dollars - before, 8, 0.5)
			local paid = session:lastSent("DollarsChanged", player)
			expect.equal(paid.args[2], 4)
		end)

		it("lets players choose their pen's pets, equip the best, and sell pets", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			for index, rarity in { "Common", "Mythic" } do
				table.insert(data.Pets, {
					uid = "p" .. index,
					kind = "Bear",
					egg = "Bear",
					zone = 1,
					rarity = rarity,
					variant = "Normal",
					inPen = false,
					hatchedAt = index,
				})
			end
			session:fromClient("SetInPen", player, "p1", true)
			expect.equal(data.Pets[1].inPen, true)
			expect.equal(plotModel(session, 1):GetAttribute("Pets"), "Bear:Normal:50000")
			session:heartbeat(0.3)
			session:fromClient("SetInPen", player, "p1", "yes")
			session:fromClient("SetInPen", player, "p1", false)
			expect.equal(data.Pets[1].inPen, false)
			session:heartbeat(0.3)
			session:fromClient("EquipBest", player)
			expect.equal(data.Pets[1].inPen, true)
			expect.equal(data.Pets[2].inPen, true)

			session:heartbeat(0.3)
			local before = data.Dollars
			session:fromClient("SellPet", player, "p2")
			expect.equal(#data.Pets, 1)
			expect.near(data.Dollars - before, 10 * 150)
			expect.truthy(string.find(lastNotice(session, player), "Sold Bear for %$1.5K"), lastNotice(session, player))
		end)

		it("buys a bigger pen when its owner presses the green button and can pay", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			local other = session:addPlayer(2, "Other")
			session:heartbeat(1 / 60)
			local plot = plotModel(session, 1)
			local prompt = plot.UpgradeButton.Pad.Upgrade
			local data = session.profiles.Player_1.Data

			session:fire(prompt, "Triggered", player)
			expect.equal(data.PenLevel, 1)
			expect.truthy(string.find(lastNotice(session, player), "costs %$750"), lastNotice(session, player))

			data.Dollars = 1000
			session:fire(prompt, "Triggered", other)
			expect.equal(data.PenLevel, 1, "only the owner")
			session:fire(prompt, "Triggered", player)
			expect.equal(data.PenLevel, 2)
			expect.equal(data.Dollars, 250)
			expect.equal(plot:GetAttribute("PenLevel"), 2)
			expect.near(plot.Pen.Floor.Size.X, plots(session).penWidth(2))
			-- The pen is rebuilt in the next level's own look, and the button names the one after.
			expect.equal(plot:GetAttribute("PenLook"), "Farm Pen")
			expect.equal(plot.Pen:GetAttribute("Look"), "Farm Pen")
			expect.equal(plot.UpgradeButton.Board.Price.Look.Text, "Next: Picket Pen")
			expect.equal(prompt.ObjectText, "$5K")
			expect.equal(session:lastSent("InventoryChanged", player).args[1].eggCapacity, 3)
		end)

		-- The pets someone is riding (a pet its rider has left stays in Workspace.Mounts a moment, fading away).
		local function riddenPets(session)
			local list = {}
			for _, model in session:service("Workspace").Mounts:GetChildren() do
				if model:GetAttribute("Rider") ~= nil then
					table.insert(list, model)
				end
			end
			return list
		end

		it("lets players ride their pets, faster than walking, and get off again", function()
			local session = startServer()
			local player, humanoid, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			table.insert(data.Pets, {
				uid = "steed",
				kind = "Bear",
				egg = "Bear",
				zone = 1,
				rarity = "Epic",
				variant = "Gold",
				inPen = true,
				hatchedAt = 0,
			})
			humanoid.WalkSpeed = 32
			humanoid.HipHeight = 2
			-- In the plaza just outside their pen's gate: well away from the origin, where pet models are built.
			local _, PlotService = services(session)
			local plot = PlotService.GetPlot(player)
			local gateX, gateZ = plots(session).spawnPoint(plot)
			root.CFrame = roblox.CFrame.new(gateX, 13, gateZ)
			root.Position = roblox.Vector3.new(gateX, 13, gateZ)
			session:fromClient("RidePet", player, "steed")
			local mounts = session:service("Workspace").Mounts:GetChildren()
			expect.equal(#mounts, 1)
			local ridden = mounts[1]
			expect.equal(ridden.Name, "Bear")
			expect.equal(ridden:GetAttribute("Rider"), 1)
			expect.equal(ridden:GetAttribute("Variant"), "Gold")
			expect.equal(ridden.PrimaryPart.MountWeld.Part0, root)
			expect.equal(ridden.PrimaryPart.Anchored, false)
			-- All of it is under the rider: every part arrives with the root (which is the size of the whole pet), not
			-- left behind where pet models are built.
			local reach = ridden.PrimaryPart.Size.Magnitude
			expect.truthy(
				(ridden.PrimaryPart.CFrame.Position - root.CFrame.Position).Magnitude <= reach,
				"under the rider"
			)
			for _, part in ridden:GetDescendants() do
				if part:IsA("BasePart") then
					local away = (part.CFrame.Position - ridden.PrimaryPart.CFrame.Position).Magnitude
					expect.truthy(away <= reach, `the pet's {part.Name} is {away} studs from it`)
				end
			end
			-- A saddle on its back (decided 27 Nov 2026), a blanket in its rarity's colour (Epic), welded to the limb its
			-- rider sits on so it moves with it, and the rider sits on it, its height above the seat.
			local saddle = ridden:FindFirstChild("Saddle")
			expect.truthy(saddle, "saddled")
			expect.equal(ridden:GetAttribute("SeatLimb"), "Body")
			expect.equal(saddle.Blanket.Color, roblox.Color3.fromRGB(170, 90, 230))
			for _, part in saddle:GetChildren() do
				local weld = part:FindFirstChildOfClass("WeldConstraint")
				expect.equal(weld and weld.Part0, ridden.Body, part.Name .. " held by the Body")
			end
			local seatAt = ridden.PrimaryPart.CFrame * roblox.CFrame.new(ridden:GetAttribute("SeatOffset"))
			expect.near(root.CFrame.Position.Y - seatAt.Position.Y, 1.5 + 0.5, 1e-3, "in the saddle")
			expect.equal(humanoid.WalkSpeed, 69 + 4, "a Forest Epic pet (10% over an Epic egg's 63), plus Gold")
			expect.truthy(humanoid.HipHeight > 2, "lifted onto its back")
			expect.equal(data.Mount, "steed")
			expect.equal(session:lastSent("MountChanged", player).args[1], "steed")

			session:heartbeat(0.3)
			-- Jumped off at the hub (their device sends Ride "").
			session:fromClient("RidePet", player, "")
			expect.equal(#riddenPets(session), 0)
			expect.equal(humanoid.WalkSpeed, 32, "their own walking speed back")
			expect.equal(humanoid.HipHeight, 2)
			expect.equal(session:lastSent("MountChanged", player).args[1], "")
			-- The pet walks home to their pen (every device walks it from here), and fades away there.
			local left = session:service("Workspace").Mounts:GetChildren()
			expect.equal(#left, 1, "left behind a moment")
			expect.equal(left[1], ridden)
			expect.equal(left[1]:GetAttribute("Rider"), nil, "nobody on it")
			expect.near(left[1]:GetAttribute("LeftAt"), session.clock, 1e-6, "when it was left")
			expect.equal(left[1]:GetAttribute("LeftPlot"), plot, "walking home to their pen")
			expect.equal(left[1]:GetAttribute("LeftSpeed"), nil, "not running on")
			expect.equal(left[1].PrimaryPart.Anchored, true, "held here; the devices walk it home")
			expect.equal(left[1].PrimaryPart:FindFirstChild("MountWeld"), nil, "no longer under the rider")
			local LeftPet = session:require(session:service("ReplicatedStorage").Shared.LeftPet)
			local at = left[1].PrimaryPart.CFrame.Position
			local lifetime = LeftPet.homeLifetime(plot, at.X, at.Z)

			-- Someone else's pet cannot be ridden.
			session:heartbeat(0.3)
			session:fromClient("RidePet", player, "not-mine")
			expect.equal(#riddenPets(session), 0)

			expect.truthy(lifetime < 5, `a short walk home: {lifetime} s`)
			task.wait(lifetime + 0.2)
			expect.equal(#session:service("Workspace").Mounts:GetChildren(), 0, "gone once it has faded")
		end)

		-- Gives the player a pet to ride.
		local function giveSteed(session)
			local data = session.profiles.Player_1.Data
			table.insert(data.Pets, {
				uid = "steed",
				kind = "Fox",
				egg = "Foxtail",
				zone = 1,
				rarity = "Uncommon",
				variant = "Normal",
				inPen = true,
				hatchedAt = 0,
			})
			return data
		end

		it("sends a ridden pet away when its rider gets on an egg, and it stays away", function()
			local session = startServer()
			local player, humanoid, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = giveSteed(session)
			session:fromClient("RidePet", player, "steed")
			expect.equal(#riddenPets(session), 1)
			mount(session, player, root, 1, "Common")
			expect.equal(session:lastSent("RideStarted", player).args[1] ~= nil, true)
			expect.equal(#riddenPets(session), 0, "away while on the egg")
			session:fromClient("RequestDismount", player)
			session:heartbeat(1 / 60)
			task.wait(3.3)
			session:heartbeat(1 / 60)
			expect.equal(#riddenPets(session), 0, "it does not come back by itself")
			expect.equal(humanoid.WalkSpeed, 32, "their own walking speed back")
			expect.equal(data.Mount, "steed", "still the pet they ride, for next time")

			-- Selling the pet clears it.
			session:heartbeat(0.3)
			session:fromClient("SellPet", player, "steed")
			expect.equal(data.Mount, "")
		end)

		it("costs stamina to ride a pet, and the pet bucks its rider off when it runs out", function()
			local session = startServer()
			local PetWorth = session:require(session:service("ReplicatedStorage").Shared.PetWorth)
			local player, humanoid = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			giveSteed(session)
			humanoid.WalkSpeed = 32
			session:fromClient("RidePet", player, "steed")
			expect.equal(#riddenPets(session), 1)
			-- (Stamina changes go out on the server's next frame.)
			session:heartbeat(1 / 60)
			-- An Uncommon pet: half as much again as a Common.
			local drain = PetWorth.rideDrain({ zone = 1, rarity = "Uncommon" })
			expect.equal(drain, 7.5)
			expect.equal(session:lastSent("StaminaChanged", player).args[3], -drain, "draining")

			-- 100 stamina lasts 13 1/3 s.
			session:heartbeat(0.5, math.floor(100 / drain * 2) - 1)
			expect.equal(#riddenPets(session), 1, "still riding")
			session:heartbeat(0.5, 2)
			expect.equal(#riddenPets(session), 0, "bucked off")
			expect.equal(session:lastSent("PetBucked", player).args[1], "Fox")
			expect.equal(session:lastSent("MountChanged", player).args[1], "")
			expect.equal(humanoid.WalkSpeed, 32, "their own walking speed back")
			expect.truthy(session:lastSent("StaminaChanged", player).args[3] > 0, "resting now")

			-- Too tired to get straight back on.
			session:clearSent()
			session:heartbeat(0.3)
			session:fromClient("RidePet", player, "steed")
			expect.equal(#riddenPets(session), 0)
			local notice = session:lastSent("Notice", player)
			expect.truthy(notice and string.find(notice.args[1], "Too tired"), "told why")
		end)

		it("lets a pet carry its rider down the runway, and only brings one out off it", function()
			local session = startServer()
			local tuning = shared(session).Tuning
			local player, humanoid, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			giveSteed(session)
			session:fromClient("RidePet", player, "steed")
			expect.equal(#riddenPets(session), 1)
			-- On the runway, close to the ground, for longer than any leap lasts.
			root.Position = roblox.Vector3.new(0, 16, 30)
			local longerThanALeap = math.ceil((tuning.LEAP_TIME + tuning.LEAP_SERVER_GRACE) * 2) + 2
			session:heartbeat(0.5, longerThanALeap)
			expect.equal(#riddenPets(session), 1, "still on the pet")
			expect.equal(humanoid.Health, 100, "a pet rider is not on foot")

			-- They jump off it there for an egg, going down the runway at 40 studs a second: it runs on that way.
			root.AssemblyLinearVelocity = roblox.Vector3.new(0, 0, 40)
			session:fromClient("RidePet", player, "")
			expect.equal(#riddenPets(session), 0)
			local left = session:service("Workspace").Mounts:GetChildren()[1]
			expect.equal(left:GetAttribute("LeftSpeed"), 40, "how fast it was going")
			expect.equal(left:GetAttribute("LeftDirection"), roblox.Vector3.new(0, 0, 1), "which way")
			expect.equal(left:GetAttribute("LeftPlot"), nil, "not walking home from the runway")
			-- It cannot be called out again on the runway.
			session:heartbeat(0.3)
			session:fromClient("RidePet", player, "steed")
			expect.equal(#riddenPets(session), 0, "not on the runway")
			local notice = session:lastSent("Notice", player)
			expect.truthy(notice and string.find(notice.args[1], "at the hub", 1, true), "told why")
			-- On foot now: they have to land on an egg, or the server sends them back.
			session:heartbeat(0.5, longerThanALeap)
			expect.equal(humanoid.Health, 0)
		end)

		it("charges a pet rider who runs into an obstacle, and knocks it down for everyone", function()
			-- Decided 26 Nov 2026: obstacles "temporarily should slow anyone and take a hit to the players stamina that
			-- run into them ... regardless whether on an egg or riding a pet".
			local session = startServer()
			local modules = shared(session)
			local PetWorth = session:require(session:service("ReplicatedStorage").Shared.PetWorth)
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			giveSteed(session)
			session:fromClient("RidePet", player, "steed")
			local pet = riddenPets(session)[1]
			expect.truthy(pet, "riding")
			session:heartbeat(1 / 60)
			-- The pet `lateral` studs across the runway, `z` down it (its rider on its back).
			local function rideTo(lateral, z)
				local position = roblox.Vector3.new(modules.Runway.worldX(lateral, z), 13, z)
				pet.PrimaryPart.CFrame = roblox.CFrame.new(position)
				root.Position = position + roblox.Vector3.new(0, 3, 0)
			end
			-- The Fox, at a typical weight, is too small to trample the rock and big enough to trample the bush
			-- (decided 27 Nov 2026: pets trample obstacles around their size or smaller).
			local size = pet.PrimaryPart.Size
			local foxBulk = modules.Obstacles.petBulk(size.X, size.Y, size.Z)
			local rock, bush
			for _, obstacle in modules.Obstacles.all() do
				if obstacle.zone == 1 and obstacle.timing == nil then
					local tramples = modules.Obstacles.petTramples(obstacle, foxBulk)
					if obstacle.tier == "Crash" and rock == nil and not tramples then
						rock = obstacle
					elseif obstacle.tier == "Bump" and bush == nil and tramples then
						bush = obstacle
					end
				end
			end

			-- Just short of the rock, its device reports running into it (the server sees the pet a moment late). Just
			-- short is a stud beyond where the server's own check (its body's reach, less HIT_BACKUP_INSET) would count
			-- a hit: pets are drawn bigger with their weight (a typical Fox is about 26 studs long), so a fixed gap
			-- could leave its nose inside the rock.
			local _, reachZ = modules.Obstacles.petReach(size.X, size.Z, 0, -1)
			local ownCheck = math.max(0.5, reachZ - modules.Tuning.HIT_BACKUP_INSET)
			rideTo(rock.x, rock.z - rock.hz - ownCheck - 1)
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("PetHit", player), 0, "not well inside it")
			session:fromClient("ReportHit", player, "nonsense")
			local before = session:lastSent("StaminaChanged", player)
			session:fromClient("ReportHit", player, rock.id)
			session:heartbeat(1 / 60)
			local hit = session:lastSent("PetHit", player)
			expect.truthy(hit, "PetHit")
			expect.equal(hit.args[1], rock.id)
			expect.equal(hit.args[2], "Crash")
			local knocked = session:lastSent("ObstacleKnocked", "all")
			expect.truthy(knocked, "ObstacleKnocked")
			expect.equal(knocked.args[1], rock.original)
			-- An Uncommon pet costs 7.5 a second, so a Crash costs 2.4 seconds of it: 18 stamina.
			local cost = PetWorth.rideDrain({ zone = 1, rarity = "Uncommon" })
				* modules.Tuning.HIT_EFFECTS.Crash.stamina
				* modules.Tuning.PET_HIT_BASIS
			expect.near(cost, 18)
			local after = session:lastSent("StaminaChanged", player)
			local expected = before.args[1] + before.args[3] * (after.args[2] - before.args[2]) - cost
			expect.near(after.args[1], expected, 1e-6)
			expect.equal(#riddenPets(session), 1, "still riding")

			-- The server's own check: the pet right in the middle of the bush, with no report. It tramples it flat, which
			-- costs nothing.
			local staminaChanges = #session:sent("StaminaChanged", player)
			rideTo(bush.x, bush.z)
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("PetHit", player).args[1], bush.id)
			expect.equal(session:lastSent("ObstacleKnocked", "all").args[1], bush.original, "knocked flat")
			expect.equal(#session:sent("StaminaChanged", player), staminaChanges, "trampled for nothing")
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("PetHit", player), 2, "each hit once")
		end)

		it("can give eggs, pets and dollars and finish hatching from the admin panel", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			expect.truthy((admin(session, player, "GiveEgg", { egg = "ToadstoolKing", count = 2 })))
			expect.equal(#data.Eggs, 2)
			expect.equal(session:lastSent("InventoryChanged", player).args[1].eggs[1].kind, "ToadstoolKing")

			-- Nothing to hatch yet.
			expect.falsy((admin(session, player, "HatchNow")))
			local x, z = plots(session).point(1, 30, 0)
			session:fromClient("PlaceEgg", player, data.Eggs[1].uid, x, z)
			local ok, message = admin(session, player, "HatchNow")
			expect.truthy(ok, message)
			expect.equal(message, "Hatched 1 egg.")
			expect.equal(#data.Pets, 1)
			expect.equal(data.Pets[1].kind, "ToadstoolKing")
			expect.truthy(data.Pets[1].inPen, "into the pen")

			-- A pet given straight away goes into the pen too, ready to earn.
			expect.truthy((admin(session, player, "GivePet", { pet = "Fox" })))
			expect.equal(#data.Pets, 2)
			expect.equal(data.Pets[2].egg, "Foxtail")
			expect.truthy(data.Pets[2].inPen)
			expect.equal(plotModel(session, 1):GetAttribute("Pets"):find("Fox:Normal", 1, true) ~= nil, true)

			expect.truthy((admin(session, player, "Dollars", { action = "Add", amount = 1e6 })))
			expect.equal(data.Dollars, 1e6)
			expect.equal(session:lastSent("DollarsChanged", player).args[1], 1e6)
			expect.truthy((admin(session, player, "Dollars", { action = "Reset" })))
			expect.equal(data.Dollars, 0)
		end)
	end)

	-- The kinds of egg announced as dropped in a zone, in the order they dropped.
	local function droppedKinds(session, zone)
		local kinds = {}
		for _, entry in session:sent("EggSpawned", "all") do
			if entry.args[1].zone == zone then
				table.insert(kinds, entry.args[1].kind)
			end
		end
		return kinds
	end

	local function server(session)
		return session:service("ServerScriptService").Server
	end

	describe("Server: who can use the admin panel", function()
		it("lets everyone in Studio", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			expect.equal(player:GetAttribute("IsAdmin"), true)
			expect.equal(player:GetAttribute("FlySpeed"), 80, "default fly speed")
			local ok, message = admin(session, player, "Stamina", { action = "Times5" })
			expect.truthy(ok, message)
		end)

		it("lets nobody in a live game but the owner and the listed admins", function()
			local session = startServer({ live = true, admins = { 2 } })
			local player = session:addPlayer(1, "Player")
			local listed = session:addPlayer(2, "Listed")
			session:heartbeat(1 / 60)
			expect.equal(player:GetAttribute("IsAdmin"), false)
			local ok, message = admin(session, player, "Stamina", { action = "Times5" })
			expect.falsy(ok)
			expect.equal(message, "Only admins can do that.")
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 100)

			expect.equal(listed:GetAttribute("IsAdmin"), true)
			expect.truthy((admin(session, listed, "Stamina", { action = "Times5" })))
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("StaminaChanged", listed).args[4], 500)
		end)

		it("turns away unknown commands, bad arguments, and floods", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			expect.falsy((admin(session, player, "Explode")))
			expect.falsy((admin(session, player, 42)))
			expect.falsy((admin(session, player, "DropEgg", { egg = "NoSuchEgg" })))
			expect.falsy((admin(session, player, "DropEgg", { egg = 7 })))
			expect.falsy((admin(session, player, "Teleport", { to = "Zone", zone = 99 })))
			expect.falsy((admin(session, player, "SetFlySpeed", { speed = 5000 })))
			local refused = 0
			for _ = 1, 30 do
				local _, message = admin(session, player, "Stamina", { action = "Refill" })
				if message == "Slow down a little." then
					refused += 1
				end
			end
			expect.truthy(refused > 0, "a flood of commands is slowed down")
			expect.equal(#session.warnings, 0, "warnings: " .. table.concat(session.warnings, "; "))
		end)
	end)

	describe("Server: admin panel, eggs and stamina", function()
		it("raises, maxes, refills and resets stamina", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			admin(session, player, "Stamina", { action = "Times5" })
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 500)
			admin(session, player, "Stamina", { action = "Max" })
			local changed = session:lastSent("StaminaChanged", player)
			expect.equal(changed.args[4], 1e7, "max")
			expect.equal(changed.args[1], 1e7, "and full")
			admin(session, player, "Stamina", { action = "Reset" })
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 100)
		end)

		it("resets Max Stamina to what the player owns from the shop", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			data.MaxStaminaBonus = 400
			data.StaminaMultiplier = 2
			admin(session, player, "Stamina", { action = "Max" })
			local ok, message = admin(session, player, "Stamina", { action = "Reset" })
			expect.truthy(ok, message)
			expect.equal(message, "Max Stamina is back to 1000.")
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 1000, "(100 + 400 bought) x2")
		end)

		it("gives and resets dollars, showing the player straight away", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			local ok, message = admin(session, player, "Dollars", { action = "Add", amount = 1e6 })
			expect.truthy(ok, message)
			expect.equal(message, "You have $1M.")
			expect.equal(data.Dollars, 1e6)
			expect.equal(session:lastSent("PlayerStateUpdated", player).args[1].dollars, 1e6)
			expect.equal(session:lastSent("DollarsChanged", player).args[1], 1e6)
			expect.falsy(
				(admin(session, player, "Dollars", { action = "Add", amount = 123 })),
				"only the offered amounts"
			)
			expect.equal(data.Dollars, 1e6)
			admin(session, player, "Dollars", { action = "Reset" })
			expect.equal(data.Dollars, 0)
			expect.equal(session:lastSent("PlayerStateUpdated", player).args[1].dollars, 0)
		end)

		it("drops any egg at its zone's chute, or on the runway in front of the player", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			session:clearSent()
			local ok, message = admin(session, player, "DropEgg", { egg = "MossStag", where = "Chute" })
			expect.truthy(ok, message)
			expect.equal(message, "Dropped a Moss Stag Egg.")
			local egg = lastDropped(session, "MossStag")
			expect.truthy(egg, "the Moss Stag egg dropped")
			expect.equal(egg.rarity, "Legendary")
			expect.equal(egg.startZ, shared(session).EggSpec.get(1, "Legendary").startZ, "at the start of the Forest")

			-- Standing in the Desert, a Snow egg lands just ahead and keeps its Snow rarity and size.
			root.Position = roblox.Vector3.new(10, 0, 700)
			session:clearSent()
			ok, message = admin(session, player, "DropEgg", { egg = "Yeti", where = "Here" })
			expect.truthy(ok, message)
			egg = lastDropped(session, "Yeti")
			expect.equal(egg.zone, 3)
			expect.equal(egg.rarity, "Secret")
			expect.equal(egg.startZ, 710)
			-- Across the runway from where they stand (it winds, so that is not x itself).
			local runway = shared(session).Runway
			expect.near(egg.lateral, runway.lateralOf(10, 710))

			-- Off the runway, "here" falls back to the chute and says so.
			root.Position = roblox.Vector3.new(0, 13, -100)
			session:clearSent()
			ok, message = admin(session, player, "DropEgg", { egg = "Yeti", where = "Here" })
			expect.truthy(ok)
			expect.truthy(message:find("not on the runway"), message)
			expect.equal(lastDropped(session, "Yeti").startZ, shared(session).EggSpec.get(3, "Secret").startZ)

			-- A Secret egg has every player's device put up its message (where and when); a Mythic one does not.
			session:clearSent()
			ok = admin(session, player, "DropEgg", { egg = "Yeti", where = "Chute" })
			expect.truthy(ok)
			expect.equal(session:lastSent("EggSpawned", "all").args[2], true, "Secret: announced")
			session:clearSent()
			ok = admin(session, player, "DropEgg", { egg = "Sphinx", where = "Chute" })
			expect.truthy(ok)
			expect.equal(session:lastSent("EggSpawned", "all").args[2], false, "Mythic: not announced")
			expect.equal(#session:sent("Announce", "all"), 0)
		end)

		it("drops a random egg and every egg of a zone, and clears the runway", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			session:clearSent()
			expect.truthy((admin(session, player, "DropRandomEgg", { zone = 2, where = "Chute" })))
			expect.truthy(#droppedKinds(session, 2) >= 1, "a Desert egg dropped")

			session:clearSent()
			admin(session, player, "DropZoneEggs", { zone = 6 })
			admin(session, player, "DropZoneEggs", { zone = 7 })
			task.wait(6.5)
			session:heartbeat(1 / 60)
			expect.equal(
				table.concat(droppedKinds(session, 6), ","),
				"Obsidian,BlazeStallion,VolcanoTortoise,Salamander,Chimera,MoltenRhino,Cerberus,LavaDragon"
			)
			expect.equal(
				table.concat(droppedKinds(session, 7), ","),
				"Raptor,Pteranodon,Triceratops,Stegosaurus,Brachiosaurus,TRex,Mosasaurus,LunarDragon"
			)

			session:clearSent()
			local ok, message = admin(session, player, "ClearRunway")
			expect.truthy(ok)
			local cleared = tonumber(message:match("^Cleared (%d+) eggs nobody was riding%.$"))
			expect.truthy(cleared and cleared >= 17, message)
			local closures = 0
			for _, entry in session:sent("EggRemoved", "all") do
				if entry.args[2] == "Closure" then
					closures += 1
				end
			end
			expect.equal(closures, cleared, "each one goes the way eggs do at a closure")
		end)
	end)

	describe("Server: admin panel, inventory", function()
		it("gives eggs and pets, lists them by kind, and clears them", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			local ok, message, inventory = admin(session, player, "GiveEgg", { egg = "MossStag", count = 3 })
			expect.truthy(ok, message)
			expect.equal(message, "Gave you 3 Moss Stag Eggs.")
			admin(session, player, "GiveEgg", { egg = "Leafy" })
			local data = session.profiles.Player_1.Data
			expect.equal(#data.Eggs, 4)
			expect.equal(data.Eggs[1].kind, "MossStag")
			expect.equal(data.Eggs[1].zone, 1)
			expect.equal(data.Eggs[1].rarity, "Legendary")
			expect.equal(data.Stats.EggsClaimed, 0, "given eggs are not counted as claimed")
			expect.equal(#session:lastSent("InventoryChanged", player).args[1].eggs, 4)
			expect.equal(inventory.eggCount, 3)

			ok, message, inventory = admin(session, player, "GivePet", { pet = "LavaDragon" })
			expect.truthy(ok, message)
			expect.equal(#data.Pets, 1)
			local pet = data.Pets[1]
			expect.equal(pet.kind, "LavaDragon")
			expect.equal(pet.zone, 6)
			expect.equal(pet.rarity, "Eternal")
			expect.equal(pet.variant, "Normal")
			expect.equal(pet.egg, "LavaDragon")
			expect.equal(pet.inPen, true, "into the pen, where it earns")
			expect.equal(type(pet.uid), "string")

			-- Listed by kind, in runway order and rarest last.
			ok, _, inventory = admin(session, player, "GetInventory")
			expect.truthy(ok)
			expect.equal(inventory.eggCount, 4)
			expect.equal(inventory.eggs[1].name, "Leafy Egg")
			expect.equal(inventory.eggs[2].name, "Moss Stag Egg")
			expect.equal(inventory.eggs[2].count, 3)
			expect.equal(inventory.pets[1].name, "Lava Dragon")

			-- A whole zone's pets at once (2 Dec 2026), and the Titan Egg's titans as zone 0; each counts as found.
			ok, message = admin(session, player, "GiveZonePets", { zone = 1 })
			expect.truthy(ok, message)
			expect.equal(#data.Pets, 9, "the Forest's eight")
			expect.truthy(data.Discovered["Fox/Normal"], "found, for the Index")
			ok, message = admin(session, player, "GiveZonePets", { zone = 0, mutation = "Gold" })
			expect.truthy(ok, message)
			expect.equal(#data.Pets, 15, "and the six titans")
			expect.truthy(data.Discovered["FortressGolem/Gold"])
			expect.falsy((admin(session, player, "GiveZonePets", { zone = 99 })))
			for _ = 1, 9 + 6 - 1 do
				table.remove(data.Pets)
			end

			-- Nonsense is refused, and a huge count is not trusted.
			expect.falsy((admin(session, player, "GivePet", { pet = "Dinosaur" })))
			admin(session, player, "GiveEgg", { egg = "Leafy", count = 1e9 })
			expect.equal(#data.Eggs, 5)

			ok = admin(session, player, "ClearInventory", { what = "Eggs" })
			expect.truthy(ok)
			expect.equal(#data.Eggs, 0)
			expect.equal(#data.Pets, 1)
			expect.equal(#session:lastSent("InventoryChanged", player).args[1].eggs, 0)
			admin(session, player, "ClearInventory", { what = "Pets" })
			expect.equal(#data.Pets, 0)
			expect.equal(#session:lastSent("InventoryChanged", player).args[1].pets, 0)
		end)

		it("weighs eggs and pets: rolled on the runway, or what the panel picks", function()
			-- Decided 26 Nov 2026: every egg and pet weighs 100 kg to 99 million kg (Shared/Weight).
			local session = startServer({ weighed = true })
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local weights = {}
			for _, entry in session:sent("EggSpawned", "all") do
				local kg = entry.args[1].kg
				expect.truthy(kg >= 100 and kg <= 49_999_999, `a runway egg of {kg} kg`)
				weights[kg] = true
			end
			local different = 0
			for _ in weights do
				different += 1
			end
			expect.truthy(different > 1, "the lineup's eggs weigh different amounts")

			session:clearSent()
			local ok, message =
				admin(session, player, "DropEgg", { egg = "MossStag", where = "Chute", kg = 20_000_000 })
			expect.truthy(ok, message)
			expect.equal(message, "Dropped a Moss Stag Egg (20M kg).")
			expect.equal(lastDropped(session, "MossStag").kg, 20_000_000)

			local data = session.profiles.Player_1.Data
			admin(session, player, "GiveEgg", { egg = "Leafy", kg = 100 })
			expect.equal(data.Eggs[#data.Eggs].kg, 100)
			expect.equal(session:lastSent("InventoryChanged", player).args[1].eggs[#data.Eggs].kg, 100)

			ok, message = admin(session, player, "GivePet", { pet = "Bear", kg = 99_000_000 })
			expect.truthy(ok, message)
			expect.equal(message, "Gave you 1 Bear (99M kg).")
			expect.equal(data.Pets[1].kg, 99_000_000)
			local plot = session:service("Workspace").Map.Plots.Plot1
			expect.truthy(plot:GetAttribute("Pets"):find("Bear:Normal:99000000", 1, true))
			admin(session, player, "GivePet", { pet = "Bear" })
			local rolled = data.Pets[2].kg
			expect.truthy(rolled >= 100 and rolled <= 49_999_999, "a rolled weight")

			-- A spawned pet is drawn at the weight picked.
			ok, message = admin(session, player, "SpawnPet", { pet = "Bear", kg = 100 })
			expect.truthy(ok, message)
			local spawned = nil
			for _, child in session:service("Workspace").AdminPets:GetChildren() do
				if child:IsA("Model") and child:GetAttribute("Kg") == 100 then
					spawned = child
				end
			end
			expect.truthy(spawned, "a 100 kg Bear")
		end)
	end)

	describe("Server: admin panel, pets in the world", function()
		it("spawns a pet in front of the player, facing them, and removes it", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			-- Facing down the runway (+Z).
			root.CFrame = roblox.CFrame.lookAt(roblox.Vector3.new(0, 13, -100), roblox.Vector3.new(0, 13, 0))
			session:heartbeat(1 / 60)
			local ok, message = admin(session, player, "SpawnPet", { pet = "Fox" })
			expect.truthy(ok, message)
			local fox = session:service("Workspace").AdminPets.Fox
			local position = fox.Root.CFrame.Position
			expect.truthy(position.Z > -95, "in front of the player: " .. position.Z)
			expect.near(position.X, 0, 1e-3)
			expect.near(position.Y, 10 + fox:GetAttribute("GroundOffset"), 1e-3, "standing on the ground")
			expect.truthy(fox.Root.CFrame.LookVector.Z < -0.99, "facing back at the player")

			ok, message = admin(session, player, "ClearPets")
			expect.truthy(ok)
			expect.equal(message, "Removed 1 spawned pet.")
			expect.equal(#session:service("Workspace").AdminPets:GetChildren(), 0)
		end)

		it("gives, spawns and shows pets in the mutation picked, and refuses one that does not exist", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data

			local ok, message = admin(session, player, "GivePet", { pet = "Bear", mutation = "Rainbow", count = 2 })
			expect.truthy(ok, message)
			expect.equal(message, "Gave you 2 Rainbow Bears.")
			expect.equal(data.Pets[1].variant, "Rainbow")
			expect.equal(data.Pets[2].variant, "Rainbow")
			admin(session, player, "GivePet", { pet = "Fox", mutation = "Molten" })
			expect.equal(data.Pets[3].variant, "Molten", "the packs' mutation too")
			ok = admin(session, player, "GivePet", { pet = "Fox", mutation = "Crystal" })
			expect.falsy(ok, "not the shelved Crystal")
			expect.equal(#data.Pets, 3)

			ok, message = admin(session, player, "SpawnPet", { pet = "Fox", mutation = "Diamond" })
			expect.truthy(ok, message)
			expect.equal(message, "Spawned a Diamond Fox.")
			local pets = session:service("Workspace").AdminPets
			expect.equal(pets.Fox:GetAttribute("Variant"), "Diamond")

			ok, message = admin(session, player, "ShowZonePets", { zone = 1, mutation = "Gold" })
			expect.truthy(ok, message)
			for _, pet in pets.ZonePets:GetChildren() do
				expect.equal(pet:GetAttribute("Variant"), "Gold", pet.Name)
			end

			-- Silver was removed, and nonsense is refused.
			for _, mutation in { "Silver", "Shiny", 7 } do
				expect.falsy((admin(session, player, "GivePet", { pet = "Fox", mutation = mutation })))
				expect.falsy((admin(session, player, "SpawnPet", { pet = "Fox", mutation = mutation })))
			end
			expect.equal(#data.Pets, 3)
		end)

		it("shows a zone's pets, rigged and ready to animate", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			admin(session, player, "ShowZonePets", { zone = 1 })
			local folder = session:service("Workspace").AdminPets:FindFirstChild("ZonePets")
			expect.truthy(folder, "Workspace.AdminPets.ZonePets")
			local names = {}
			for _, pet in folder:GetChildren() do
				table.insert(names, pet.Name)
			end
			table.sort(names)
			expect.equal(table.concat(names, ","), "Bear,Bunny,Fox,Hedgehog,MossStag,Owl,Squirrel,ToadstoolKing")

			local fox = folder.Fox
			expect.truthy(fox.PrimaryPart == fox.Root, "PrimaryPart")
			expect.equal(fox.Root.Anchored, true)
			-- Every limb is a part on a Motor6D, and the legs and head hang from the body.
			local body = fox.Body
			expect.truthy(fox.Root:FindFirstChild("Body"):IsA("Motor6D"), "Root -> Body motor")
			for _, limb in { "Head", "FrontLeftLeg", "FrontRightLeg", "BackLeftLeg", "BackRightLeg", "Tail" } do
				local motor = body:FindFirstChild(limb)
				expect.truthy(motor and motor:IsA("Motor6D"), "Body -> " .. limb .. " motor")
				expect.truthy(motor.Part1 == fox[limb], limb .. " motor joins the limb")
			end
			local blocks = 0
			for _, part in fox:GetChildren() do
				if part:IsA("BasePart") and part:FindFirstChildOfClass("WeldConstraint") then
					blocks += 1
					expect.equal(part.Anchored, false)
				end
			end
			expect.truthy(blocks > 15, "visible blocks welded to their limbs: " .. blocks)
			expect.truthy(fox:GetAttribute("GroundOffset") > 0, "GroundOffset")
			expect.truthy(fox:GetAttribute("SeatOffset"), "SeatOffset")
			-- The Toadstool King is Mythic: it glows and sparkles.
			expect.truthy(folder.ToadstoolKing.Root:FindFirstChildOfClass("PointLight"), "Toadstool King light")
			expect.truthy(
				folder.ToadstoolKing.Root:FindFirstChildOfClass("ParticleEmitter"),
				"Toadstool King particles"
			)

			-- Showing them again replaces them rather than piling up.
			admin(session, player, "ShowZonePets", { zone = 1 })
			expect.equal(#session:service("Workspace").AdminPets:GetChildren(), 1)
		end)

		it("shows the Volcano pets, the Lava Dragon with wings of wedges and fire", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			admin(session, player, "ShowZonePets", { zone = 6 })
			local folder = session:service("Workspace").AdminPets.ZonePets
			local names = {}
			for _, pet in folder:GetChildren() do
				table.insert(names, pet.Name)
			end
			table.sort(names)
			expect.equal(
				table.concat(names, ","),
				"BlazeStallion,Cerberus,Chimera,FireSalamander,LavaDragon,MoltenRhino,ObsidianGoat,VolcanoTortoise"
			)
			local dragon = folder.LavaDragon
			local wedges, fires, turned = 0, 0, 0
			for _, part in dragon:GetDescendants() do
				if part:IsA("WedgePart") then
					wedges += 1
				elseif part:IsA("Fire") then
					fires += 1
					expect.truthy(
						part.Parent:FindFirstChildOfClass("WeldConstraint"),
						"each flame is welded to its limb"
					)
				end
				if part:IsA("BasePart") and part.CFrame.UpVector.Y < 0.999 then
					turned += 1
				end
			end
			expect.truthy(wedges > 20, "wedges in its wings: " .. wedges)
			expect.truthy(turned > 30, "parts at an angle: " .. turned)
			expect.truthy(fires >= 3, "flames: " .. fires)
		end)

		it(
			"shows the Golem Egg's golems and the pets' new looks for zone 0, but gives none: their egg is not built yet",
			function()
				local session = startServer()
				local player = session:addPlayer(1, "Tester")
				session:heartbeat(1 / 60)
				local ok, message = admin(session, player, "ShowZonePets", { zone = 0 })
				expect.truthy(ok, message)
				expect.truthy(string.find(message, "Titan Egg", 1, true), message)
				local folder = session:service("Workspace").AdminPets.ZonePets
				local GolemEgg = harness.load("src/shared/Config/GolemEgg")
				local PetModels = harness.load("src/shared/PetModels")
				-- Any new looks drawn for pets stand with them, to compare (none now: the Lava Golem's became its look).
				expect.equal(#folder:GetChildren(), #GolemEgg.pets + #PetModels.alternates())
				expect.equal(folder:FindFirstChild("LavaGolemAlt"), nil, "the Lava Golem's new look is its look now")
				expect.truthy(folder:FindFirstChild("FortressGolem"), "the Fortress Golem stands with them")
				expect.truthy(folder:FindFirstChild("LavaGolem"), "and the Lava Golem")
				expect.truthy(folder:FindFirstChild("MossyRuinsGolem"), "and the Mossy Ruins Golem, in its old shape")
				expect.truthy(folder:FindFirstChild("Treant"), "and the Treant, which only the Golem Egg hatches now")
				expect.equal(folder:FindFirstChild("SandGolem"), nil, "not the golems taken out of the egg")
				expect.falsy((admin(session, player, "GivePet", { pet = "FortressGolem" })))
				expect.truthy((admin(session, player, "SpawnPet", { pet = "MossyRuinsGolem" })))
			end
		)

		it("places a pet's wedges the way its design draws them, and has no old looks left to spawn", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			-- Facing down the runway (+Z), so the pet faces back down -Z.
			root.CFrame = roblox.CFrame.lookAt(roblox.Vector3.new(0, 13, -100), roblox.Vector3.new(0, 13, 0))
			session:heartbeat(1 / 60)
			local ok, message = admin(session, player, "SpawnPet", { pet = "LavaDragon", mutation = "Gold" })
			expect.truthy(ok, message)
			local dragon = session:service("Workspace").AdminPets.LavaDragon
			expect.equal(dragon:GetAttribute("Variant"), "Gold")

			-- Its wedges point the way the design draws them (turned to face the player, so x and z flip).
			local PetModels = harness.load("src/shared/PetModels")
			local design = PetModels.get("LavaDragon")
			local checked = 0
			for _, limb in design.limbs do
				for index, box in limb.boxes do
					if box.shape == "Wedge" and checked < 5 then
						local r = box.rotation
						local look = dragon[limb.name .. "Block" .. index].CFrame.LookVector
						expect.near(look.X, r[3], 1e-3, "wedge look x")
						expect.near(look.Y, -r[6], 1e-3, "wedge look y")
						expect.near(look.Z, r[9], 1e-3, "wedge look z")
						checked += 1
					end
				end
			end
			expect.equal(checked, 5)

			-- The old looks, and the command that showed them beside the new, are gone.
			ok, message = admin(session, player, "SpawnPet", { pet = "LavaDragonNew" })
			expect.falsy(ok)
			expect.equal(message, "That pet has no model.")
			expect.falsy((admin(session, player, "ComparePets", { pet = "LavaDragon" })))
		end)

		it("shows the Prehistoric pets, the Lunar Dragon a starry serpent of the sky holding moon pearls", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			admin(session, player, "ShowZonePets", { zone = 7 })
			local folder = session:service("Workspace").AdminPets.ZonePets
			local names = {}
			for _, pet in folder:GetChildren() do
				table.insert(names, pet.Name)
			end
			table.sort(names)
			expect.equal(
				table.concat(names, ","),
				"Brachiosaurus,LunarDragon,Mosasaurus,Pteranodon,Stegosaurus,TRex,Triceratops,Velociraptor"
			)
			local dragon = folder.LunarDragon
			local wedges, pearls, glowing = 0, 0, 0
			for _, part in dragon:GetDescendants() do
				if part:IsA("WedgePart") then
					wedges += 1
				elseif part:IsA("SpecialMesh") and part.MeshType == roblox.Enum.MeshType.Sphere then
					pearls += 1
				end
				if part:IsA("BasePart") and part.Material == roblox.Enum.Material.Neon then
					glowing += 1
				end
			end
			expect.truthy(wedges > 20, "wedges in its mane, fins and horns: " .. wedges)
			expect.truthy(pearls >= 2, "a moon pearl in each hand: " .. pearls)
			expect.truthy(glowing >= 100, "glowing stars and moonlight: " .. glowing)
			-- A serpent: its body in lengths, each a limb of its own so a ripple can run down it.
			for _, limb in { "Segment1", "Segment2", "Tail" } do
				expect.truthy(dragon:FindFirstChild(limb), "its " .. limb)
			end
			-- The T-Rex and the Mosasaurus have animated limbs too.
			for _, name in { "TRex", "Mosasaurus" } do
				local joints = 0
				for _, joint in folder[name]:GetDescendants() do
					if joint:IsA("Motor6D") then
						joints += 1
					end
				end
				expect.truthy(joints >= 4, name .. " joints: " .. joints)
			end
		end)
	end)

	describe("Server: admin panel, moving around", function()
		it("turns flight on and off, and a flying admin does not die below the runway", function()
			local session = startServer()
			local player, humanoid, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			expect.truthy((admin(session, player, "SetFlying", { on = true })))
			expect.equal(player:GetAttribute("Flying"), true)
			expect.truthy((admin(session, player, "SetFlySpeed", { speed = 160 })))
			expect.equal(player:GetAttribute("FlySpeed"), 160)

			root.Position = roblox.Vector3.new(80, -200, 300)
			task.wait(0.6)
			expect.equal(humanoid.Health, 100, "still alive while flying")
			admin(session, player, "SetFlying", { on = false })
			expect.equal(player:GetAttribute("Flying"), false)
			task.wait(0.6)
			expect.equal(humanoid.Health, 0, "falls to their doom once they land")
		end)

		it("sets walk speed, and keeps it for the next character", function()
			local session = startServer()
			local player, humanoid = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			expect.truthy((admin(session, player, "SetWalkSpeed", { speed = 64 })))
			expect.equal(humanoid.WalkSpeed, 64)
			expect.falsy((admin(session, player, "SetWalkSpeed", { speed = 63 })))

			local character = roblox.Instance.new("Model")
			local fresh = roblox.Instance.new("Humanoid")
			fresh.Parent = character
			character.Parent = session:service("Workspace")
			player.Character = character
			session:fire(player, "CharacterAdded", character)
			expect.equal(fresh.WalkSpeed, 64)
		end)

		it("teleports to the hub, a zone, the end cliff and another player, taking riders off their egg", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			local other, _, otherRoot = session:addPlayer(2, "Friend")
			session:heartbeat(1 / 60)
			local runway = shared(session).Runway

			expect.truthy((admin(session, player, "Teleport", { to = "Zone", zone = 3 })))
			local position = root.CFrame.Position
			local landing = runway.zoneStartZ(3) + 40
			expect.near(position.Z, landing, 1e-3)
			expect.near(position.Y, runway.surfaceY(landing) + 3.5, 1e-3)
			-- The middle of the runway there (it winds).
			expect.near(position.X, runway.centerX(landing), 1e-3)

			expect.truthy((admin(session, player, "Teleport", { to = "Cliff" })))
			expect.near(root.CFrame.Position.Z, runway.LENGTH - 90, 1e-3)

			expect.truthy((admin(session, player, "Teleport", { to = "Hub" })))
			expect.near(root.CFrame.Position.Z, -runway.HUB_LENGTH / 2, 1e-3)
			-- On the spawn pad, on the raised hub.
			expect.near(root.CFrame.Position.Y, runway.HUB_Y + 4.5, 1e-3)

			otherRoot.CFrame = roblox.CFrame.new(20, 13, 400)
			local ok, message = admin(session, player, "TeleportToPlayer", { userId = other.UserId })
			expect.truthy(ok, message)
			expect.equal(message, "Teleported to Friend.")
			expect.truthy((root.CFrame.Position - otherRoot.CFrame.Position).Magnitude < 8, "next to them")
			expect.falsy((admin(session, player, "TeleportToPlayer", { userId = 999 })))

			-- A rider is taken off their egg first.
			mount(session, player, root, 1, "Common")
			expect.truthy(session:lastSent("RideStarted", player), "riding")
			admin(session, player, "Teleport", { to = "Hub" })
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("RideEnded", player).args[1], "Dismount")
		end)
	end)

	describe("Server: admin panel, events and the runway cycle", function()
		it("starts and stops an event, one at a time, and knows no others", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local ok, message = admin(session, player, "StartEvent", { event = "MagmaRain" })
			expect.truthy(ok, message)
			local workspace = session:service("Workspace")
			expect.equal(workspace:GetAttribute("ServerEvent"), "MagmaRain")
			expect.falsy((admin(session, player, "StartEvent", { event = "MagmaRain" })), "already on")
			expect.falsy((admin(session, player, "StartEvent", { event = "Avalanche" })), "the Egg Avalanche is gone")

			expect.truthy((admin(session, player, "StopEvent")))
			expect.equal(workspace:GetAttribute("ServerEvent"), nil)
			expect.falsy((admin(session, player, "StopEvent")), "nothing left to stop")
			expect.falsy((admin(session, player, "StartEvent", { event = "Nonsense" })))
		end)

		-- The events' notices sent to everyone (event, stage, info), in order.
		local function notices(session)
			local list = {}
			for _, entry in session:sent("EventNotice", "all") do
				table.insert(list, { event = entry.args[1], stage = entry.args[2], info = entry.args[3] })
			end
			return list
		end

		it(
			"starts Titan eggs in the zones asked for, several at once and alongside Magma Rain, until stopped",
			function()
				local session = startServer()
				local player = session:addPlayer(1, "Tester")
				session:heartbeat(1 / 60)
				session:clearSent()
				local ok, message = admin(session, player, "StartEvent", { event = "Titan", zone = 2 })
				expect.truthy(ok, message)
				local workspace = session:service("Workspace")
				expect.equal(workspace:GetAttribute("ServerEvent"), "Titan")
				expect.equal(workspace:GetAttribute("TitanZones"), "2")
				session:heartbeat(1 / 60, 2)
				local titan
				for _, entry in session:sent("EggSpawned", "all") do
					if entry.args[1].kg >= 50_000_000 then
						titan = entry.args[1]
					end
				end
				expect.truthy(titan, "a Titan egg landed")
				expect.equal(titan.zone, 2)
				local landed = notices(session)[1]
				expect.equal(landed.event, "Titan")
				expect.equal(landed.stage, "Landed")
				expect.equal(landed.info.zone, 2)
				expect.equal(landed.info.kind, titan.kind)

				-- Another Titan egg, and Magma Rain too, all at once (decided 1 Dec 2026, from the admin panel).
				ok, message = admin(session, player, "StartEvent", { event = "Titan", zone = 4 })
				expect.truthy(ok, message)
				expect.equal(workspace:GetAttribute("TitanZones"), "2,4")
				ok, message = admin(session, player, "StartEvent", { event = "MagmaRain" })
				expect.truthy(ok, message)
				expect.equal(workspace:GetAttribute("ServerEvent"), "Titan,MagmaRain")
				session:heartbeat(1 / 60, 2)
				local titans = 0
				for _, entry in session:sent("EggSpawned", "all") do
					if entry.args[1].kg >= 50_000_000 then
						titans += 1
					end
				end
				expect.equal(titans, 2, "two Titan eggs")

				-- Stopping one leaves the other on.
				session:clearSent()
				expect.truthy((admin(session, player, "StopEvent", { event = "MagmaRain" })))
				expect.equal(workspace:GetAttribute("ServerEvent"), "Titan")
				expect.truthy((admin(session, player, "StopEvent", { event = "Titan" })))
				session:heartbeat(1 / 60)
				expect.equal(workspace:GetAttribute("ServerEvent"), nil)
				expect.equal(workspace:GetAttribute("TitanZones"), nil)
				expect.equal(notices(session)[1].stage, "Ended")
				local gone = {}
				for _, entry in session:sent("EggRemoved", "all") do
					gone[entry.args[1]] = true
				end
				expect.truthy(gone[titan.id], "its egg goes")
				expect.falsy((admin(session, player, "StopEvent", { event = "Titan" })), "not on")
			end
		)

		it("starts Magma Rain, dropping meteors on the runway until the runway closes", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(0.1, 20)
			session:clearSent()
			local ok, message = admin(session, player, "StartEvent", { event = "MagmaRain" })
			expect.truthy(ok, message)
			local workspace = session:service("Workspace")
			expect.equal(workspace:GetAttribute("ServerEvent"), "MagmaRain")
			expect.equal(notices(session)[1].stage, "Started")
			session:heartbeat(0.1, 300)
			local meteors = session:sent("MeteorFalling", "all")
			expect.truthy(#meteors >= 5, `{#meteors} meteors in 30 seconds`)
			local meteor = meteors[1].args[1]
			expect.truthy(meteor.landAt > 0 and meteor.radius > 0 and meteor.z >= 0)
			admin(session, player, "CloseRunway")
			session:heartbeat(1 / 60, 2)
			expect.equal(workspace:GetAttribute("ServerEvent"), nil, "over at the closure")
			expect.equal(notices(session)[#notices(session)].stage, "Ended")
		end)

		it("closes and reopens the runway on demand, ending an event at the closure", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(0.1, 100)
			local CycleClock = session:require(session:service("ReplicatedStorage").Shared.CycleClock)
			local workspace = session:service("Workspace")
			admin(session, player, "StartEvent", { event = "MagmaRain" })
			expect.falsy((admin(session, player, "OpenRunway")), "already open")

			session:clearSent()
			local ok, message = admin(session, player, "CloseRunway")
			expect.truthy(ok, message)
			session:heartbeat(1 / 60)
			expect.equal(CycleClock.getState(session.clock).phase, "Closed")
			expect.truthy(workspace:GetAttribute("CycleOffset") > 0, "every device is told the new offset")
			expect.truthy(#session:sent("EggRemoved", "all") > 0, "the closure clears the eggs")
			expect.equal(session:lastSent("EggRemoved", "all").args[2], "Closure")
			expect.equal(workspace:GetAttribute("ServerEvent"), nil, "the event ends at the closure")
			expect.falsy((admin(session, player, "CloseRunway")), "already closed")

			ok = admin(session, player, "OpenRunway")
			expect.truthy(ok)
			session:clearSent()
			session:heartbeat(0.1, 100)
			expect.equal(CycleClock.getState(session.clock).phase, "Open")
			expect.truthy(#session:sent("EggSpawned", "all") > 0, "eggs drop again")
		end)

		it("starts and ends a server luck boost without a purchase", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local ShopService = session:require(server(session).Services.ShopService)
			local ok, message = admin(session, player, "StartLuck", { multiplier = 4 })
			expect.truthy(ok, message)
			expect.equal(message, "Luck x4 for everyone for 15 minutes.")
			local boosts = session:lastSent("LuckChanged", "all").args[1]
			expect.equal(#boosts, 1)
			expect.equal(boosts[1].multiplier, 4)
			expect.falsy((admin(session, player, "StartLuck", { multiplier = 3 })), "only the shop's boosts")

			expect.truthy((admin(session, player, "StopLuck")))
			expect.equal(#ShopService.GetLuckBoosts(), 0)
			expect.equal(#session:lastSent("LuckChanged", "all").args[1], 0, "every device is told")
			expect.falsy((admin(session, player, "StopLuck")), "nothing left to end")
		end)

		it("runs Magma Rain on its own on the half hour, warning a minute before", function()
			-- Cycle 1014 is a Magma Rain cycle (6 of every 12; a cycle is 5 minutes).
			local session = startServer({ clock = 300 * 1014 - 40 })
			session:heartbeat(1 / 60)
			local soon = session:lastSent("EventNotice", "all")
			expect.equal(soon.args[1], "MagmaRain")
			expect.equal(soon.args[2], "Soon")
			expect.equal(soon.args[3].seconds, 40)
			session:heartbeat(1, 45)
			expect.equal(session:service("Workspace"):GetAttribute("ServerEvent"), "MagmaRain")
			-- It ends when the runway closes and does not start again in the next cycle.
			session:heartbeat(1, 300)
			expect.equal(session:service("Workspace"):GetAttribute("ServerEvent"), nil)
		end)

		it("runs the Titan Egg on its own on the hour", function()
			-- Cycle 1008 is a Titan Egg cycle (0 of every 12).
			local session = startServer({ clock = 300 * 1008 + 5 })
			session:heartbeat(1 / 60, 3)
			local workspace = session:service("Workspace")
			expect.equal(workspace:GetAttribute("ServerEvent"), "Titan")
			expect.truthy(tonumber(workspace:GetAttribute("TitanZones")), "the zone it landed in")
			local titans = 0
			for _, entry in session:sent("EggSpawned", "all") do
				if entry.args[1].kg >= 50_000_000 then
					titans += 1
				end
			end
			expect.equal(titans, 1, "one Titan egg")
		end)
	end)

	describe("Server: zone saddles", function()
		it("draws each zone's saddle with a design of its own, on a pet or on its own for its picture", function()
			local session = startServer()
			local Shared = session:service("ReplicatedStorage").Shared
			local PetRig = session:require(Shared.PetRig)
			local Saddles = session:require(Shared.Config.Saddles)
			-- Decided 2 Dec 2026: each saddle its own design after its zone, then cooler and more distinct: a piece only
			-- that zone's has, each, and the Snow, Ocean and Volcano with backs of their own (ice, a shell, a throne).
			local ownBack = { Snow = "IceBack", Ocean = "Rib", Volcano = "Throne" }
			local own = {
				Forest = "Acorn",
				Desert = "Wing",
				Snow = "Shard",
				Jungle = "Feather",
				Ocean = "Wave",
				Volcano = "DemonHorn",
				Prehistoric = "Frill",
			}
			for _, style in Saddles.List do
				local saddle = PetRig.buildSaddle(style.id)
				expect.truthy(saddle, style.id)
				expect.equal(saddle:GetAttribute("Zone"), style.id)
				expect.truthy(saddle:FindFirstChild(own[style.id]), `{style.id} has its {own[style.id]}`)
				expect.truthy(saddle:FindFirstChild("Gem") and saddle:FindFirstChild("Seat"), style.id)
				if ownBack[style.id] then
					expect.truthy(saddle:FindFirstChild(ownBack[style.id]), `{style.id} has its own back`)
					expect.falsy(saddle:FindFirstChild("Back"), `{style.id} has no leather back`)
				else
					expect.truthy(saddle:FindFirstChild("Back"), `{style.id} has the leather back`)
				end
				local parts = #saddle:GetChildren()
				expect.truthy(parts <= 60, `{style.id} has {parts} parts`)
				for id, name in own do
					if id ~= style.id then
						expect.falsy(saddle:FindFirstChild(name), `{style.id} has no {name}`)
					end
				end
			end
			expect.equal(PetRig.buildSaddle("Nonsense"), nil)
			-- On a pet: welded to the limb its rider sits on, with the zone's design.
			local pet = PetRig.build("Fox")
			PetRig.addSaddle(pet, Saddles.ById.Ocean)
			expect.truthy(pet.Saddle:FindFirstChild("Pearl"), "the Ocean's pearl")
			expect.equal(
				pet.Saddle.Rib:FindFirstChildOfClass("WeldConstraint").Part0.Name,
				pet:GetAttribute("SeatLimb")
			)
		end)
	end)

	describe("Server: Model Showroom", function()
		-- Pets and eggs laid out the way tools/export-models does, in folders as Studio's Import Roblox Model adds
		-- them (saved to a model file and read back), near the hub where an import lands.
		local function importModels(session, petParent, eggParent)
			local Shared = session:service("ReplicatedStorage").Shared
			local PetRig = session:require(Shared.PetRig)
			local EggRig = session:require(Shared.EggRig)
			local EggSpec = session:require(Shared.EggSpec)

			local pets = roblox.Instance.new("Folder")
			pets.Name = "Roll an Egg Pets"
			local forest = roblox.Instance.new("Folder")
			forest.Name = "Forest"
			forest.Parent = pets
			for index, kind in { "Fox", "Bear" } do
				local pet = PetRig.build(kind)
				pet:PivotTo(roblox.CFrame.new(index * 12, pet:GetAttribute("GroundOffset"), -20))
				pet.Parent = forest
			end

			local eggs = roblox.Instance.new("Folder")
			eggs.Name = "Roll an Egg Eggs"
			local desert = roblox.Instance.new("Folder")
			desert.Name = "Desert"
			desert.Parent = eggs
			for index, kind in { "Sandy", "Sphinx" } do
				local _, rarity = EggSpec.placeOf(kind)
				local egg = EggRig.build(kind, EggSpec.get(2, rarity))
				egg.Name = kind .. " Egg"
				egg:PivotTo(roblox.CFrame.new(index * 10, 5, -60) * roblox.CFrame.Angles(0, 0, math.pi / 2))
				egg.Parent = desert
			end

			pets = roblox.deserializeModel(roblox.serializeModel({ pets }))[1]
			eggs = roblox.deserializeModel(roblox.serializeModel({ eggs }))[1]
			pets.Parent = petParent
			eggs.Parent = eggParent
			return pets, eggs
		end

		-- The lowest and highest corners of every visible part under `container`, as { x, y, z } tables.
		local function bounds(container)
			local low, high = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
			for _, part in container:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					local p = part.CFrame.Position
					for axis, value in { p.X, p.Y, p.Z } do
						low[axis] = math.min(low[axis], value)
						high[axis] = math.max(high[axis], value)
					end
				end
			end
			return low, high
		end

		it("moves the imported pets and eggs onto the showroom floor, keeping their layout", function()
			local fox, bear, gap
			local session = startServer({
				before = function(starting)
					local pets =
						importModels(starting, starting:service("Workspace"), starting:service("ServerStorage"))
					fox, bear = pets.Forest.Fox, pets.Forest.Bear
					gap = bear.Root.CFrame.Position - fox.Root.CFrame.Position
				end,
			})
			local Showroom = session:require(session:service("ReplicatedStorage").Shared.Showroom)
			local workspace = session:service("Workspace")
			local showroom = workspace:FindFirstChild("Showroom")
			expect.truthy(showroom, "Workspace.Showroom")
			local pets = showroom:FindFirstChild("Roll an Egg Pets")
			local eggs = showroom:FindFirstChild("Roll an Egg Eggs")
			expect.truthy(pets, "the imported pets are in the showroom")
			expect.truthy(eggs, "the imported eggs too, brought out of ServerStorage")
			expect.equal(workspace:FindFirstChild("Roll an Egg Pets"), nil, "and gone from the hub")

			-- Still laid out the same, and still in one piece.
			expect.truthy(fox.Parent ~= nil and fox:IsDescendantOf(showroom), "the same Fox model")
			local moved = bear.Root.CFrame.Position - fox.Root.CFrame.Position
			expect.truthy((moved - gap).Magnitude < 1e-3, "the Bear is where it was next to the Fox")
			expect.truthy(
				(fox.Body.CFrame.Position - fox.Root.CFrame.Position - fox.Root.Body.C0.Position).Magnitude < 1e-3,
				"the Fox's body is still on its joint"
			)

			-- Pets left of the aisle, eggs right of it, both on the floor at the front line.
			local petLow, petHigh = bounds(pets)
			local eggLow = bounds(eggs)
			expect.truthy(petHigh[1] <= Showroom.X - Showroom.AISLE / 2 + 1e-3, "pets left of the aisle")
			expect.truthy(eggLow[1] >= Showroom.X - 1, "eggs right of the aisle")
			expect.truthy(petLow[2] >= Showroom.FLOOR_Y - 1e-3, "pets on the floor")
			expect.truthy(petLow[3] >= Showroom.Z - 1, "from the front line back")

			local fixtures = showroom.Fixtures
			local floor = fixtures.Floor
			local top = floor.Position.Y + floor.Size.Y / 2
			expect.near(top, Showroom.FLOOR_Y, 1e-3, "floor height")
			expect.truthy(floor.Position.X - floor.Size.X / 2 < petLow[1], "the floor reaches past the pets")
			expect.equal(fixtures.PetsSign.SurfaceGui.TextLabel.Text, "PETS")
			local labels = {}
			for _, child in fixtures:GetChildren() do
				if child.Name == "Label" then
					table.insert(labels, child.BillboardGui.TextLabel.Text)
				end
			end
			table.sort(labels)
			expect.equal(table.concat(labels, ","), "Bear,Fox,Sandy Egg,Sphinx Egg")
			expect.equal(fixtures:FindFirstChild("BuildingSign"), nil, "nothing left to build")
			expect.equal(#session.warnings, 0, "warnings: " .. table.concat(session.warnings, "; "))
		end)

		it("sends visitors there from the admin panel, and back to the hub from the floor", function()
			local session = startServer({
				before = function(starting)
					importModels(starting, starting:service("Workspace"), starting:service("Workspace"))
				end,
			})
			local Showroom = session:require(session:service("ReplicatedStorage").Shared.Showroom)
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local ok, message = admin(session, player, "Teleport", { to = "Showroom" })
			expect.truthy(ok, message)
			expect.equal(message, "Teleported to the Model Showroom.")
			local x, y, z = Showroom.arrivalPoint()
			expect.near(root.CFrame.Position.X, x, 1e-3)
			expect.near(root.CFrame.Position.Y, y + 3.5, 1e-3)
			expect.near(root.CFrame.Position.Z, z, 1e-3)
			expect.truthy(root.CFrame.LookVector.Z > 0.99, "facing the models")

			local pad = session:service("Workspace").Showroom.Fixtures.HubPad
			session:fire(pad.ProximityPrompt, "Triggered", player)
			expect.near(root.CFrame.Position.Z, -shared(session).Runway.HUB_LENGTH / 2, 1e-3, "back at the hub")
		end)

		it("moves the imported folders in the place itself from Studio's command bar", function()
			-- In edit mode nothing runs: just the module, required from the command bar.
			local session = Studio.open(place, { isServer = true })
			local workspace = session:service("Workspace")
			local pets = importModels(session, workspace, workspace)
			local service = session:require(server(session).Services.ShowroomService)
			local Showroom = session:require(session:service("ReplicatedStorage").Shared.Showroom)
			expect.equal(service.MoveImportedModels(), 2)
			expect.equal(pets.Parent, workspace, "left where it was in the Explorer")
			local _, high = bounds(pets)
			expect.truthy(math.abs(high[1] - (Showroom.X - Showroom.AISLE / 2)) < 3, "but standing in the showroom")
			-- Running it again changes nothing.
			local before = pets.Forest.Fox.Root.CFrame.Position
			service.MoveImportedModels()
			expect.truthy((pets.Forest.Fox.Root.CFrame.Position - before).Magnitude < 1e-3, "stays put")
			expect.equal(workspace:FindFirstChild("Showroom"), nil, "and builds nothing else")
		end)

		it("builds every pet and egg from code when none were imported", function()
			local session = startServer()
			local Showroom = session:require(session:service("ReplicatedStorage").Shared.Showroom)
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local fixtures = session:service("Workspace").Showroom.Fixtures
			expect.truthy(fixtures.Floor, "an empty floor to start with")
			expect.truthy(fixtures:FindFirstChild("BuildingSign"), "saying the models are on their way")

			local ok, message = admin(session, player, "Teleport", { to = "Showroom" })
			expect.truthy(ok, message)
			expect.truthy(message:find("being built"), message)
			local service = session:require(server(session).Services.ShowroomService)
			local waited = 0
			while not service.IsReady() and waited < 120 do
				task.wait(0.05)
				waited += 0.05
			end
			expect.truthy(service.IsReady(), "built in time")

			local showroom = session:service("Workspace").Showroom
			local pets = showroom["Pets (built from code)"]
			local eggs = showroom["Eggs (built from code)"]
			local petCount, eggCount = 0, 0
			for _, zone in pets:GetChildren() do
				petCount += #zone:GetChildren()
			end
			for _, zone in eggs:GetChildren() do
				eggCount += #zone:GetChildren()
			end
			expect.equal(petCount, 56)
			expect.equal(eggCount, 56)
			expect.equal(#pets:GetChildren(), 7, "a row per zone")

			-- Forest eggs stand on end on the floor, right of the aisle.
			local leafy = eggs.Forest["Leafy Egg"]
			local low, high = bounds(leafy)
			expect.near(low[2], Showroom.FLOOR_Y, 0.6, "on the floor")
			expect.truthy(high[2] - low[2] > high[1] - low[1], "standing up")
			expect.truthy(low[1] >= Showroom.X, "right of the aisle")
			-- Pets stand on the floor, their root as high above it as it is in the game.
			local fox = pets.Forest.Fox
			expect.near(fox.Root.CFrame.Position.Y, Showroom.FLOOR_Y + fox:GetAttribute("GroundOffset"), 1e-3)

			fixtures = showroom.Fixtures
			expect.equal(fixtures:FindFirstChild("BuildingSign"), nil)
			local labels = 0
			for _, child in fixtures:GetChildren() do
				if child.Name == "Label" then
					labels += 1
				end
			end
			expect.equal(labels, 112, "a name over every model")
		end)
	end)

	describe("Server: map", function()
		it(
			"follows the winding runway with kerbs, leaves every gap open over a deep chasm, and paints the start zone",
			function()
				local session = startServer()
				local map = session:service("Workspace").Map
				local runway = shared(session).Runway
				local tuning = shared(session).Tuning
				for zoneId, zone in shared(session).Zones.List do
					local folder = map[zone.key]
					local half = runway.zoneWidth(zoneId) / 2
					-- The length of the gaps on each side.
					local gapLength = { [-1] = 0, [1] = 0 }
					for _, gap in runway.wallGaps(zoneId) do
						gapLength[gap.side] += gap.endZ - gap.startZ
					end
					-- A kerb down each edge beside the banks, just outside the runway wherever its bends take it; none
					-- across the gaps (decided 25 Nov 2026: they drop away from the edge).
					local kerbLength = { [-1] = 0, [1] = 0 }
					for _, part in folder.Ground:GetChildren() do
						local side = if part.Name == "KerbLeft" then 1 elseif part.Name == "KerbRight" then -1 else nil
						if side then
							local position = part.CFrame.Position
							kerbLength[side] += part.Size.Z * math.cos(runway.heading(position.Z))
							local across = side * runway.lateralOf(position.X, position.Z)
							expect.truthy(across > half, `{zone.key} {part.Name} side`)
							expect.truthy(across < half + 4, `{zone.key} {part.Name} beside the runway`)
							-- (Two studs in from each end of the gap: on a bend, the last sliver of kerb before it is
							-- turned with the runway, so its middle can be a fraction of a stud past the gap's start.)
							expect.falsy(runway.overGap(side, position.Z, -2), `{zone.key} no kerb across a gap`)
						elseif part.Name == "Row" then
							-- The ground stops at the edge at a gap: nothing juts out over the drop to stand on.
							local position = part.CFrame.Position
							for _, rowSide in { -1, 1 } do
								local reach = rowSide * (runway.lateralOf(position.X, position.Z)) + part.Size.X / 2
								if runway.overGap(rowSide, position.Z) then
									expect.near(reach, half, 1e-3, `{zone.key} row stops at the edge over a gap`)
								end
							end
						end
					end
					for _, side in { -1, 1 } do
						expect.truthy(
							kerbLength[side] >= runway.zoneLength(zoneId) - gapLength[side] - 1e-3,
							`{zone.key} kerbs`
						)
					end
					-- No railing or invisible wall across any gap (decided 25 Nov 2026: "remove the fence on the sides of
					-- all zones, player should be able to fall off and die"), but an invisible wall along the banks
					-- ("EdgeWall", high above where a leap can carry anyone), so no leap lands on them.
					for _, part in folder.Banks:GetDescendants() do
						expect.truthy(
							part.Name ~= "GapWall" and part.Name ~= "Rail" and part.Name ~= "Post",
							`{zone.key} {part.Name}: the gaps are open`
						)
					end
					for _, side in { -1, 1 } do
						local walled = 0
						for _, part in folder.Banks:GetChildren() do
							if part.Name == "EdgeWall" then
								local position = part.CFrame.Position
								local across = side * runway.lateralOf(position.X, position.Z)
								if across > 0 then
									expect.truthy(across < half + 3, "at the edge")
									expect.equal(part.Transparency, 1)
									expect.truthy(part.CanCollide, "solid")
									expect.truthy(part.Size.Y >= 60, "high")
									-- (Two studs in from each end of the gap, as for the kerbs.)
									expect.falsy(runway.overGap(side, position.Z, -2), "not across a gap")
									walled += part.Size.Z * math.cos(runway.heading(position.Z))
								end
							end
						end
						expect.truthy(
							walled >= runway.zoneLength(zoneId) - gapLength[side] - 1e-3,
							`{zone.key} banks walled on side {side}`
						)
					end
					-- Beyond each gap, a sheer cliff straight down from the edge into a chasm whose floor is far deeper
					-- than anyone can fall and live.
					for _, gap in runway.wallGaps(zoneId) do
						local face, deepest = 0, math.huge
						for _, part in folder.Banks:GetChildren() do
							if part:IsA("BasePart") then
								local position = part.CFrame.Position
								local inGap = position.Z > gap.startZ and position.Z < gap.endZ
								local across = gap.side * runway.lateralOf(position.X, position.Z)
								if inGap and across > 0 and part.Name == "ChasmFace" then
									expect.truthy(across < half, "under the runway's edge")
									face += part.Size.Z * math.cos(runway.heading(position.Z))
								elseif inGap and across > half and part.Name == "ChasmFloor" then
									deepest = math.min(deepest, position.Y + part.Size.Y / 2 - runway.BASE_Y)
									expect.truthy(
										position.Y + part.Size.Y / 2 < runway.BASE_Y - tuning.FALL_KILL_DEPTH - 20,
										"far below"
									)
								elseif
									position.Z > gap.startZ + 20
									and position.Z < gap.endZ - 20
									and across > half
									and across < half + 30
									and part.CanCollide
								then
									-- Nothing solid near the runway's height beyond the edge to land on. (Well inside
									-- the gap: on a bend, a bank block just past its end is turned with the runway, so
									-- its middle can be a few studs inside the gap's range.)
									expect.truthy(
										position.Y + part.Size.Y / 2 < runway.BASE_Y - tuning.FALL_KILL_DEPTH,
										`{zone.key} {part.Name} at {position.Y} beyond the edge`
									)
								end
							end
						end
						expect.truthy(face >= gap.endZ - gap.startZ - 1e-3, `{zone.key} gap at {gap.startZ} drops away`)
						expect.truthy(deepest < -80, `{zone.key} chasm floor at {deepest}`)
					end
				end

				-- No end cliff: the last zone goes on past the end of the runway, obstacles and all.
				expect.falsy(map:FindFirstChild("End"), "no end cliff")
				local lastZone = shared(session).Zones.List[runway.ZONE_COUNT]
				for copy = 1, runway.REPEATS do
					local repeatFolder = map:FindFirstChild(lastZone.key .. "Repeat" .. copy)
					expect.truthy(repeatFolder, "copy " .. copy)
					-- (The gates are shelved, Zones.GATES, so no copy has one either.)
					expect.equal(repeatFolder:FindFirstChild("SignPost"), nil, "copy " .. copy .. " has no gate")
				end
				local beyond = 0
				for _, obstacle in shared(session).Obstacles.all() do
					if obstacle.z > runway.LENGTH then
						beyond += 1
					end
				end
				expect.truthy(beyond > 0, "obstacles past the end")
				local built = 0
				for _, model in map.Obstacles:GetChildren() do
					if
						model:GetAttribute("ObstacleId")
						and shared(session).Obstacles.get(model:GetAttribute("ObstacleId")).z > runway.LENGTH
					then
						built += 1
					end
				end
				expect.equal(built, beyond, "and built")

				local strip = map.StartZone.Strip
				expect.equal(strip.SurfaceGui.TextLabel.Text, "START ZONE")
				-- Lying flat on the hub along its front edge, just behind the kerb above the ramp (decided 4 Dec 2026),
				-- written face up, its top edge pointing down the runway.
				local position = strip.CFrame.Position
				expect.near(strip.CFrame.LookVector.Y, 1, 1e-6)
				expect.near(strip.CFrame.UpVector.Z, 1, 1e-6)
				expect.truthy(position.Z + strip.Size.Y / 2 < 0, "on the hub, before the runway")
				expect.truthy(position.Z + strip.Size.Y / 2 > -10, "along the hub's front edge")
				expect.truthy(position.Y > runway.HUB_Y and position.Y < runway.HUB_Y + 0.5, "just above the hub")
			end
		)

		it("builds three leaderboards beside the start zone, facing into the hub", function()
			local session = startServer()
			local folder = session:service("Workspace").Map.Leaderboards
			local layout = session:require(session:service("ReplicatedStorage").Shared.HubLayout)
			local titles = { "TOP STAMINA", "TOP COLLECTORS", "TOP EARNERS" }
			for index, id in { "Stamina", "Collectors", "Earners" } do
				local board = folder:FindFirstChild(id)
				expect.truthy(board, id)
				local display = board.Screen.Display
				expect.equal(display.Banner.Title.Text, titles[index])
				expect.truthy(display.Rows.Row1 and display.Rows.Row8, "eight rows")
				expect.equal(display.Empty.Visible, true, "nobody yet")
				expect.near(board.Screen.CFrame.LookVector.Z, -1, 1e-6, "faces into the hub")
				expect.near(board.Screen.CFrame.Position.X, layout.leaderboardSpot(index).x, 1e-6)
				expect.truthy(board:FindFirstChild("YouStrip"), "a strip for each player's own line")
				expect.truthy(board:FindFirstChild("Lamp") and board:FindFirstChild("Crest"), "lamps and the egg")
				expect.truthy(board:FindFirstChild("Emblem"), "its emblem")
			end
			expect.falsy(folder:FindFirstChild("EggClaimers"), "the old board is shelved")
		end)

		it("ranks players by Max Stamina, pets found and dollars a second", function()
			local session = startServer()
			local folder = session:service("Workspace").Map.Leaderboards
			local alice = session:addPlayer(1, "Alice")
			session:addPlayer(2, "Bob")
			local cara = session:addPlayer(3, "Cara")
			session:heartbeat(1 / 60)
			dataOf(session, 1).MaxStaminaBonus = 900
			dataOf(session, 2).StaminaMultiplier = 4
			dataOf(session, 2).Discovered = { ["Fox/Normal"] = true, ["Fox/Gold"] = true, ["Owl/Normal"] = true }
			dataOf(session, 1).Discovered = { ["Fox/Normal"] = true }
			table.insert(dataOf(session, 3).Pets, {
				uid = "p",
				kind = "Bear",
				egg = "Bear",
				zone = 2,
				rarity = "Epic",
				variant = "Normal",
				inPen = true,
				hatchedAt = 0,
			})
			session:require(session:service("ServerScriptService").Server.Services.LeaderboardService).Refresh()

			local stamina = folder.Stamina.Screen.Display.Rows
			expect.equal(stamina.Row1.PlayerName.Text, "Alice")
			expect.equal(stamina.Row1.Handle.Text, "@Alice")
			expect.equal(stamina.Row1.Score.Text, "1K")
			expect.truthy(stamina.Row1.Face.Image:match("id=1&"), stamina.Row1.Face.Image)
			expect.equal(stamina.Row2.PlayerName.Text, "Bob")
			expect.equal(stamina.Row3.PlayerName.Text, "Cara")

			local collectors = folder.Collectors.Screen.Display.Rows
			expect.equal(collectors.Row1.PlayerName.Text, "Bob")
			expect.equal(collectors.Row1.Score.Text, "3")
			expect.equal(collectors.Row2.PlayerName.Text, "Alice")
			-- Nobody with nothing to count is listed.
			expect.equal(collectors.Row3.Visible, false)

			local earners = folder.Earners.Screen.Display.Rows
			expect.equal(earners.Row1.PlayerName.Text, "Cara")
			expect.equal(earners.Row1.Score.Text, "$40")
			expect.equal(earners.Row2.Visible, false)

			-- Each player's own score and place, for the strip their device draws under each board.
			expect.equal(alice:GetAttribute("LeaderboardStaminaScore"), 1000)
			expect.equal(alice:GetAttribute("LeaderboardStaminaRank"), 1)
			expect.equal(alice:GetAttribute("LeaderboardCollectorsRank"), 2)
			expect.equal(cara:GetAttribute("LeaderboardCollectorsRank"), 0)
			expect.equal(cara:GetAttribute("LeaderboardEarnersScore"), 40)
			expect.equal(#session.warnings, 0, "warnings: " .. table.concat(session.warnings, "; "))
		end)
	end)

	describe("Server: Friend Boost", function()
		it(
			"adds +10% to a pen's earnings for each friend in the server, none for strangers, and forgets a leaver",
			function()
				local session = startServer()
				session.saved.Player_1 = {
					Dollars = 0,
					Pets = {
						{
							uid = "earner",
							kind = "Bear",
							egg = "Bear",
							zone = 1,
							rarity = "Epic",
							variant = "Normal",
							inPen = true,
							hatchedAt = 0,
						},
					},
				}
				session:makeFriends(1, 2)
				session:makeFriends(3, 1)
				local services = session:service("ServerScriptService").Server.Services
				local inventoryService = session:require(services.InventoryService)
				local friendService = session:require(services.FriendService)
				local players = session:service("Players")

				local tester = session:addPlayer(1, "Tester")
				session:heartbeat(1 / 60)
				expect.equal(tester:GetAttribute("FriendBoost"), 0, "nobody here yet")
				local alone = inventoryService.GetIncome(tester)
				expect.truthy(alone > 0, "the pen earns")

				local stranger = session:addPlayer(4, "Stranger")
				session:heartbeat(1 / 60)
				expect.equal(tester:GetAttribute("FriendBoost"), 0, "a stranger adds nothing")
				expect.equal(stranger:GetAttribute("FriendBoost"), 0)

				local pal = session:addPlayer(2, "Pal")
				session:heartbeat(1 / 60)
				expect.equal(tester:GetAttribute("FriendBoost"), 10)
				expect.equal(pal:GetAttribute("FriendBoost"), 10, "both ways")
				expect.equal(stranger:GetAttribute("FriendBoost"), 0)
				expect.near(inventoryService.GetIncome(tester), alone * 1.1, 1e-6)
				expect.near(inventoryService.GetAwayIncome(tester), alone, 1e-6, "offline earnings leave it out")
				expect.truthy(session:lastSent("Notice", tester).args[1]:find("Pal"), "told their friend is here")
				expect.truthy(session:lastSent("Notice", pal).args[1]:find("Tester"))

				local buddy = session:addPlayer(3, "Buddy")
				session:heartbeat(1 / 60)
				expect.equal(friendService.FriendCount(tester), 2)
				expect.equal(tester:GetAttribute("FriendBoost"), 20)
				expect.equal(buddy:GetAttribute("FriendBoost"), 10)
				expect.equal(pal:GetAttribute("FriendBoost"), 10, "Pal and Buddy are not friends")
				-- What the wallet shows under the dollars, and what is paid.
				expect.near(session:lastSent("DollarsChanged", tester).args[2], alone * 1.2, 1e-6)
				local data = dataOf(session, 1)
				local before = data.Dollars
				task.wait(0.6)
				session:heartbeat(1 / 60)
				expect.truthy(data.Dollars > before, "paid with the boost")
				expect.near(session:lastSent("DollarsChanged", tester).args[2], alone * 1.2, 1e-6)

				-- A friend leaving takes their share with them.
				session:fire(players, "PlayerRemoving", pal)
				pal.Parent = nil
				expect.equal(tester:GetAttribute("FriendBoost"), 10)
				expect.near(inventoryService.GetIncome(tester), alone * 1.1, 1e-6)
				session:fire(players, "PlayerRemoving", buddy)
				buddy.Parent = nil
				expect.equal(tester:GetAttribute("FriendBoost"), 0)
				expect.near(inventoryService.GetIncome(tester), alone, 1e-6)
			end
		)

		it("counts no more than five friends, and treats a failed friend check as not friends", function()
			local session = startServer()
			for userId = 2, 8 do
				session:makeFriends(1, userId)
			end
			local tester = session:addPlayer(1, "Tester")
			for userId = 2, 7 do
				session:addPlayer(userId, `Friend{userId}`)
			end
			session:heartbeat(1 / 60)
			expect.equal(tester:GetAttribute("FriendBoost"), 50, "six friends count as five")

			-- Roblox's web servers fail to answer: no boost, and no error.
			session.friends = nil
			local late = session:addPlayer(8, "Late")
			session:heartbeat(1 / 60)
			expect.equal(late:GetAttribute("FriendBoost"), 0)
			expect.equal(tester:GetAttribute("FriendBoost"), 50)
		end)
	end)

	describe("Server: offline earnings", function()
		it("welcomes a player back with an hour of their pen's earnings, to claim at x1 or buy x3", function()
			local session = startServer()
			local now = session.clock
			session.saved.Player_1 = {
				Dollars = 100,
				-- Away for two hours: only the first counts.
				LastSeen = now - 7200,
				Pets = {
					{
						uid = "earner",
						kind = "Bear",
						egg = "Bear",
						zone = 1,
						rarity = "Epic",
						variant = "Normal",
						inPen = true,
						hatchedAt = 0,
					},
				},
			}
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local inventoryService =
				session:require(session:service("ServerScriptService").Server.Services.InventoryService)
			local income = inventoryService.GetIncome(player)
			expect.truthy(income > 0, "the pen earns")
			local shown = session:lastSent("OfflineEarnings", player).args[1]
			expect.equal(shown.amount, math.floor(income * 3600))
			expect.near(shown.away, 7200, 1)
			local data = dataOf(session, 1)
			expect.equal(data.Offline.amount, shown.amount)
			expect.near(data.LastSeen, session.clock, 1)

			-- Claim! pays it once and closes the popup.
			local before = data.Dollars
			session:fromClient("ClaimOffline", player)
			expect.near(data.Dollars - before, shown.amount, income)
			expect.equal(session:lastSent("OfflineEarnings", player).args[1], nil)
			task.wait(SHOP_COOLDOWN)
			before = data.Dollars
			session:fromClient("ClaimOffline", player)
			expect.near(data.Dollars, before, income, "only once")

			-- Claim x3 (a Studio test purchase: it has no product ID yet) pays the other two thirds.
			before = data.Dollars
			session:fromClient("RequestPurchase", player, "OfflineTriple")
			local result = purchaseResult(session, player)
			expect.equal(result[1], "OfflineTriple")
			expect.equal(result[2], true)
			expect.near(data.Dollars - before, shown.amount * 2, income)
			expect.equal(data.Offline.given, shown.amount * 3)
			-- It is not offered again for the same earnings.
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "OfflineTriple")
			result = purchaseResult(session, player)
			expect.equal(result[2], false)
			expect.equal(result[3], "There's nothing to claim.")

			-- Leaving saves when they were last seen.
			session:fire(session:service("Players"), "PlayerRemoving", player)
			expect.near(session.saved.Player_1.LastSeen, session.clock, 1)
			expect.equal(#session.warnings, 0, "warnings: " .. table.concat(session.warnings, "; "))
		end)

		it("pays unclaimed earnings as the player leaves, and shows nothing to a new player", function()
			local session = startServer()
			session.saved.Player_1 = {
				LastSeen = session.clock - 600,
				Pets = {
					{
						uid = "earner",
						kind = "Bear",
						egg = "Bear",
						zone = 1,
						rarity = "Epic",
						variant = "Normal",
						inPen = true,
						hatchedAt = 0,
					},
				},
			}
			local player = session:addPlayer(1, "Tester")
			local newcomer = session:addPlayer(2, "Newcomer")
			session:heartbeat(1 / 60)
			local amount = session:lastSent("OfflineEarnings", player).args[1].amount
			expect.truthy(amount > 0)
			expect.equal(session:lastSent("OfflineEarnings", newcomer), nil, "nothing for a new player")
			local before = dataOf(session, 1).Dollars
			session:fire(session:service("Players"), "PlayerRemoving", player)
			expect.truthy(session.saved.Player_1.Dollars >= before + amount, "paid on leaving")
			expect.equal(session.saved.Player_1.Offline.given, amount)
		end)

		it("lets admins see the popup as if back from an hour away", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local ok, message = admin(session, player, "OfflineEarnings")
			expect.equal(ok, false)
			expect.equal(message, "Your pen earns nothing yet: put a pet in it first.")
			table.insert(dataOf(session, 1).Pets, {
				uid = "earner",
				kind = "Bear",
				egg = "Bear",
				zone = 1,
				rarity = "Epic",
				variant = "Normal",
				inPen = true,
				hatchedAt = 0,
			})
			ok, message = admin(session, player, "OfflineEarnings")
			expect.equal(ok, true, message)
			local shown = session:lastSent("OfflineEarnings", player).args[1]
			expect.truthy(shown.amount > 0)
			expect.near(shown.away, 3600, 1)
		end)
	end)

	describe("Server: shop", function()
		it("grants Studio test purchases of items with no product ID yet", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			session:fromClient("RequestPurchase", player, "Dollars1")
			expect.equal(dataOf(session, 1).Dollars, 5000)
			local result = purchaseResult(session, player)
			expect.equal(result[1], "Dollars1")
			expect.equal(result[2], true)
			expect.truthy(result[3]:match("^%+%$5K!"), result[3])
			expect.equal(session:lastSent("PlayerStateUpdated", player).args[1].dollars, 5000)
			expect.equal(#session.prompts, 0, "no Roblox prompt")

			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "Stamina1")
			session:heartbeat(1 / 60)
			expect.equal(dataOf(session, 1).MaxStaminaBonus, 500)
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 600)
		end)

		it("finishes growing every egg with Grow All, or one with Skip, priced by the time left", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local Server = session:service("ServerScriptService").Server
			local InventoryService = session:require(Server.Services.InventoryService)
			local Plots = session:require(session:service("ReplicatedStorage").Shared.Plots)
			local data = dataOf(session, 1)
			session:fromClient("RequestPurchase", player, "GrowAll")
			expect.equal(purchaseResult(session, player)[3], "No eggs are growing.")

			InventoryService.AddEgg(player, 1, "Epic", "Bear")
			InventoryService.AddEgg(player, 1, "Mythic", "ToadstoolKing")
			for index, spot in { 20, 40 } do
				local x, z = Plots.point(1, spot, 0)
				session:heartbeat(0.3)
				session:fromClient("PlaceEgg", player, data.Eggs[1].uid, x, z)
				expect.equal(#data.Hatching, index)
			end
			local bear, king = data.Hatching[1], data.Hatching[2]

			-- Skip on one egg finishes that egg only.
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "Skip:" .. bear.uid)
			local result = purchaseResult(session, player)
			expect.equal(result[2], true)
			expect.equal(result[3], "Your egg is ready to open! (Studio test purchase)")
			local HatchMath = session:require(session:service("ReplicatedStorage").Shared.HatchMath)
			expect.equal(HatchMath.timeLeft(bear, session.clock), 0)
			expect.truthy(HatchMath.timeLeft(king, session.clock) > 0, "still growing")
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "Skip:" .. bear.uid)
			expect.equal(purchaseResult(session, player)[3], "This egg is ready to open!")

			-- Grow All finishes the rest.
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "GrowAll")
			expect.equal(purchaseResult(session, player)[3], "Your egg is ready to open! (Studio test purchase)")
			expect.equal(HatchMath.timeLeft(king, session.clock), 0)
			expect.equal(#data.Pets, 0, "ready, not opened")
			for _, uid in { bear.uid, king.uid } do
				session:heartbeat(0.3)
				session:fromClient("OpenEgg", player, uid)
			end
			expect.equal(#data.Pets, 2)
		end)

		it("boosts the whole server's luck and tells everyone", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			session:fromClient("RequestPurchase", player, "Luck4")

			local boosts = session:lastSent("LuckChanged", "all").args[1]
			expect.equal(#boosts, 1)
			expect.equal(boosts[1].multiplier, 4)
			expect.near(boosts[1].endsAt - session.clock, 15 * 60, 1)
			expect.truthy(session:lastSent("Announce", "all").args[1]:match("luck x4"), "announcement")
			local state = session:remote("GetShopState").OnServerInvoke(player)
			expect.equal(state.luck[1].multiplier, 4)
		end)

		it("refuses items with no product ID in a live game", function()
			local session = startServer({ live = true })
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			session:fromClient("RequestPurchase", player, "Dollars1")
			expect.equal(dataOf(session, 1).Dollars, 0)
			local result = purchaseResult(session, player)
			expect.equal(result[2], false)
			expect.equal(result[3], "This isn't for sale yet.")
		end)

		it("shows Roblox's prompt for items with an ID, and grants each receipt once", function()
			local session = startServer()
			shopConfig(session).ProductsById.Dollars2.productId = 1111
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			session:fromClient("RequestPurchase", player, "Dollars2")
			expect.equal(#session.prompts, 1)
			expect.equal(session.prompts[1].kind, "Product")
			expect.equal(session.prompts[1].id, 1111)
			expect.equal(dataOf(session, 1).Dollars, 0, "nothing granted until Roblox confirms")

			local granted = roblox.Enum.ProductPurchaseDecision.PurchaseGranted
			local receipt = { PlayerId = 1, ProductId = 1111, PurchaseId = "receipt-1" }
			expect.equal(processReceipt(session, receipt), granted)
			expect.equal(dataOf(session, 1).Dollars, 50000)
			-- Roblox can send the same receipt again: nothing more is granted.
			expect.equal(processReceipt(session, receipt), granted)
			expect.equal(dataOf(session, 1).Dollars, 50000)
			expect.truthy(table.find(session.saved.Player_1.PurchaseIds, "receipt-1"), "receipt saved")
		end)

		it("only reports a purchase as granted once it is saved", function()
			local session = startServer()
			shopConfig(session).ProductsById.Dollars2.productId = 1111
			session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			session.savesPaused = true
			local decision
			task.spawn(function()
				decision = processReceipt(session, { PlayerId = 1, ProductId = 1111, PurchaseId = "receipt-2" })
			end)
			expect.equal(decision, nil, "still waiting for the save")
			expect.equal(dataOf(session, 1).Dollars, 50000)

			session.savesPaused = false
			session.profiles.Player_1:Save()
			expect.equal(decision, roblox.Enum.ProductPurchaseDecision.PurchaseGranted)
		end)

		it("leaves receipts for unknown products or absent players for later", function()
			local session = startServer()
			shopConfig(session).ProductsById.Dollars2.productId = 1111
			session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local later = roblox.Enum.ProductPurchaseDecision.NotProcessedYet
			expect.equal(processReceipt(session, { PlayerId = 1, ProductId = 999, PurchaseId = "a" }), later)
			expect.equal(processReceipt(session, { PlayerId = 42, ProductId = 1111, PurchaseId = "b" }), later)
			expect.equal(dataOf(session, 1).Dollars, 0)
		end)

		it("upgrades the pen with dollars or Robux, the same upgrade as the green button", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local plot = session:service("Workspace").Map.Plots.Plot1

			session:fromClient("BuyWithDollars", player, "PenUpgrade")
			local result = purchaseResult(session, player)
			expect.equal(result[2], false)
			expect.equal(result[3], "A bigger pen costs $750: you have $0")
			expect.equal(dataOf(session, 1).PenLevel, 1)

			dataOf(session, 1).Dollars = 3000
			task.wait(SHOP_COOLDOWN)
			session:fromClient("BuyWithDollars", player, "PenUpgrade")
			expect.equal(dataOf(session, 1).PenLevel, 2)
			expect.equal(dataOf(session, 1).Dollars, 2250)
			expect.equal(session:lastSent("PlayerStateUpdated", player).args[1].penLevel, 2)
			expect.equal(session:lastSent("InventoryChanged", player).args[1].penLevel, 2)
			expect.equal(plot:GetAttribute("PenLevel"), 2, "the pen grew")
			expect.equal(purchaseResult(session, player)[2], true)

			-- With Robux (a Studio test purchase here), no dollars are taken.
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "PenUpgrade")
			expect.equal(dataOf(session, 1).PenLevel, 3)
			expect.equal(dataOf(session, 1).Dollars, 2250)
			expect.equal(plot:GetAttribute("PenLevel"), 3)
			expect.truthy(purchaseResult(session, player)[3]:match("^Bigger pen!"), purchaseResult(session, player)[3])

			dataOf(session, 1).PenLevel = 9
			task.wait(SHOP_COOLDOWN)
			session:fromClient("BuyWithDollars", player, "PenUpgrade")
			expect.equal(purchaseResult(session, player)[2], false)
			expect.equal(dataOf(session, 1).Dollars, 2250)
		end)

		it("sells a pack: its pet, dollars, a stamina boost for good, its trail and revives, once a player", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = dataOf(session, 1)

			session:fromClient("RequestPurchase", player, "EpicPack")
			session:heartbeat(1 / 60)
			local result = purchaseResult(session, player)
			expect.equal(result[1], "EpicPack")
			expect.equal(result[2], true)
			expect.truthy(result[3]:match("^Epic Pack unlocked!"), result[3])
			expect.truthy(result[3]:match("Molten Sabertooth Cat"), result[3])
			expect.equal(data.Packs.EpicPack, true)
			expect.equal(data.Dollars, 250000)
			expect.equal(data.PackStamina, 8)
			expect.equal(data.Revives, 2)
			expect.equal(#data.Pets, 1)
			expect.equal(data.Pets[1].variant, "Molten")
			expect.equal(data.Pets[1].inPen, true)
			expect.equal(data.Trails.Equipped, "Molten")
			-- Max Stamina: 100, x8 for the pack, x5 for its trail.
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 4000)
			expect.truthy(root:FindFirstChild("StaminaTrailTop"), "the trail streams behind the character")
			expect.equal(session:lastSent("TrailsUpdated", player).args[2], "Molten")
			local state = session:lastSent("PlayerStateUpdated", player).args[1]
			expect.equal(state.revives, 2)
			expect.equal(state.packs[1], "EpicPack")
			expect.truthy(session:lastSent("InventoryChanged", player).args[1].pets[1], "the pet shows in the Pets tab")

			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "EpicPack")
			result = purchaseResult(session, player)
			expect.equal(result[2], false)
			expect.equal(result[3], "You already have the Epic Pack!")
			expect.equal(#data.Pets, 1, "nothing more given")
		end)

		it("sells the Super Pack through Roblox's prompt, with server luck for everyone", function()
			local session = startServer()
			shopConfig(session).PacksById.SuperPack.productId = 4242
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			session:fromClient("RequestPurchase", player, "SuperPack")
			expect.equal(session.prompts[1].id, 4242)
			expect.equal(dataOf(session, 1).Dollars, 0, "nothing until Roblox confirms")

			local granted = roblox.Enum.ProductPurchaseDecision.PurchaseGranted
			expect.equal(processReceipt(session, { PlayerId = 1, ProductId = 4242, PurchaseId = "pack-1" }), granted)
			local data = dataOf(session, 1)
			expect.equal(data.Dollars, 1000000)
			expect.equal(data.PackStamina, 16)
			expect.equal(data.Revives, 3)
			expect.equal(data.Pets[1].kind, "MantisEmpress")
			expect.equal(data.Pets[1].variant, "Molten", "Molten, since Crystal was shelved")
			expect.equal(data.Trails.Owned.Crystal, true)
			expect.equal(session:lastSent("LuckChanged", "all").args[1][1].multiplier, 2)
			-- The same receipt again gives nothing more.
			expect.equal(processReceipt(session, { PlayerId = 1, ProductId = 4242, PurchaseId = "pack-1" }), granted)
			expect.equal(#data.Pets, 1)
		end)

		it("sells revives", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			session:fromClient("RequestPurchase", player, "Revives2")
			expect.equal(dataOf(session, 1).Revives, 5)
			expect.equal(purchaseResult(session, player)[3], "+5 Revives! (Studio test purchase)")
			expect.equal(session:lastSent("PlayerStateUpdated", player).args[1].revives, 5)
		end)

		it("unlocks game passes", function()
			local session = startServer()
			local shop = shopConfig(session)
			shop.PassesById.DoubleDollars.gamePassId = 2222
			session.ownedGamePasses[1] = { [2222] = true }
			local player = session:addPlayer(1, "Owner")
			session:heartbeat(1 / 60)
			local service = session:require(session:service("ServerScriptService").Server.Services.ShopService)
			expect.equal(service.OwnsPass(player, "DoubleDollars"), true, "owned before joining")

			local passes = session:lastSent("PlayerStateUpdated", player).args[1].passes
			expect.equal(table.concat(passes, ","), "DoubleDollars")
			session:fromClient("RequestPurchase", player, "DoubleDollars")
			expect.equal(purchaseResult(session, player)[3], "You already own this!")
			expect.equal(#session.prompts, 0)

			-- Bought through Roblox's prompt during the game.
			local buyer = session:addPlayer(2, "Buyer")
			session:heartbeat(1 / 60)
			expect.equal(service.OwnsPass(buyer, "DoubleDollars"), false)
			session:fire(session:service("MarketplaceService"), "PromptGamePassPurchaseFinished", buyer, 2222, true)
			expect.equal(service.OwnsPass(buyer, "DoubleDollars"), true)
		end)

		it("doubles what the pen earns for owners of the x2 Dollars pass", function()
			local session = startServer()
			shopConfig(session).PassesById.DoubleDollars.gamePassId = 2222
			session.ownedGamePasses[1] = { [2222] = true }
			local owner = session:addPlayer(1, "Owner")
			local other = session:addPlayer(2, "Other")
			session:heartbeat(1 / 60)
			admin(session, owner, "GivePet", { pet = "Squirrel" })
			admin(session, other, "GivePet", { pet = "Squirrel" })
			local ownerIncome = session:lastSent("InventoryChanged", owner).args[1].income
			local otherIncome = session:lastSent("InventoryChanged", other).args[1].income
			expect.truthy(otherIncome > 0, "a pet in the pen earns")
			expect.equal(ownerIncome, otherIncome * 2)
			session:heartbeat(0.5)
			expect.equal(session:lastSent("DollarsChanged", owner).args[2], ownerIncome)
		end)

		it("doubles Max Stamina with each purchase, up to x1024", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			session:fromClient("RequestPurchase", player, "StaminaDoubling")
			session:heartbeat(1 / 60)
			expect.equal(dataOf(session, 1).StaminaMultiplier, 2)
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 200)
			expect.equal(session:lastSent("PlayerStateUpdated", player).args[1].staminaMultiplier, 2)
			expect.truthy(purchaseResult(session, player)[3]:match("^Max Stamina doubled! Now x2%."), "message")

			-- Max Stamina bought in packs is doubled too.
			dataOf(session, 1).MaxStaminaBonus = 400
			dataOf(session, 1).StaminaMultiplier = 512
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "StaminaDoubling")
			session:heartbeat(1 / 60)
			expect.equal(dataOf(session, 1).StaminaMultiplier, 1024)
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 500 * 1024)

			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "StaminaDoubling")
			expect.equal(purchaseResult(session, player)[2], false)
			expect.equal(dataOf(session, 1).StaminaMultiplier, 1024)
		end)

		it("sells each stamina doubling as its own developer product", function()
			local session = startServer()
			local shop = shopConfig(session)
			shop.StaminaDoublings[2].productId = 4002
			shop.StaminaDoublings[4].productId = 4004
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			session:fromClient("RequestPurchase", player, "StaminaDoubling")
			expect.equal(session.prompts[1].id, 4002)
			local granted = roblox.Enum.ProductPurchaseDecision.PurchaseGranted
			expect.equal(processReceipt(session, { PlayerId = 1, ProductId = 4002, PurchaseId = "d1" }), granted)
			expect.equal(dataOf(session, 1).StaminaMultiplier, 2)

			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "StaminaDoubling")
			expect.equal(session.prompts[2].id, 4004, "the next step's product")
		end)

		it("starts players at the stamina they have doubled to", function()
			local session = startServer()
			session.saved.Player_1 = { StaminaMultiplier = 8, MaxStaminaBonus = 50 }
			local player = session:addPlayer(1, "Returning")
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 150 * 8)
		end)

		it("ignores requests for things that are not for sale", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			session:fromClient("RequestPurchase", player, 5)
			session:fromClient("RequestPurchase", player, "FreeDollars")
			session:fromClient("BuyWithDollars", player, "Dollars1")
			expect.equal(#session:sent("PurchaseResult", player), 0)
			expect.equal(#session.prompts, 0)
			expect.equal(dataOf(session, 1).Dollars, 0)
		end)
	end)

	describe("Server: hub stations", function()
		local Vector3 = roblox.Vector3

		local function layoutOf(session)
			return session:require(session:service("ReplicatedStorage").Shared.HubLayout)
		end

		local function findDescendant(root, name)
			for _, descendant in root:GetDescendants() do
				if descendant.Name == name then
					return descendant
				end
			end
			return nil
		end

		-- Calls a server function as the player, then lets one frame pass so stamina changes are sent.
		local function invoke(session, name, player, ...)
			local results = table.pack(session:remote(name).OnServerInvoke(player, ...))
			session:heartbeat(1 / 60)
			return table.unpack(results, 1, results.n)
		end

		local function addEggs(data, zone, rarity, kind, count)
			for index = 1, count do
				table.insert(
					data.Eggs,
					{ uid = `{kind}{index}`, zone = zone, rarity = rarity, kind = kind, claimedAt = 0 }
				)
			end
		end

		it("builds the Trails stall, the Sell stall and the fuse machine, each with a prompt", function()
			local session = startServer()
			local layout = layoutOf(session)
			local stations = session:service("Workspace").Map.Stations
			for key, station in layout.STATIONS do
				local model = stations:FindFirstChild(key)
				expect.truthy(model, key)
				local prompt = findDescendant(model, "Prompt")
				expect.truthy(prompt and prompt:IsA("ProximityPrompt"), key .. " prompt")
				expect.equal(prompt:GetAttribute("Station"), key)
				expect.equal(prompt.ObjectText, station.name)
				expect.equal(prompt.MaxActivationDistance, layout.STATION_REACH)
				expect.equal(prompt.HoldDuration, 0)
				local at = prompt.Parent.CFrame.Position
				local dx, dz = at.X - station.x, at.Z - station.z
				expect.truthy(math.sqrt(dx * dx + dz * dz) < layout.STATION_RADIUS, key .. " prompt position")
			end
			expect.equal(findDescendant(stations.Trails, "NameTag").Frame.TextLabel.Text, "TRAILS")
			expect.equal(findDescendant(stations.Sell, "NameTag").Frame.TextLabel.Text, "SELL")
			expect.equal(findDescendant(stations.Fuse, "NameTag").Frame.TextLabel.Text, "FUSE")
			-- The stalls face the middle of the plaza.
			expect.truthy(stations.Trails.Counter.CFrame.LookVector.X > 0.99, "Trails faces the middle")
			expect.truthy(stations.Sell.Counter.CFrame.LookVector.X < -0.99, "Sell faces the middle")
		end)

		it("lines the runway with blocky banks of every shape, stepping out as it widens, zone by zone", function()
			local session = startServer()
			local map = session:service("Workspace").Map
			local runway = shared(session).Runway
			for zoneId, zone in shared(session).Zones.List do
				local banks = map[zone.key].Banks
				local half = runway.zoneWidth(zoneId) / 2
				local startZ = runway.zoneStartZ(zoneId)
				local endZ = startZ + runway.zoneLength(zoneId)
				-- The grassy (sandy, snowy...) top of the step beside the runway, which starts at the runway's edge
				-- (plus a kerb) wherever the bends take it. Its height changes from section to section, so the walls
				-- never look the same for long (decided 23 Nov 2026), towering over the riders (decided 24 Nov 2026:
				-- the walls were "lowered far too much"), and low enough near a gate for the gate's sign to pass over.
				local caps = 0
				local total = 0
				local heights = {}
				local studded = 0
				for _, part in banks:GetChildren() do
					if part.Name == "Cap" then
						local position = part.CFrame.Position
						local inner = math.abs(runway.lateralOf(position.X, position.Z)) - part.Size.X / 2
						local top = position.Y + part.Size.Y / 2 - runway.BASE_Y
						if inner > half and inner < half + 3 and top > 0 then
							caps += 1
							total += top
							heights[math.round(top)] = true
							expect.truthy(top >= 28 - 1e-3 and top <= 140 + 1e-3, `{zone.key} wall {top} high`)
							if position.Z < startZ + 40 or position.Z > endZ - 24 then
								expect.truthy(top <= 100 + 1e-3, `{zone.key} wall {top} high by a gate`)
							end
						end
					elseif part.Name == "Cliff" then
						expect.equal(part.Material, roblox.Enum.Material.Plastic)
						if part.FrontSurface == roblox.Enum.SurfaceType.Studs then
							studded += 1
						end
					end
				end
				expect.truthy(caps > 20, `{zone.key} has a wall beside its runway ({caps})`)
				expect.truthy(total / caps >= 40, `{zone.key}'s walls tower ({total / caps} high on average)`)
				local shapes = 0
				for _ in heights do
					shapes += 1
				end
				expect.truthy(shapes >= 6, `{zone.key}'s walls change height ({shapes} heights)`)
				expect.truthy(studded > 50, `{zone.key}'s cliffs are studded`)
			end
		end)

		it("puts the Ocean under the sea, with a wall of water across each end that riders pass through", function()
			local session = startServer()
			local map = session:service("Workspace").Map
			local runway = shared(session).Runway
			local moods = session:require(session:service("ReplicatedStorage").Shared.ZoneMoods)
			local dressing = map.Ocean.Dressing
			local fromZ, toZ = moods.waterSpan()
			local walls = {}
			local surface = 0
			local tiles = {}
			for _, part in dressing:GetDescendants() do
				if part.Name == "WaterWall" then
					table.insert(walls, part)
					expect.equal(part.CanCollide, false, "riders pass through")
					expect.equal(part.CanQuery, false)
					expect.truthy(part.Transparency > 0.05 and part.Transparency < 0.6, "water you can just see into")
					expect.truthy(part.Size.X > runway.zoneWidth(5) + 200, "across the runway and its banks")
					local position = part.CFrame.Position
					expect.truthy(
						position.Y + part.Size.Y / 2 >= runway.BASE_Y + moods.WATER_TOP - 1e-3,
						"up to the surface"
					)
				elseif part.Name == "WaterSurface" then
					surface += part.Size.Z
					table.insert(tiles, part)
					expect.near(part.CFrame.Position.Y, runway.BASE_Y + moods.WATER_TOP, 1e-3)
					expect.equal(part.CanCollide, false)
					-- Light rippling over it: seen from below inside the water, from above outside it.
					local seen = {}
					for _, gui in part:GetChildren() do
						if gui.Name == "WaterPattern" then
							seen[gui.Face.Name] = gui:GetAttribute("Seen")
						end
					end
					expect.equal(seen.Bottom, "Inside")
					expect.equal(seen.Top, "Outside")
				end
				-- No wave crests along the tops of the walls (decided 25 Nov 2026: "strange triangle shapes").
				expect.truthy(part.Name ~= "Crest", "no wave crests")
				expect.equal(part:IsA("BasePart") and part.CanCollide, false, part.Name .. " is only for show")
			end
			expect.equal(#walls, 2, "a wall of water at each end")
			-- The surface is flat tiles square to the world, meeting edge to edge: nowhere two layers thick (decided
			-- 25 Nov 2026: tiles turned to follow the bends overlapped in triangles).
			table.sort(tiles, function(a, b)
				return a.CFrame.Position.Z < b.CFrame.Position.Z
			end)
			for index, tile in tiles do
				local look = tile.CFrame.LookVector
				expect.near(look.Z, -1, 1e-9, "square to the world")
				if index > 1 then
					local before = tiles[index - 1]
					-- (Positions this far out are kept to about a thousandth of a stud.)
					expect.near(
						before.CFrame.Position.Z + before.Size.Z / 2,
						tile.CFrame.Position.Z - tile.Size.Z / 2,
						0.01,
						"edge to edge"
					)
				end
			end
			-- The water moves (decided 24 Nov 2026: plain, it looked like "just a blue wall"): light rippling over both
			-- faces of each wall, drifted by the client's WaterController. The face looking out of the water is marked
			-- to be seen from outside it, the other from inside (decided 25 Nov 2026: one net showed through another).
			for _, wall in walls do
				local faces = {}
				local looksIn = wall.CFrame.Position.Z < (fromZ + toZ) / 2
				for _, gui in wall:GetChildren() do
					if gui.Name == "WaterPattern" then
						faces[gui.Face.Name] = gui:GetAttribute("Seen")
						expect.truthy(gui.Clip.Net and #gui.Clip.Net:GetChildren() > 50, "a net of light")
						expect.truthy(gui.Clip.ClipsDescendants, "kept within the face")
						expect.truthy(gui.Clip.Bands:FindFirstChildOfClass("UIGradient"), "bands of light")
					end
				end
				-- At the start of the zone the back face (+z) looks into the water; at its end, the front face.
				expect.equal(faces.Back, if looksIn then "Inside" else "Outside")
				expect.equal(faces.Front, if looksIn then "Outside" else "Inside")
			end
			-- The walls of water and the surface rise above the tallest banks.
			for _, part in map.Ocean.Banks:GetChildren() do
				if part.Name == "Cap" then
					expect.truthy(part.CFrame.Position.Y < runway.BASE_Y + moods.WATER_TOP, "under the water")
				end
			end
			table.sort(walls, function(a, b)
				return a.CFrame.Position.Z < b.CFrame.Position.Z
			end)
			expect.near(walls[1].CFrame.Position.Z, fromZ, 1e-3)
			expect.near(walls[2].CFrame.Position.Z, toZ, 1e-3)
			-- (Part sizes are kept to about seven digits, so allow a hundredth of a stud.)
			expect.truthy(surface >= toZ - fromZ - 0.01, "the surface overhead all the way")
			-- The other zones are not underwater.
			for _, zone in shared(session).Zones.List do
				if zone.key ~= "Ocean" then
					expect.falsy(map[zone.key].Dressing:FindFirstChild("Water"), zone.key)
				end
			end
		end)

		it("dresses each zone like the owner's references, all of it only for show", function()
			local session = startServer()
			local map = session:service("Workspace").Map
			local counts = {}
			for _, zone in shared(session).Zones.List do
				for _, part in map[zone.key].Dressing:GetDescendants() do
					if part:IsA("BasePart") then
						counts[zone.key .. part.Name] = (counts[zone.key .. part.Name] or 0) + 1
						expect.equal(part.CanCollide, false, `{zone.key} {part.Name} is only for show`)
						expect.equal(part.Anchored, true)
					end
				end
			end
			expect.truthy((counts.SnowPond or 0) > 20, "frozen ponds in the Snow")
			expect.truthy((counts.JungleGrass or 0) > 50, "grass patches in the Jungle")
			expect.truthy((counts.JungleVine or 0) > 100, "vines strung across the Jungle")
			expect.truthy((counts.OceanCaustic or 0) > 500, "light rippling over the seabed")
			expect.truthy((counts.VolcanoCrack or 0) > 300, "glowing cracks in the Volcano")
			expect.truthy((counts.PrehistoricFootprint or 0) > 20, "great footprints across the Prehistoric zone")
			-- No giant dinosaurs behind the Prehistoric zone's banks any more (removed, 24 Nov 2026).
			for _, child in map.Prehistoric.Dressing:GetChildren() do
				expect.falsy(child:IsA("Model"), child.Name)
			end
			-- The Jungle's vines are thick and hang high overhead (decided 24 Nov 2026: they looked like wires and hung
			-- far too low), and so do the strands hanging off them.
			local base = shared(session).Runway.BASE_Y
			for _, part in map.Jungle.Dressing:GetChildren() do
				if part.Name == "Vine" then
					expect.truthy(part.CFrame.Position.Y > base + 44, "vines hang high")
					expect.truthy(part.Size.X >= 2.4, "thick")
				elseif part.Name == "Strand" then
					expect.truthy(part.CFrame.Position.Y - part.Size.Z / 2 > base + 30, "strands hang high")
				end
			end
		end)

		it("walls in the hub, leaving only the runway open", function()
			local session = startServer()
			local walls = session:service("Workspace").Map.HubWalls
			expect.equal(#walls:GetChildren(), 5)
			for _, wall in walls:GetChildren() do
				expect.equal(wall.Transparency, 1, wall.Name)
				expect.equal(wall.CanCollide, true, wall.Name)
			end
			local left, right = walls.FrontLeft.CFrame.Position, walls.FrontRight.CFrame.Position
			local gap = (right.X - walls.FrontRight.Size.X / 2) - (left.X + walls.FrontLeft.Size.X / 2)
			expect.near(gap, shared(session).Runway.START_WIDTH, 1e-6)
		end)

		it("rings the hub with terraced cliffs, a column of solid steps at a time", function()
			local session = startServer()
			local layout = layoutOf(session)
			local scenery = session:service("Workspace").Map.Scenery
			local models = scenery.Cliffs:GetChildren()
			expect.equal(#models, #layout.TERRACES / layout.TERRACE_TIERS)
			local stones, grass = 0, 0
			for _, model in models do
				expect.equal(model.ModelStreamingMode, roblox.Enum.ModelStreamingMode.Atomic)
				for _, part in model:GetChildren() do
					if part.Name == "Stone" then
						stones += 1
						expect.equal(part.CanCollide, true, "players cannot walk into the cliffs")
						expect.equal(part.Anchored, true)
					elseif part.Name == "Grass" then
						grass += 1
					end
				end
			end
			expect.equal(stones, #layout.TERRACES, "a stone block a step")
			expect.equal(grass, #layout.TERRACES, "grass on every step")
			-- The outer ground sits just below the hub, so the two never flicker, and in front of the hub just below the
			-- runway.
			local runway = shared(session).Runway
			local outer = scenery.OuterGround
			local top = outer.CFrame.Position.Y + outer.Size.Y / 2
			expect.truthy(top < runway.HUB_Y and top > runway.HUB_Y - 1, "outer ground")
			expect.truthy(outer.CFrame.Position.Z + outer.Size.Z / 2 <= 1e-6, "no further than the hub's edge")
			local front = scenery.OuterGroundFront
			local frontTop = front.CFrame.Position.Y + front.Size.Y / 2
			expect.truthy(frontTop < runway.BASE_Y and frontTop > runway.BASE_Y - 1, "outer ground in front")
		end)

		it("draws each mountain face exactly with two wedges", function()
			local session = startServer()
			local Parts = session:require(session:service("ServerScriptService").Server.Map.Parts)
			local cases = {
				{ Vector3.new(0, 0, 0), Vector3.new(10, 0, 0), Vector3.new(3, 8, 0) },
				{ Vector3.new(0, 0, 0), Vector3.new(4, 0, 0), Vector3.new(0, 3, 0) },
				{ Vector3.new(5, 2, -3), Vector3.new(-40, 60, 12), Vector3.new(30, 15, 44) },
				{ Vector3.new(-200, -30, 80), Vector3.new(-150, 120, 60), Vector3.new(-120, -30, 150) },
			}
			for index, case in cases do
				local a, b, c = case[1], case[2], case[3]
				local folder = roblox.Instance.new("Folder")
				Parts.triangle(folder, a, b, c, roblox.Color3.new(1, 1, 1))
				local wedges = folder:GetChildren()
				expect.equal(#wedges, 2, "wedges for case " .. index)
				local corners = {}
				local area = 0
				for _, wedge in wedges do
					local h, l = wedge.Size.Y / 2, wedge.Size.Z / 2
					for _, offset in { Vector3.new(0, -h, -l), Vector3.new(0, -h, l), Vector3.new(0, h, l) } do
						table.insert(corners, wedge.CFrame * offset)
					end
					area += 2 * h * l
				end
				local expected = (b - a):Cross(c - a).Magnitude / 2
				expect.near(area, expected, expected * 1e-5, "area of case " .. index)
				for _, point in { a, b, c } do
					local found = false
					for _, corner in corners do
						if (corner - point).Magnitude < 0.01 then
							found = true
						end
					end
					expect.truthy(found, "a corner of case " .. index .. " is drawn")
				end
			end
		end)

		it("tells a joining player their trails", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local trails = session:lastSent("TrailsUpdated", player)
			expect.equal(#trails.args[1], 0)
			expect.equal(trails.args[2], "")
			local state = session:remote("GetTrails").OnServerInvoke(player)
			expect.equal(#state.owned, 0)
			expect.equal(state.equipped, "")
		end)

		it("sells eggs for dollars", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			addEggs(data, 1, "Common", "Leafy", 3)
			addEggs(data, 1, "Rare", "Toadstool", 1)
			session:clearSent()

			local sold, dollars = invoke(session, "SellEggs", player, "Leafy", 2)
			expect.equal(sold, 2)
			expect.equal(dollars, 50)
			expect.equal(data.Dollars, 50)
			expect.equal(#data.Eggs, 2)
			expect.equal(data.Stats.EggsSold, 2)
			expect.equal(session:lastSent("DollarsChanged", player).args[1], 50)
			local eggs = session:lastSent("InventoryChanged", player).args[1].eggs
			expect.equal(#eggs, 2)
		end)

		it("ignores nonsense sell requests", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			addEggs(data, 1, "Common", "Leafy", 3)
			local nonsense = {
				{ 1, 1 },
				{ "Leafy", 1.5 },
				{ "Leafy", -3 },
				{ "Leafy", 0 / 0 },
				{ "Leafy", math.huge },
				{ "Leafy", nil },
				{ string.rep("x", 500), 1 },
				{ {}, {} },
			}
			for _, args in nonsense do
				session:heartbeat(0.3)
				local sold, dollars = invoke(session, "SellEggs", player, args[1], args[2])
				expect.equal(sold, 0)
				expect.equal(dollars, 0)
			end
			expect.equal(#data.Eggs, 3)
			expect.equal(data.Dollars, 0)
		end)

		it("buys and equips trails, which boost Max Stamina and stream behind the character", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			data.Dollars = 2000

			local ok, result = invoke(session, "BuyTrail", player, "Leaf")
			expect.equal(ok, true)
			expect.equal(result, "BoughtAndEquipped")
			expect.equal(data.Dollars, 1900)
			expect.equal(session:lastSent("DollarsChanged", player).args[1], 1900)
			expect.near(session:lastSent("StaminaChanged", player).args[4], 150)
			local trails = session:lastSent("TrailsUpdated", player)
			expect.equal(trails.args[1][1], "Leaf")
			expect.equal(trails.args[2], "Leaf")
			local top = root:FindFirstChild("StaminaTrailTop")
			expect.truthy(top and top.Trail, "trail on the character")
			expect.equal(top.Trail.Attachment1, root.StaminaTrailBottom)

			-- Requests closer together than 0.2 s are refused.
			ok, result = invoke(session, "BuyTrail", player, "Sunbeam")
			expect.equal(ok, false)
			expect.equal(result, "TooFast")

			session:heartbeat(0.3)
			ok = invoke(session, "BuyTrail", player, "Sunbeam")
			expect.equal(ok, true)
			expect.near(session:lastSent("StaminaChanged", player).args[4], 200)
			local trailCount = 0
			for _, child in root:GetChildren() do
				if child.Name == "StaminaTrailTop" then
					trailCount += 1
				end
			end
			expect.equal(trailCount, 1, "the old trail is replaced")

			session:heartbeat(0.3)
			ok, result = invoke(session, "EquipTrail", player, "Leaf")
			expect.equal(ok, true)
			expect.equal(result, "Equipped")
			expect.near(session:lastSent("StaminaChanged", player).args[4], 150)

			session:heartbeat(0.3)
			expect.equal(select(2, invoke(session, "EquipTrail", player, "Frost")), "NotOwned")
			session:heartbeat(0.3)
			expect.equal(select(2, invoke(session, "BuyTrail", player, "Rainbow")), "NotEnoughDollars")
			expect.equal(select(2, invoke(session, "BuyTrail", player, 42)), "Invalid")
			expect.equal(data.Dollars, 900)
		end)

		it("draws the fancier trails with a halo, particles and a light, and clears them for a plain one", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			data.Dollars = 3000000

			-- The Leaf Trail is a plain ribbon.
			invoke(session, "BuyTrail", player, "Leaf")
			expect.truthy(root.StaminaTrailTop.Trail, "ribbon")
			expect.falsy(root:FindFirstChild("StaminaTrailHaloTop"), "no halo")
			expect.falsy(root:FindFirstChild("StaminaTrailFx"), "no particles or light")

			-- The Ember Trail has the lot.
			session:heartbeat(0.3)
			expect.equal(select(2, invoke(session, "BuyTrail", player, "Ember")), "BoughtAndEquipped")
			local ember = session:require(session:service("ReplicatedStorage").Shared.Config.Trails).ById.Ember
			local top, bottom = root.StaminaTrailTop, root.StaminaTrailBottom
			expect.near(top.Position.Y - bottom.Position.Y, ember.width, 1e-6, "ribbon as tall as the trail says")
			expect.near(top.Trail.Lifetime, ember.lifetime, 1e-6)
			expect.near(top.Trail.LightEmission, ember.glow, 1e-6)
			local halo = root.StaminaTrailHaloTop.Halo
			expect.equal(halo.Attachment1, root.StaminaTrailHaloBottom)
			expect.truthy(root.StaminaTrailHaloTop.Position.Y > top.Position.Y, "the halo is wider")
			local particles = root.StaminaTrailFx.Particles
			expect.truthy(particles:IsA("ParticleEmitter"))
			expect.equal(particles.Rate, ember.particles.rate)
			expect.equal(particles.Texture, "rbxasset://textures/particles/fire_main.dds")
			expect.truthy(root.StaminaTrailFx.Glow:IsA("PointLight"))

			-- Back to the Leaf Trail: the extras go.
			session:heartbeat(0.3)
			invoke(session, "EquipTrail", player, "Leaf")
			expect.falsy(root:FindFirstChild("StaminaTrailHaloTop"), "halo removed")
			expect.falsy(root:FindFirstChild("StaminaTrailHaloBottom"), "halo removed")
			expect.falsy(root:FindFirstChild("StaminaTrailFx"), "particles removed")
			expect.equal(#root.StaminaTrailTop:GetChildren(), 1, "one ribbon")
		end)

		it("stacks a trail's boost on Max Stamina bought in the shop", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = session.profiles.Player_1.Data
			data.Dollars = 100
			invoke(session, "BuyTrail", player, "Leaf")
			session:fromClient("RequestPurchase", player, "Stamina1")
			session:heartbeat(1 / 60)
			expect.near(session:lastSent("StaminaChanged", player).args[4], 600 * 1.5)
		end)

		it("keeps the trail's boost after respawning and rejoining", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			session.profiles.Player_1.Data.Dollars = 100
			invoke(session, "BuyTrail", player, "Leaf")

			-- A new character gets the trail too.
			local character = roblox.Instance.new("Model")
			roblox.Instance.new("Humanoid").Parent = character
			local root = roblox.Instance.new("Part")
			root.Name = "HumanoidRootPart"
			root.Parent = character
			character.Parent = session:service("Workspace")
			player.Character = character
			session:fire(player, "CharacterAdded", character)
			expect.truthy(root:FindFirstChild("StaminaTrailTop"), "trail on the new character")

			-- Leave and come back: the boost is there from the start.
			session:fire(session:service("Players"), "PlayerRemoving", player)
			player.Parent = nil
			local again = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			expect.near(session:lastSent("StaminaChanged", again).args[4], 150)
			expect.equal(session:lastSent("TrailsUpdated", again).args[2], "Leaf")
		end)
	end)

	describe("Server: settings", function()
		it("saves only valid settings and hands them back with defaults", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)

			session:fromClient("SaveSettings", player, {
				MusicVolume = 0.456,
				ShowMyPets = false,
				Vibration = "yes",
				Junk = 5,
			})
			session:fromClient("SaveSettings", player, "not a table")
			local saved = dataOf(session, 1).Settings
			expect.equal(saved.MusicVolume, 0.46)
			expect.equal(saved.ShowMyPets, false)
			expect.equal(saved.Vibration, nil)
			expect.equal(saved.Junk, nil)

			local values = session:remote("GetSettings").OnServerInvoke(player)
			expect.equal(values.MusicVolume, 0.46)
			expect.equal(values.ShowMyPets, false)
			expect.equal(values.Vibration, true)
		end)
	end)
	describe("Server: training stick", function()
		local CFrame = roblox.CFrame

		local function modules(session)
			local folder = session:service("ReplicatedStorage").Shared
			return {
				Plots = session:require(folder.Plots),
				Sticks = session:require(folder.Config.Sticks),
				StickModels = session:require(folder.StickModels),
				Runway = session:require(folder.Runway),
			}
		end

		local function standOf(session, index)
			return session:service("Workspace").Map.Plots["Plot" .. index].TrainingStick
		end

		local function signOf(stand)
			return stand.Sign.Board.Face.Card
		end

		-- Stands the character in front of its plot's stand and uses the "Start rolling" prompt.
		local function getOn(session, player, root, index)
			local spot = modules(session).StickModels.standCFrame(index)
			root.CFrame = spot * CFrame.new(-8, 3, 0)
			session:fire(standOf(session, index).Seat.Train, "Triggered", player)
			session:heartbeat(1 / 60)
		end

		local function sentCount(session, name, player)
			return #session:sent(name, player)
		end

		it("builds a stick in front of every plot: a roller over a trough of water, a sign and a prompt", function()
			local session = startServer()
			local m = modules(session)
			for index = 1, m.Plots.COUNT do
				local stand = standOf(session, index)
				expect.truthy(stand, "stand " .. index)
				expect.equal(stand:GetAttribute("Level"), 1)
				expect.equal(stand:GetAttribute("Rider"), 0)
				local x, z = m.Plots.stickSpot(index)
				local at = stand.Base.Plinth.CFrame.Position
				expect.near(at.X, x, 1e-3)
				expect.near(at.Z, z, 1e-3)
				expect.truthy(stand.Base.Water.Transparency > 0, "water")
				-- The roller turns on its Root: everything else is welded to it.
				local roller = stand.Roller
				expect.equal(roller:GetAttribute("Level"), 1)
				expect.equal(roller.PrimaryPart.Name, "Root")
				expect.equal(roller.PrimaryPart.Anchored, true)
				for _, part in roller:GetDescendants() do
					if part:IsA("BasePart") and part ~= roller.PrimaryPart then
						expect.equal(part.Anchored, false, part.Name)
						expect.truthy(part:FindFirstChildOfClass("WeldConstraint"), part.Name .. " welded")
					end
				end
				local axle = m.StickModels.axleCFrame(index, 1).Position
				expect.near((roller.PrimaryPart.CFrame.Position - axle).Magnitude, 0, 1e-3)
				expect.truthy(stand.Seat.Train:IsA("ProximityPrompt"), "Start rolling prompt")
				expect.equal(stand.Sign.Board.Upgrade:GetAttribute("StickSign"), true)
				-- Nobody owns these plots yet.
				expect.equal(signOf(stand).Title.Text, "TRAINING STICK")
				expect.equal(signOf(stand).Rates.Text, "Free plot")
			end
		end)

		it("builds every tier's roller, each its own model", function()
			local session = startServer()
			local m = modules(session)
			local seen = {}
			for level = 1, m.Sticks.MAX_LEVEL do
				local roller = m.StickModels.buildRoller(level)
				expect.equal(roller.Name, m.Sticks.tier(level).id)
				expect.truthy(roller:FindFirstChild("Axle"), "axle")
				local parts = 0
				for _, part in roller:GetDescendants() do
					if part:IsA("BasePart") then
						parts += 1
						expect.equal(part.CanCollide, false, part.Name)
					end
				end
				expect.truthy(parts >= 12, `{roller.Name} has {parts} parts`)
				expect.falsy(seen[parts .. roller.Name], "unique")
				seen[parts .. roller.Name] = true
			end
		end)

		it("puts the owner on their stick, and builds Max Stamina four times a second", function()
			local session = startServer()
			local m = modules(session)
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local stand = standOf(session, 1)
			expect.equal(signOf(stand).Title.Text, "UPGRADE STICK")
			expect.equal(signOf(stand).Next.TierName.Text, "Plank")
			expect.equal(signOf(stand).Rates.Text, "+4/s  ➜  +8/s Stamina")
			expect.equal(signOf(stand).Buttons.Dollars.Price.Text, "$500")

			-- From far away, nothing happens.
			session:fire(stand.Seat.Train, "Triggered", player)
			session:heartbeat(1 / 60)
			expect.equal(sentCount(session, "TrainingStarted", player), 0)

			getOn(session, player, root, 1)
			expect.equal(root.Anchored, true)
			expect.equal(stand:GetAttribute("Rider"), 1)
			local started = session:lastSent("TrainingStarted", player).args[1]
			expect.equal(started.level, 1)
			expect.equal(started.plot, 1)
			-- Standing on top of the roller, facing the plaza.
			local spot = m.StickModels.riderCFrame(1, 1, root.Size.Y / 2 + 2)
			expect.near((root.CFrame.Position - spot.Position).Magnitude, 0, 1e-3)
			expect.truthy(root.CFrame.LookVector:Dot(spot.LookVector) > 0.999, "facing the plaza")

			-- Four reps in a second, each +1, kept in the save.
			session:clearSent()
			session:heartbeat(0.05, 20)
			local reps = session:sent("TrainingRep", player)
			expect.equal(#reps, 4)
			expect.equal(reps[1].args[1], 1)
			expect.equal(reps[1].args[2], false)
			expect.equal(dataOf(session, 1).TrainedStamina, 4)
			-- (The runway sends stamina changes on its next frame.)
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 104)

			-- A 2x bubble a moment later; a wrong tap does nothing, the right one doubles the next reps.
			session:heartbeat(0.05, 22)
			local bubble = session:lastSent("TrainingBubble", player)
			expect.truthy(bubble, "a bubble")
			session:fromClient("ClaimTrainingBoost", player, bubble.args[1] + 1)
			session:fromClient("ClaimTrainingBoost", player, "junk")
			expect.equal(sentCount(session, "TrainingBoost", player), 0)
			session:fromClient("ClaimTrainingBoost", player, bubble.args[1])
			expect.equal(sentCount(session, "TrainingBoost", player), 1)
			expect.truthy(stand:GetAttribute("BoostUntil") > session.clock, "others see the boost")
			session:clearSent()
			session:heartbeat(0.05, 10)
			local boosted = session:sent("TrainingRep", player)
			expect.truthy(#boosted >= 2, "reps")
			for _, entry in boosted do
				expect.equal(entry.args[1], 2)
				expect.equal(entry.args[2], true)
			end

			-- Getting off: let go, put down in front of the trough, told so.
			session:fromClient("StopTraining", player)
			expect.equal(root.Anchored, false)
			expect.equal(stand:GetAttribute("Rider"), 0)
			expect.equal(session:lastSent("TrainingEnded", player).args[1], "Stopped")
			local position = root.CFrame.Position
			local inward = m.Plots.toLocal(1, position.X, position.Z)
			expect.truthy(inward < m.Plots.STICK_SPOT[1] - 4, "in front of the trough")
			local trained = dataOf(session, 1).TrainedStamina
			session:heartbeat(0.05, 20)
			expect.equal(dataOf(session, 1).TrainedStamina, trained, "no reps once off")
		end)

		it("only lets the owner on, and lets go of riders who die or are teleported", function()
			local session = startServer({ admins = { 1 } })
			local player, humanoid, root = session:addPlayer(1, "Tester")
			local other, _, otherRoot = session:addPlayer(2, "Visitor")
			session:heartbeat(1 / 60)

			-- Plot 1 is the first player's; the visitor cannot get on it.
			getOn(session, other, otherRoot, 1)
			expect.equal(sentCount(session, "TrainingStarted", other), 0)
			expect.equal(otherRoot.Anchored, false)

			getOn(session, player, root, 1)
			session:fire(humanoid, "Died")
			expect.equal(session:lastSent("TrainingEnded", player).args[1], "Died")
			expect.equal(standOf(session, 1):GetAttribute("Rider"), 0)

			getOn(session, player, root, 1)
			expect.equal(root.Anchored, true)
			local ok = admin(session, player, "Teleport", { to = "Hub" })
			expect.truthy(ok, "teleported")
			expect.equal(session:lastSent("TrainingEnded", player).args[1], "Moved")
			expect.equal(root.Anchored, false)
		end)

		it("upgrades the stick with dollars or Robux, even mid-roll, up to the last tier", function()
			local session = startServer()
			local m = modules(session)
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = dataOf(session, 1)
			local stand = standOf(session, 1)

			data.Dollars = 300
			session:fromClient("BuyWithDollars", player, "StickUpgrade")
			local result = purchaseResult(session, player)
			expect.equal(result[2], false)
			expect.equal(result[3], "The Plank costs $500: you have $300")
			expect.equal(data.StickLevel, 1)
			expect.equal(stand:GetAttribute("UpgradedAt"), nil)

			getOn(session, player, root, 1)
			local lowY = root.CFrame.Position.Y
			data.Dollars = 600
			task.wait(SHOP_COOLDOWN)
			session:fromClient("BuyWithDollars", player, "StickUpgrade")
			result = purchaseResult(session, player)
			expect.equal(result[2], true)
			expect.equal(result[3], "Your stick is now a Plank! +2 Stamina a roll")
			expect.equal(data.StickLevel, 2)
			expect.equal(data.Dollars, 100)
			expect.equal(stand:GetAttribute("Level"), 2)
			expect.equal(stand.Roller:GetAttribute("Level"), 2)
			-- Marked, so every device near it puts on a show (UpgradeController).
			expect.equal(stand:GetAttribute("UpgradedAt"), session.clock)
			expect.equal(signOf(stand).Next.TierName.Text, "Short Log")
			expect.equal(session:lastSent("PlayerStateUpdated", player).args[1].stickLevel, 2)
			-- Still rolling, now on top of the plank (a little higher), and told the new tier.
			expect.equal(root.Anchored, true)
			expect.truthy(root.CFrame.Position.Y > lowY, "stood on the plank")
			expect.equal(session:lastSent("TrainingStarted", player).args[1].level, 2)
			session:clearSent()
			session:heartbeat(0.05, 20)
			expect.equal(session:lastSent("TrainingRep", player).args[1], 2)

			-- With Robux: granted straight away in Studio while there is no product ID...
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "StickUpgrade")
			expect.equal(data.StickLevel, 3)
			expect.truthy(string.find(purchaseResult(session, player)[3], "Short Log", 1, true), "message")

			-- ...and through Roblox's prompt and receipt once it has one, granted once.
			local shop = shopConfig(session)
			shop.StickLevels[4].productId = 4004
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "StickUpgrade")
			expect.equal(session.prompts[#session.prompts].id, 4004)
			local receipt = { PlayerId = 1, ProductId = 4004, PurchaseId = "stick-1" }
			processReceipt(session, receipt)
			processReceipt(session, receipt)
			expect.equal(data.StickLevel, 4)

			data.StickLevel = m.Sticks.MAX_LEVEL
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "StickUpgrade")
			expect.equal(purchaseResult(session, player)[3], "Your stick is as good as it gets!")
			session:heartbeat(1.1)
			expect.equal(signOf(stand).Title.Text, "MAX LEVEL!")
			expect.equal(signOf(stand).Buttons.Dollars.Visible, false)
		end)

		it("puts the stick back to the first tier when its owner leaves, and keeps what they trained", function()
			local session = startServer()
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			dataOf(session, 1).StickLevel = 5
			session:heartbeat(1.1)
			local stand = standOf(session, 1)
			expect.equal(stand:GetAttribute("Level"), 5)
			getOn(session, player, root, 1)
			session:heartbeat(0.05, 20)
			session:fire(session:service("Players"), "PlayerRemoving", player)
			player.Parent = nil
			expect.equal(stand:GetAttribute("Level"), 1)
			expect.equal(stand:GetAttribute("Rider"), 0)
			expect.equal(signOf(stand).Rates.Text, "Free plot")
			local saved = session.saved["Player_1"]
			expect.equal(saved.StickLevel, 5)
			expect.equal(saved.TrainedStamina, 4 * 30)
		end)

		it("lets admins change the stick's tier and clear what was trained", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = dataOf(session, 1)
			local ok, message = admin(session, player, "Stick", { action = "Max" })
			expect.truthy(ok)
			expect.equal(message, "Stick: level 8, Rainbow Crystal.")
			expect.equal(standOf(session, 1):GetAttribute("Level"), 8)
			admin(session, player, "Stick", { action = "Down" })
			expect.equal(data.StickLevel, 7)
			admin(session, player, "Stick", { action = "Up" })
			admin(session, player, "Stick", { action = "Up" })
			expect.equal(data.StickLevel, 8)
			data.TrainedStamina = 5000
			admin(session, player, "Stick", { action = "ClearTrained" })
			expect.equal(data.TrainedStamina, 0)
			expect.equal((admin(session, player, "Stick", { action = "Nope" })), false)
		end)
	end)

	describe("Server: Golem Egg, Sell (n), fusing and the Index", function()
		local function invoke(session, name, player, ...)
			local results = table.pack(session:remote(name).OnServerInvoke(player, ...))
			session:heartbeat(1 / 60)
			return table.unpack(results, 1, results.n)
		end

		local function golem(uid, kind, fields)
			local pet = {
				uid = uid,
				kind = kind,
				egg = "Foxtail",
				zone = 1,
				rarity = "Uncommon",
				variant = "Normal",
				kg = 50000,
				inPen = false,
				hatchedAt = 0,
			}
			for key, value in fields or {} do
				pet[key] = value
			end
			return pet
		end

		it("opens bought Golem Eggs at once into golems and tells the player what they got", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = dataOf(session, 1)

			session:fromClient("RequestPurchase", player, "GolemEgg3")
			session:heartbeat(1 / 60)
			local result = purchaseResult(session, player)
			expect.equal(result[1], "GolemEgg3")
			expect.equal(result[2], true)
			expect.truthy(result[3]:match("^You opened 3 Titan Eggs!"), result[3])
			expect.equal(#data.Pets, 3)
			for _, pet in data.Pets do
				expect.equal(pet.egg, "GolemEgg")
				expect.equal(pet.zone, 7)
			end
			local opened = session:lastSent("GolemEggsOpened", player).args[1]
			expect.equal(#opened, 3)
			expect.equal(opened[1].uid, data.Pets[1].uid)

			-- No room under the pet limit: refused before any prompt.
			for index = 1, 99 do
				table.insert(data.Pets, golem("filler" .. index, "Fox"))
			end
			task.wait(SHOP_COOLDOWN)
			session:fromClient("RequestPurchase", player, "GolemEgg1")
			result = purchaseResult(session, player)
			expect.equal(result[2], false)
			expect.truthy(result[3]:match("too many pets"), result[3])
		end)

		it("sells the picked pets and eggs, fuses three pets into an egg, and pays Index rewards", function()
			local session = startServer()
			local player = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local data = dataOf(session, 1)
			data.Pets = {
				golem("f1", "Fox"),
				golem("f2", "Fox"),
				golem("f3", "Fox"),
				golem("s1", "Fox"),
				golem("pen", "Fox", { inPen = true }),
			}
			data.Discovered["Fox/Normal"] = true

			local sold, dollars = invoke(session, "SellItems", player, { "s1", "pen" }, {})
			expect.equal(sold, 1, "not the pen pet")
			expect.equal(dollars, 240)
			expect.equal(data.Dollars, 240)
			expect.equal((invoke(session, "SellItems", player, "nonsense", {})), 0)

			session:heartbeat(0.3)
			local ok, egg = invoke(session, "FusePets", player, { "f1", "f2", "f3" })
			expect.equal(ok, true)
			expect.equal(egg.kind, "Foxtail")
			expect.equal(#data.Eggs, 1)
			expect.equal(data.Eggs[1].variant, "Normal")
			expect.equal(#data.Pets, 1)
			local sent = session:lastSent("InventoryChanged", player).args[1]
			expect.equal(#sent.eggs, 1, "the egg shows in the inventory")
			session:heartbeat(0.3)
			local refused, why = invoke(session, "FusePets", player, { "pen", "pen", "pen" })
			expect.equal(refused, false)
			expect.equal(why, "Invalid", "the same pet three times is one uid")

			local state = invoke(session, "GetIndex", player)
			expect.truthy(table.find(state.discovered, "Fox/Normal"))
			local claimed, paid, after = invoke(session, "ClaimIndex", player, "pet:Fox")
			expect.equal(claimed, true)
			expect.equal(paid.dollars, 160)
			expect.equal(paid.stamina, 8)
			expect.equal(data.MaxStaminaBonus, 8)
			expect.truthy(table.find(after.claimed, "pet:Fox"))
			expect.equal(session:lastSent("StaminaChanged", player).args[4], 108)
			task.wait(0.3)
			expect.equal((invoke(session, "ClaimIndex", player, "pet:Fox")), false, "once only")

			-- Picking a zone saddle won (decided 2 Dec 2026): only one owned, and it boosts Max Stamina by its rarity.
			task.wait(0.3)
			expect.equal((invoke(session, "EquipSaddle", player, "Forest")), false, "not won yet")
			data.Saddles = { Forest = true }
			task.wait(0.3)
			local equipped, now = invoke(session, "EquipSaddle", player, "Forest")
			expect.equal(equipped, true)
			expect.equal(now.saddle, "Forest")
			expect.equal(data.SaddleEquipped, "Forest")
			expect.near(session:lastSent("StaminaChanged", player).args[4], 108 * 1.05, 0.01)
		end)
	end)

	describe("Server: the tutorial", function()
		it(
			"starts a new player on the START ZONE with a starter egg of their own, sets it off as they leap, and Skip "
				.. "ends it",
			function()
				local session = startServer({ tutorial = true })
				local player, _, root = session:addPlayer(1, "Tester")
				session:heartbeat(1 / 60)

				-- Put on the START ZONE at once, facing the runway: the Jump step, and their starter egg waiting there.
				local start = session:require(session:service("ReplicatedStorage").Shared.Config.Tutorial).START_SPOT
				expect.near(root.CFrame.Position.X, start.x, 1e-3)
				expect.near(root.CFrame.Position.Z, start.z, 1e-3)
				expect.truthy(root.CFrame.LookVector.Z > 0.99, "facing down the runway")
				local step = session:lastSent("TutorialStep", player)
				expect.truthy(step, "told their step")
				expect.equal(step.args[1], "Jump")
				expect.equal(typeof(step.args[2].plot), "number")
				local eggId = step.args[2].eggId
				expect.equal(typeof(eggId), "number")
				expect.equal(dataOf(session, 1).Tutorial, "Started")
				local spawned = nil
				for _, entry in session:sent("EggSpawned", "all") do
					if entry.args[1].id == eggId then
						spawned = entry.args[1]
					end
				end
				expect.truthy(spawned, "every device is told about it")
				expect.equal(spawned.starter, 1, "and whose it is")

				-- Respawning before the catch: back on the START ZONE, not at their pen.
				local function respawn()
					local character = roblox.Instance.new("Model")
					local humanoid = roblox.Instance.new("Humanoid")
					humanoid.Parent = character
					local newRoot = roblox.Instance.new("Part")
					newRoot.Name = "HumanoidRootPart"
					newRoot.Parent = character
					character.Parent = session:service("Workspace")
					session:fire(player, "CharacterAdded", character)
					task.wait()
					return newRoot
				end
				local respawned = respawn()
				expect.near(respawned.CFrame.Position.X, start.x, 1e-3)
				expect.near(respawned.CFrame.Position.Z, start.z, 1e-3)

				-- Off the edge onto the runway: the egg sets off.
				root.Position = roblox.Vector3.new(0, 30, 5)
				task.wait(0.25)
				session:heartbeat(1 / 60)
				local restarted = session:lastSent("EggRestarted", "all")
				expect.truthy(restarted, "it set off")
				expect.equal(restarted.args[1], eggId)

				-- Skip: done for good, and the egg goes.
				session:fromClient("SkipTutorial", player)
				session:heartbeat(1 / 60)
				expect.equal(session:lastSent("TutorialStep", player).args[1], "Done")
				expect.equal(dataOf(session, 1).Tutorial, "Done")
				local removed = false
				for _, entry in session:sent("EggRemoved", "all") do
					if entry.args[1] == eggId then
						removed = true
					end
				end
				expect.truthy(removed, "the starter egg went")

				-- Out of the tutorial, they respawn at their pen as usual.
				local plot = step.args[2].plot
				local afterRoot = respawn()
				local Plots = session:require(session:service("ReplicatedStorage").Shared.Plots)
				local x, z = Plots.spawnPoint(plot)
				expect.near(afterRoot.CFrame.Position.X, x, 1e-3)
				expect.near(afterRoot.CFrame.Position.Z, z, 1e-3)
			end
		)
	end)

	describe("Server: walking speed and the Plot button", function()
		it(
			"walks every player at 32, twice as fast with the x2 Speed pass, and gives it back after a pet ride",
			function()
				local session = startServer()
				local player, humanoid, root = session:addPlayer(1, "Tester")
				session:heartbeat(1 / 60)
				expect.equal(humanoid.WalkSpeed, 32)
				expect.equal(session:service("StarterPlayer").CharacterWalkSpeed, 32, "new characters start at it too")

				-- No pass id yet: in Studio, buying it grants it at once.
				session:fromClient("RequestPurchase", player, "DoubleSpeed")
				expect.equal(purchaseResult(session, player)[3], "x2 SPEED unlocked! (Studio test purchase)")
				expect.equal(humanoid.WalkSpeed, 64)

				-- Riding a pet, the pet sets the pace; off it, they walk at their own 64 again.
				table.insert(dataOf(session, 1).Pets, {
					uid = "steed",
					kind = "Bear",
					egg = "Bear",
					zone = 1,
					rarity = "Epic",
					variant = "Normal",
					inPen = true,
					hatchedAt = 0,
				})
				local plots = session:require(session:service("ReplicatedStorage").Shared.Plots)
				local services = session:service("ServerScriptService").Server.Services
				local gateX, gateZ = plots.spawnPoint(session:require(services.PlotService).GetPlot(player))
				root.CFrame = roblox.CFrame.new(gateX, 13, gateZ)
				root.Position = roblox.Vector3.new(gateX, 13, gateZ)
				session:fromClient("RidePet", player, "steed")
				expect.truthy(humanoid.WalkSpeed ~= 64, `at the pet's speed ({humanoid.WalkSpeed})`)
				session:heartbeat(0.3)
				session:fromClient("RidePet", player, "")
				expect.equal(humanoid.WalkSpeed, 64, "their own speed back")

				-- A new character walks at it too.
				local character = roblox.Instance.new("Model")
				local fresh = roblox.Instance.new("Humanoid")
				fresh.Parent = character
				character.Parent = session:service("Workspace")
				player.Character = character
				session:fire(player, "CharacterAdded", character)
				expect.equal(fresh.WalkSpeed, 64)
			end
		)

		it("knows a player who joins with the x2 Speed pass", function()
			local session = startServer()
			shopConfig(session).PassesById.DoubleSpeed.gamePassId = 3333
			session.ownedGamePasses[1] = { [3333] = true }
			local _, humanoid = session:addPlayer(1, "Owner")
			local _, otherHumanoid = session:addPlayer(2, "Other")
			session:heartbeat(1 / 60)
			expect.equal(humanoid.WalkSpeed, 64)
			expect.equal(otherHumanoid.WalkSpeed, 32)
		end)

		it("takes a player to their own plot with the Plot button, off their egg, facing into their pen", function()
			local session = startServer()
			session:addPlayer(2, "Other")
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local folder = session:service("ReplicatedStorage").Shared
			local plots = session:require(folder.Plots)
			local runway = session:require(folder.Runway)
			local services = session:service("ServerScriptService").Server.Services
			local plot = session:require(services.PlotService).GetPlot(player)
			local x, z = plots.spawnPoint(plot)

			-- Out on the runway, riding an egg.
			mount(session, player, root, 1, "Common")
			expect.truthy(session:lastSent("RideStarted", player), "riding")
			session:fromClient("GoToPlot", player)
			session:heartbeat(1 / 60)
			local position = root.CFrame.Position
			expect.near(position.X, x, 1e-3)
			expect.near(position.Z, z, 1e-3)
			expect.near(position.Y, runway.HUB_Y + 3.5, 1e-3)
			local inX, inZ = plots.point(plot, 10, 0)
			local look = root.CFrame.LookVector
			expect.truthy(look.X * (inX - x) + look.Z * (inZ - z) > 0, "facing into their pen")
			expect.equal(session:lastSent("RideEnded", player).args[1], "Dismount", "taken off their egg first")

			-- Not twice in a second.
			root.CFrame = roblox.CFrame.new(0, 13, 500)
			session:fromClient("GoToPlot", player)
			expect.near(root.CFrame.Position.Z, 500, 1e-3)
			session:heartbeat(1.1)
			session:fromClient("GoToPlot", player)
			expect.near(root.CFrame.Position.Z, z, 1e-3)
		end)

		it("leaves a player in the tutorial where they are", function()
			local session = startServer({ tutorial = true })
			local player, _, root = session:addPlayer(1, "Tester")
			session:heartbeat(1 / 60)
			local before = root.CFrame.Position
			session:fromClient("GoToPlot", player)
			session:heartbeat(1 / 60)
			expect.near((root.CFrame.Position - before).Magnitude, 0, 1e-3)
		end)
	end)
end
