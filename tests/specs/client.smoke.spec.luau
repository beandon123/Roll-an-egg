--!nocheck
-- Runs the real client script from the built place file against the stand-in for Roblox Studio (tests/studio):
-- egg drawing, the riding controller, and the Fusion HUD. As with the server smoke tests, this catches
-- misspelled properties and wiring mistakes, not how things look or feel.

local roblox = require("@lune/roblox")
local task = require("@lune/task")

local Studio = require("../studio")

local Enum = roblox.Enum
local Vector2 = roblox.Vector2
local Vector3 = roblox.Vector3

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect
	-- Each test opens its own worlds; free them when it is done.
	harness.afterEach(Studio.closeAll)

	local place, reason = Studio.buildPlace()
	if place == nil then
		print(`SKIPPED client smoke tests: {reason}`)
		return
	end

	local LOCAL_USER_ID = 7

	-- One player's device, with the client script running. `eggs` is what the server's snapshot contains;
	-- `options.shop` and `options.settings` what the server says about the shop and the saved settings.
	local function startClient(eggs, options)
		local session = Studio.open(place, { isServer = false })
		session:createRemotes()
		local player, humanoid, root = session:addPlayer(LOCAL_USER_ID, "Me")
		local playerGui = session:setLocalPlayer(player)

		session.invokeHandlers.GetSnapshot = function()
			return {
				eggs = eggs or {},
				stamina = { value = 100, time = session.clock, rate = 12, max = 100 },
				agility = 14,
				inventory = {
					eggs = {
						{ uid = "a", zone = 1, rarity = "Common", kind = "Leafy", claimedAt = 0 },
						{ uid = "b", zone = 1, rarity = "Rare", kind = "Toadstool", claimedAt = 0 },
					},
					hatching = {},
					pets = {},
					penLevel = 1,
					eggCapacity = 2,
					petCapacity = 10,
					dollars = 0,
					income = 0,
					mount = "",
				},
				dollars = 0,
			}
		end
		session.invokeHandlers.GetShopState = function()
			return (options and options.shop) or { dollars = 0, penLevel = 1, passes = {}, luck = {} }
		end
		session.invokeHandlers.GetSettings = function()
			-- `settingsDelay` holds the reply back, like a server still loading the player's data.
			if options and options.settingsDelay then
				task.wait(options.settingsDelay)
			end
			return (options and options.settings) or {}
		end
		-- `options.touch`: a phone or tablet (a touch screen and no keyboard).
		if options and options.touch then
			local userInput = session:service("UserInputService")
			userInput.TouchEnabled = true
			userInput.KeyboardEnabled = false
		end

		session:run(session:service("StarterPlayer").StarterPlayerScripts.Client)
		return session,
			{
				player = player,
				humanoid = humanoid,
				root = root,
				playerGui = playerGui,
				eggFolder = session:service("Workspace"):FindFirstChild("Eggs"),
			}
	end

	local function shared(session)
		local folder = session:service("ReplicatedStorage").Shared
		return {
			EggSpec = session:require(folder.EggSpec),
			EggRig = session:require(folder.EggRig),
			EggMotion = session:require(folder.EggMotion),
			Leap = session:require(folder.Leap),
			Obstacles = session:require(folder.Obstacles),
			Runway = session:require(folder.Runway),
			Tuning = session:require(folder.Config.Tuning),
		}
	end

	-- An egg as the server describes it, spawned `age` seconds ago. It is the zone's first egg of that rarity.
	local function eggData(session, id, zone, rarity, age, lateral)
		return {
			id = id,
			zone = zone,
			rarity = rarity,
			kind = shared(session).EggSpec.pickEgg(zone, rarity, 0),
			spawnTime = session.clock - (age or 5),
			lateral = lateral or 0,
			rider = nil,
			owner = nil,
			bounceTime = nil,
		}
	end

	-- The zone's first rarity that has eggs.
	local function firstRarity(session, zone)
		local Rarities = session:require(session:service("ReplicatedStorage").Shared.Config.Rarities)
		for _, rarity in Rarities.Order do
			if shared(session).EggSpec.get(zone, rarity) then
				return rarity
			end
		end
		error("no eggs in zone " .. zone)
	end

	-- Puts the camera near a spot, as it would be near the player there.
	local function cameraAt(session, position)
		session:service("Workspace").CurrentCamera.CFrame = roblox.CFrame.new(position + Vector3.new(0, 10, -20))
	end

	-- Where the middle of an egg is drawn now, in the world: where its rider has it, or along its path round the
	-- obstacles, riding at its rolling height above the ground. (Eggs are steered in runway space; the runway winds,
	-- so world x is its centre line there plus the egg's lateral.)
	local function eggCenter(session, egg)
		local modules = shared(session)
		local spec = modules.EggSpec.get(egg.zone, egg.rarity)
		local startZ = spec.startZ
		local z = modules.Runway.wrapZ(modules.EggMotion.zAt(egg.spawnTime, startZ, spec.rollSpeed, session.clock))
		local x = egg.lateral
		if egg.rider == nil then
			local fadeZ = modules.EggSpec.fadeZ(egg.zone, startZ)
			local path = modules.Obstacles.planPath(egg.lateral, startZ, fadeZ, spec.halfLength, spec.radius)
			x = modules.Obstacles.lateralAt(path, z)
		end
		local world = modules.Runway.worldX(x, z)
		return Vector3.new(world, modules.Runway.surfaceY(z) + modules.EggRig.rollHeight(spec.radius), z), spec
	end

	-- How far across the runway a world position is (0 on its centre line, which winds).
	local function across(session, position)
		return shared(session).Runway.lateralOf(position.X, position.Z)
	end

	-- The way across the runway (to +lateral) at a point on it, and the way down it.
	local function runwayAxes(session, z)
		local heading = shared(session).Runway.heading(z)
		return Vector3.new(math.cos(heading), 0, -math.sin(heading)),
			Vector3.new(math.sin(heading), 0, math.cos(heading))
	end

	-- Puts the character in the air right on top of an egg, as if it had just jumped there.
	local function jumpOnto(session, parts, egg)
		local center, spec = eggCenter(session, egg)
		parts.root.Position = center + Vector3.new(0, spec.radius, 0)
		parts.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end

	-- Clears the runway of obstacles for this client (riderless eggs roll straight on, ridden ones hit nothing), for
	-- tests about riding and aiming rather than obstacles, so they do not depend on where the layout puts them. Call it
	-- before the eggs arrive.
	local function noObstacles(session)
		local Obstacles = session:require(session:service("ReplicatedStorage").Shared.Obstacles)
		Obstacles.planPath = function(lane, fromZ, _toZ, halfLength)
			return { lane = lane, fromZ = fromZ, moves = {}, halfLength = halfLength }
		end
		Obstacles.hitAt = function()
			return nil
		end
	end

	-- Banks all the way down both sides, with no gaps to go over: for tests of bouncing off the side, wherever the
	-- egg has got to by then.
	local function noGaps(session)
		shared(session).Runway.overGap = function()
			return false
		end
	end

	local function startRide(session, egg, claimTime)
		session:fromServer("EggMounted", egg.id, LOCAL_USER_ID, session.clock)
		session:fromServer("RideStarted", egg.id, {
			startTime = session.clock,
			startStamina = 100,
			drain = 8,
			claimTime = claimTime or 5,
			combo = 0,
		})
	end

	local function hud(parts)
		return parts.playerGui.Hud.Root
	end

	-- The text label inside a HUD bar or pill.
	local function labelOf(frame)
		return frame:FindFirstChildOfClass("TextLabel")
	end

	describe("Client: drawing eggs", function()
		it("draws the eggs in the snapshot and ones that drop later", function()
			local session, parts = startClient()
			expect.truthy(parts.eggFolder, "Workspace.Eggs")
			expect.equal(#parts.eggFolder:GetChildren(), 0)

			local first = eggData(session, 1, 1, "Common")
			-- (Just into the Desert, within sight of the hub: eggs further off than the fog are not drawn.)
			local second = eggData(session, 2, 2, "Mythic", 1)
			session:fromServer("EggSpawned", first)
			session:fromServer("EggSpawned", second)
			-- A repeat of an egg we already have is ignored.
			session:fromServer("EggSpawned", first)
			expect.equal(#parts.eggFolder:GetChildren(), 2)

			local model = parts.eggFolder.Egg1
			expect.truthy(model.PrimaryPart == model.Root, "PrimaryPart")
			local _, spec = eggCenter(session, first)
			expect.near(model.Root.Size.Y, spec.radius * 2, 1e-3)
			expect.near(model.Root.Size.X, spec.halfLength * 2, 1e-3)
			expect.equal(model.Root.Transparency, 1)
			expect.equal(model.Root.Anchored, true)

			-- Labels: rarity, then the stamina needed (green if the player has enough, red if not).
			local labels = model.Root.Label:GetChildren()
			expect.equal(labels[1].Text, "Common")
			expect.equal(labels[2].Text, "Needs 50")
			local mythicLabels = parts.eggFolder.Egg2.Root.Label:GetChildren()
			expect.equal(mythicLabels[2].Text, "Needs 1.8K")
			expect.truthy(
				labels[2].TextColor3 ~= mythicLabels[2].TextColor3,
				"affordable and not are colored differently"
			)
		end)

		it(
			"draws only the eggs the camera could see through the fog, building and putting them away as it moves",
			function()
				-- Decided 30 Nov 2026: every device drew every egg on the runway, and the later zones lagged.
				local session, parts = startClient()
				local Performance = session:require(session:service("ReplicatedStorage").Shared.Config.Performance)
				local EggController = session:require(
					session:service("StarterPlayer").StarterPlayerScripts.Client.Controllers.EggController
				)
				cameraAt(session, Vector3.new(0, 13, 0))
				session:renderFrame(1 / 60)
				local far = eggData(session, 1, 7, firstRarity(session, 7), 5, 0)
				session:fromServer("EggSpawned", far)
				expect.falsy(parts.eggFolder:FindFirstChild("Egg1"), "far down the runway, past the fog: no model")
				expect.truthy(EggController.GetEgg(1), "but known, and where it is still worked out")

				-- The camera comes near: it is built within a few frames, where it belongs.
				cameraAt(session, eggCenter(session, far))
				session:renderFrame(1 / 60, Performance.HIDDEN_CHECK_FRAMES)
				local model = parts.eggFolder:FindFirstChild("Egg1")
				expect.truthy(model, "built once the camera is near")
				expect.near(model.Root.CFrame.Position.Z, eggCenter(session, far).Z, 1e-3, "where it belongs")

				-- Just past where the fog ends it is still there; well past it, it is put away.
				local Lighting = session:service("Lighting")
				local center = eggCenter(session, far)
				local edge = Lighting.FogEnd + Performance.EGG_DRAW_MARGIN
				cameraAt(session, center - Vector3.new(0, 0, edge))
				session:renderFrame(1 / 60)
				expect.truthy(parts.eggFolder:FindFirstChild("Egg1"), "kept just past the fog")
				cameraAt(session, Vector3.new(0, 13, 0))
				session:renderFrame(1 / 60)
				expect.falsy(parts.eggFolder:FindFirstChild("Egg1"), "put away once far out of sight")
				expect.truthy(EggController.GetEgg(1), "still known")

				-- Removing an egg that was never drawn here is fine.
				session:fromServer("EggRemoved", 1, "Faded")
				expect.equal(EggController.GetEgg(1), nil)
			end
		)

		it("lets eggs far from the camera go at once, fading out only the near ones", function()
			-- At nightfall every egg on the runway goes in the same moment.
			local session, parts = startClient()
			cameraAt(session, Vector3.new(0, 13, 0))
			session:renderFrame(1 / 60)
			session:fromServer("EggSpawned", eggData(session, 1, 1, "Common", 1, 0))
			session:fromServer("EggSpawned", eggData(session, 2, 2, "Common", 1, 0))
			expect.truthy(
				parts.eggFolder:FindFirstChild("Egg1") and parts.eggFolder:FindFirstChild("Egg2"),
				"both drawn"
			)
			session:fromServer("EggRemoved", 1, "Closed")
			session:fromServer("EggRemoved", 2, "Closed")
			expect.truthy(parts.eggFolder:FindFirstChild("Egg1"), "the near one fades out first")
			expect.falsy(parts.eggFolder:FindFirstChild("Egg2"), "the far one is simply gone")
			task.wait(0.4)
			expect.falsy(parts.eggFolder:FindFirstChild("Egg1"), "and then the near one")
		end)

		it("builds each egg from its blocky model, every part anchored and none welded", function()
			local session, parts = startClient()
			session:fromServer("EggSpawned", eggData(session, 1, 1, "Common"))
			session:fromServer("EggSpawned", eggData(session, 3, 1, "Common", 5, 8))
			-- A Volcano egg dropped at the start of the runway (as the admin panel can), so it is within sight too.
			local dropped = eggData(session, 2, 6, "Secret", 5, -8)
			dropped.startZ = 40
			session:fromServer("EggSpawned", dropped)

			local EggModels = session:require(session:service("ReplicatedStorage").Shared.EggModels)
			local common = parts.eggFolder.Egg1
			local blocks = {}
			for _, child in common:GetChildren() do
				if child:IsA("BasePart") and child ~= common.Root and child.Name ~= "Dust" and child.Name ~= "Echo" then
					table.insert(blocks, child)
				end
			end
			expect.equal(#blocks, #EggModels.get("Leafy").boxes, "one part per box")
			-- Nothing holds an egg together but where its parts are put: no welds to go wrong, no physics to pull a
			-- part away.
			for _, block in blocks do
				expect.equal(block.Anchored, true, block.Name .. " is anchored")
				expect.equal(block.CanCollide, false)
			end
			for _, descendant in common:GetDescendants() do
				expect.falsy(descendant:IsA("JointInstance") or descendant:IsA("WeldConstraint"), "no welds")
			end

			-- A second egg of the same kind is a copy of the same model.
			expect.equal(#parts.eggFolder.Egg3:GetChildren(), #common:GetChildren())

			-- Rare eggs glow and give off particles; a Common egg does neither.
			local secret = parts.eggFolder.Egg2
			expect.truthy(secret.Root:FindFirstChildOfClass("PointLight"), "light")
			expect.truthy(secret.Root:FindFirstChildOfClass("ParticleEmitter"), "particles")
			expect.falsy(common.Root:FindFirstChildOfClass("PointLight"), "no light on a Common egg")
			local neon = 0
			for _, child in secret:GetChildren() do
				if child:IsA("BasePart") and child.Material == Enum.Material.Neon then
					neon += 1
				end
			end
			expect.truthy(neon > 0, "glowing lava")

			-- Eggs lie across the runway, which winds; eggs with even ids lie the other way round.
			session:renderFrame(1 / 60)
			local acrossOne = runwayAxes(session, common.Root.CFrame.Position.Z)
			local acrossTwo = runwayAxes(session, parts.eggFolder.Egg2.Root.CFrame.Position.Z)
			expect.truthy(common.Root.CFrame.RightVector:Dot(acrossOne) > 0.99, "Egg1 points across, to +lateral")
			expect.truthy(parts.eggFolder.Egg2.Root.CFrame.RightVector:Dot(acrossTwo) < -0.99, "Egg2 the other way")
		end)

		it("draws each of a zone's eggs of the same rarity differently", function()
			local session, parts = startClient()
			local leafy = eggData(session, 1, 1, "Common")
			local cottontail = eggData(session, 3, 1, "Common", 5, 10)
			cottontail.kind = "Cottontail"
			-- An egg the zone does not have at that rarity is drawn as the zone's first egg of the rarity.
			local wrong = eggData(session, 5, 1, "Common", 5, -10)
			wrong.kind = "Yeti"
			for _, egg in { leafy, cottontail, wrong } do
				session:fromServer("EggSpawned", egg)
			end
			local EggModels = session:require(session:service("ReplicatedStorage").Shared.EggModels)
			local function blockCount(model)
				-- Everything but the root and the dust (and its echo, see EggController).
				return #model:GetChildren() - 3
			end
			expect.equal(blockCount(parts.eggFolder.Egg1), #EggModels.get("Leafy").boxes)
			expect.equal(blockCount(parts.eggFolder.Egg3), #EggModels.get("Cottontail").boxes)
			expect.equal(blockCount(parts.eggFolder.Egg5), #EggModels.get("Leafy").boxes)
		end)

		it("loads eggs from the server snapshot at startup", function()
			local probe = Studio.open(place, { isServer = false })
			local clock = probe.clock
			local _, parts = startClient({
				{
					id = 4,
					zone = 1,
					rarity = "Rare",
					spawnTime = clock - 3,
					lateral = 2,
					bounces = 2,
					cracking = false,
				},
			})
			expect.equal(#parts.eggFolder:GetChildren(), 1)
			expect.truthy(parts.eggFolder:FindFirstChild("Egg4"))
		end)

		it("moves eggs down the runway every frame, steering round obstacles", function()
			local session, parts = startClient()
			local egg = eggData(session, 1, 1, "Common", 5, 3)
			session:fromServer("EggSpawned", egg)
			session:renderFrame(1 / 60, 30)
			local expected = eggCenter(session, egg)
			local position = parts.eggFolder.Egg1.Root.CFrame.Position
			expect.near(position.Z, expected.Z, 1e-3, "z")
			expect.near(position.Y, expected.Y, 1e-3, "y")
			expect.near(position.X, expected.X, 1e-3, "x")

			-- Further on, it has steered round whatever was in its lane. (With the camera near it: eggs far from the
			-- camera are only redrawn every few frames.)
			session:renderFrame(1, 20)
			cameraAt(session, eggCenter(session, egg))
			session:renderFrame(1 / 60)
			expected = eggCenter(session, egg)
			position = parts.eggFolder.Egg1.Root.CFrame.Position
			expect.near(position.X, expected.X, 1e-3, "x later")
		end)

		it("keeps every part of an egg in its place, where it appears and as it rolls", function()
			local session, parts = startClient()
			local EggRig = session:require(session:service("ReplicatedStorage").Shared.EggRig)
			-- In the second zone, 600 studs from where egg models are built: a part left behind there, or carried
			-- round the root at that distance, is nowhere near the egg.
			local egg = eggData(session, 1, 2, "Common", 5, 6)
			local center, spec = eggCenter(session, egg)
			cameraAt(session, center)
			session:fromServer("EggSpawned", egg)
			local model = parts.eggFolder.Egg1

			-- Where the design puts each block, measured from the root.
			local reference = EggRig.build(egg.kind, spec)
			local referenceRoot = reference.PrimaryPart
			local function furthestOut(): (number, number)
				local worst, count = 0, 0
				for _, block in reference:GetChildren() do
					if block:IsA("BasePart") and block ~= referenceRoot then
						local drawn = model:FindFirstChild(block.Name)
						local expected = model.Root.CFrame * referenceRoot.CFrame:ToObjectSpace(block.CFrame)
						worst = math.max(
							worst,
							(drawn.CFrame.Position - expected.Position).Magnitude,
							(drawn.CFrame.LookVector - expected.LookVector).Magnitude,
							(drawn.CFrame.UpVector - expected.UpVector).Magnitude
						)
						count += 1
					end
				end
				return worst, count
			end

			local worst, count = furthestOut()
			expect.truthy(count > 10, "the egg has blocks")
			expect.truthy(worst < 1e-2, `in one piece where it appears (a block is {worst} out)`)

			local turnedBefore = model.Root.CFrame.UpVector
			session:renderFrame(1 / 60, 45)
			worst = furthestOut()
			expect.truthy(worst < 1e-2, `in one piece as it rolls (a block is {worst} out)`)
			expect.truthy((model.Root.CFrame.UpVector - turnedBefore).Magnitude > 0.1, "it turns as it rolls")
			expect.near(model.Root.CFrame.Position.Z, eggCenter(session, egg).Z, 1e-3, "and moves down the runway")
		end)

		it("fades an egg that jumps to another copy of itself in where it turns up, fully", function()
			local session, parts = startClient()
			local modules = shared(session)
			local runway = modules.Runway
			local rarity = firstRarity(session, 7)
			local spec = modules.EggSpec.get(7, rarity)
			-- For a player back at the hub, an egg one loop into the endless last zone is drawn back at the zone's
			-- start. This one is a stud short of that, out of sight a loop on; the camera is where it will turn up.
			local jumpZ = runway.FINAL_ZONE_START + runway.LOOP_LENGTH
			cameraAt(session, Vector3.new(0, 13, jumpZ - runway.LOOP_LENGTH))
			session:renderFrame(1 / 60, 10)
			local egg = eggData(session, 1, 7, rarity, (jumpZ - 1 - spec.startZ) / spec.rollSpeed, 0)
			session:fromServer("EggSpawned", egg)
			expect.falsy(parts.eggFolder:FindFirstChild("Egg1"), "not drawn a loop on, out of sight")

			-- It turns up one loop back within a few frames, fading in rather than popping into view.
			local model
			for _ = 1, 10 do
				session:renderFrame(1 / 60)
				model = parts.eggFolder:FindFirstChild("Egg1")
				if model then
					break
				end
			end
			expect.truthy(model, "drawn where it turned up")
			expect.truthy(model.Root.CFrame.Position.Z < jumpZ - 100, "drawn one loop back")
			-- (Fades finish at once in the stand-in; the puff of its cloud goes with fading in.)
			expect.truthy((session.emitted[model.Dust.Dust] or 0) > 0, "fades in with a puff, not popping into view")
			local block = model.Block1
			local designed = modules.EggRig.build(egg.kind, spec).Block1.Transparency
			session:renderFrame(1 / 60, 30)
			expect.equal(block.Transparency, designed, "faded all the way in, not left half see-through")
		end)

		-- Renders `frames` frames and says whether a block was ever blinked out, and ever shown as designed.
		local function watchBlink(session, block, designed, frames)
			local wentOut, cameBack = false, false
			for _ = 1, frames do
				session:renderFrame(1 / 60)
				if block.Transparency == 1 then
					wentOut = true
				elseif block.Transparency == designed then
					cameBack = wentOut or cameBack
				end
			end
			return wentOut, cameBack
		end

		it("flickers a riderless egg for its last few seconds before its fade line, but not a ridden one", function()
			local session, parts = startClient()
			local modules = shared(session)
			local spec = modules.EggSpec.get(1, "Common")
			local lap = (modules.EggSpec.fadeZ(1, spec.startZ) - spec.startZ) / spec.rollSpeed
			local going = eggData(session, 1, 1, "Common", lap - 1.5, -20)
			local early = eggData(session, 2, 1, "Common", lap - 9, 0)
			local ridden = eggData(session, 3, 1, "Common", lap - 1.5, 20)
			ridden.rider = 42
			cameraAt(session, eggCenter(session, going))
			for _, egg in { going, early, ridden } do
				session:fromServer("EggSpawned", egg)
			end
			local function blockOf(id)
				local block = parts.eggFolder["Egg" .. id].Block1
				expect.truthy(block.Transparency < 1, "a block that shows")
				return block, block.Transparency
			end

			local block, designed = blockOf(1)
			local earlyBlock, earlyDesigned = blockOf(2)
			local riddenBlock, riddenDesigned = blockOf(3)
			local wentOut, cameBack = watchBlink(session, block, designed, 60)
			expect.truthy(wentOut and cameBack, "blinks out and back")
			expect.equal(earlyBlock.Transparency, earlyDesigned, "9 seconds from its line: steady")
			expect.equal(riddenBlock.Transparency, riddenDesigned, "ridden: steady")

			-- Someone gets on it while it is blinked out: it shows again at once.
			for _ = 1, 30 do
				if block.Transparency == 1 then
					break
				end
				session:renderFrame(1 / 60)
			end
			expect.equal(block.Transparency, 1, "blinked out")
			session:fromServer("EggMounted", 1, 42)
			session:renderFrame(1 / 60)
			expect.equal(block.Transparency, designed, "ridden now: shown")
		end)

		it("flickers every riderless egg as the runway is about to close", function()
			local session, parts = startClient()
			local modules = shared(session)
			local CycleClock = session:require(session:service("ReplicatedStorage").Shared.CycleClock)
			-- Two seconds before the runway closes, with an egg in the middle of the Forest.
			expect.truthy(modules.Tuning.EGG_FLICKER_TIME > 2, "two seconds out is within the flicker")
			session.clock += CycleClock.getState(session.clock).untilClose - 2
			local egg = eggData(session, 1, 1, "Common", 10, 0)
			cameraAt(session, eggCenter(session, egg))
			session:fromServer("EggSpawned", egg)
			local block = parts.eggFolder.Egg1.Block1
			local wentOut, cameBack = watchBlink(session, block, block.Transparency, 60)
			expect.truthy(wentOut and cameBack, "blinks out and back")
		end)

		it("kicks up a cloud while rolling, themed for its zone and as big as the egg", function()
			local session, parts = startClient()
			local modules = shared(session)
			local EggDust = session:require(session:service("ReplicatedStorage").Shared.EggDust)
			local function rgbOf(color)
				return roblox.Color3.fromRGB(color[1], color[2], color[3])
			end

			local desert = eggData(session, 1, 2, "Common", 5, 0)
			cameraAt(session, eggCenter(session, desert))
			session:fromServer("EggSpawned", desert)
			session:renderFrame(1 / 60)
			local rolling = parts.eggFolder.Egg1.Dust
			local emitter = rolling:FindFirstChildOfClass("ParticleEmitter")
			expect.equal(emitter, rolling.Dust, "the cloud comes first")
			expect.truthy(emitter.Enabled and rolling.Bits.Enabled, "a cloud and its bits while rolling")
			local spec = modules.EggSpec.get(2, "Common")
			local sand = EggDust.layers(2, spec.radius)
			expect.equal(emitter.Color.Keypoints[1].Value, rgbOf(sand[1].colors[1]), "desert sand")
			expect.equal(rolling.Bits.Color.Keypoints[1].Value, rgbOf(sand[2].colors[1]), "sand grains")
			expect.near(emitter.Size.Keypoints[1].Value, sand[1].size[1][2], 1e-3, "sized for the egg")
			expect.near(rolling.CFrame.Position.Y, modules.Runway.BASE_Y + 0.2, 1e-3)
			expect.equal(session.emitted[emitter], nil, "already rolling when the player joined: no puff")

			-- A brand-new egg appears with a puff of its cloud and bits.
			local fresh = eggData(session, 2, 2, "Common", 0, 10)
			session:fromServer("EggSpawned", fresh)
			local puff = parts.eggFolder.Egg2.Dust
			expect.truthy((session.emitted[puff.Dust] or 0) > 0, "a puff where it appears")
			expect.truthy((session.emitted[puff.Bits] or 0) > 0, "bits in the puff")

			-- No dust for an egg drawn far from the camera (about 500 studs on down the Desert).
			session:fromServer("EggSpawned", eggData(session, 3, 2, "Common", 5 + 500 / spec.rollSpeed, 0))
			session:renderFrame(1 / 60)
			expect.falsy(parts.eggFolder.Egg3.Dust:FindFirstChildOfClass("ParticleEmitter").Enabled, "far away")
			-- (The desert egg's cloud, to compare a giant egg's with below: it is put away once the camera goes.)
			local smallSize = emitter.Size.Keypoints[1].Value
			local smallSpeed = emitter.Speed.Max
			local smallWidth = rolling.Size.X

			-- Under the sea: silt and bubbles.
			local ocean = eggData(session, 4, 5, firstRarity(session, 5), 5, 0)
			cameraAt(session, eggCenter(session, ocean))
			session:fromServer("EggSpawned", ocean)
			session:renderFrame(1 / 60)
			local sea = EggDust.layers(5, modules.EggSpec.get(5, ocean.rarity).radius)
			expect.equal(sea[2].name, "Bubbles")
			local bubbles = parts.eggFolder.Egg4.Dust.Bits
			expect.equal(bubbles.Texture, sea[2].texture, "round bubbles")
			expect.truthy(bubbles.Acceleration.Y > 0, "rising")
			expect.truthy(bubbles.Enabled)

			-- A giant egg's cloud is bigger and spreads faster.
			cameraAt(session, eggCenter(session, desert))
			local giant = eggData(session, 5, 2, "Common", 5, 0)
			giant.kg = 40_000_000
			session:fromServer("EggSpawned", giant)
			local big = parts.eggFolder.Egg5.Dust.Dust
			expect.truthy(big.Size.Keypoints[1].Value > smallSize * 3, "bigger puffs")
			expect.truthy(big.Speed.Max > smallSpeed * 3, "spreads faster")
			expect.truthy(parts.eggFolder.Egg5.Dust.Size.X > smallWidth * 3, "from a wider strip")
		end)

		it("changes an egg's cloud to the next zone's as it rolls into it", function()
			local session, parts = startClient()
			local modules = shared(session)
			local EggDust = session:require(session:service("ReplicatedStorage").Shared.EggDust)
			local spec = modules.EggSpec.get(1, "Common")
			-- A Forest egg that has rolled 40 studs into the Desert (it fades a quarter of the way in).
			local age = (modules.Runway.zoneStartZ(2) + 40 - spec.startZ) / spec.rollSpeed
			local egg = eggData(session, 1, 1, "Common", age, 0)
			cameraAt(session, eggCenter(session, egg))
			session:fromServer("EggSpawned", egg)
			session:renderFrame(1 / 60)
			local desert = EggDust.layers(2, spec.radius)
			local forest = EggDust.layers(1, spec.radius)
			local cloud = parts.eggFolder.Egg1.Dust
			local color = desert[1].colors[1]
			expect.equal(cloud.Dust.Color.Keypoints[1].Value, roblox.Color3.fromRGB(color[1], color[2], color[3]))
			expect.near(cloud.Bits.Speed.Max, desert[2].speed[2], 1e-3, "the Desert's sand grains")
			expect.truthy(desert[2].speed[2] ~= forest[2].speed[2], "not the Forest's leaves")
			local echo = parts.eggFolder.Egg1.Echo.Dust
			expect.equal(echo.Color.Keypoints[1].Value, cloud.Dust.Color.Keypoints[1].Value, "its echo too")
		end)

		it("removes eggs, leaving a splat when one cracks", function()
			local session, parts = startClient()
			session:fromServer("EggSpawned", eggData(session, 1, 1, "Common"))
			session:fromServer("EggSpawned", eggData(session, 2, 1, "Common"))

			session:fromServer("EggRemoved", 1, "Cracked")
			expect.falsy(parts.eggFolder:FindFirstChild("Egg1"))
			expect.truthy(parts.eggFolder:FindFirstChild("Splat"), "splat")

			session:fromServer("EggRemoved", 2, "Faded")
			session:fromServer("EggRemoved", 99, "Faded") -- unknown eggs are ignored
			session:renderFrame(1 / 60)
			task.wait(0.7)
			expect.falsy(parts.eggFolder:FindFirstChild("Egg2"))
		end)

		it("shows when an egg is taken and turns labels green as stamina grows", function()
			local session, parts = startClient()
			session:fromServer("EggSpawned", eggData(session, 1, 2, "Common")) -- needs 500
			local need = parts.eggFolder.Egg1.Root.Label:GetChildren()[2]
			local red = need.TextColor3

			session:fromServer("StaminaChanged", 100, session.clock, 60, 500)
			expect.truthy(need.TextColor3 ~= red, "label recolored once the player can afford the egg")

			session:fromServer("EggMounted", 1, 999, session.clock)
			expect.equal(need.Text, "Taken")
			session:fromServer("EggLeft", 1, session.clock, 0, 4)
			expect.equal(need.Text, "Needs 500")
		end)
	end)

	describe("Client: riding", function()
		it("asks to mount when jumping next to an egg, and not otherwise", function()
			local session, parts = startClient()
			local egg = eggData(session, 1, 1, "Common")
			session:fromServer("EggSpawned", egg)

			-- On foot on the hub: nothing. (Nobody stands on the runway itself; see "Client: leaping".)
			local center = eggCenter(session, egg)
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("RequestMount"), 0)

			-- Leaping, but far away: nothing.
			parts.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			parts.root.Position = center + Vector3.new(0, 20, 30)
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("RequestMount"), 0)

			-- In the air on top of it: ask.
			jumpOnto(session, parts, egg)
			session:heartbeat(1 / 60)
			local request = session:lastSent("RequestMount", "server")
			expect.truthy(request, "RequestMount")
			expect.equal(request.args[1], 1)
		end)

		it("does not try to mount an egg that is taken, cracking, or claimed by someone else", function()
			local session, parts = startClient()
			local taken = eggData(session, 1, 1, "Common")
			taken.rider = 999
			local cracking = eggData(session, 2, 1, "Common", 5, 10)
			cracking.bounceTime = session.clock
			local claimed = eggData(session, 3, 1, "Common", 5, -10)
			claimed.owner = 999
			for _, egg in { taken, cracking, claimed } do
				session:fromServer("EggSpawned", egg)
				jumpOnto(session, parts, egg)
				session:heartbeat(1 / 60)
				task.wait(0.3)
			end
			expect.equal(#session:sent("RequestMount"), 0)
		end)

		it("circles the egg a jumping player is heading for in red, and draws them onto it once close", function()
			local session, parts = startClient()
			noObstacles(session)
			local egg = eggData(session, 1, 1, "Common")
			session:fromServer("EggSpawned", egg)
			local center, spec = eggCenter(session, egg)
			local function ring()
				return parts.playerGui:FindFirstChild("JumpTarget")
			end

			-- In the air, but nowhere near it: no circle.
			parts.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			parts.root.Position = center + Vector3.new(0, 20, 60)
			session:heartbeat(1 / 60)
			expect.truthy(ring() == nil or not ring().Enabled, "no circle")

			-- Close by, off to one side and a little above, jumping along with it (the egg drifts sideways as the
			-- runway bends): the egg is circled, and the player is pulled toward its top while moving on down the
			-- runway with it. Not on it yet, so no request to get on.
			center = eggCenter(session, egg)
			parts.root.Position = center + Vector3.new(spec.halfLength + 6, spec.radius + 6, 0)
			local runway = shared(session).Runway
			parts.root.AssemblyLinearVelocity = Vector3.new(runway.slope(center.Z) * spec.rollSpeed, 0, spec.rollSpeed)
			session:heartbeat(1 / 60)
			local circle = ring()
			expect.truthy(circle and circle.Enabled, "circled")
			expect.equal(circle.Adornee, parts.eggFolder.Egg1.Root)
			expect.equal(circle.AlwaysOnTop, true)
			expect.truthy(circle.Size.X.Scale > spec.halfLength * 2, "round the whole egg")
			local stroke = circle.Ring.UIStroke
			expect.truthy(stroke.Color.R > 0.9 and stroke.Color.G < 0.3, "red")
			local velocity = parts.root.AssemblyLinearVelocity
			expect.truthy(velocity.X < 0, "pulled toward the egg")
			expect.truthy(velocity.Y < 0, "and down onto it")
			expect.truthy(velocity.Z > 0, "rolling on with it")
			expect.equal(#session:sent("RequestMount"), 0)

			-- Drawn in on top of it: ask to get on it.
			jumpOnto(session, parts, egg)
			task.wait(0.3)
			session:heartbeat(1 / 60)
			local request = session:lastSent("RequestMount", "server")
			expect.truthy(request, "RequestMount")
			expect.equal(request.args[1], 1)

			-- On it: the circle goes.
			startRide(session, egg)
			session:heartbeat(1 / 60)
			expect.equal(ring().Enabled, false)
		end)

		it("never draws a pet rider onto an egg, even in the air, until they jump off their pet", function()
			-- The owner found themselves stuck hovering over an egg on their pet (25 Nov 2026): carried off the top of
			-- an obstacle beside an egg, the magnet took hold of them, pet and all.
			local session, parts = startClient()
			noObstacles(session)
			local egg = eggData(session, 1, 1, "Common")
			session:fromServer("EggSpawned", egg)
			session:fromServer("MountChanged", "p", 30)
			local function ring()
				return parts.playerGui:FindFirstChild("JumpTarget")
			end

			-- In the air on their pet, close beside the egg and a little above it, going along with it: no circle,
			-- no pull toward it.
			local center, spec = eggCenter(session, egg)
			parts.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			parts.root.Position = center + Vector3.new(spec.halfLength + 6, spec.radius + 6, 0)
			local runway = shared(session).Runway
			local alongside = Vector3.new(runway.slope(center.Z) * spec.rollSpeed, 0, spec.rollSpeed)
			parts.root.AssemblyLinearVelocity = alongside
			session:heartbeat(1 / 60)
			expect.truthy(ring() == nil or not ring().Enabled, "no circle")
			local velocity = parts.root.AssemblyLinearVelocity
			expect.near(velocity.X, alongside.X, 1e-3, "not pulled across")
			expect.near(velocity.Y, 0, 1e-3, "not pulled down")
			expect.near(velocity.Z, alongside.Z, 1e-3, "not pulled along")

			-- Right on top of it: still no asking to get on.
			jumpOnto(session, parts, egg)
			task.wait(0.3)
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("RequestMount"), 0)
			expect.truthy(ring() == nil or not ring().Enabled, "still no circle")

			-- Once they jump off their pet, it is a leap like any other: close beside the egg it is circled and they are
			-- pulled toward it, and on top of it they ask to get on.
			session:fire(session:service("UserInputService"), "JumpRequest")
			expect.equal(session:lastSent("RidePet", "server").args[1], "", "off the pet")
			center = eggCenter(session, egg)
			parts.root.Position = center + Vector3.new(spec.halfLength + 6, spec.radius + 6, 0)
			parts.root.AssemblyLinearVelocity = Vector3.new(runway.slope(center.Z) * spec.rollSpeed, 0, spec.rollSpeed)
			session:heartbeat(1 / 60)
			expect.truthy(ring() and ring().Enabled, "circled")
			expect.truthy(parts.root.AssemblyLinearVelocity.X < 0, "pulled toward the egg")
			jumpOnto(session, parts, egg)
			task.wait(0.3)
			session:heartbeat(1 / 60)
			local request = session:lastSent("RequestMount", "server")
			expect.truthy(request, "RequestMount")
			expect.equal(request.args[1], 1)
		end)

		it("holds the character on the egg and steers it", function()
			local session, parts = startClient()
			noObstacles(session)
			noGaps(session)
			local egg = eggData(session, 1, 1, "Common", 2)
			session:fromServer("EggSpawned", egg)
			startRide(session, egg)
			expect.equal(parts.root.Anchored, true)
			expect.equal(parts.humanoid.Sit, true)

			-- The character stands on top of the egg, facing down the runway (which winds). It is an R6 character
			-- (legs 2 studs long) with no legs: its root part is held as high above the egg as it would stand above
			-- the ground.
			session:renderFrame(1 / 60)
			local center, spec = eggCenter(session, egg)
			local seat = parts.root.CFrame
			expect.near(seat.Position.Z, center.Z, 1e-3)
			expect.near(seat.Position.Y, center.Y + spec.radius + 2 + parts.root.Size.Y / 2, 1e-3)
			local _, down = runwayAxes(session, seat.Position.Z)
			expect.near(seat.LookVector:Dot(down), 1, 1e-3, "facing down the runway")

			-- Pushing right on the stick moves the egg to the player's right. The camera looks down the
			-- runway (+Z), so screen-right is -X.
			session.moveVector = Vector3.new(1, 0, 0)
			session:renderFrame(1 / 60, 30)
			task.wait(0.3)
			session:renderFrame(1 / 60)
			local model = session:service("Workspace").Eggs.Egg1
			local moved = across(session, model.Root.CFrame.Position)
			expect.truthy(moved < -5, "egg moved: " .. moved)
			local report = session:lastSent("RideLateral", "server")
			expect.truthy(report, "RideLateral")
			expect.truthy(report.args[1] < 0)

			-- It cannot be steered off the side of the runway: it bounces back off it.
			session:renderFrame(1, 30)
			local limit = shared(session).Runway.maxLateral(spec.halfLength, model.Root.CFrame.Position.Z)
			local side = across(session, model.Root.CFrame.Position)
			expect.truthy(side >= -limit - 1e-3 and side < -limit + shared(session).Tuning.WALL_KNOCKBACK + 1e-3, side)
			expect.equal(parts.root.Anchored, true, "still riding")
		end)

		it("turns the egg right round when the player steers back toward the hub, still rolling forward", function()
			local session, parts = startClient()
			noObstacles(session)
			noGaps(session)
			local egg = eggData(session, 1, 1, "Common", 4)
			session:fromServer("EggSpawned", egg)
			startRide(session, egg)
			session:renderFrame(1 / 60)
			local model = session:service("Workspace").Eggs.Egg1
			-- The camera looks down the runway (+Z): pulling back steers toward the hub. It turns a little at a time
			-- (Tuning.EGG_TURN_RATE), rolling on as it goes (decided 4 Dec 2026).
			session.moveVector = Vector3.new(0, 0, 1)
			session:renderFrame(1 / 60)
			local report = session:lastSent("RideLateral", "server")
			expect.equal(#report.args, 4, "where it is, which way it faces, and when")
			session:renderFrame(1 / 60, 90)
			local turned = model.Root.CFrame.Position.Z
			session:renderFrame(1 / 60, 30)
			expect.truthy(model.Root.CFrame.Position.Z < turned - 5, "rolling back up the runway")
			report = session:lastSent("RideLateral", "server")
			expect.truthy(math.abs(report.args[3]) > math.pi * 0.9, `facing back up it: {report.args[3]}`)
			-- Let go, and it keeps going the way it faces.
			session.moveVector = Vector3.zero
			local before = model.Root.CFrame.Position.Z
			session:renderFrame(1 / 60, 30)
			expect.truthy(model.Root.CFrame.Position.Z < before - 5, "still rolling back")
			expect.equal(parts.root.Anchored, true, "still riding")
		end)

		it("hops off on a fresh jump press", function()
			local session, parts = startClient()
			local egg = eggData(session, 1, 1, "Common")
			session:fromServer("EggSpawned", egg)
			local userInput = session:service("UserInputService")

			-- The jump that got the player onto the egg is still held: it must not throw them straight off.
			session:fire(userInput, "JumpRequest")
			startRide(session, egg)
			session:fire(userInput, "JumpRequest")
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("RequestDismount"), 0)
			expect.equal(parts.root.Anchored, true)

			-- Released, then pressed again a moment later.
			task.wait(0.6)
			session:heartbeat(1 / 60)
			session:fire(userInput, "JumpRequest")
			expect.equal(#session:sent("RequestDismount", "server"), 1)
			expect.equal(parts.root.Anchored, false)
			expect.equal(parts.humanoid.Sit, false)
			expect.truthy(parts.root.AssemblyLinearVelocity.Y > 0, "hops upward")

			-- The server's confirmation arriving afterwards changes nothing.
			session:fromServer("RideEnded", "Dismount", { eggId = 1, zone = 1, rarity = "Common" })
			expect.equal(parts.root.Anchored, false)

			-- The egg just left is ignored for a moment, so the player does not land straight back on it.
			jumpOnto(session, parts, egg)
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("RequestMount"), 0)
		end)

		it("celebrates a claim and keeps the rider rolling on the egg until they jump off", function()
			local session, parts = startClient()
			-- Just out of its chute, short of the zone's first row of obstacles, with stamina that would run out in a
			-- second if the egg were not claimed.
			local egg = eggData(session, 1, 1, "Common", 0.5)
			session:fromServer("EggSpawned", egg)
			session:fromServer("EggMounted", egg.id, LOCAL_USER_ID, session.clock)
			session:fromServer("RideStarted", egg.id, {
				startTime = session.clock,
				startStamina = 100,
				drain = 100,
				claimTime = 5,
				combo = 0,
			})

			session:fromServer("EggClaimed", 1, LOCAL_USER_ID, "Common", "Leafy")
			session:fromServer("InventoryChanged", {
				eggs = {
					{ uid = "a", zone = 1, rarity = "Common", kind = "Leafy", claimedAt = 0 },
					{ uid = "b", zone = 1, rarity = "Rare", kind = "Toadstool", claimedAt = 0 },
					{ uid = "c", zone = 1, rarity = "Common", kind = "Leafy", claimedAt = 1 },
				},
				hatching = {},
				pets = {},
				penLevel = 1,
				eggCapacity = 2,
				petCapacity = 10,
				mount = "",
			})
			session:renderFrame(1 / 60)

			local toast = hud(parts).Toast
			expect.equal(toast.Text, "CLAIMED! +1 Leafy Egg")
			expect.equal(toast.Visible, true)

			-- Still on the egg, with a full meter that says so; nothing runs out.
			expect.equal(parts.root.Anchored, true)
			local meters = hud(parts).Meters
			expect.equal(meters.Claim.Visible, true)
			expect.near(meters.Claim.Fill.Size.X.Scale, 1, 1e-6)
			expect.truthy(string.find(labelOf(meters.Claim).Text, "claimed!$"), labelOf(meters.Claim).Text)
			expect.equal(meters.RideHint.Text, "In your inventory  -  keep rolling, or jump to leap off")
			session:renderFrame(0.25, 8)
			expect.truthy(string.find(labelOf(meters.Claim).Text, "claimed!$"), "still claimed")
			expect.equal(parts.root.Anchored, true)

			-- Jump off: a leap, and the meter goes.
			task.wait(0.6)
			session:heartbeat(1 / 60)
			session:fire(session:service("UserInputService"), "JumpRequest")
			expect.equal(#session:sent("RequestDismount", "server"), 1)
			expect.equal(parts.root.Anchored, false)
			expect.equal(meters.Claim.Visible, false)
		end)

		it("stuns a rider who is thrown off", function()
			local session, parts = startClient()
			local egg = eggData(session, 1, 1, "Rare")
			session:fromServer("EggSpawned", egg)
			startRide(session, egg, 9)

			session:fromServer("RideEnded", "ThrownOff", { eggId = 1, zone = 1, rarity = "Rare" })
			session:fromServer("EggLeft", 1, session.clock, 1, 0)
			expect.equal(parts.root.Anchored, false)
			expect.equal(parts.humanoid.PlatformStand, true)

			-- Still stunned: jumping at an egg does nothing.
			local other = eggData(session, 2, 1, "Common", 5, 12)
			session:fromServer("EggSpawned", other)
			jumpOnto(session, parts, other)
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("RequestMount"), 0)

			-- The stun wears off.
			task.wait(2)
			expect.equal(parts.humanoid.PlatformStand, false)
			jumpOnto(session, parts, other)
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("RequestMount", "server").args[1], 2)
		end)

		it("gives the egg back if there is no character to put on it", function()
			local session, parts = startClient()
			local egg = eggData(session, 1, 1, "Common")
			session:fromServer("EggSpawned", egg)
			parts.humanoid.Health = 0
			startRide(session, egg)
			expect.equal(#session:sent("RequestDismount", "server"), 1)
			expect.equal(parts.root.Anchored, false)
		end)

		-- The first obstacle of a tier (and timing) in a zone.
		local function findObstacle(session, zoneId, tier, timed)
			for _, obstacle in shared(session).Obstacles.all() do
				if obstacle.zone == zoneId and obstacle.tier == tier and (obstacle.timing ~= nil) == timed then
					return obstacle
				end
			end
			error(`no {tier} obstacle in zone {zoneId}`)
		end

		-- Starts riding an egg lined up with an obstacle, a moment before it gets there.
		local function rideTowards(session, obstacle, rarity)
			local modules = shared(session)
			local spec = modules.EggSpec.get(obstacle.zone, rarity)
			local startZ = spec.startZ
			local gap = obstacle.z - obstacle.hz - spec.radius - 1 - startZ
			local egg = eggData(session, 1, obstacle.zone, rarity, gap / spec.rollSpeed, obstacle.x)
			egg.rider = LOCAL_USER_ID
			session:fromServer("EggSpawned", egg)
			startRide(session, egg, spec.claimTime)
			return egg, spec
		end

		it("bumps into obstacles: reports the hit at once, rolls on through it, and knocks it down", function()
			local session, parts = startClient()
			local bump = findObstacle(session, 1, "Bump", false)
			local _, spec = rideTowards(session, bump, "Rare")
			session:renderFrame(1 / 60, 20)
			local report = session:lastSent("ReportHit", "server")
			expect.truthy(report, "ReportHit")
			expect.equal(report.args[1], bump.id)
			expect.equal(#session:sent("ReportHit", "server"), 1, "once")
			expect.truthy(string.find(hud(parts).Toast.Text, "^Bumped into "), hud(parts).Toast.Text)
			local x = across(session, session:service("Workspace").Eggs.Egg1.Root.CFrame.Position)
			expect.near(x, bump.x, spec.halfLength, "rolls on through it: no shove to one side")
			local ObstacleController = session:require(
				session:service("StarterPlayer").StarterPlayerScripts.Client.Controllers.ObstacleController
			)
			expect.truthy(ObstacleController.Knocked()[bump.original], "knocked down")
			expect.equal(parts.root.Anchored, true, "still riding")
		end)

		it("crashes into big obstacles: stays on, pays in stamina, and slows down for a moment", function()
			local session, parts = startClient()
			local rock = findObstacle(session, 1, "Crash", false)
			rideTowards(session, rock, "Rare")
			session:renderFrame(1 / 60, 20)
			expect.equal(session:lastSent("ReportHit", "server").args[1], rock.id)
			expect.truthy(string.find(hud(parts).Toast.Text, "^Crashed into "), hud(parts).Toast.Text)
			expect.truthy(string.find(hud(parts).Toast.Text, "stamina$"), hud(parts).Toast.Text)
			expect.equal(parts.root.Anchored, true, "still riding")
			expect.equal(parts.humanoid.Health, 100)
			-- Slowed here at once; the server's own numbers, when they come, replace these without a jump.
			local EggController =
				session:require(session:service("StarterPlayer").StarterPlayerScripts.Client.Controllers.EggController)
			local egg = EggController.GetEgg(1)
			expect.truthy(egg.slow, "slowed")
			local before = session:service("Workspace").Eggs.Egg1.Root.CFrame.Position.Z
			session:fromServer("EggSlowed", 1, { lost = 0, at = session.clock - 0.3, duration = 1.2 })
			session:renderFrame(1 / 60)
			local after = session:service("Workspace").Eggs.Egg1.Root.CFrame.Position.Z
			expect.truthy(math.abs(after - before) < 1, "eases onto the server's numbers")
		end)

		it("is slowed by lava, and never killed by it", function()
			local session, parts = startClient()
			local lava = findObstacle(session, 6, "Slow", false)
			rideTowards(session, lava, "Rare")
			session:renderFrame(1 / 60, 20)
			expect.equal(session:lastSent("ReportHit", "server").args[1], lava.id)
			expect.equal(parts.root.Anchored, true, "still riding")
			expect.equal(parts.humanoid.Health, 100)
		end)

		it("follows the server when it spots a hit first", function()
			local session, parts = startClient()
			local bump = findObstacle(session, 1, "Bump", false)
			local egg = eggData(session, 1, 1, "Rare", 1, 0)
			egg.rider = LOCAL_USER_ID
			session:fromServer("EggSpawned", egg)
			startRide(session, egg, 9)
			session:fromServer("ObstacleHit", bump.id, "Bump")
			session:renderFrame(1 / 60)
			expect.near(across(session, session:service("Workspace").Eggs.Egg1.Root.CFrame.Position), 0, 1e-3)
			expect.truthy(string.find(hud(parts).Toast.Text, "^Bumped into "), hud(parts).Toast.Text)
			expect.equal(#session:sent("ReportHit"), 0)
		end)

		it("rolls straight through where an obstacle someone else knocked down was", function()
			local session = startClient()
			local bump = findObstacle(session, 1, "Bump", false)
			session:fromServer("ObstacleKnocked", bump.original, session.clock)
			rideTowards(session, bump, "Rare")
			session:renderFrame(1 / 60, 20)
			expect.equal(#session:sent("ReportHit", "server"), 0, "nothing there to hit")
		end)

		it("slows a pet rider who runs into an obstacle, reports it, and knocks it down", function()
			-- Decided 26 Nov 2026: "regardless whether on an egg or riding a pet".
			local session, parts = startClient()
			local modules = shared(session)
			local tuning = modules.Tuning
			local runway = modules.Runway
			local PetRig = session:require(session:service("ReplicatedStorage").Shared.PetRig)
			local mounts = roblox.Instance.new("Folder")
			mounts.Name = "Mounts"
			mounts.Parent = session:service("Workspace")
			local pet = PetRig.build("Fox")
			pet:SetAttribute("Rider", LOCAL_USER_ID)
			pet.Parent = mounts
			-- A rock too big for the Fox to trample (it tramples those around its size or smaller).
			local size = pet.PrimaryPart.Size
			local foxBulk = modules.Obstacles.petBulk(size.X, size.Y, size.Z)
			local rock
			for _, obstacle in modules.Obstacles.all() do
				if
					obstacle.zone == 1
					and obstacle.tier == "Crash"
					and obstacle.timing == nil
					and not modules.Obstacles.petTramples(obstacle, foxBulk)
				then
					rock = obstacle
					break
				end
			end
			session:fromServer("MountChanged", "p", 30)
			parts.humanoid.WalkSpeed = 30
			-- Riding a Common pet (5 stamina a second) down the Forest.
			session:fromServer("StaminaChanged", 80, session.clock, -5, 100)
			local function rideTo(z)
				local x = runway.worldX(rock.x, z)
				parts.root.Position = Vector3.new(x, runway.BASE_Y + 6, z)
				pet.PrimaryPart.CFrame = roblox.CFrame.new(x, runway.BASE_Y + 3, z)
			end

			rideTo(rock.z - rock.hz - 20)
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("ReportHit", "server"), 0, "not there yet")
			expect.equal(parts.humanoid.WalkSpeed, 30)

			-- Into it: reported at once, slowed at once, and it shakes and goes.
			rideTo(rock.z)
			session:heartbeat(1 / 60)
			local report = session:lastSent("ReportHit", "server")
			expect.truthy(report, "ReportHit")
			expect.equal(report.args[1], rock.id)
			expect.near(parts.humanoid.WalkSpeed, 30 * tuning.SLOW_FACTOR)
			session:renderFrame(1 / 60)
			local toast = hud(parts).Toast.Text
			expect.truthy(string.find(toast, "^Crashed into "), toast)
			expect.truthy(string.find(toast, "%-12 stamina$"), toast)
			local ObstacleController = session:require(
				session:service("StarterPlayer").StarterPlayerScripts.Client.Controllers.ObstacleController
			)
			expect.truthy(ObstacleController.Knocked()[rock.original], "knocked down")

			-- The server's word on the same hit changes nothing more, and there is nothing left to run into.
			session:fromServer("PetHit", rock.id, "Crash")
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("ReportHit", "server"), 1, "once")
			-- Its own speed back once the slow-down is over.
			session:heartbeat(0.5, 3)
			expect.equal(parts.humanoid.WalkSpeed, 30)
		end)

		it("lets a pet trample an obstacle around its size or smaller, without slowing it", function()
			-- Decided 27 Nov 2026: "pets can trample any obstacle that is around their size or smaller".
			local session, parts = startClient()
			local modules = shared(session)
			local runway = modules.Runway
			local PetRig = session:require(session:service("ReplicatedStorage").Shared.PetRig)
			local mounts = roblox.Instance.new("Folder")
			mounts.Name = "Mounts"
			mounts.Parent = session:service("Workspace")
			local pet = PetRig.build("Fox")
			pet:SetAttribute("Rider", LOCAL_USER_ID)
			pet.Parent = mounts
			session:fromServer("MountChanged", "p", 30)
			parts.humanoid.WalkSpeed = 30
			session:fromServer("StaminaChanged", 80, session.clock, -5, 100)
			-- A bush small enough for the Fox.
			local size = pet.PrimaryPart.Size
			local foxBulk = modules.Obstacles.petBulk(size.X, size.Y, size.Z)
			local bush
			for _, obstacle in modules.Obstacles.all() do
				if
					obstacle.zone == 1
					and obstacle.timing == nil
					and modules.Obstacles.petTramples(obstacle, foxBulk)
				then
					bush = obstacle
					break
				end
			end
			expect.truthy(bush, "something small enough in the Forest")
			local x = runway.worldX(bush.x, bush.z)
			parts.root.Position = Vector3.new(x, runway.BASE_Y + 6, bush.z)
			pet.PrimaryPart.CFrame = roblox.CFrame.new(x, runway.BASE_Y + 3, bush.z)
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("ReportHit", "server").args[1], bush.id, "reported")
			expect.equal(parts.humanoid.WalkSpeed, 30, "not slowed")
			session:renderFrame(1 / 60)
			local toast = hud(parts).Toast.Text
			expect.truthy(string.find(toast, "^Trampled "), toast)
			expect.falsy(string.find(toast, "stamina"), toast)
			local ObstacleController = session:require(
				session:service("StarterPlayer").StarterPlayerScripts.Client.Controllers.ObstacleController
			)
			expect.truthy(ObstacleController.Knocked()[bush.original], "knocked flat")
		end)

		it("pins other players to their eggs", function()
			local session = startClient()
			local _, _, otherRoot = session:addPlayer(55, "Other")
			local egg = eggData(session, 1, 1, "Common", 5, 6)
			egg.rider = 55
			session:fromServer("EggSpawned", egg)
			session:fromServer("EggLateral", 1, 6)
			session:renderFrame(1 / 60)
			local center = eggCenter(session, egg)
			expect.near(otherRoot.CFrame.Position.Z, center.Z, 1e-3)
			expect.near(across(session, otherRoot.CFrame.Position), 6, 1e-3)
		end)
	end)

	describe("Client: riders running on their eggs", function()
		-- Each joint's own C0, as the character was built.
		local restOf = {}

		-- Gives a character the joints of an R15 rig, or an R6 one (whose limbs' joints are turned, as in Roblox's
		-- own R6 rig), all at rest. Returns them by name.
		local function rigCharacter(session, humanoid, root, r6)
			local RiderPose = session:require(session:service("ReplicatedStorage").Shared.RiderPose)
			humanoid.RigType = if r6 then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15
			if not r6 then
				humanoid.HipHeight = 2
				root.Size = Vector3.new(2, 2, 1)
			end
			local turned = {
				["Left Shoulder"] = roblox.CFrame.new(-1, 0.5, 0) * roblox.CFrame.Angles(0, -math.pi / 2, 0),
				["Right Shoulder"] = roblox.CFrame.new(1, 0.5, 0) * roblox.CFrame.Angles(0, math.pi / 2, 0),
				["Left Hip"] = roblox.CFrame.new(-1, -1, 0) * roblox.CFrame.Angles(0, -math.pi / 2, 0),
				["Right Hip"] = roblox.CFrame.new(1, -1, 0) * roblox.CFrame.Angles(0, math.pi / 2, 0),
			}
			local motors = {}
			for _, name in if r6 then RiderPose.R6_JOINTS else RiderPose.JOINTS do
				local motor = roblox.Instance.new("Motor6D")
				motor.Name = name
				motor.C0 = turned[name] or roblox.CFrame.identity
				-- Roblox always has one; Lune has none until it is set.
				motor.Transform = roblox.CFrame.identity
				motor.Parent = humanoid.Parent
				motors[name] = motor
				restOf[motor] = motor.C0
			end
			return motors
		end

		-- Roblox's own animations setting every joint's Transform, as they do each frame: standing still, or (as the
		-- Animate script does while seated) sitting, thighs up and knees bent.
		local SITTING = roblox.CFrame.new(0, 0.3, 0) * roblox.CFrame.Angles(1.4, 0.2, 0)
		local function rest(motors)
			for _, motor in motors do
				motor.Transform = roblox.CFrame.identity
			end
		end
		local function sit(motors)
			for _, motor in motors do
				motor.Transform = SITTING
			end
		end

		-- How a joint actually turns and shifts its limb, from rest: Part1 = Part0 * C0 * Transform * C1:Inverse().
		local function effective(motor)
			return restOf[motor]:Inverse() * motor.C0 * motor.Transform
		end

		-- Where a limb hanging straight down from a joint points, in its parent part's space.
		local function limbDirection(motor)
			local rest = restOf[motor].Rotation
			local turn = rest * effective(motor).Rotation * rest:Inverse()
			return turn:VectorToWorldSpace(Vector3.new(0, -1, 0))
		end

		-- Every joint's C0 put back exactly as it was.
		local function released(motors): boolean
			for _, motor in motors do
				if motor.C0 ~= restOf[motor] then
					return false
				end
			end
			return true
		end

		it("makes a rider run on their egg, standing on it, and lets go after they hop off", function()
			local session, parts = startClient()
			local motors = rigCharacter(session, parts.humanoid, parts.root, false)
			-- Nothing in the way: a bump makes the rider stumble (and the Forest's obstacles move whenever its layout
			-- changes).
			noObstacles(session)
			local egg = eggData(session, 1, 1, "Common", 3)
			session:fromServer("EggSpawned", egg)
			startRide(session, egg)
			cameraAt(session, eggCenter(session, egg))
			session:renderFrame(1 / 60, 20)

			-- Standing on the egg: an R15 root part is its hip height and half its own height up.
			local center, spec = eggCenter(session, egg)
			expect.near(parts.root.CFrame.Position.Y, center.Y + spec.radius + 3, 1e-3)

			-- Leaning into the run, the legs taking turns to swing forward, whatever Roblox's own animation (sitting,
			-- here) sets: it is cancelled out, and never changed.
			local most, least = -math.huge, math.huge
			for _ = 1, 30 do
				sit(motors)
				local animated = motors.LeftHip.Transform
				session:renderFrame(1 / 60)
				expect.truthy(effective(motors.Root).LookVector.Y < -0.1, "leaning forward")
				local ahead = limbDirection(motors.LeftHip).Z - limbDirection(motors.RightHip).Z
				most, least = math.max(most, ahead), math.min(least, ahead)
				expect.equal(motors.LeftHip.Transform, animated, "Roblox's animation is left alone")
			end
			-- A leg swinging forward points its foot ahead (-Z).
			expect.truthy(most > 0.5 and least < -0.5, `legs take turns: {least} to {most}`)
			-- The same pose standing still: only Roblox's part differs, not where the limbs end up.
			local sitting = limbDirection(motors.LeftKnee)
			rest(motors)
			expect.truthy((limbDirection(motors.LeftKnee) - sitting).Magnitude > 0.1, "Roblox's pose changed")
			session:renderFrame(1 / 60)
			expect.truthy(effective(motors.Root).LookVector.Y < -0.1, "still leaning forward")

			-- Hops off: blended back to Roblox's own animations, then every joint put back as it was.
			task.wait(0.6)
			session:heartbeat(1 / 60)
			session:fire(session:service("UserInputService"), "JumpRequest")
			session:fromServer("RideEnded", "Dismount", { eggId = 1, zone = 1, rarity = "Common" })
			session:fromServer("EggLeft", 1, session.clock, 0, false)
			session:renderFrame(1 / 60, 30)
			expect.truthy(released(motors), "joints put back")
			sit(motors)
			session:renderFrame(1 / 60)
			expect.truthy(released(motors), "and left alone")
		end)

		it("tumbles a rider who is thrown off until they get their balance back", function()
			local session, parts = startClient()
			local motors = rigCharacter(session, parts.humanoid, parts.root, false)
			local egg = eggData(session, 1, 1, "Rare")
			session:fromServer("EggSpawned", egg)
			startRide(session, egg, 9)
			cameraAt(session, eggCenter(session, egg))
			session:renderFrame(1 / 60, 10)

			session:fromServer("RideEnded", "ThrownOff", { eggId = 1, zone = 1, rarity = "Rare" })
			session:fromServer("EggLeft", 1, session.clock, 1, true)
			-- Flailing: the arms windmill right round while stunned.
			local highest = -math.huge
			for _ = 1, 30 do
				rest(motors)
				session:renderFrame(1 / 60)
				highest = math.max(highest, limbDirection(motors.LeftShoulder).Y)
			end
			expect.truthy(highest > 0.3, `an arm swings up overhead: {highest}`)

			-- Once the stun is over, back to Roblox's own animations.
			local Tuning = shared(session).Tuning
			session:renderFrame(1 / 60, math.ceil(Tuning.STUN_TIME * 60) + 20)
			expect.truthy(released(motors), "joints put back")
		end)

		-- A character built with Roblox's avatar joint upgrade (the default for new experiences): AnimationConstraints
		-- between rig attachments instead of Motor6Ds. They are given a plain name here, so they can only be told apart
		-- by their attachments ("LeftKneeRigAttachment"...).
		local function rigUpgraded(session, humanoid, root)
			local RiderPose = session:require(session:service("ReplicatedStorage").Shared.RiderPose)
			humanoid.RigType = Enum.HumanoidRigType.R15
			humanoid.HipHeight = 2
			root.Size = Vector3.new(2, 2, 1)
			local joints = {}
			for _, name in RiderPose.JOINTS do
				local part = roblox.Instance.new("Part")
				part.Name = name .. "Part"
				part.Parent = humanoid.Parent
				local parentSide = roblox.Instance.new("Attachment")
				parentSide.Name = name .. "RigAttachment"
				parentSide.Parent = root
				local childSide = roblox.Instance.new("Attachment")
				childSide.Name = name .. "RigAttachment"
				childSide.Parent = part
				local constraint = roblox.Instance.new("AnimationConstraint")
				constraint.Name = "AnimationConstraint"
				constraint.Attachment0 = parentSide
				constraint.Attachment1 = childSide
				constraint.IsKinematic = true
				constraint.Parent = part
				joints[name] = constraint
			end
			return joints
		end

		it("runs a rider whose character has the avatar joint upgrade, after Roblox's animations", function()
			local session, parts = startClient()
			local joints = rigUpgraded(session, parts.humanoid, parts.root)
			-- Nothing in the way, as above.
			noObstacles(session)
			local egg = eggData(session, 1, 1, "Common", 3)
			session:fromServer("EggSpawned", egg)
			startRide(session, egg)
			cameraAt(session, eggCenter(session, egg))
			session:renderFrame(1 / 60, 20)

			-- Every frame Roblox's animations set each joint's Transform (sitting, here), then the pose replaces it.
			local most, least = -math.huge, math.huge
			for _ = 1, 30 do
				for _, joint in joints do
					joint.Transform = SITTING
				end
				session:renderFrame(1 / 60)
				expect.truthy(joints.Root.Transform.LookVector.Y < -0.1, "leaning forward")
				local left = joints.LeftHip.Transform:VectorToWorldSpace(Vector3.new(0, -1, 0))
				local right = joints.RightHip.Transform:VectorToWorldSpace(Vector3.new(0, -1, 0))
				most, least = math.max(most, right.Z - left.Z), math.min(least, right.Z - left.Z)
			end
			expect.truthy(most > 0.5 and least < -0.5, `legs take turns: {least} to {most}`)

			-- Hops off: blended back to Roblox's animations, which are then left alone.
			task.wait(0.6)
			session:heartbeat(1 / 60)
			session:fire(session:service("UserInputService"), "JumpRequest")
			session:fromServer("RideEnded", "Dismount", { eggId = 1, zone = 1, rarity = "Common" })
			session:fromServer("EggLeft", 1, session.clock, 0, false)
			session:renderFrame(1 / 60, 30)
			for _, joint in joints do
				joint.Transform = SITTING
			end
			local animated = joints.LeftHip.Transform
			session:renderFrame(1 / 60)
			expect.equal(joints.LeftHip.Transform, animated, "left to Roblox's animations")
		end)

		it("shows another rider tiring as their stamina is about to run out, on an R6 character", function()
			local session = startClient()
			local other, humanoid, root = session:addPlayer(999, "Other")
			local motors = rigCharacter(session, humanoid, root, true)
			local egg = eggData(session, 1, 1, "Rare")
			egg.rider = 999
			session:fromServer("EggSpawned", egg)
			cameraAt(session, eggCenter(session, egg))

			-- How far the left arm swings out to the side, at most, over a second.
			local function armOut(): number
				local widest = -math.huge
				for _ = 1, 60 do
					rest(motors)
					session:renderFrame(1 / 60)
					widest = math.max(widest, -limbDirection(motors["Left Shoulder"]).X)
					-- The legs swing forwards and back, not out to the side, however the R6 joints are turned.
					expect.truthy(math.abs(limbDirection(motors["Left Hip"]).X) < 0.35, "leg swings fore and aft")
				end
				return widest
			end

			-- Past the squash of landing on the egg (arms thrown out), running along.
			armOut()
			local calm = armOut()
			expect.truthy(calm < 0.6, `arms in while running: {calm}`)
			local StaminaMath = session:require(session:service("ReplicatedStorage").Shared.StaminaMath)
			other:SetAttribute(StaminaMath.RUNS_OUT_AT, session.clock + 0.5)
			armOut()
			local tired = armOut()
			expect.truthy(tired > 0.8, `arms flung out for balance: {tired}`)
		end)
	end)

	describe("Client: eggs on the ground, cracking, and going over the edge", function()
		local function emitterOf(part)
			return part:FindFirstChildOfClass("ParticleEmitter")
		end

		it("puts a new egg on the ground at the start of its zone and rolls it without bouncing", function()
			local session, parts = startClient()
			local modules = shared(session)
			-- Every zone with eggs (a zone waiting for its creatures has none to draw).
			local zones = {}
			local Zones = session:require(session:service("ReplicatedStorage").Shared.Config.Zones)
			for zoneId, entry in Zones.List do
				if #entry.eggs > 0 then
					table.insert(zones, zoneId)
				end
			end
			-- One zone at a time, with the camera at its start (only eggs within sight are drawn).
			for _, zone in zones do
				local rarity = firstRarity(session, zone)
				local spec = modules.EggSpec.get(zone, rarity)
				local back = modules.Runway.zoneStartZ(zone) + modules.Tuning.EGG_SPAWN_GAP
				cameraAt(session, Vector3.new(modules.Runway.centerX(back), modules.Runway.BASE_Y, back))
				session:renderFrame(1 / 60)
				session:fromServer("EggSpawned", eggData(session, zone, zone, rarity, 0, 0))
				local root = parts.eggFolder["Egg" .. zone].Root
				local position = root.CFrame.Position
				-- On the ground, its back just past the zone's start line, from the very first frame.
				expect.near(position.Z - spec.radius, back, 1e-3, rarity .. " start")
				-- (The Forest's eggs start on the ramp at the start of the runway and roll down it: decided 4 Dec 2026.)
				local rollHeight = modules.EggRig.rollHeight(spec.radius)
				expect.near(position.Y, modules.Runway.surfaceY(position.Z) + rollHeight, 1e-3, rarity .. " height")
				-- A second of frames: it stays on the ground and only ever moves down the runway.
				local firstZ, lastZ = position.Z, position.Z
				for _ = 1, 60 do
					session:renderFrame(1 / 60)
					position = root.CFrame.Position
					expect.near(position.Y, modules.Runway.surfaceY(position.Z) + rollHeight, 1e-3, "on the ground")
					expect.truthy(position.Z >= lastZ, "never rolls backwards")
					lastZ = position.Z
				end
				expect.truthy(lastZ - firstZ > spec.rollSpeed * 0.75, "rolls forward")
			end
		end)

		it("rides just high enough that the blocky shell neither floats nor digs into the ground", function()
			local session = startClient()
			local Shared = session:service("ReplicatedStorage").Shared
			local EggModels = session:require(Shared.EggModels)
			local EggRig = session:require(Shared.EggRig)
			-- The shell's flat sides are RADIUS voxels from its long axis; its corners reach further.
			expect.truthy(EggModels.CORNER_REACH > EggModels.RADIUS, "corners reach past the flat sides")
			for _, radius in { 3, 6.9 } do
				local height = EggRig.rollHeight(radius)
				local corner = radius * EggModels.CORNER_REACH / EggModels.RADIUS
				-- Lying on a flat side it hangs a little above the ground; on a corner it sinks in as little.
				expect.truthy(height > radius and height < corner, "between the two")
				expect.near(height - radius, corner - height, 1e-6, "evenly")
				expect.truthy(height - radius < radius * 0.1, "by a small fraction of its size")
			end
		end)

		it("redraws eggs near the camera every frame, and far-off ones every few frames", function()
			local session, parts = startClient()
			local modules = shared(session)
			-- The camera is over the hub, where the fog is light. One egg just down the runway, one about 650 studs
			-- off, one about 1,000 studs off (near the edge of what is drawn), and one at the far end, not drawn.
			cameraAt(session, Vector3.new(0, 13, 0))
			session:renderFrame(1 / 60)
			local forest = modules.EggSpec.get(1, "Common")
			local desert = modules.EggSpec.get(2, "Common")
			local farAge = (1000 - desert.startZ) / desert.rollSpeed
			session:fromServer("EggSpawned", eggData(session, 1, 1, "Common", 1, 0))
			session:fromServer(
				"EggSpawned",
				eggData(session, 2, 1, "Common", (640 - forest.startZ) / forest.rollSpeed, 0)
			)
			session:fromServer("EggSpawned", eggData(session, 3, 2, "Common", farAge, 0))
			session:fromServer("EggSpawned", eggData(session, 4, 7, firstRarity(session, 7), 1, 0))
			expect.falsy(parts.eggFolder:FindFirstChild("Egg4"), "the far end is out of sight: not drawn")
			local roots = {
				near = parts.eggFolder.Egg1.Root,
				mid = parts.eggFolder.Egg2.Root,
				far = parts.eggFolder.Egg3.Root,
			}
			local moved = { near = 0, mid = 0, far = 0 }
			local last = {}
			local frames = 120
			for _ = 1, frames do
				session:renderFrame(1 / 60)
				for name, root in roots do
					local z = root.CFrame.Position.Z
					if last[name] and z ~= last[name] then
						moved[name] += 1
					end
					last[name] = z
				end
			end
			expect.equal(moved.near, frames - 1, "the near egg moves every frame")
			expect.truthy(
				moved.mid >= frames / 4 and moved.mid < frames * 0.75,
				`the middle egg moved {moved.mid} times`
			)
			expect.truthy(moved.far >= frames / 15 and moved.far < moved.mid, `the far egg moved {moved.far} times`)

			-- However rarely it is redrawn, each egg ends up where it should be, to within one redraw.
			local farSpec = desert
			local behind = farSpec.startZ + farSpec.rollSpeed * (farAge + frames / 60) - roots.far.CFrame.Position.Z
			expect.truthy(behind >= 0 and behind < farSpec.rollSpeed * 0.25, `the far egg is {behind} studs behind`)

			-- An egg somebody is riding is redrawn every frame wherever it is, because its rider is held on it.
			session:fromServer("EggMounted", 3, 999, session.clock)
			local before = roots.far.CFrame.Position.Z
			session:renderFrame(1 / 60)
			local after = roots.far.CFrame.Position.Z
			session:renderFrame(1 / 60)
			expect.truthy(after > before and roots.far.CFrame.Position.Z > after, "a ridden egg moves every frame")
		end)

		it("keeps an egg on the ground, and its dust going, when its rider gets off", function()
			local session, parts = startClient()
			local modules = shared(session)
			local egg = eggData(session, 1, 1, "Rare", 3)
			egg.rider = 999
			cameraAt(session, eggCenter(session, egg))
			session:fromServer("EggSpawned", egg)
			session:renderFrame(1 / 60)
			local emitter = emitterOf(parts.eggFolder.Egg1.Dust)
			expect.equal(emitter.Enabled, true)

			session:fromServer("EggLeft", 1, session.clock, 0, false)
			local root = parts.eggFolder.Egg1.Root
			local spec = modules.EggSpec.get(1, "Rare")
			for _ = 1, 60 do
				session:renderFrame(1 / 60)
				local height = modules.Runway.BASE_Y + modules.EggRig.rollHeight(spec.radius)
				expect.near(root.CFrame.Position.Y, height, 1e-3, "no hop")
				expect.equal(emitter.Enabled, true)
			end
		end)

		it("bounces an egg slightly before it cracks, and nobody can land on it meanwhile", function()
			local session, parts = startClient()
			local modules = shared(session)
			local egg = eggData(session, 1, 1, "Rare", 3)
			egg.rider = 999
			cameraAt(session, eggCenter(session, egg))
			session:fromServer("EggSpawned", egg)
			session:renderFrame(1 / 60)
			local root = parts.eggFolder.Egg1.Root
			local emitter = emitterOf(parts.eggFolder.Egg1.Dust)

			session:fromServer("EggLeft", 1, session.clock, 0, true)
			egg.rider = nil
			session:renderFrame(modules.Tuning.CRACK_BOUNCE_TIME / 2)
			local spec = modules.EggSpec.get(1, "Rare")
			local lift = root.CFrame.Position.Y - (modules.Runway.BASE_Y + modules.EggRig.rollHeight(spec.radius))
			expect.near(lift, modules.Tuning.CRACK_BOUNCE_HEIGHT, 1e-2)
			expect.truthy(lift < 4, "only a slight bounce")
			expect.equal(emitter.Enabled, false, "no dust while it cracks")

			jumpOnto(session, parts, egg)
			session:heartbeat(1 / 60)
			expect.equal(#session:sent("RequestMount"), 0)

			session:fromServer("EggRemoved", 1, "Cracked")
			expect.truthy(parts.eggFolder:FindFirstChild("Splat"), "splat")
		end)
	end)

	describe("Client: the stamina ring", function()
		it("shows the player's stamina as a green ring beside them out on the runway, and not at the hub", function()
			local session, parts = startClient()
			local runway = shared(session).Runway
			parts.root.Position = Vector3.new(0, runway.HUB_Y + 3, -100)
			session:renderFrame(1 / 60)
			local billboard = parts.playerGui:FindFirstChild("StaminaRing")
			expect.truthy(billboard, "built")
			expect.equal(billboard.Enabled, false, "hidden at the hub")

			-- Out on the runway (decided 4 Dec 2026), filled clockwise from the top: 60% of it.
			parts.root.Position = Vector3.new(0, 40, 30)
			session:fromServer("StaminaChanged", 60, session.clock, 0, 100)
			session:renderFrame(1 / 60)
			expect.equal(billboard.Enabled, true, "shown on the runway")
			expect.equal(billboard.Adornee, parts.root, "beside the player")
			local wheel = billboard.Wheel
			expect.equal(wheel.Disk.Amount.Text, "60")
			local right = wheel.RightHalf.Ring.UIStroke
			local left = wheel.LeftHalf.Ring.UIStroke
			expect.near(right.UIGradient.Rotation, 180, 1e-3, "the right half full")
			expect.near(left.UIGradient.Rotation, 0.1 * 360 + 180, 1e-3, "a fifth of the left half")
			expect.truthy(right.Color.G > right.Color.R and right.Color.G > right.Color.B, "green")

			-- Nearly out: red.
			session:fromServer("StaminaChanged", 3, session.clock, 0, 100)
			session:renderFrame(1 / 60)
			expect.truthy(left.Color.R > left.Color.G, "red when nearly out")
			expect.equal(wheel.Disk.Amount.Text, "3")

			-- Back at the hub it goes.
			parts.root.Position = Vector3.new(0, runway.HUB_Y + 3, -100)
			session:renderFrame(1 / 60)
			expect.equal(billboard.Enabled, false, "hidden again")
		end)
	end)

	describe("Client: leaping", function()
		local function leapForce(parts)
			return parts.root:FindFirstChild("LeapForce")
		end

		it("launches a player into a floaty leap as soon as they step past the start zone", function()
			local session, parts = startClient()
			local modules = shared(session)
			local tuning = modules.Tuning
			parts.root.Position = Vector3.new(0, 13, -5)
			session:heartbeat(1 / 60)
			expect.falsy(leapForce(parts), "still on the hub")

			parts.root.Position = Vector3.new(0, 13, 1)
			session:heartbeat(1 / 60)
			expect.equal(parts.root.AssemblyLinearVelocity.Y, tuning.LEAP_UP_SPEED)
			-- With no pet, a little faster than the Forest's slowest egg (decided 5 Dec 2026).
			expect.near(parts.root.AssemblyLinearVelocity.Z, modules.Leap.speed(1, nil), 1e-3, "forward")
			local force = leapForce(parts)
			expect.truthy(force and force.Enabled, "lighter gravity")
			expect.near(force.Force.Y, 10 * session:service("Workspace").Gravity * (1 - tuning.LEAP_GRAVITY), 1e-3)
			expect.equal(parts.humanoid:GetState(), Enum.HumanoidStateType.Freefall)

			session:renderFrame(1 / 60)
			local leap = hud(parts).Leap
			expect.equal(leap.Visible, true)
			expect.truthy(leap.Text:match("^Land on an egg!  %d%.%d$"), leap.Text)
		end)

		it("kills a leaping player who touches the runway", function()
			local session, parts = startClient()
			local runway = shared(session).Runway
			parts.root.Position = Vector3.new(0, 40, 30)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 100)
			parts.root.Position = Vector3.new(0, runway.surfaceY(30) + 3, 30)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 0)
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Toast.Text, "Missed the egg!")
		end)

		it("kills a leaping player who has not landed on an egg in time", function()
			local session, parts = startClient()
			local tuning = shared(session).Tuning
			parts.root.Position = Vector3.new(0, 60, 30)
			session:heartbeat(1 / 60)
			task.wait(tuning.LEAP_TIME - 0.5)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 100)
			task.wait(0.6)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 0)
		end)

		it("waits for the answer to a landing before counting a touch of the runway", function()
			local session, parts = startClient()
			local runway = shared(session).Runway
			local egg = eggData(session, 1, 1, "Common")
			session:fromServer("EggSpawned", egg)
			jumpOnto(session, parts, egg)
			session:heartbeat(1 / 60)
			expect.truthy(session:lastSent("RequestMount", "server"), "asked to land")

			-- Slipped past the egg onto the runway while the server answers.
			local center = eggCenter(session, egg)
			parts.root.Position = Vector3.new(center.X, runway.surfaceY(center.Z) + 3, center.Z)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 100)
			startRide(session, egg)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 100)
			expect.equal(parts.root.Anchored, true)
			expect.equal(leapForce(parts).Enabled, false)
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Leap.Visible, false)
		end)

		it("leaps off an egg with time to land on another", function()
			local session, parts = startClient()
			local tuning = shared(session).Tuning
			local egg = eggData(session, 1, 1, "Common")
			session:fromServer("EggSpawned", egg)
			startRide(session, egg)
			task.wait(0.4)
			session:heartbeat(1 / 60)
			session:fire(session:service("UserInputService"), "JumpRequest")
			expect.equal(parts.root.AssemblyLinearVelocity.Y, tuning.LEAP_UP_SPEED)
			expect.truthy(leapForce(parts).Enabled, "floaty")
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Leap.Visible, true)
		end)

		it("bounces off a bank instead of dying, and tells the server", function()
			local session, parts = startClient()
			noObstacles(session)
			noGaps(session)
			local modules = shared(session)
			local egg = eggData(session, 1, 1, "Common", 3, 20)
			session:fromServer("EggSpawned", egg)
			startRide(session, egg)
			-- Hard to the left (+lateral) until the egg reaches the side (the Forest is 140 studs wide).
			session.moveVector = Vector3.new(-1, 0, 0)
			for _ = 1, 240 do
				session:renderFrame(1 / 30)
				if session:lastSent("ReportEdge", "server") then
					break
				end
			end
			expect.truthy(session:lastSent("ReportEdge", "server"), "ReportEdge")
			expect.equal(#session:sent("ReportEdge", "server"), 1, "once per knock")
			session:renderFrame(1 / 60)
			expect.truthy(string.find(hud(parts).Toast.Text, "^Bounced off the wall!"), hud(parts).Toast.Text)
			local spec = modules.EggSpec.get(1, "Common")
			local drawn = parts.eggFolder.Egg1.Root.CFrame.Position
			local back = across(session, drawn)
			local limit = modules.Runway.maxLateral(spec.halfLength, drawn.Z)
			expect.truthy(back < limit - 1, `back from the side: {back}`)
			expect.equal(parts.root.Anchored, true, "still riding")
			expect.equal(parts.humanoid.Health, 100)

			-- When the server spots it first, the egg goes where the server bounced it.
			session.moveVector = Vector3.zero
			task.wait(1.4)
			session:fromServer("EdgeHit", -40, 0, 0)
			session:renderFrame(1 / 60)
			expect.near(across(session, parts.eggFolder.Egg1.Root.CFrame.Position), -40, 1e-3)
		end)

		it("carries a pet rider onto the runway without a leap, and leaps them off it when they jump", function()
			local session, parts = startClient()
			local modules = shared(session)
			local tuning = modules.Tuning
			session:fromServer("MountChanged", "p", 30)
			-- Past the start zone, the pet's feet on the runway, for longer than any leap lasts.
			parts.root.Position = Vector3.new(0, modules.Runway.surfaceY(30) + 3, 30)
			session:heartbeat(1 / 60)
			task.wait(tuning.LEAP_TIME + 0.3)
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("RidePet", "server"), nil, "still on the pet")
			expect.falsy(leapForce(parts) and leapForce(parts).Enabled, "no leap")
			expect.equal(parts.humanoid.Health, 100, "touching the runway is fine on a pet")

			-- Jump: off the pet, leaping for an egg at the leap's speed, not the pet's (decided 5 Dec 2026: a little
			-- faster than the zone's eggs it keeps up with; this player has no pets on their list).
			parts.root.AssemblyLinearVelocity = Vector3.new(0, 0, 80)
			session:fire(session:service("UserInputService"), "JumpRequest")
			expect.equal(session:lastSent("RidePet", "server").args[1], "", "off the pet")
			expect.equal(parts.root.AssemblyLinearVelocity.Y, tuning.LEAP_UP_SPEED)
			expect.near(parts.root.AssemblyLinearVelocity.Z, modules.Leap.speed(1, nil), 1e-3, "at the leap's speed")
			expect.truthy(leapForce(parts) and leapForce(parts).Enabled, "leaping")
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Leap.Visible, true)
		end)

		it("keeps a pet running forward down the runway while its rider steers it, but not at the hub", function()
			local session, parts = startClient()
			local runway = shared(session).Runway
			session:fromServer("MountChanged", "p", 30)
			local moves = session.humanoidMoves
			-- At the hub the pet is ridden freely, like walking.
			parts.root.Position = Vector3.new(0, runway.HUB_Y + 3, -100)
			session:renderFrame(1 / 60)
			expect.equal(moves[parts.humanoid], nil, "free at the hub")
			-- On the runway it runs on the way it faces, with nobody steering (decided 4 Dec 2026).
			-- (Down the ramp at its start.)
			parts.root.Position = Vector3.new(0, runway.surfaceY(30) + 3, 30)
			parts.root.AssemblyLinearVelocity = Vector3.new(0, 0, 30)
			session:renderFrame(1 / 60)
			local move = moves[parts.humanoid]
			expect.truthy(move, "running on")
			expect.falsy(move.relativeToCamera)
			expect.near(move.direction.Z, 1, 1e-6, "down the runway")
			-- Steering right (the camera looks down the runway, so screen right is -X), it turns that way a little at
			-- a time (Tuning.PET_TURN_RATE).
			session.moveVector = Vector3.new(1, 0, 0)
			session:renderFrame(1 / 60)
			local turning = moves[parts.humanoid].direction
			expect.truthy(turning.X < 0 and turning.Z > 0.9, `starting to turn: {turning}`)
			session:renderFrame(1 / 60, 60)
			expect.near(moves[parts.humanoid].direction.X, -1, 1e-3, "turned to the right")
			-- Let go: it keeps running that way.
			session.moveVector = Vector3.zero
			session:renderFrame(1 / 60)
			expect.near(moves[parts.humanoid].direction.X, -1, 1e-3, "still running")
		end)

		it(
			"leaps a little faster than the zone's eggs the player's pet keeps up with, steering across the runway",
			function()
				local session, parts = startClient()
				local modules = shared(session)
				local tuning = modules.Tuning
				local folder = session:service("ReplicatedStorage").Shared
				local PetWorth = session:require(folder.PetWorth)
				local UiState = session:require(session:service("StarterPlayer").StarterPlayerScripts.Client.Ui.UiState)
				local pet = { uid = "fast", zone = 7, rarity = "Secret", variant = "Normal", kind = "Fast", kg = 50000 }
				UiState.pets:set({ pet })
				UiState.mountChoice:set("fast")
				-- It outruns every Forest egg, so a Forest leap goes a little faster than the fastest of them (decided 5 Dec
				-- 2026), nowhere near the pet's own speed.
				local speed = modules.Leap.speed(1, PetWorth.mountSpeed(pet))
				expect.equal(speed, modules.EggSpec.get(1, "Mythic").rollSpeed + tuning.LEAP_CATCH_UP)
				expect.truthy(PetWorth.mountSpeed(pet) > speed * 2, `the pet runs at {PetWorth.mountSpeed(pet)}`)

				-- Past the START ZONE, off the hub's edge onto the runway on foot.
				parts.root.Position = Vector3.new(0, modules.Runway.HUB_Y + 3, 1)
				session:heartbeat(1 / 60)
				local velocity = parts.root.AssemblyLinearVelocity
				expect.equal(velocity.Y, tuning.LEAP_UP_SPEED)
				expect.near(velocity.Z, speed, 1e-3, "down the runway, at the leap's speed")

				-- Steering right in the air moves them across the runway (the camera looks down it, so screen right is -X),
				-- as fast down it as before.
				session.moveVector = Vector3.new(1, 0, 0)
				session:renderFrame(1 / 60, 30)
				velocity = parts.root.AssemblyLinearVelocity
				expect.truthy(velocity.X < -tuning.LEAP_STRAFE_SPEED * 0.9, `moving right: {velocity}`)
				expect.near(velocity.Z, speed, 1, "as fast down the runway")
				expect.equal(
					session.humanoidMoves[parts.humanoid].direction,
					Vector3.zero,
					"Roblox's own walking is off"
				)

				-- Steering back slows them, so the eggs behind catch up; letting go carries them straight on.
				session.moveVector = Vector3.new(0, 0, 1)
				session:renderFrame(1 / 60, 60)
				velocity = parts.root.AssemblyLinearVelocity
				expect.near(velocity.Z, speed * (1 - tuning.LEAP_BRAKE), 1, "slowed")
				expect.near(velocity.X, 0, 1, "no longer moving across")
				session.moveVector = Vector3.zero
				session:renderFrame(1 / 60, 60)
				expect.near(parts.root.AssemblyLinearVelocity.Z, speed, 1, "straight on")
			end
		)

		it("leaps a rider whose pet goes away on the runway, but not one at the hub", function()
			local session, parts = startClient()
			local tuning = shared(session).Tuning
			session:fromServer("MountChanged", "p", 30)
			parts.root.Position = Vector3.new(0, 20, 30)
			session:heartbeat(1 / 60)
			expect.falsy(leapForce(parts) and leapForce(parts).Enabled, "riding")
			-- Bucked off, or got off with the button: the pet is gone, so they leap for an egg.
			session:fromServer("MountChanged", "", 0)
			session:heartbeat(1 / 60)
			expect.equal(parts.root.AssemblyLinearVelocity.Y, tuning.LEAP_UP_SPEED)
			expect.truthy(leapForce(parts) and leapForce(parts).Enabled, "leaping")
		end)

		it("gets a pet rider off their pet when they jump at the hub, with no leap", function()
			local session, parts = startClient()
			session:fromServer("MountChanged", "p", 30)
			parts.root.Position = Vector3.new(0, 13, -60)
			session:heartbeat(1 / 60)
			session:fire(session:service("UserInputService"), "JumpRequest")
			expect.equal(session:lastSent("RidePet", "server").args[1], "", "off the pet")
			expect.falsy(leapForce(parts) and leapForce(parts).Enabled, "no leap: just a hop off")
			-- Once off, a jump is just a jump.
			session:clearSent()
			session:fire(session:service("UserInputService"), "JumpRequest")
			expect.equal(session:lastSent("RidePet", "server"), nil)
		end)

		it("tosses the player off when their pet bucks them", function()
			local session, parts = startClient()
			session:fromServer("PetBucked", "Bear")
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Toast.Text, "Your Bear bucked you off! Out of stamina.")
			expect.equal(parts.humanoid.PlatformStand, true, "staggering")
			expect.truthy(parts.root.AssemblyLinearVelocity.Y > 0, "thrown up")
			task.wait(shared(session).Tuning.BUCKED_STAGGER_TIME + 0.2)
			expect.equal(parts.humanoid.PlatformStand, false, "back on their feet")
		end)
	end)

	describe("Client: the endless last zone", function()
		it("carries a leaping player back one loop at the end", function()
			local session, parts = startClient()
			local runway = shared(session).Runway
			-- (The stand-in keeps Position and CFrame apart; Roblox keeps them in step.)
			parts.root.Position = Vector3.new(4, 30, runway.LOOP_END + 1)
			parts.root.CFrame = roblox.CFrame.new(parts.root.Position)
			session:heartbeat(1 / 60)
			local position = parts.root.CFrame.Position
			expect.near(position.Z, runway.LOOP_START + 1, 1e-3)
			expect.near(position.Y, 30, 1e-3)
			expect.near(position.X, 4, 1e-3)
			expect.equal(parts.humanoid.Health, 100)
		end)

		it("carries a pet rider back one loop at the end, still on their pet", function()
			local session, parts = startClient()
			local runway = shared(session).Runway
			session:fromServer("MountChanged", "p", 30)
			parts.root.Position = Vector3.new(4, 30, runway.LOOP_END + 1)
			parts.root.CFrame = roblox.CFrame.new(parts.root.Position)
			session:heartbeat(1 / 60)
			expect.near(parts.root.CFrame.Position.Z, runway.LOOP_START + 1, 1e-3)
			expect.equal(parts.humanoid.Health, 100)
			expect.equal(session:lastSent("RidePet", "server"), nil, "still on the pet")
		end)

		it("carries a rider and everything around them back one loop together, so nothing seems to move", function()
			local session, parts = startClient()
			local modules = shared(session)
			local runway = modules.Runway
			-- The rider's Eternal egg (70 studs/s) is 10 studs from the end of the loop, in a lane clear of obstacles
			-- for the next second and more (and so, the last zone repeating, one loop back too).
			local mineSpec = modules.EggSpec.get(7, "Eternal")
			local lane
			for x = -50, 50, 2 do
				local path = modules.Obstacles.planPath(
					x,
					runway.LOOP_END - 15,
					runway.LOOP_END + mineSpec.rollSpeed * 1.2,
					mineSpec.halfLength,
					mineSpec.radius
				)
				if #path.moves == 0 then
					lane = x
					break
				end
			end
			expect.truthy(lane, "a clear lane")
			local mine =
				eggData(session, 1, 7, "Eternal", (runway.LOOP_END - 10 - mineSpec.startZ) / mineSpec.rollSpeed, lane)
			mine.rider = LOCAL_USER_ID
			-- Someone else's slower Epic egg has already been carried back, to just past the start of the loop.
			local otherSpec = modules.EggSpec.get(7, "Epic")
			local other =
				eggData(session, 2, 7, "Epic", (runway.LOOP_END + 20 - otherSpec.startZ) / otherSpec.rollSpeed, 10)
			other.rider = 999
			session:fromServer("EggSpawned", mine)
			session:fromServer("EggSpawned", other)
			startRide(session, mine)
			local camera = session:service("Workspace").CurrentCamera
			-- One frame to sit the rider on their egg; the camera follows them all along, as it would in the game.
			cameraAt(session, eggCenter(session, mine))
			session:renderFrame(1 / 60)

			local otherRoot = parts.eggFolder.Egg2.Root
			local otherDust = parts.eggFolder.Egg2.Dust:FindFirstChildOfClass("ParticleEmitter")
			local echo = parts.eggFolder.Egg2.Echo:FindFirstChildOfClass("ParticleEmitter")
			local closing = (mineSpec.rollSpeed - otherSpec.rollSpeed) / 60
			local wrapped, lastGap = false, nil
			for _ = 1, 60 do
				camera.CFrame = roblox.CFrame.new(parts.root.CFrame.Position + Vector3.new(0, 10, -20))
				session:renderFrame(1 / 60)
				local rider = parts.root.CFrame.Position
				local otherZ = otherRoot.CFrame.Position.Z
				-- The other egg is always drawn just ahead of the rider, closing in steadily.
				local gap = otherZ - rider.Z
				expect.truthy(gap > 0 and gap < 35, "gap " .. gap)
				if lastGap then
					expect.near(gap, lastGap - closing, 0.05)
				end
				lastGap = gap
				expect.near(
					otherRoot.CFrame.Position.Y,
					runway.BASE_Y + modules.EggRig.rollHeight(otherSpec.radius),
					1e-3,
					"on the ground"
				)
				if rider.Z < runway.LOOP_START + 100 then
					wrapped = true
				elseif rider.Z > runway.LOOP_END - 60 then
					-- About to be carried back: the other egg's trail is also being laid one loop back.
					expect.equal(echo.Enabled, true)
				end
			end
			expect.truthy(wrapped, "the rider was carried back")
			expect.equal(session.emitted[otherDust], nil, "the other egg did not pop in")
			expect.equal(parts.humanoid.Health, 100)
		end)
	end)

	describe("Client: rare egg messages", function()
		-- The lines of the rare-egg alert, top to bottom.
		local function alertLines(parts)
			local lines = {}
			for _, child in hud(parts).Announcements:GetChildren() do
				if child:IsA("TextLabel") then
					table.insert(lines, child)
				end
			end
			table.sort(lines, function(a, b)
				return a.LayoutOrder < b.LayoutOrder
			end)
			return lines
		end
		local function alertTexts(parts)
			local texts = {}
			for _, line in alertLines(parts) do
				table.insert(texts, line.Text)
			end
			return texts
		end
		local function expectLines(parts, expected)
			expect.equal(table.concat(alertTexts(parts), " / "), table.concat(expected, " / "))
		end

		it("says what spawned and where, in shiny white lines across the top", function()
			local session, parts = startClient()
			local folder = session:service("ReplicatedStorage").Shared
			local Rarities = session:require(folder.Config.Rarities)
			local Zones = session:require(folder.Config.Zones)
			local alert = hud(parts).Announcements
			expect.equal(alert.Visible, false)
			-- Waits until `seconds` after the first egg spawned (the lines time themselves by the real clock).
			local start = os.clock()
			local function waitUntil(seconds)
				task.wait(math.max(0, start + seconds - os.clock()))
				session:renderFrame(1 / 60)
			end

			session:fromServer("EggSpawned", eggData(session, 1, 5, "Secret", 0), true)
			session:renderFrame(1 / 60)
			expect.equal(alert.Visible, true)
			expectLines(parts, { `Secret spawned in {Zones.List[5].name}!` })
			-- At the top of the screen, just under the Plot button (since 4 Dec 2026), with no box behind it.
			expect.equal(alert.Position.Y.Scale, 0)
			expect.truthy(alert.Position.Y.Offset < 70, "at the top")
			expect.equal(alert.BackgroundTransparency, 1)
			-- White letters with a dark outline, and a glint sweeping across them.
			local line = alertLines(parts)[1]
			expect.equal(line.TextColor3, roblox.Color3.new(1, 1, 1))
			expect.equal(line.BackgroundTransparency, 1)
			local stroke = line:FindFirstChildOfClass("UIStroke")
			expect.truthy(stroke and stroke.Color.R < 0.2, "dark outline")
			local gradient = line:FindFirstChildOfClass("UIGradient")
			expect.truthy(gradient, "the shine")
			local glintAt = gradient.Offset.X
			waitUntil(0.2)
			expect.truthy(gradient.Offset.X > glintAt, "the glint moves across")
			expect.equal(line.TextTransparency, 0)

			-- And a sparkle everyone hears.
			waitUntil(1.2)
			local sparkle = session:require(folder.Config.Sounds).SECRET_ALERT
			expect.equal(session.soundsPlayed[sparkle.id], #sparkle.notes, "the sparkle's notes")

			-- Another rare egg goes on a line beneath; the first stays where it is.
			session:fromServer("EggSpawned", eggData(session, 2, 6, "Eternal", 0), true)
			session:renderFrame(1 / 60)
			expectLines(parts, {
				`Secret spawned in {Zones.List[5].name}!`,
				`Eternal spawned in {Zones.List[6].name}!`,
			})
			expect.truthy(Rarities.Info.Secret.announce and Rarities.Info.Eternal.announce)

			-- Other messages use the toast, below the lines, and leave them alone.
			session:fromServer("Announce", "Something else", nil)
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Toast.Text, "Something else")
			expect.equal(#alertLines(parts), 2)

			-- Each line fades over its last moments, and goes after five seconds.
			waitUntil(4.75)
			local first = alertLines(parts)[1]
			expect.truthy(first.TextTransparency > 0 and first.TextTransparency < 1, "fading")
			waitUntil(5.3)
			expectLines(parts, { `Eternal spawned in {Zones.List[6].name}!` })
			expect.equal(alert.Visible, true)
			waitUntil(6.7)
			expect.equal(#alertLines(parts), 0)
			expect.equal(alert.Visible, false)
		end)

		it("stacks a few lines, oldest dropping off, and pushes the toast down past them", function()
			local session, parts = startClient()
			local folder = session:service("ReplicatedStorage").Shared
			local Zones = session:require(folder.Config.Zones)
			local toastTop = hud(parts).Toast.Position.Y.Offset
			-- Several at once (as at sunrise): one sparkle, a line each. (Snow, Ocean and Volcano have Secret eggs.)
			for id, zoneId in { 3, 5, 6 } do
				session:fromServer("EggSpawned", eggData(session, id, zoneId, "Secret", 0), true)
			end
			session:renderFrame(1 / 60)
			expectLines(parts, {
				`Secret spawned in {Zones.List[3].name}!`,
				`Secret spawned in {Zones.List[5].name}!`,
				`Secret spawned in {Zones.List[6].name}!`,
			})
			task.wait(1.2)
			local sparkle = session:require(folder.Config.Sounds).SECRET_ALERT
			expect.equal(session.soundsPlayed[sparkle.id], #sparkle.notes, "one sparkle")
			-- The toast moves down out of the way of the lines.
			local toast = hud(parts).Toast.Position.Y.Offset
			local lines = alertLines(parts)
			local last = lines[#lines]
			expect.truthy(toast > toastTop, "moved down")
			expect.truthy(
				toast >= hud(parts).Announcements.Position.Y.Offset + #lines * last.Size.Y.Offset,
				"below the lines"
			)

			for id = 4, 6 do
				session:fromServer("EggSpawned", eggData(session, id, 6, "Eternal", 0), true)
			end
			session:renderFrame(1 / 60)
			local texts = alertTexts(parts)
			expect.equal(#texts, 4, "four at most")
			expect.equal(texts[1], `Secret spawned in {Zones.List[6].name}!`, "the oldest dropped off")
			expect.equal(texts[4], `Eternal spawned in {Zones.List[6].name}!`)
		end)

		it("says nothing for eggs below Secret, or for a lineup egg's later laps", function()
			local session, parts = startClient()
			session:fromServer("EggSpawned", eggData(session, 1, 1, "Legendary", 0), true)
			session:fromServer("EggSpawned", eggData(session, 2, 2, "Mythic", 0), true)
			-- The server only asks for the message on a lineup egg's first lap of the day.
			session:fromServer("EggSpawned", eggData(session, 3, 3, "Secret", 0), false)
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Announcements.Visible, false)
			expect.equal(#alertLines(parts), 0)
		end)

		it("does not announce rare eggs that were already rolling when the player joined", function()
			local probe = Studio.open(place, { isServer = false })
			local session, parts = startClient({
				{ id = 9, zone = 3, rarity = "Secret", kind = "Yeti", spawnTime = probe.clock - 4, lateral = 0 },
			})
			-- Loaded (not drawn: it is far down the runway, out of sight of the hub).
			local EggController =
				session:require(session:service("StarterPlayer").StarterPlayerScripts.Client.Controllers.EggController)
			expect.truthy(EggController.GetEgg(9), "loaded from the snapshot")
			expect.equal(hud(parts).Announcements.Visible, false)
		end)
	end)

	describe("Client: eggs and pets", function()
		local function state(extra)
			local base = {
				eggs = {
					{ uid = "a", zone = 1, rarity = "Common", kind = "Leafy", claimedAt = 0 },
					{ uid = "b", zone = 1, rarity = "Rare", kind = "Toadstool", claimedAt = 0 },
				},
				hatching = {},
				pets = {},
				penLevel = 1,
				eggCapacity = 2,
				petCapacity = 10,
				dollars = 0,
				income = 0,
				mount = "",
			}
			for key, value in extra or {} do
				base[key] = value
			end
			return base
		end

		local function pet(uid, kind, rarity, variant, inPen)
			return {
				uid = uid,
				kind = kind,
				egg = kind,
				zone = 1,
				rarity = rarity,
				variant = variant or "Normal",
				inPen = inPen or false,
				hatchedAt = 0,
			}
		end

		-- Builds plot 1 on this device as the server would, owned by the local player.
		local function ownPlot(session)
			local PlotModels = session:require(session:service("ServerScriptService").Server.Map.PlotModels)
			local map = roblox.Instance.new("Folder")
			map.Name = "Map"
			local plots = roblox.Instance.new("Folder")
			plots.Name = "Plots"
			plots.Parent = map
			map.Parent = session:service("Workspace")
			local plot = PlotModels.buildPlot(plots, 1)
			plot:SetAttribute("Owner", LOCAL_USER_ID)
			return plot, PlotModels
		end

		it(
			"keeps eggs not yet put down in the Roblox inventory only, and puts one down where the player clicks",
			function()
				local session, parts = startClient()
				ownPlot(session)
				local Plots = session:require(session:service("ReplicatedStorage").Shared.Plots)
				-- The egg tools the server puts in the player's Roblox inventory (see the server's EggToolService).
				local backpack = parts.player:FindFirstChildOfClass("Backpack")
				local tools = {}
				for _, kind in { "Leafy", "Toadstool" } do
					local tool = roblox.Instance.new("Tool")
					tool.Name = kind .. " Egg"
					tool:SetAttribute("EggKind", kind)
					tool.Parent = backpack
					tools[kind] = tool
				end
				-- One tab for eggs (decided 29 Nov 2026): it opens the eggs in the pen. The eggs held are in the Roblox
				-- inventory and in the Inventory, behind the Bag tile (decided 5 Dec 2026).
				local tabs = hud(parts).SideTabs
				expect.falsy(tabs:FindFirstChild("GrowingTab"))
				expect.equal(hud(parts).Inventory.Visible, false, "the Inventory shut")
				expect.truthy(tabs.BagTab.Face:FindFirstChild("BackpackPicture"), "a backpack")
				expect.equal(tabs.EggsTab.Badge.Visible, false, "no eggs ready to open")
				-- The tabs on the right are square wooden tiles, each with a big cartoon picture and no name on it
				-- (Ui/IconButton, decided 30 Nov 2026): an egg in a nest, a paw print.
				expect.truthy(tabs.EggsTab.Face:FindFirstChild("NestPicture"), "an egg in a nest")
				expect.truthy(tabs.PetsTab.Face:FindFirstChild("PawPicture"), "a paw print")
				expect.falsy(tabs.EggsTab:FindFirstChild("Label"), "no name on it")
				for _, part in { "Edge", "Fill", "Pattern", "Rim" } do
					expect.truthy(tabs.PetsTab:FindFirstChild(part), "the tile's " .. part)
				end
				expect.truthy(#tabs.PetsTab.Pattern:GetChildren() > 0, "braces across the wood")
				expect.equal(tabs.PetsTab.Pattern.ClipsDescendants, true, "kept inside the tile")
				-- The tabs on the left are wide bars, each its own colour, with its picture and its name: a shopping
				-- bag, a book, a gear.
				local left = hud(parts).Tabs
				local colors = {}
				for name, pictureName in { Shop = "BagPicture", Index = "BookPicture", Settings = "GearPicture" } do
					expect.equal(left[name].Label.Text, name)
					expect.truthy(left[name]:FindFirstChild("Shadow"), "a dark copy under the lettering")
					expect.truthy(left[name].Face:FindFirstChild(pictureName), name .. "'s picture")
					expect.truthy(#left[name].Pattern:GetChildren() > 0, "diamonds across the bar")
					colors[tostring(left[name].Fill.UIGradient.Color.Keypoints[1].Value)] = true
				end
				local count = 0
				for _ in colors do
					count += 1
				end
				expect.equal(count, 3, "each bar its own colour")
				-- The pictures sway gently.
				local before = tabs.EggsTab.Face.Rotation
				task.wait(0.2)
				session:renderFrame(1 / 60)
				expect.truthy(tabs.EggsTab.Face.Rotation ~= before, "swaying")

				-- The Eggs tab opens the eggs in the pen, whose last row puts an egg from the Roblox inventory in the
				-- player's hand and gets out of the way.
				session:fire(tabs.EggsTab, "Activated")
				local growing = hud(parts).Growing
				expect.equal(growing.Visible, true)
				expect.equal(growing.List.Room.Free.Text, "No eggs growing: room for 2")
				expect.equal(growing.List.Room.Plant.Visible, true)
				session:fire(growing.List.Room.Plant, "Activated")
				expect.equal(tools.Leafy.Parent, parts.player.Character)
				expect.equal(growing.Visible, false)
				-- Holding the other kind instead, straight from the inventory.
				tools.Leafy.Parent = backpack
				parts.player.Character:FindFirstChildOfClass("Humanoid"):EquipTool(tools.Toadstool)
				expect.equal(tools.Toadstool.Parent, parts.player.Character)

				-- Pointing outside their pen (another plot): a red ring, and a click does nothing but say so.
				local function pointAt(x, z)
					session.pointerRay = roblox.Ray.new(Vector3.new(x, 100, z), Vector3.new(0, -1, 0))
					session:renderFrame(1 / 60)
				end
				local otherX, otherZ = Plots.point(2, 25, 0)
				pointAt(otherX, otherZ)
				local placement = session:service("Workspace").EggPlacement
				expect.truthy(placement:FindFirstChild("Ghost"), "the egg it would put down")
				expect.equal(placement.Ring.Color, roblox.Color3.fromRGB(240, 80, 80))
				session:fire(tools.Toadstool, "Activated")
				expect.equal(#session:sent("PlaceEgg"), 0)
				expect.truthy(string.find(hud(parts).Toast.Text, "inside your pen"), hud(parts).Toast.Text)

				-- Pointing into their pen: a green ring, and a click asks the server to put it down right there.
				local x, z = Plots.point(1, 25, 0)
				pointAt(x, z)
				expect.equal(placement.Ring.Color, roblox.Color3.fromRGB(90, 230, 110))
				expect.near(placement.Ring.CFrame.Position.X, x, 1e-3)
				task.wait(0.35)
				session:fire(tools.Toadstool, "Activated")
				local sent = session:lastSent("PlaceEgg", "server")
				expect.equal(sent.args[1], "b")
				expect.near(sent.args[2], x, 1e-3)
				expect.near(sent.args[3], z, 1e-3)

				-- Full: the device says so without asking.
				session:fromServer(
					"InventoryChanged",
					state({
						hatching = {
							{
								uid = "x",
								zone = 1,
								rarity = "Common",
								kind = "Leafy",
								placedAt = 0,
								bonus = 0,
								inward = 9,
								along = 0,
							},
							{
								uid = "y",
								zone = 1,
								rarity = "Common",
								kind = "Leafy",
								placedAt = 0,
								bonus = 0,
								inward = 20,
								along = 0,
							},
						},
					})
				)
				task.wait(0.35)
				session:fire(tools.Toadstool, "Activated")
				expect.equal(#session:sent("PlaceEgg"), 1)
				expect.truthy(string.find(hud(parts).Toast.Text, "only hatch 2 eggs"), hud(parts).Toast.Text)

				-- Putting the egg away hides the ghost.
				tools.Toadstool.Parent = backpack
				session:renderFrame(1 / 60)
				expect.falsy(placement:FindFirstChild("Ghost"))
			end
		)

		it("shows eggs, pets and items in the Inventory, an egg stack's card for eggs exactly the same", function()
			local session, parts = startClient()
			local EggStacks = session:require(session:service("ReplicatedStorage").Shared.EggStacks)
			local function heldEgg(uid, kg, variant)
				return {
					uid = uid,
					zone = 1,
					rarity = "Rare",
					kind = "Toadstool",
					kg = kg,
					variant = variant,
					claimedAt = 0,
				}
			end
			local eggs = {
				heldEgg("a", 1200),
				heldEgg("b", 1200),
				heldEgg("c", 5_000_000),
				heldEgg("d", 1200, "Molten"),
			}
			local fox = pet("q", "Fox", "Uncommon")
			fox.kg = 50000
			local bear = pet("p", "Bear", "Epic", "Gold", true)
			bear.kg = 50000
			session:fromServer("InventoryChanged", state({ eggs = eggs, pets = { fox, bear }, mount = "q" }))
			local UiState = session:require(session:service("StarterPlayer").StarterPlayerScripts.Client.Ui.UiState)
			UiState.setTrails({ "Leaf" }, "Leaf")
			UiState.revives:set(2)

			-- The Bag tile opens it; the Eggs tab first: one card a stack, the picked one shown big on the left.
			session:fire(hud(parts).SideTabs.BagTab, "Activated")
			session:renderFrame(1 / 60)
			local inventory = hud(parts).Inventory
			expect.equal(inventory.Visible, true)
			local body = inventory.Body
			expect.equal(body.Tabs.EggsTab.Label.Text, "Eggs (4)")
			expect.equal(body.Tabs.PetsTab.Label.Text, "Pets (2/100)")
			expect.equal(body.Tabs.ItemsTab.Label.Text, "Items (2)")
			local scroll = body.Scroll
			local pairKey = "egg:" .. EggStacks.key(eggs[1])
			local cards = {}
			for _, child in scroll:GetChildren() do
				if child:IsA("TextButton") then
					cards[child.Name] = child
				end
			end
			expect.truthy(cards[pairKey], "the pair's card")
			expect.truthy(cards["egg:" .. EggStacks.key(eggs[3])], "the giant's own card")
			expect.truthy(cards["egg:" .. EggStacks.key(eggs[4])], "the Molten one's own card")
			local count = 0
			for _ in cards do
				count += 1
			end
			expect.equal(count, 3, "three stacks")
			expect.truthy(string.find(cards[pairKey].Line.Text, "x2", 1, true), cards[pairKey].Line.Text)
			expect.truthy(cards[pairKey]:FindFirstChild("Picture"), "its 3D picture")
			-- The heaviest and rarest first: the giant egg.
			local giantKey = "egg:" .. EggStacks.key(eggs[3])
			expect.truthy(cards[giantKey].LayoutOrder < cards[pairKey].LayoutOrder, "the giant first")
			expect.equal(body.Side.ItemName.Text, "Mushroom Egg")
			expect.equal(body.Side.Action.Label.Text, "HOLD")

			-- Picking the pair and holding it puts that stack's tool in the player's hand and shuts the Inventory.
			local backpack = parts.player:FindFirstChildOfClass("Backpack")
			local tool = roblox.Instance.new("Tool")
			tool.Name = "Mushroom Egg (1.2K kg) x2"
			tool:SetAttribute("EggKind", "Toadstool")
			tool:SetAttribute("EggStack", EggStacks.key(eggs[1]))
			tool.Parent = backpack
			session:fire(cards[pairKey], "Activated")
			session:renderFrame(1 / 60)
			expect.equal(cards[pairKey].Tick.Visible, true, "picked")
			expect.truthy(string.find(body.Side.About.Text, "1.2K kg", 1, true), body.Side.About.Text)
			session:fire(body.Side.Action, "Activated")
			expect.equal(tool.Parent, parts.player.Character)
			expect.equal(inventory.Visible, false)

			-- Pets: in the pen first, with Take Out and Ride.
			session:fire(hud(parts).SideTabs.BagTab, "Activated")
			session:fire(body.Tabs.PetsTab, "Activated")
			session:renderFrame(1 / 60)
			local bearCard, foxCard = scroll:FindFirstChild("pet:p"), scroll:FindFirstChild("pet:q")
			expect.truthy(bearCard and foxCard, "a card a pet")
			expect.truthy(bearCard.LayoutOrder < foxCard.LayoutOrder, "in the pen first")
			expect.truthy(bearCard:FindFirstChild("InPen"), "marked IN PEN")
			expect.truthy(foxCard:FindFirstChild("Riding"), "the ride marked")
			expect.equal(body.Side.Action.Label.Text, "TAKE OUT")
			session:fire(body.Side.Action, "Activated")
			local sent = session:lastSent("SetInPen", "server")
			expect.equal(sent.args[1], "p")
			expect.equal(sent.args[2], false)
			session:fire(foxCard, "Activated")
			expect.equal(body.Side.Action.Label.Text, "PUT IN PEN")
			session:fire(body.Side.Ride, "Activated")
			expect.equal(session:lastSent("RidePet", "server").args[1], "q")
			expect.equal(inventory.Visible, false)

			-- Items: the trail on, and the revives.
			session:fire(hud(parts).SideTabs.BagTab, "Activated")
			session:fire(body.Tabs.ItemsTab, "Activated")
			session:renderFrame(1 / 60)
			local trailCard = scroll:FindFirstChild("trail:Leaf")
			expect.truthy(trailCard, "the trail")
			expect.truthy(trailCard:FindFirstChild("Equipped"), "marked EQUIPPED")
			expect.truthy(scroll:FindFirstChild("revive"), "the revives")
			expect.equal(scroll.revive.Line.Text, "x2")

			-- Nothing yet: says where things come from.
			session:fromServer("InventoryChanged", state({ eggs = {}, pets = {} }))
			session:fire(body.Tabs.EggsTab, "Activated")
			session:renderFrame(1 / 60)
			expect.equal(body.Empty.Visible, true)
			expect.truthy(string.find(body.Empty.Text, "runway", 1, true), body.Empty.Text)
		end)

		it(
			"hatches an egg where it lies: it rocks, cracks and bursts, and the pet springs out and joins the pen",
			function()
				local session, parts = startClient()
				local workspace = session:service("Workspace")
				local plot, PlotModels = ownPlot(session)
				local function placed(uid)
					return PlotModels.buildEgg(plot.Eggs, 1, {
						uid = uid,
						kind = "Leafy",
						zone = 1,
						rarity = "Legendary",
						placedAt = session.clock - 1000,
						bonus = 0,
						inward = 20,
						along = if uid == "h" then 0 else 12,
					})
				end
				local egg = placed("h")
				local bed = egg.Bed.CFrame.Position
				workspace.CurrentCamera.CFrame = roblox.CFrame.lookAt(bed + roblox.Vector3.new(0, 12, 30), bed)
				session:renderFrame(1 / 60)

				-- The server marks it hatched, with its pet, and puts the pet in the pen at once.
				local entry = "Owl:Rainbow:50000"
				egg:SetAttribute("HatchedPet", entry)
				egg:SetAttribute("HatchedRarity", "Legendary")
				egg:SetAttribute("HatchedAt", session.clock)
				plot:SetAttribute("Pets", entry)
				-- The egg is marked hatched before the message comes, as from the server.
				session:renderFrame(1 / 60)
				session:fromServer("PetHatched", pet("p", "Owl", "Legendary", "Rainbow"))
				local copy = workspace.HatchPops:FindFirstChild("HatchingEgg")
				expect.truthy(copy, "a copy of the egg to hatch, no cutscene")
				expect.falsy(parts.playerGui:FindFirstChild("HatchShow"), "no cutscene")
				expect.equal(egg.Egg.Block1.Transparency, 1, "the real egg hidden")
				expect.falsy(copy:FindFirstChild("Board"), "without its countdown")
				expect.equal(#workspace.PenPets:GetChildren(), 0, "the pet held back from the pen")
				expect.falsy(string.find(hud(parts).Toast.Text, "Owl", 1, true), "the message waits for the pet")

				-- It rocks on its bed, then cracks twice.
				local rest = copy.Egg.Block1.CFrame
				for _ = 1, 6 do
					session:renderFrame(1 / 30)
				end
				expect.truthy((copy.Egg.Block1.CFrame.Position - rest.Position).Magnitude > 0.01, "rocking")
				for _ = 1, 40 do
					session:renderFrame(1 / 30)
				end
				local cracks = 0
				for _, part in copy:GetChildren() do
					if part.Name == "Crack" then
						cracks += 1
					end
				end
				expect.equal(cracks, 10, "two cracks")

				-- It bursts and the pet springs out, landing where the egg was with its name over it.
				for _ = 1, 54 do
					session:renderFrame(1 / 30)
				end
				expect.falsy(copy:FindFirstChild("Egg"), "burst")
				local pets = workspace.PenPets:GetChildren()
				expect.equal(#pets, 1, "the pet")
				local owl = pets[1]
				local label = owl:FindFirstChild("HatchLabel")
				expect.truthy(label, "its name over it")
				expect.truthy(string.find(label.PetName.Text, "Owl", 1, true), label.PetName.Text)
				expect.truthy(string.find(label.Info.Text, "LEGENDARY", 1, true), label.Info.Text)
				expect.truthy(string.find(hud(parts).Toast.Text, "Owl", 1, true), "the message once it lands")
				local landed = owl.PrimaryPart.CFrame.Position
				expect.near(
					(landed * roblox.Vector3.new(1, 0, 1) - bed * roblox.Vector3.new(1, 0, 1)).Magnitude,
					0,
					0.5
				)

				-- Then it joins the pen's pets from there: the same model, not a second one.
				for _ = 1, 90 do
					session:renderFrame(1 / 30)
				end
				pets = workspace.PenPets:GetChildren()
				expect.equal(#pets, 1, "one pet in the pen")
				expect.equal(pets[1], owl)
				expect.falsy(owl:FindFirstChild("HatchLabel"), "its name gone")
				task.wait(0.6)
				session:renderFrame(1 / 30)
				expect.falsy(workspace.HatchPops:FindFirstChild("HatchingEgg"), "the nest gone")

				-- Switched off in Settings: the egg just bursts.
				local UiState = session:require(session:service("StarterPlayer").StarterPlayerScripts.Client.Ui.UiState)
				UiState.settings.HatchAnimation:set(false)
				local other = placed("j")
				session:renderFrame(1 / 60)
				local function puffs()
					local total = 0
					for _, thing in workspace.HatchPops:GetDescendants() do
						total += session.emitted[thing] or 0
					end
					return total
				end
				local before = puffs()
				other:SetAttribute("HatchedAt", session.clock)
				session:renderFrame(1 / 60)
				expect.falsy(workspace.HatchPops:FindFirstChild("HatchingEgg"), "no hatching copy")
				expect.truthy(puffs() > before, "a puff of shell and sparkles")
			end
		)

		it("lists the eggs growing in the pen in the Growing Eggs panel, with Open, Skip and Grow All", function()
			local session, parts = startClient()
			local Shop = session:require(session:service("ReplicatedStorage").Shared.Config.Shop)
			local robux = utf8.char(0xE002)
			local function egg(uid, kind, rarity, secondsIn)
				return {
					uid = uid,
					zone = 1,
					rarity = rarity,
					kind = kind,
					kg = 50000,
					placedAt = session.clock - secondsIn,
					bonus = 0,
					inward = 20,
					along = 0,
				}
			end
			session:fromServer(
				"InventoryChanged",
				state({
					-- A Forest Uncommon egg 10 seconds into its 30 (20 to go), and a Rare one long since grown.
					hatching = { egg("n", "Acorn", "Uncommon", 10), egg("r", "Toadstool", "Rare", 1000) },
					eggCapacity = 3,
				})
			)
			session:renderFrame(1 / 60)
			local tabs = hud(parts).SideTabs
			expect.truthy(tabs.EggsTab.Face:FindFirstChild("NestPicture"), "an egg in a nest")
			expect.equal(tabs.EggsTab.Badge.Count.Text, "1", "one egg ready to open")

			session:fire(tabs.EggsTab, "Activated")
			session:renderFrame(1 / 60)
			local growing = hud(parts).Growing
			expect.equal(growing.Visible, true)
			expect.equal(hud(parts).Pets.Visible, false)
			expect.equal(growing.Header.Title.Text, "Growing Eggs")
			local list = growing.List
			-- Ready eggs first.
			expect.truthy(list.Egg_r.LayoutOrder < list.Egg_n.LayoutOrder, "ready first")
			expect.truthy(list.Egg_n.Picture.Icon:FindFirstChildOfClass("Model"), "the egg in 3D")
			expect.truthy(list.Egg_n.Picture:FindFirstChild("Rays"), "on a burst of rays")

			-- Growing: the bar with its time left, and Skip with its price.
			expect.equal(list.Egg_n.Bar.Visible, true)
			expect.equal(list.Egg_n.Bar.Time.Text, "20s")
			expect.near(list.Egg_n.Bar.Fill.Size.X.Scale, 1 / 3, 0.01)
			expect.equal(list.Egg_n.Open.Visible, false)
			expect.equal(list.Egg_n.Skip.Label.Text, `Skip\n<font size="14">{robux}{Shop.skipGrowthPrice(20)}</font>`)
			session:fire(list.Egg_n.Skip, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "Skip:n")

			-- Ready: Open.
			expect.equal(list.Egg_r.Open.Visible, true)
			expect.equal(list.Egg_r.Bar.Visible, false)
			expect.equal(list.Egg_r.Skip.Visible, false)
			session:fire(list.Egg_r.Open, "Activated")
			expect.equal(session:lastSent("OpenEgg", "server").args[1], "r")

			-- Grow All: just the words, as on the reference (Roblox's purchase box shows the price for all the time left).
			local growAll = growing.Header.GrowAll
			expect.equal(growAll.Visible, true)
			expect.equal(growAll.Label.Text, "Grow All")
			session:fire(growAll, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "GrowAll")

			-- Room for one more egg, and eggs held (in the Roblox inventory): a button to put one down.
			expect.equal(list.Room.Visible, true)
			expect.equal(list.Room.Free.Text, "Room for 1 more egg")
			expect.equal(list.Room.Plant.Visible, true)

			-- Once every egg is ready, Grow All goes and the bar turns into Open.
			session.clock += 25
			-- The countdowns' clock refreshes a few times a (real) second.
			task.wait(0.3)
			session:renderFrame(1 / 60)
			expect.equal(growAll.Visible, false)
			expect.equal(list.Egg_n.Open.Visible, true)
			expect.equal(tabs.EggsTab.Badge.Count.Text, "2")

			-- An egg opened is gone from the list; the other row is the same one as before.
			local row = list.Egg_r
			session:fromServer(
				"InventoryChanged",
				state({ hatching = { egg("r", "Toadstool", "Rare", 1000) }, eggCapacity = 3 })
			)
			expect.falsy(list:FindFirstChild("Egg_n"))
			expect.equal(list.Egg_r, row, "kept")

			-- With no eggs left to put down, the last row says to claim some instead.
			session:fromServer(
				"InventoryChanged",
				state({ eggs = {}, hatching = { egg("r", "Toadstool", "Rare", 1000) }, eggCapacity = 3 })
			)
			expect.equal(list.Room.Plant.Visible, false)
			expect.equal(list.Room.Free.Text, "Room for 2 more: claim eggs on the runway!")
		end)

		it("lists every pet in the Pets panel with its picture, tags, income and Equip button", function()
			local session, parts = startClient()
			local Shared = session:service("ReplicatedStorage").Shared
			local PetWorth = session:require(Shared.PetWorth)
			local NumberFormat = session:require(Shared.NumberFormat)
			local bear = pet("p", "Bear", "Epic", "Gold", true)
			bear.kg = 2_000_000
			local fox = pet("q", "Fox", "Uncommon")
			session:fromServer("InventoryChanged", state({ pets = { fox, bear } }))
			session:fromServer("PetHatched", pet("r", "Owl", "Rare", "Rainbow"))
			expect.equal(hud(parts).Toast.Text, "Your Rainbow Owl hatched! (Rainbow Rare)")
			expect.equal(hud(parts).SideTabs.PetsTab.Badge.Count.Text, "1")

			session:fire(hud(parts).SideTabs.PetsTab, "Activated")
			expect.equal(hud(parts).SideTabs.PetsTab.Badge.Visible, false, "seen")
			session:renderFrame(1 / 60)
			local pets = hud(parts).Pets
			expect.equal(pets.Visible, true)
			expect.equal(hud(parts).Growing.Visible, false)
			expect.equal(pets.Title.Text, "1/10 Active")
			expect.equal(pets.Stored.Text, "1 stored")

			local row = pets.List.Pet_p
			expect.truthy(row.LayoutOrder < pets.List.Pet_q.LayoutOrder, "pets in the pen first")
			expect.truthy(row.Icon:FindFirstChildOfClass("Model"), "the pet in 3D")
			expect.truthy(row.Icon:FindFirstChildOfClass("Camera"), "aimed at it")
			-- As in the reference, the pet faces you, turned a little to the left (pets face -Z).
			local look = row.Icon:FindFirstChildOfClass("Camera").CFrame.LookVector
			expect.truthy(look.Z > 0.8 and look.X > 0, "seen from in front, a little to the pet's left")
			expect.equal(row.Title.Text, "Bear")
			-- Its rarity, mutation and size.
			expect.equal(row.Tags.Tag1.Text, "EPIC")
			expect.equal(row.Tags.Tag2.Text, "GOLD")
			expect.equal(row.Tags.Tag3.Text, "HUGE")
			expect.equal(row.Income.Text, `${NumberFormat.abbreviate(PetWorth.income(bear))}/s`)
			expect.equal(row.Equip.Label.Text, "Unequip")
			-- A Normal pet of a Normal size has only its rarity.
			expect.equal(pets.List.Pet_q.Tags.Tag1.Text, "UNCOMMON")
			expect.falsy(pets.List.Pet_q.Tags:FindFirstChild("Tag2"))
			expect.equal(pets.List.Pet_q.Equip.Label.Text, "Equip")
			-- The buttons are drawn as in the reference: Unequip rose red and Equip green, with a soft dark halo behind
			-- the lettering.
			local unequipLine = row.Equip.Face.BackgroundColor3
			expect.truthy(unequipLine ~= pets.List.Pet_q.Equip.Face.BackgroundColor3, "red and green")
			expect.truthy(row.Equip:FindFirstChild("Shadow"), "a halo behind the lettering")
			-- The line under a row: a strip in the mutation's colours over one in the rarity's.
			expect.truthy(row.Line:FindFirstChild("Top") and row.Line:FindFirstChild("Bottom"), "two strips")

			-- Equip and Unequip put a pet in the pen or take it out; Equip Best fills it with the best.
			session:fire(pets.List.Pet_q.Equip, "Activated")
			local sent = session:lastSent("SetInPen", "server")
			expect.equal(sent.args[1], "q")
			expect.equal(sent.args[2], true)
			session:fire(row.Equip, "Activated")
			expect.equal(session:lastSent("SetInPen", "server").args[2], false)
			session:fire(pets.EquipBest, "Activated")
			expect.equal(#session:sent("EquipBest", "server"), 1)

			-- When the server says the pet went in, its row says so; the row itself is kept.
			fox.inPen = true
			session:fromServer("InventoryChanged", state({ pets = { fox, bear } }))
			expect.equal(pets.List.Pet_q, pets.List.Pet_q)
			expect.equal(pets.List.Pet_q.Equip.Label.Text, "Unequip")
			expect.equal(pets.List.Pet_q.Equip.Face.BackgroundColor3, unequipLine, "turned red")
			expect.equal(pets.Title.Text, "2/10 Active")
			expect.equal(pets.List.Pet_p, row, "kept")
		end)

		it("rides a pet when its row is tapped, and outlines the pet ridden", function()
			local session, parts = startClient()
			session:fromServer(
				"InventoryChanged",
				state({ pets = { pet("p", "Bear", "Epic", "Normal", true), pet("q", "Fox", "Uncommon") } })
			)
			session:fire(hud(parts).SideTabs.PetsTab, "Activated")
			local list = hud(parts).Pets.List
			-- Rows look exactly like the reference: no Ride or Sell buttons, and they never grow.
			expect.falsy(list.Pet_p:FindFirstChild("Ride"))
			expect.falsy(list.Pet_p:FindFirstChild("Sell"))
			expect.equal(list.Pet_p.UIStroke.Color, roblox.Color3.new(0, 0, 0), "a dark outline")

			-- Tapping a row rides that pet, and a Ride button appears under the tabs.
			local tabs = hud(parts).SideTabs
			expect.equal(tabs.RideTab.Visible, false)
			session:fire(list.Pet_p, "Activated")
			expect.equal(session:lastSent("RidePet", "server").args[1], "p")
			expect.equal(list.Pet_p.Size.Y.Offset, 80, "the row stays the same")
			session:fromServer(
				"InventoryChanged",
				state({ pets = { pet("p", "Bear", "Epic", "Normal", true), pet("q", "Fox", "Uncommon") }, mount = "p" })
			)
			session:fromServer("MountChanged", "p", 30)
			expect.equal(tabs.RideTab.Visible, true)
			expect.equal(list.Pet_p.UIStroke.Color, roblox.Color3.new(1, 1, 1), "the pet ridden is outlined white")
			-- Getting off is done with the jump button: tapping the pet ridden, or the Ride button, does nothing.
			expect.equal(tabs.RideTab.Label.Text, "JUMP TO\nGET OFF")
			session:clearSent()
			session:fire(tabs.RideTab, "Activated")
			session:fire(list.Pet_p, "Activated")
			expect.equal(session:lastSent("RidePet", "server"), nil, "still riding")
			-- Off it, a tap (or the Ride button) gets back on; tapping another pet rides that one instead.
			session:fromServer("MountChanged", "", 0)
			expect.equal(tabs.RideTab.Label.Text, "RIDE")
			session:fire(list.Pet_p, "Activated")
			expect.equal(session:lastSent("RidePet", "server").args[1], "p")
			session:fire(list.Pet_q, "Activated")
			expect.equal(session:lastSent("RidePet", "server").args[1], "q")

			-- The server's messages show as toasts.
			session:fromServer("Notice", "Sold Fox for $240", { 120, 230, 120 })
			expect.equal(hud(parts).Toast.Text, "Sold Fox for $240")
		end)

		it("counts down over eggs in the pens, offers Open on the player's ready ones, and bursts them open", function()
			local session, parts = startClient()
			local Shop = session:require(session:service("ReplicatedStorage").Shared.Config.Shop)
			local Theme = session:require(session:service("StarterPlayer").StarterPlayerScripts.Client.Ui.Theme)
			local plot, PlotModels = ownPlot(session)
			local egg = PlotModels.buildEgg(plot.Eggs, 1, {
				uid = "e",
				kind = "Leafy",
				-- A typical Forest Common egg grows in 10 seconds: halfway.
				zone = 1,
				rarity = "Common",
				placedAt = session.clock - 5,
				bonus = 0,
				inward = 20,
				along = 0,
			})
			egg:SetAttribute("EggName", "Leafy Egg")

			session:renderFrame(1 / 60)
			local board = egg.Board.Countdown
			expect.equal(board.Title.Text, "Leafy Egg (50K kg)", "with its weight")
			expect.equal(board.Bar.Time.Text, "5s")
			expect.near(board.Bar.Fill.Size.X.Scale, 0.5, 0.01)

			-- While it grows, it can be skipped at the egg (decided 5 Dec 2026): a prompt and a green SKIP button under
			-- its board, each with the price for the time left, asking the shop for Skip Growth on it.
			local price = Shop.skipGrowthPrice(5)
			expect.equal(egg.Bed.Skip.Enabled, true)
			expect.equal(egg.Bed.Skip.ActionText, `Skip Growth  {Theme.ROBUX}{price}`)
			local skipButton = parts.playerGui:FindFirstChild("SkipButton_e")
			expect.truthy(skipButton, "a SKIP button")
			expect.equal(skipButton.Adornee, egg.Board)
			expect.equal(skipButton.Skip.Label.Text, `⏩ SKIP  {Theme.ROBUX}{price}`)
			session:fire(skipButton.Skip, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "Skip:e")
			session:fire(egg.Bed.Skip, "Triggered")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "Skip:e")
			-- Not on someone else's egg.
			plot:SetAttribute("Owner", 99)
			task.wait(0.25)
			session:renderFrame(1 / 60)
			expect.equal(egg.Bed.Skip.Enabled, false)
			expect.falsy(parts.playerGui:FindFirstChild("SkipButton_e"), "only the owner's")
			plot:SetAttribute("Owner", LOCAL_USER_ID)

			-- The Open prompt shows only once the egg is ready, and only on the player's own eggs.
			expect.equal(egg.Bed.Open.Enabled, false)
			session.clock += 20
			task.wait(0.25)
			session:renderFrame(1 / 60)
			expect.equal(board.Bar.Time.Text, "Ready to open!")
			expect.equal(egg.Bed.Open.Enabled, true)
			expect.equal(egg.Bed.Skip.Enabled, false, "nothing to skip")
			expect.falsy(parts.playerGui:FindFirstChild("SkipButton_e"), "nor its button")
			plot:SetAttribute("Owner", 99)
			task.wait(0.25)
			session:renderFrame(1 / 60)
			expect.equal(board.Bar.Time.Text, "Ready!")
			expect.equal(egg.Bed.Open.Enabled, false)
			plot:SetAttribute("Owner", LOCAL_USER_ID)

			egg:SetAttribute("HatchedAt", session.clock)
			task.wait(0.25)
			session:renderFrame(1 / 60)
			-- Hatched: it hatches where it lies (HatchAnimationController), or just bursts if far from the camera.
			local hatching = session:service("Workspace").HatchPops
			local total = 0
			for _, thing in hatching:GetDescendants() do
				total += session.emitted[thing] or 0
			end
			expect.truthy(hatching:FindFirstChild("HatchingEgg") or total > 0, "hatching or bursting")
		end)

		it("walks each pen's pets round it, in their variants, and shows the upgrade button to its owner", function()
			local session = startClient()
			local plot, PlotModels = ownPlot(session)
			local Plots = session:require(session:service("ReplicatedStorage").Shared.Plots)
			local workspace = session:service("Workspace")
			local other = PlotModels.buildPlot(plot.Parent, 2)
			other:SetAttribute("Owner", 99)
			plot:SetAttribute("Pets", "Squirrel:Gold,Bear:Normal")
			local camera = roblox.Instance.new("Camera")
			local x, z = Plots.center(1)
			camera.CFrame = roblox.CFrame.new(x, 40, z + 60)
			camera.Parent = workspace
			workspace.CurrentCamera = camera

			session:renderFrame(1 / 60)
			local pets = workspace.PenPets:GetChildren()
			expect.equal(#pets, 2)
			local gold
			for _, model in pets do
				if model.Name == "Squirrel" then
					gold = model
				end
			end
			expect.equal(gold:GetAttribute("Variant"), "Gold")
			local function inside(model)
				local position = model.PrimaryPart.CFrame.Position
				local inward, along = Plots.toLocal(1, position.X, position.Z)
				return Plots.inPen(1, inward, along, 0)
			end
			local before = {}
			for _, model in pets do
				expect.truthy(inside(model), model.Name .. " in the pen")
				before[model] = model.PrimaryPart.CFrame.Position
				-- All of it: every part arrives with the root (which is the size of the whole pet), not left behind
				-- where pet models are built.
				local reach = model.PrimaryPart.Size.Magnitude
				for _, part in model:GetDescendants() do
					if part:IsA("BasePart") then
						local away = (part.CFrame.Position - before[model]).Magnitude
						expect.truthy(away <= reach, `{model.Name}'s {part.Name} is {away} studs from it`)
					end
				end
			end
			session:renderFrame(1 / 10, 80)
			local moved = 0
			for _, model in pets do
				expect.truthy(inside(model), model.Name .. " still in the pen")
				if (model.PrimaryPart.CFrame.Position - before[model]).Magnitude > 1 then
					moved += 1
				end
				expect.truthy(model:GetAttribute("Move"), "animated")
			end
			expect.truthy(moved > 0, "they wander")
			expect.equal(plot.UpgradeButton.Pad.Upgrade.Enabled, true, "own button")
			expect.equal(other.UpgradeButton.Pad.Upgrade.Enabled, false, "someone else's")

			-- A bigger pen gives them more room; an empty list empties it.
			plot:SetAttribute("PenLevel", 3)
			session:renderFrame(1 / 60)
			expect.equal(#workspace.PenPets:GetChildren(), 2)
			plot:SetAttribute("Pets", "")
			session:renderFrame(1 / 60)
			expect.equal(#workspace.PenPets:GetChildren(), 0)
		end)

		it("runs ridden pets flat out when their riders move, carrying each rider with the back they sit on", function()
			local session, parts = startClient()
			local PetRig = session:require(session:service("ReplicatedStorage").Shared.PetRig)
			local workspace = session:service("Workspace")
			-- The rider's body hangs from their root part by a joint, as R15's LowerTorso does by its Root.
			local torso = roblox.Instance.new("Part")
			torso.Name = "LowerTorso"
			torso.Parent = parts.root.Parent
			local joint = roblox.Instance.new("Motor6D")
			joint.Name = "Root"
			joint.Part0 = parts.root
			joint.Part1 = torso
			joint.C0 = roblox.CFrame.new(0, -1, 0)
			joint.Transform = roblox.CFrame.identity
			joint.Parent = torso
			local mounts = roblox.Instance.new("Folder")
			mounts.Name = "Mounts"
			mounts.Parent = workspace
			session:fire(workspace, "ChildAdded", mounts)
			local ridden = PetRig.build("Fox")
			ridden:SetAttribute("Rider", LOCAL_USER_ID)
			ridden.Parent = mounts
			session:fire(mounts, "DescendantAdded", ridden)
			session:renderFrame(1 / 60)
			expect.equal(ridden:GetAttribute("Move"), "Idle")
			parts.root.AssemblyLinearVelocity = Vector3.new(0, 0, 20)
			session:renderFrame(1 / 60, 30)
			-- Decided 27 Nov 2026: every pet runs flat out (or flies low) when ridden.
			expect.equal(ridden:GetAttribute("Move"), "Run")
			-- The fox's back rocks and springs as it gallops, and its rider's body goes with it: through the joint's C0,
			-- since Roblox's animations own a Motor6D's Transform.
			local function moved(frame: CFrame, from: CFrame): boolean
				return (frame.Position - from.Position).Magnitude > 1e-3
					or (frame.LookVector - from.LookVector).Magnitude > 1e-3
			end
			expect.truthy(moved(joint.C0, roblox.CFrame.new(0, -1, 0)), "the rider moves with the fox's back")
			expect.equal(joint.Transform, roblox.CFrame.identity, "their own animation's Transform left alone")
			-- Off it, their body is back where their own animation has it.
			ridden:SetAttribute("Rider", nil)
			session:renderFrame(1 / 60)
			expect.equal(joint.C0, roblox.CFrame.new(0, -1, 0))

			-- With Roblox's newer joints (an AnimationConstraint between rig attachments), the move goes on top of the
			-- Transform their animation sets.
			joint:Destroy()
			local from = roblox.Instance.new("Attachment")
			from.Name = "RootRigAttachment"
			from.CFrame = roblox.CFrame.new(0, -1, 0)
			from.Parent = parts.root
			local to = roblox.Instance.new("Attachment")
			to.Name = "RootRigAttachment"
			to.Parent = torso
			local constraint = roblox.Instance.new("AnimationConstraint")
			constraint.Name = "Root"
			constraint.Attachment0 = from
			constraint.Attachment1 = to
			constraint.Transform = roblox.CFrame.identity
			constraint.Parent = torso
			ridden:SetAttribute("Rider", LOCAL_USER_ID)
			session:renderFrame(1 / 60, 10)
			expect.truthy(moved(constraint.Transform, roblox.CFrame.identity), "carried with the newer joints too")
			ridden:SetAttribute("Rider", nil)
			session:renderFrame(1 / 60)
			expect.equal(constraint.Transform, roblox.CFrame.identity)
		end)

		-- A Mounts folder, as the server makes, with a Fox in it, and a block of the Fox that shows (and how see-through
		-- its design makes it).
		local function mountedFox(session)
			local PetRig = session:require(session:service("ReplicatedStorage").Shared.PetRig)
			local mounts = roblox.Instance.new("Folder")
			mounts.Name = "Mounts"
			mounts.Parent = session:service("Workspace")
			local fox = PetRig.build("Fox")
			for _, part in fox:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					return mounts, fox, part, part.Transparency
				end
			end
			error("no block that shows")
		end

		it("runs a pet its rider left on the way it was going, then slows it to a stop as it fades", function()
			local session = startClient()
			local tuning = shared(session).Tuning
			local mounts, left, block, designed = mountedFox(session)
			local root = left.PrimaryPart
			-- Someone else's pet, left at the hub going sideways at 20 studs a second.
			root.CFrame = roblox.CFrame.new(10, 15, -80)
			left:SetAttribute("LeftAt", session.clock)
			left:SetAttribute("LeftSpeed", 20)
			left:SetAttribute("LeftDirection", Vector3.new(1, 0, 0))
			left.Parent = mounts

			session:renderFrame(0.5)
			expect.near(root.CFrame.Position.X, 20, 1e-3, "running on")
			expect.near(root.CFrame.Position.Z, -80, 1e-3)
			expect.equal(left:GetAttribute("Move"), "Run", "running flat out")
			expect.equal(block.Transparency, designed, "not fading while it runs")

			-- Then slowing to a stop as it fades.
			session:renderFrame(0.5, math.round((tuning.PET_LEFT_RUN - 0.5) * 2))
			expect.equal(left:GetAttribute("Move"), "Idle", "slowing down")
			session:renderFrame(tuning.PET_LEFT_FADE / 2)
			expect.truthy(block.Transparency > designed and block.Transparency < 1, `half faded: {block.Transparency}`)
			session:renderFrame(tuning.PET_LEFT_FADE / 2 + 0.1)
			expect.equal(block.Transparency, 1, "gone")
			local stopped = 10 + 20 * (tuning.PET_LEFT_RUN + tuning.PET_LEFT_FADE / 2)
			expect.near(root.CFrame.Position.X, stopped, 1e-3, "stopped")
		end)

		it("walks a pet left at the hub home to its pen, in through the gate, and fades it there", function()
			local session = startClient()
			local tuning = shared(session).Tuning
			local folder = session:service("ReplicatedStorage").Shared
			local Plots = session:require(folder.Plots)
			local LeftPet = session:require(folder.LeftPet)
			local mounts, left, block, designed = mountedFox(session)
			local root = left.PrimaryPart
			-- Left in the plaza, 40 studs out from plot 1's gate.
			local x, z = Plots.point(1, -40, 0)
			root.CFrame = roblox.CFrame.new(x, 15, z)
			left:SetAttribute("LeftAt", session.clock)
			left:SetAttribute("LeftPlot", 1)
			left.Parent = mounts

			session:renderFrame(0.5)
			local position = root.CFrame.Position
			local inward, along = Plots.toLocal(1, position.X, position.Z)
			expect.near(inward, -40 + tuning.PET_HOME_SPEED * 0.5, 1e-3, "walking toward the gate")
			expect.near(along, 0, 1e-3)
			expect.near(position.Y, 15, 1e-3)
			expect.equal(left:GetAttribute("Move"), "Walk")
			local frame = Plots.frame(1)
			expect.truthy(root.CFrame.LookVector:Dot(Vector3.new(frame.inX, 0, frame.inZ)) > 0.99, "facing its pen")
			expect.equal(block.Transparency, designed, "not fading on the way")

			-- Home, in through the gate, then fading away there.
			session:renderFrame(LeftPet.homeTime(1, x, z) - 0.5 + 0.01)
			position = root.CFrame.Position
			inward = Plots.toLocal(1, position.X, position.Z)
			expect.near(inward, 12, 1e-3, "in through the gate")
			expect.equal(left:GetAttribute("Move"), "Idle")
			session:renderFrame(tuning.PET_LEFT_FADE + 0.1)
			expect.equal(block.Transparency, 1, "faded away in its pen")
		end)

		it("lets go of a pet here at once when its rider leaps off it on the runway, and runs it on", function()
			local session, parts = startClient()
			local mounts, ridden = mountedFox(session)
			local root = ridden.PrimaryPart
			local weld = roblox.Instance.new("WeldConstraint")
			weld.Name = "MountWeld"
			weld.Parent = root
			root.CFrame = roblox.CFrame.new(0, 14, 40)
			ridden:SetAttribute("Rider", LOCAL_USER_ID)
			ridden.Parent = mounts
			session:fromServer("MountChanged", "p", 42)
			parts.humanoid.WalkSpeed = 42
			parts.root.Position = Vector3.new(0, 20, 40)
			session:heartbeat(1 / 60)
			session:renderFrame(1 / 60)

			parts.root.AssemblyLinearVelocity = Vector3.new(0, 0, 42)
			session:fire(session:service("UserInputService"), "JumpRequest")
			expect.equal(root:FindFirstChild("MountWeld"), nil, "let go here, before the server answers")
			expect.equal(root.Anchored, true)
			expect.equal(ridden:GetAttribute("Rider"), nil)
			session:renderFrame(0.5)
			expect.near(root.CFrame.Position.Z, 40 + 42 * 0.5, 1e-3, "running on down the runway")

			-- The server's word that it was left (from where it saw it) changes nothing here.
			ridden:SetAttribute("LeftAt", session.clock)
			ridden:SetAttribute("LeftSpeed", 10)
			ridden:SetAttribute("LeftDirection", Vector3.new(1, 0, 0))
			session:renderFrame(0.5)
			expect.near(root.CFrame.Position.Z, 40 + 42, 1e-3)
		end)
	end)

	describe("Client: the world", function()
		it("shakes an obstacle someone ran into, sinks it away, and brings it back later", function()
			local session = startClient()
			local Obstacles = shared(session).Obstacles
			local config = Obstacles.Config
			local Scenery = session:require(session:service("ServerScriptService").Server.Map.Scenery)
			local map = roblox.Instance.new("Folder")
			map.Name = "Map"
			local folder = roblox.Instance.new("Folder")
			folder.Name = "Obstacles"
			folder.Parent = map
			map.Parent = session:service("Workspace")
			local rock
			for _, obstacle in Obstacles.all() do
				if obstacle.tier == "Crash" and obstacle.timing == nil then
					rock = obstacle
					break
				end
			end
			local model = Scenery.buildObstacle(folder, rock)
			-- A block of it that shows: where it stands, and how see-through it is.
			local block, stood, shown
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					block, stood, shown = part, part.CFrame, part.Transparency
					break
				end
			end
			local function moved()
				return (block.CFrame.Position - stood.Position).Magnitude
			end

			local hitAt = session.clock
			session:fromServer("ObstacleKnocked", rock.original, hitAt)
			session:renderFrame(1 / 60)
			expect.truthy(moved() > 0.01, "shaking")
			expect.equal(block.Transparency, shown)

			session.clock = hitAt + config.KNOCK_SHAKE + config.KNOCK_SINK / 2 - 1 / 60
			session:renderFrame(1 / 60)
			expect.truthy(block.CFrame.Position.Y < stood.Position.Y - 0.1, "sinking")
			expect.truthy(block.Transparency > shown, "fading")
			expect.truthy(session:service("Workspace"):FindFirstChild("KnockDust"), "a puff of dust")

			session.clock = hitAt + config.KNOCK_RETURN / 2 - 1 / 60
			session:renderFrame(1 / 60)
			expect.equal(block.Transparency, 1, "gone")

			session.clock = hitAt + config.KNOCK_RETURN - config.KNOCK_RISE / 2 - 1 / 60
			session:renderFrame(1 / 60)
			expect.truthy(block.CFrame.Position.Y < stood.Position.Y - 0.01, "rising")
			expect.truthy(block.Transparency < 1, "coming back into sight")

			session.clock = hitAt + config.KNOCK_RETURN + 0.1
			session:renderFrame(1 / 60)
			expect.equal(block.Transparency, shown, "back")
			expect.truthy(moved() < 1e-6, "where it stood")
		end)

		it("animates geysers, lava vents and flytraps in time with the server", function()
			local session = startClient()
			local Obstacles = shared(session).Obstacles
			local Scenery = session:require(session:service("ServerScriptService").Server.Map.Scenery)
			local map = roblox.Instance.new("Folder")
			map.Name = "Map"
			local folder = roblox.Instance.new("Folder")
			folder.Name = "Obstacles"
			folder.Parent = map
			map.Parent = session:service("Workspace")
			local function first(kind)
				for _, obstacle in Obstacles.all() do
					if obstacle.kind == kind then
						return obstacle
					end
				end
			end
			local geyser, flytrap = first("LavaVent"), first("Flytrap")
			local vent = Scenery.buildObstacle(folder, geyser)
			local jaw = Scenery.buildObstacle(folder, flytrap)

			-- A moment in the middle of a phase.
			local function during(obstacle, activity)
				local base = session.clock
				for tenth = 0, 200 do
					local t = base + tenth / 10
					if
						Obstacles.activity(obstacle, t - 0.15) == activity
						and Obstacles.activity(obstacle, t + 0.15) == activity
					then
						return t
					end
				end
				error("no " .. activity)
			end

			session.clock = during(geyser, "Active") - 1 / 60
			session:renderFrame(1 / 60)
			expect.truthy(vent.Burst.Transparency < 1, "lava shooting up")
			expect.truthy(vent.Burst:FindFirstChildOfClass("PointLight").Enabled, "glowing")
			session.clock = during(geyser, "Warning") - 1 / 60
			session:renderFrame(1 / 60)
			expect.equal(vent.Burst.Transparency, 1)
			expect.truthy(vent.Vent.WarnPoint.Warn.Enabled, "smoking as a warning")
			session.clock = during(geyser, "Idle") - 1 / 60
			session:renderFrame(1 / 60)
			expect.falsy(vent.Vent.WarnPoint.Warn.Enabled)

			-- The flytrap snaps shut while active, and gapes open otherwise.
			session.clock = during(flytrap, "Active") - 1 / 60
			session:renderFrame(1 / 60)
			expect.near(jaw.Lid.CFrame.UpVector.Y, 1, 1e-3, "shut")
			session.clock = during(flytrap, "Idle") - 1 / 60
			session:renderFrame(1 / 60)
			expect.truthy(jaw.Lid.CFrame.UpVector.Y < 0.6, "open")
		end)

		it("shows the Ocean water's light only from the side it is seen from, never one net through another", function()
			-- Decided 25 Nov 2026: from outside, the surface's net showed through the wall's ("clipping over itself").
			local session = startClient()
			local Workspace = session:service("Workspace")
			local Server = session:service("ServerScriptService").Server
			local Scenery = session:require(Server.Map.Scenery)
			local ZoneDressing = session:require(Server.Map.ZoneDressing)
			local Build = session:require(Server.Map.Build)
			local moods = session:require(session:service("ReplicatedStorage").Shared.ZoneMoods)
			local runway = shared(session).Runway
			local map = roblox.Instance.new("Folder")
			map.Name = "Map"
			local ocean = roblox.Instance.new("Folder")
			ocean.Name = "Ocean"
			ocean.Parent = map
			ZoneDressing.dress(ocean, 5, Scenery.PALETTES[5], {}, Build.random(1))
			map.Parent = Workspace
			-- The controller looks for the water once a second (of real time) until it turns up.
			task.wait(1.1)

			local fromZ, toZ = moods.waterSpan()
			local middleZ = (fromZ + toZ) / 2
			-- Which faces show their light with the camera at `position`, as "<where><face>": the start wall, the end
			-- wall, or the surface.
			local function showing(position)
				Workspace.CurrentCamera.CFrame = roblox.CFrame.new(position)
				session:renderFrame(1 / 60)
				local shown = {}
				for _, gui in ocean.Dressing.Water:GetDescendants() do
					if gui:IsA("SurfaceGui") and gui.Enabled then
						local part = gui.Parent
						local where = if part.Name == "WaterSurface"
							then "Surface"
							elseif part.CFrame.Position.Z < middleZ then "StartWall"
							else "EndWall"
						shown[where .. gui.Face.Name] = true
					end
				end
				return shown
			end
			local function at(z, height)
				return Vector3.new(runway.centerX(z), runway.BASE_Y + height, z)
			end

			-- Outside, in front of the way in: only the outside of the wall of water, not the surface beyond it.
			local outside = showing(at(fromZ - 40, 20))
			expect.truthy(outside.StartWallFront, "the wall's outer face")
			expect.falsy(outside.StartWallBack, "not its inner face")
			expect.falsy(outside.SurfaceBottom, "not the surface's underside through the wall")
			expect.falsy(outside.SurfaceTop)
			expect.falsy(outside.EndWallFront or outside.EndWallBack, "not the far wall")

			-- Inside: the surface overhead and the inside of both walls, and nothing seen from outside.
			local inside = showing(at(middleZ, 20))
			expect.truthy(inside.SurfaceBottom, "the surface overhead")
			expect.truthy(inside.StartWallBack and inside.EndWallFront, "the inside of the walls")
			expect.falsy(inside.SurfaceTop, "not the top of the surface")
			expect.falsy(inside.StartWallFront or inside.EndWallBack, "not the outside of the walls")

			-- Above the water (an admin flying): only the top of the surface.
			local above = showing(at(middleZ, moods.WATER_TOP + 40))
			expect.truthy(above.SurfaceTop, "the top of the surface")
			expect.falsy(above.SurfaceBottom or above.StartWallBack or above.EndWallFront, "nothing seen from inside")

			-- Far from the water (decided 30 Nov 2026): none of its light is drawn at all.
			local Performance = session:require(session:service("ReplicatedStorage").Shared.Config.Performance)
			expect.equal(next(showing(at(fromZ - Performance.WATER_RANGE - 200, 20))), nil, "nothing from far off")
			expect.truthy(showing(at(fromZ - 40, 20)).StartWallFront, "and back when near again")
		end)

		it("turns day to a moonlit night as the runway closes, with a wall across it counting down to day", function()
			local session = startClient()
			local Lighting = session:service("Lighting")
			local workspace = session:service("Workspace")
			local Shared = session:service("ReplicatedStorage").Shared
			local CycleClock = session:require(Shared.CycleClock)
			local HubLayout = session:require(Shared.HubLayout)
			local Runway = session:require(Shared.Runway)
			local cycle = CycleClock.CYCLE_LENGTH
			local cycleStart = math.floor(session.clock / cycle) * cycle + cycle
			local function at(time: number)
				session.clock = time - 1 / 60
				session:renderFrame(1 / 60)
			end

			-- Broad daylight from the first moment of the cycle, and no wall.
			at(cycleStart)
			expect.near(Lighting.ClockTime, CycleClock.MORNING, 1e-3)
			local dayBrightness = Lighting.Brightness
			local dayFog = Lighting.FogColor
			expect.truthy(dayFog.R > 0.8 and dayFog.B > 0.9, "pale fog by day")
			expect.equal(workspace:FindFirstChild("NightWall"), nil)
			-- Still broad daylight in the last moment before the runway closes. (The sun moves in small steps:
			-- Config/Performance.SUN_STEP.)
			at(cycleStart + CycleClock.CLOSE_AT - 0.05)
			local Performance = session:require(Shared.Config.Performance)
			expect.near(Lighting.ClockTime, CycleClock.AFTERNOON, Performance.SUN_STEP + 1e-2)
			expect.near(Lighting.Brightness, dayBrightness, 1e-6)
			expect.equal(workspace:FindFirstChild("NightWall"), nil)

			-- Three seconds into the night: midnight, dimmer than day but moonlit, not dark.
			at(cycleStart + CycleClock.CLOSE_AT + 3)
			expect.near(math.min(Lighting.ClockTime, 24 - Lighting.ClockTime), 0, 1e-3)
			expect.truthy(Lighting.Brightness < dayBrightness, "dimmer by night")
			expect.truthy(Lighting.Brightness >= 1.5, "moonlit, not dark")
			expect.truthy(Lighting.OutdoorAmbient.B > 0.7, "bright blue moonlight")
			expect.truthy(Lighting.FogColor.B > Lighting.FogColor.R, "blue fog by night")
			-- The wall stands across the mouth of the runway, solid, showing "7s" on both faces.
			local wall = workspace:FindFirstChild("NightWall")
			expect.truthy(wall, "night wall")
			local panel = wall.Panel
			expect.equal(panel.CanCollide, true)
			expect.near(panel.CFrame.Position.Z, HubLayout.NIGHT_WALL.z, 1e-6)
			expect.near(panel.Size.X, HubLayout.NIGHT_WALL.width, 1e-6)
			expect.near(
				panel.CFrame.Position.Y + panel.Size.Y / 2,
				Runway.BASE_Y + HubLayout.NIGHT_WALL.height - 1,
				1e-3
			)
			expect.equal(panel.FrontFace.Back.Countdown.Text, "7s")
			expect.equal(panel.BackFace.Back.Countdown.Text, "7s")
			at(cycleStart + CycleClock.CLOSE_AT + 9.5)
			expect.equal(panel.FrontFace.Back.Countdown.Text, "1s")

			-- Day again the moment the next cycle begins, and the wall is gone.
			at(cycleStart + cycle)
			expect.near(Lighting.ClockTime, CycleClock.MORNING, 1e-3)
			expect.near(Lighting.Brightness, dayBrightness, 1e-6)
			expect.equal(workspace:FindFirstChild("NightWall"), nil)
		end)
	end)

	describe("Client: HUD", function()
		it(
			"animates rigged pets: winged ones hover, beating their wings, and ease into the move they are given",
			function()
				local session = startClient()
				local workspace = session:service("Workspace")
				local PetRig = session:require(session:service("ReplicatedStorage").Shared.PetRig)
				-- Pets spawned from the admin panel.
				local folder = roblox.Instance.new("Folder")
				folder.Name = "AdminPets"
				folder.Parent = workspace
				session:fire(workspace, "ChildAdded", folder)
				local phoenix = PetRig.build("LavaDragon")
				phoenix.Parent = folder
				session:fire(folder, "DescendantAdded", phoenix)
				local fox = PetRig.build("Fox")
				fox.Parent = folder
				session:fire(folder, "DescendantAdded", fox)

				session:renderFrame(0.1, 3)
				local lift = phoenix.Root.Body.Transform.Position.Y
				expect.truthy(lift > 1, "the phoenix rises off the ground to hover: " .. lift)
				local wing = phoenix.Body.LeftWing.Transform
				session:renderFrame(0.1)
				expect.truthy(phoenix.Body.LeftWing.Transform ~= wing, "its wings beat")
				-- The fox walks on the spot: its legs swing.
				local leg = fox.Body.FrontLeftLeg.Transform
				session:renderFrame(0.1)
				expect.truthy(fox.Body.FrontLeftLeg.Transform ~= leg, "the fox's legs swing")

				-- A new move is eased into, not snapped to: a tenth of a second after landing it is still coming down.
				phoenix:SetAttribute("Move", "Idle")
				session:renderFrame(0.1)
				expect.truthy(
					phoenix.Root.Body.Transform.Position.Y > 0.5,
					"it eases down to land, rather than dropping"
				)
				session:renderFrame(0.1, 5)
				expect.truthy(phoenix.Root.Body.Transform.Position.Y < 0.5, "standing idle, it is back on the ground")
				phoenix:SetAttribute("Move", "Fly")
				session:renderFrame(0.1, 5)
				local _, _, _, _, _, _, _, _, _, _, forward = phoenix.Root.Body.Transform:GetComponents()
				expect.truthy(phoenix.Root.Body.Transform.Position.Y > 1, "flying, it is up in the air")
				expect.truthy(forward < 0.99, "and tipped forward")
			end
		)

		it("animates the pets in the Model Showroom, but not ones too far away to see", function()
			local session = startClient()
			local workspace = session:service("Workspace")
			local PetRig = session:require(session:service("ReplicatedStorage").Shared.PetRig)
			-- The showroom keeps its pets a few folders deep, next to eggs (which are not pets).
			local showroom = roblox.Instance.new("Folder")
			showroom.Name = "Showroom"
			local imported = roblox.Instance.new("Folder")
			imported.Name = "Roll an Egg Pets"
			imported.Parent = showroom
			local forest = roblox.Instance.new("Folder")
			forest.Name = "Forest"
			forest.Parent = imported
			local near = PetRig.build("Fox")
			near.Parent = forest
			local far = PetRig.build("Bear")
			far:PivotTo(roblox.CFrame.new(0, 0, 2000))
			far.Parent = forest
			local egg = roblox.Instance.new("Model")
			egg.Name = "Leafy Egg"
			egg.Parent = forest
			showroom.Parent = workspace
			session:fire(workspace, "ChildAdded", showroom)

			session:renderFrame(0.1, 3)
			local leg = near.Body.FrontLeftLeg.Transform
			session:renderFrame(0.1)
			expect.truthy(near.Body.FrontLeftLeg.Transform ~= leg, "the Fox walks on the spot")
			local ok = pcall(function()
				return far.Body.FrontLeftLeg.Transform
			end)
			expect.falsy(ok, "the Bear, 2,000 studs away, was never moved")
		end)

		it("shows the Friend Boost over the wallet, with a + that opens Roblox's invite window", function()
			local session, parts = startClient()
			local row = hud(parts).Wallet.FriendBoost
			session:renderFrame(1 / 60)
			expect.equal(row.Content.Value.Text, "Friend Boost: 0%")
			-- The server sets it on the player.
			parts.player:SetAttribute("FriendBoost", 30)
			session:renderFrame(1 / 60)
			expect.equal(row.Content.Value.Text, "Friend Boost: 30%")

			session:fire(row.Content.Add, "Activated")
			expect.equal(#session.invites, 1)
			expect.equal(session.invites[1], parts.player)
			expect.equal(hud(parts).ShopPanel.Visible, false, "not the shop")
			-- Where Roblox allows no invites (as in Studio), a message says so.
			session.canInvite = false
			session:fire(row.Content.Add, "Activated")
			expect.equal(#session.invites, 1)
			expect.truthy(hud(parts).Toast.Text:find("Invites"), hud(parts).Toast.Text)
		end)

		it("pops up a zone's name and recommended stamina as the player comes into it", function()
			local session, parts = startClient()
			local folder = session:service("ReplicatedStorage").Shared
			local Zones = session:require(folder.Config.Zones)
			local NumberFormat = session:require(folder.NumberFormat)
			local Client = session:service("StarterPlayer").StarterPlayerScripts.Client
			local ZoneBanner = session:require(Client.Ui.ZoneBanner)
			local ZoneController = session:require(Client.Controllers.ZoneController)
			local Runway = shared(session).Runway
			local banner = hud(parts).ZoneBanner
			local function standAt(z)
				parts.root.CFrame = roblox.CFrame.new(Runway.centerX(z), 13, z)
				session:renderFrame(1 / 60)
			end

			local peek = session:require(Client.Ui.UiState).Fusion.peek
			-- At the hub: nothing. (The stand-in's character starts at the runway's start, so the Forest's may be up.)
			standAt(-60)
			local up = peek(ZoneBanner.current)
			if up then
				ZoneBanner.tick(up.endsAt + 0.1)
				session:renderFrame(1 / 60)
			end
			expect.equal(banner.Visible, false)
			-- Onto the runway, into the Desert.
			standAt(Runway.zoneStartZ(2) + 30)
			expect.equal(banner.Visible, true)
			expect.equal(banner.Title.ZoneName.Text, "Desert")
			expect.equal(banner.Title.Emoji.Text, "🏜️")
			expect.equal(banner.Stat.Label.Text, "Recommended:")
			expect.equal(banner.Stat.Icon.Text, "⚡")
			expect.equal(Zones.recommendedStamina(1), 50, "what the Forest's easiest eggs need")
			expect.equal(Zones.recommendedStamina(2), 500, "and the Desert's")
			expect.equal(banner.Stat.Amount.Text, "500 Stamina")
			-- Short messages move below it while it is up.
			local toast = hud(parts).Toast.Position.Y.Offset
			expect.truthy(toast >= banner.Position.Y.Offset + ZoneBanner.HEIGHT, "the toast is below it")

			-- On into the Prehistoric zone.
			standAt(Runway.zoneStartZ(7) + 40)
			expect.equal(banner.Title.ZoneName.Text, "Prehistoric")
			expect.equal(banner.Title.Emoji.Text, "🦖")
			local stamina = Zones.recommendedStamina(7)
			expect.equal(banner.Stat.Amount.Text, `{NumberFormat.abbreviate(stamina)} Stamina`)

			-- Its time up, it goes, and the toast moves back up.
			ZoneBanner.tick(peek(ZoneBanner.current).endsAt + 0.1)
			session:renderFrame(1 / 60)
			expect.equal(banner.Visible, false)
			expect.truthy(hud(parts).Toast.Position.Y.Offset < toast, "the toast moved back up")

			-- Back into the Volcano, which it has not shown yet: up it comes.
			standAt(Runway.zoneStartZ(6) + 40)
			expect.equal(banner.Visible, true)
			expect.equal(banner.Title.ZoneName.Text, "Volcano")
			local volcanoShownAt = peek(ZoneBanner.current).shownAt
			-- Over the line into the Prehistoric zone and back so soon: nothing new.
			standAt(Runway.zoneStartZ(7) + 40)
			expect.equal(banner.Title.ZoneName.Text, "Volcano", "the Prehistoric zone's showed just now")
			standAt(Runway.zoneStartZ(6) + 40)
			expect.equal(peek(ZoneBanner.current).shownAt, volcanoShownAt)
			-- Once long enough has passed, coming back into a zone shows it again.
			ZoneController.REPEAT_AFTER = 0
			standAt(Runway.zoneStartZ(7) + 40)
			expect.equal(banner.Title.ZoneName.Text, "Prehistoric")
			-- Back to the hub, and no zone.
			standAt(-60)
			expect.equal(banner.Title.ZoneName.Text, "Prehistoric", "the hub has no pop-up")
		end)

		it("builds the HUD with Fusion", function()
			local session, parts = startClient()
			local root = hud(parts)
			for _, name in
				{
					"Luck",
					"Tabs",
					"Wallet",
					"DayNight",
					"EventTimer",
					"ZoneBanner",
					"Toast",
					"Announcements",
					"Leap",
					"Meters",
				}
			do
				expect.truthy(root:FindFirstChild(name), name)
			end
			-- No runway timer or zone name across the top.
			expect.falsy(root:FindFirstChild("Cycle"), "no runway timer")
			expect.falsy(root:FindFirstChild("Zone"), "no zone name")
			expect.truthy(root.Meters.Claim and root.Meters.Stamina and root.Meters.RideHint, "meters")
			expect.truthy(root.Tabs.Shop and root.Tabs.Settings, "tabs")
			-- The wallet, from the top: the quick-buy, Max Stamina, dollars and the Friend Boost (the count of eggs held
			-- was taken out, 2 Dec 2026).
			expect.falsy(root.Wallet:FindFirstChild("Eggs"), "no eggs row")
			expect.equal(root.Wallet.StaminaDeal.LayoutOrder, 0)
			expect.equal(root.Wallet.Stamina.LayoutOrder, 1)
			expect.equal(root.Wallet.Dollars.LayoutOrder, 2)
			expect.equal(root.Wallet.FriendBoost.LayoutOrder, 3)
			expect.equal(root.Wallet.Dollars.Content.Value.Text, "$0")
			expect.equal(root.Wallet.Dollars.Under.Text, "", "no income yet")
			expect.equal(root.Wallet.Stamina.Content.Value.Text, "100")
			session:fromServer("DollarsChanged", 1520, 12)
			expect.equal(root.Wallet.Dollars.Content.Value.Text, "$1.52K")
			expect.equal(root.Wallet.Dollars.Under.Text, "+$12/s")
			-- Nothing open, and no luck boost running.
			expect.equal(root.ShopPanel.Visible, false)
			expect.equal(root.SettingsPanel.Visible, false)
			expect.equal(root.Backdrop.Visible, false)
			expect.equal(root.Luck.Visible, false)
		end)

		it("shows stamina, and says when the runway is about to close and when it closes", function()
			local session, parts = startClient()
			local root = hud(parts)

			session:fromServer("StaminaChanged", 40, session.clock, 0, 100)
			-- (Partway down the Desert, the second zone.)
			parts.root.Position = Vector3.new(0, 0, 900)
			session:renderFrame(1 / 60, 2)
			expect.equal(labelOf(root.Meters.Stamina).Text, "Stamina  40 / 100")
			expect.near(root.Meters.Stamina.Fill.Size.X.Scale, 0.4, 1e-6)

			-- Stamina regenerating is followed without further messages.
			session:fromServer("StaminaChanged", 40, session.clock, 10, 100)
			session:renderFrame(1, 3)
			expect.equal(labelOf(root.Meters.Stamina).Text, "Stamina  70 / 100")

			-- Into the warning, then the closure: a short message each time (the stand-in clock starts 5 s into a
			-- cycle; the runway closes at 290 s, 4:50 into it).
			session:renderFrame(1, 273)
			expect.truthy(root.Toast.Text:match("^Runway closes in %d+s!$"), root.Toast.Text)
			session:renderFrame(1, 10)
			expect.truthy(root.Toast.Text:match("^Runway closed"), root.Toast.Text)
		end)

		it("shows the claim meter only while riding, and warns when stamina will not last", function()
			local session, parts = startClient()
			local claim = hud(parts).Meters.Claim
			session:renderFrame(1 / 60)
			expect.equal(claim.Visible, false)

			local egg = eggData(session, 1, 1, "Epic")
			session:fromServer("EggSpawned", egg)
			-- 100 stamina draining at 13.3 a second will not last a 12 s claim.
			session:fromServer("StaminaChanged", 100, session.clock, -13.3, 100)
			session:fromServer("EggMounted", 1, LOCAL_USER_ID, session.clock)
			session:fromServer("RideStarted", 1, {
				startTime = session.clock,
				startStamina = 100,
				drain = 13.3,
				claimTime = 12,
				combo = 0,
			})
			session:renderFrame(1, 3)
			expect.equal(claim.Visible, true)
			expect.near(claim.Fill.Size.X.Scale, 0.25, 1e-3)
			expect.equal(labelOf(claim).Text, "Epic Bear Egg  25%  - not enough stamina!")
		end)

		it("counts down to nightfall by day, and to sunrise by night, at the bottom right", function()
			local session, parts = startClient()
			local dayNight = hud(parts).DayNight
			-- The stand-in clock starts 5 s into a cycle; night falls 290 s in, as the runway closes.
			session:renderFrame(1 / 60)
			expect.equal(dayNight.Icon.Text, "🌙")
			expect.equal(dayNight.Label.Text, "in 4m 45s")
			session:renderFrame(1, 225)
			expect.equal(dayNight.Label.Text, "in 1m")
			session:renderFrame(1, 59)
			expect.equal(dayNight.Label.Text, "in 1s")
			-- Night: a sun and the time until the next sunrise, 10 s away.
			session:renderFrame(1, 1)
			expect.equal(dayNight.Icon.Text, "☀️")
			expect.equal(dayNight.Label.Text, "in 10s")
			expect.truthy(hud(parts).Toast.Text:match("^Runway closed"), "closed for the night")
			-- And day again 10 seconds later, as the runway reopens.
			session:renderFrame(1, 10)
			expect.equal(dayNight.Icon.Text, "🌙")
			expect.equal(dayNight.Label.Text, "in 4m 50s")
		end)

		it("follows the runway cycle when admins move it on", function()
			local session, parts = startClient()
			local workspace = session:service("Workspace")
			session:renderFrame(1 / 60)
			-- The stand-in clock starts 5 s into a cycle: 285 s on, the runway has closed.
			workspace:SetAttribute("CycleOffset", 285.5)
			session:renderFrame(1 / 60)
			expect.truthy(hud(parts).Toast.Text:match("^Runway closed"), hud(parts).Toast.Text)
		end)

		it("shows server announcements", function()
			local session, parts = startClient()
			session:fromServer("Announce", "A Legendary egg just dropped in the Forest!", { 255, 190, 40 })
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Toast.Text, "A Legendary egg just dropped in the Forest!")
			expect.equal(hud(parts).Toast.Visible, true)
		end)
	end)

	describe("Client: admin panel", function()
		-- A client whose player is an admin, with the server's answers to admin commands faked: every command is
		-- recorded in `sent`, and answered with `answer` (ok, message, data) if set.
		local function startAdmin()
			local session, parts = startClient()
			local sent = {}
			local answer = { true, "Done." }
			session.invokeHandlers.AdminCommand = function(command, args)
				table.insert(sent, { command = command, args = args })
				return table.unpack(answer)
			end
			parts.player:SetAttribute("IsAdmin", true)
			session:renderFrame(1 / 60)
			return session, parts, sent, answer
		end

		local function panel(parts)
			return parts.playerGui.AdminPanel.Root
		end

		local function click(session, button)
			session:fire(button, "Activated")
			session:renderFrame(1 / 60)
		end

		local function body(parts)
			return panel(parts).Window.Body
		end

		it("shows only to admins, behind an ADMIN button", function()
			local session, parts = startClient()
			session:renderFrame(1 / 60)
			local gui = parts.playerGui:FindFirstChild("AdminPanel")
			expect.truthy(gui, "the panel is built")
			expect.equal(gui.Enabled, false, "but hidden from players who are not admins")

			parts.player:SetAttribute("IsAdmin", true)
			session:renderFrame(1 / 60)
			expect.equal(gui.Enabled, true)
			expect.equal(gui.Root.Window.Visible, false, "closed until the button is pressed")
			click(session, gui.Root.Toggle)
			expect.equal(gui.Root.Window.Visible, true)
			click(session, gui.Root.Window.Close)
			expect.equal(gui.Root.Window.Visible, false)
		end)

		it("drops and gives eggs from any zone, and shows the server's answer", function()
			local session, parts, sent, answer = startAdmin()
			click(session, panel(parts).Toggle)
			local list = body(parts).EggList
			expect.truthy(list:FindFirstChild("MossStag"), "the Forest's eggs are listed")
			expect.equal(list.MossStag.Title.Text, "Moss Stag Egg")
			expect.equal(list.MossStag.Rarity.Text, "Legendary")

			click(session, list.MossStag.Drop)
			expect.equal(sent[#sent].command, "DropEgg")
			expect.equal(sent[#sent].args.egg, "MossStag")
			expect.equal(sent[#sent].args.where, "Here")
			expect.equal(panel(parts).Window.StatusLine.Text, "Done.")

			-- Pick the Desert, and drop at the chute.
			click(session, body(parts).Zone.Zones.Desert)
			expect.equal(body(parts).EggList:FindFirstChild("MossStag"), nil, "the Forest's eggs are gone")
			click(session, body(parts).Where.DropWhere.Chute)
			click(session, body(parts).EggList.Sphinx.Drop)
			expect.equal(sent[#sent].args.egg, "Sphinx")
			expect.equal(sent[#sent].args.where, "Chute")

			answer[1], answer[2] = false, "Your data has not loaded yet."
			click(session, body(parts).EggList.Sphinx.Give)
			expect.equal(sent[#sent].command, "GiveEgg")
			expect.equal(panel(parts).Window.StatusLine.Text, "Your data has not loaded yet.")

			click(session, body(parts).WholeZone.Buttons.DropAll)
			expect.equal(sent[#sent].command, "DropZoneEggs")
			expect.equal(sent[#sent].args.zone, 2)
			click(session, body(parts).WholeZone.Buttons.ClearRunway)
			expect.equal(sent[#sent].command, "ClearRunway")
		end)

		it("spawns and gives pets", function()
			local session, parts, sent = startAdmin()
			click(session, panel(parts).Toggle)
			click(session, panel(parts).Window.Tabs.Pets)
			click(session, body(parts).Zone.Zones.Volcano)
			local row = body(parts).PetList.LavaDragon
			expect.equal(row.Title.Text, "Lava Dragon")
			click(session, row.Spawn)
			expect.equal(sent[#sent].command, "SpawnPet")
			expect.equal(sent[#sent].args.pet, "LavaDragon")
			expect.equal(sent[#sent].args.mutation, "Normal", "Normal until one is picked")
			click(session, row.Give)
			expect.equal(sent[#sent].command, "GivePet")
			click(session, body(parts).PetActions.Buttons.ShowZone)
			expect.equal(sent[#sent].command, "ShowZonePets")
			expect.equal(sent[#sent].args.zone, 6)
			-- One of every pet in the zone, into the inventory (2 Dec 2026).
			click(session, body(parts).PetActions.Buttons.GiveZone)
			expect.equal(sent[#sent].command, "GiveZonePets")
			expect.equal(sent[#sent].args.zone, 6)

			-- The Golem Egg's golems can be spawned and stood in rows, not given (their egg is not built yet).
			click(session, body(parts).Zone.Zones.GolemEgg)
			local golem = body(parts).PetList.FortressGolem
			expect.equal(golem.Title.Text, "Fortress Titan")
			expect.equal(golem:FindFirstChild("Give"), nil)
			click(session, golem.Spawn)
			expect.equal(sent[#sent].args.pet, "FortressGolem")
			expect.equal(body(parts).PetList.MossyRuinsGolem.Title.Text, "Mossy Ruins Titan")
			expect.equal(body(parts).PetList.Treant.Title.Text, "Treant")
			expect.equal(body(parts).PetList:FindFirstChild("RuneGolem"), nil, "taken out of the egg")
			expect.equal(body(parts).PetList.LavaGolem.Title.Text, "Lava Titan")
			expect.equal(body(parts).PetList:FindFirstChild("LavaGolemAlt"), nil, "its new look is now its look")
			click(session, body(parts).PetActions.Buttons.ShowZone)
			expect.equal(sent[#sent].args.zone, 0)
			click(session, body(parts).Zone.Zones.Volcano)

			-- The old looks are gone, and with them the New looks list that compared them.
			expect.equal(body(parts):FindFirstChild("NewLooks"), nil)

			-- Pick a mutation: everything after gives and spawns pets in it.
			click(session, body(parts).Mutation.Mutations.Rainbow)
			row = body(parts).PetList.LavaDragon
			click(session, row.Spawn)
			expect.equal(sent[#sent].args.mutation, "Rainbow")
			click(session, row.Give)
			expect.equal(sent[#sent].command, "GivePet")
			expect.equal(sent[#sent].args.mutation, "Rainbow")
			click(session, body(parts).PetActions.Buttons.ShowZone)
			expect.equal(sent[#sent].args.mutation, "Rainbow")
		end)

		it("flies, sets speeds and stamina, and lists the inventory", function()
			local session, parts, sent, answer = startAdmin()
			answer[3] = {
				eggs = { { kind = "MossStag", name = "Moss Stag Egg", zone = 1, rarity = "Legendary", count = 3 } },
				pets = { { kind = "Fox", name = "Fox", zone = 1, rarity = "Uncommon", count = 1 } },
				eggCount = 3,
				petCount = 1,
			}
			click(session, panel(parts).Toggle)
			click(session, panel(parts).Window.Tabs.Me)
			expect.equal(sent[#sent].command, "GetInventory", "opening the tab loads the inventory")
			local lines = body(parts).Inventory.Lines
			expect.equal(lines.Summary.Text, "3 eggs, 1 pet")
			expect.equal(lines.Line1.Text, "Moss Stag Egg  x3")
			expect.equal(lines.Line2.Text, "Fox  x1")

			local toggle = body(parts).Flight.FlyToggle
			expect.equal(toggle.Text, "Fly")
			click(session, toggle)
			expect.equal(sent[#sent].command, "SetFlying")
			expect.equal(sent[#sent].args.on, true)
			-- The server answers by setting the attribute; the button follows it.
			parts.player:SetAttribute("Flying", true)
			session:renderFrame(1 / 60)
			expect.equal(body(parts).Flight.FlyToggle.Text, "Flying: tap to land")

			click(session, body(parts).Flight.FlySpeed["160"])
			expect.equal(sent[#sent].command, "SetFlySpeed")
			expect.equal(sent[#sent].args.speed, 160)
			click(session, body(parts).Walking.WalkSpeed["64"])
			expect.equal(sent[#sent].args.speed, 64)
			click(session, body(parts).Stamina.Buttons.Max)
			expect.equal(sent[#sent].command, "Stamina")
			expect.equal(sent[#sent].args.action, "Max")
			local dollars = body(parts).Dollars.Buttons
			expect.equal(dollars.Add1000000.Text, "+$1M")
			click(session, dollars.Add1000000)
			expect.equal(sent[#sent].command, "Dollars")
			expect.equal(sent[#sent].args.amount, 1e6)
			click(session, dollars.Reset)
			expect.equal(sent[#sent].args.action, "Reset")
			click(session, body(parts).Inventory.Buttons.HatchNow)
			expect.equal(sent[#sent].command, "HatchNow")
			click(session, body(parts).Inventory.Buttons.ClearEggs)
			expect.equal(sent[#sent].command, "ClearInventory")
			expect.equal(sent[#sent].args.what, "Eggs")
		end)

		it("starts events, moves the runway cycle on, and teleports", function()
			local session, parts, sent = startAdmin()
			click(session, panel(parts).Toggle)
			click(session, panel(parts).Window.Tabs.Events)
			expect.equal(body(parts).Events.Status.Text, "No event running.")
			click(session, body(parts).Events.Buttons.StartTitan)
			expect.equal(sent[#sent].command, "StartEvent")
			expect.equal(sent[#sent].args.event, "Titan")
			click(session, body(parts).Events.Buttons.StartMagmaRain)
			expect.equal(sent[#sent].args.event, "MagmaRain")
			expect.falsy(body(parts).Events.Buttons:FindFirstChild("StartAvalanche"), "the Egg Avalanche is gone")
			session:service("Workspace"):SetAttribute("ServerEvent", "MagmaRain")
			session:renderFrame(1 / 60)
			expect.equal(body(parts).Events.Status.Text, "Running: Magma Rain, until the runway closes")
			click(session, body(parts).Events.Buttons.StopMagmaRain)
			expect.equal(sent[#sent].command, "StopEvent")
			expect.equal(sent[#sent].args.event, "MagmaRain")
			click(session, body(parts).Events.Buttons.StopTitan)
			expect.equal(sent[#sent].args.event, "Titan")
			session:service("Workspace"):SetAttribute("ServerEvent", "Titan,MagmaRain")
			session:renderFrame(1 / 60)
			expect.equal(
				body(parts).Events.Status.Text,
				"Running: Titanic Egg and Magma Rain, until the runway closes",
				"both at once"
			)
			click(session, body(parts).Runway.Buttons.CloseRunway)
			expect.equal(sent[#sent].command, "CloseRunway")
			click(session, body(parts).Luck.Buttons.Luck4)
			expect.equal(sent[#sent].command, "StartLuck")
			expect.equal(sent[#sent].args.multiplier, 4)
			click(session, body(parts).Luck.Buttons.StopLuck)
			expect.equal(sent[#sent].command, "StopLuck")

			click(session, panel(parts).Window.Tabs.Teleport)
			click(session, body(parts).Places.Buttons.Showroom)
			expect.equal(sent[#sent].command, "Teleport")
			expect.equal(sent[#sent].args.to, "Showroom")
			click(session, body(parts).Zones.Buttons.Ocean)
			expect.equal(sent[#sent].args.to, "Zone")
			expect.equal(sent[#sent].args.zone, 5)
			expect.truthy(body(parts).Players:FindFirstChild("Nobody"), "nobody else to go to yet")

			local friend = roblox.Instance.new("Player")
			friend.Name = "Friend"
			friend.UserId = 99
			friend.Parent = session:service("Players")
			session:fire(session:service("Players"), "PlayerAdded", friend)
			session:renderFrame(1 / 60)
			click(session, body(parts).Players.Friend.GoTo)
			expect.equal(sent[#sent].command, "TeleportToPlayer")
			expect.equal(sent[#sent].args.userId, 99)
		end)
	end)

	describe("Client: flight", function()
		local function flyVelocity(parts)
			return parts.root:FindFirstChild("FlyVelocity")
		end

		it("flies where the camera looks while the Flying attribute is set, and lands when it is cleared", function()
			local session, parts = startClient()
			session:renderFrame(1 / 60)
			expect.equal(flyVelocity(parts), nil, "walking to start with")

			parts.player:SetAttribute("Flying", true)
			session:renderFrame(1 / 60)
			expect.truthy(flyVelocity(parts), "a LinearVelocity carries the character")
			expect.truthy(parts.root:FindFirstChild("FlyGyro"), "an AlignOrientation keeps it upright")
			expect.equal(parts.humanoid.PlatformStand, true)

			-- The camera looks down the runway (+Z); pushing forward flies that way.
			session.moveVector = Vector3.new(0, 0, -1)
			session:renderFrame(0.1, 20)
			local velocity = flyVelocity(parts).VectorVelocity
			expect.truthy(velocity.Z > 70, "flying forward at about the default 80: " .. tostring(velocity))
			session.moveVector = Vector3.zero
			session.keysDown[Enum.KeyCode.Space] = true
			session:renderFrame(0.1, 20)
			expect.truthy(flyVelocity(parts).VectorVelocity.Y > 70, "rising")
			session.keysDown[Enum.KeyCode.Space] = nil

			parts.player:SetAttribute("Flying", false)
			session:renderFrame(1 / 60)
			expect.equal(flyVelocity(parts), nil, "landed")
			expect.equal(parts.humanoid.PlatformStand, false)
		end)

		it("lets go of the character while it rides an egg", function()
			local session, parts = startClient()
			parts.player:SetAttribute("Flying", true)
			session:renderFrame(1 / 60)
			expect.truthy(flyVelocity(parts))
			local egg = eggData(session, 1, 1, "Common")
			session:fromServer("EggSpawned", egg)
			startRide(session, egg)
			session:renderFrame(1 / 60)
			expect.equal(flyVelocity(parts), nil, "the ride holds the character, not flight")
		end)
	end)

	-- The shop panel's scrolling body, and a button's text.
	local function shopBody(parts)
		return hud(parts).ShopPanel.Body.Scroll
	end
	local function buttonText(button)
		return button.Face.Label.Text
	end

	describe("Client: hub stations", function()
		local function layoutOf(session)
			return session:require(session:service("ReplicatedStorage").Shared.HubLayout)
		end

		-- Stands the character beside a station and uses its prompt. (A key that is not a station's is tried from
		-- beside the Sell stall.)
		local function useStation(session, parts, key)
			local stations = layoutOf(session).STATIONS
			local station = stations[key] or stations.Sell
			parts.root.CFrame = roblox.CFrame.new(station.x + 4, 13, station.z + 4)
			local prompt = roblox.Instance.new("ProximityPrompt")
			prompt:SetAttribute("Station", key)
			session:fire(session:service("ProximityPromptService"), "PromptTriggered", prompt, parts.player)
			session:heartbeat(1 / 60)
			session:renderFrame(1 / 60)
		end

		local function click(session, button)
			session:fire(button, "Activated")
			session:renderFrame(1 / 60)
		end

		local function rows(panel)
			return panel.Body.Scroll
		end

		it("opens a station's panel from its prompt and closes it when the player walks away", function()
			local session, parts = startClient()
			local root = hud(parts)
			expect.equal(root.Trails.Visible, false)

			useStation(session, parts, "Trails")
			expect.equal(root.Trails.Visible, true)
			expect.equal(root.Sell.Visible, false)
			expect.equal(root.Fuse.Visible, false)
			expect.equal(root.Backdrop.Visible, true, "the world is dimmed behind it")
			-- Its own square red close button closes it.
			click(session, root.Trails.TitleBar.Close)
			expect.equal(root.Trails.Visible, false)
			useStation(session, parts, "Trails")
			expect.equal(root.Trails.Visible, true)

			parts.root.CFrame = roblox.CFrame.new(0, 13, 0)
			session:heartbeat(1 / 60)
			expect.equal(root.Trails.Visible, false)

			-- The close button works too, and prompts that are not stations are ignored.
			useStation(session, parts, "Sell")
			expect.equal(root.Sell.Visible, true)
			click(session, root.Sell.TitleBar.Close)
			expect.equal(root.Sell.Visible, false)
			useStation(session, parts, "Nothing")
			for _, name in { "Trails", "Sell", "Fuse" } do
				expect.equal(root[name].Visible, false, name)
			end
		end)

		it("shows each trail's price, and whether it is owned or equipped", function()
			local session, parts = startClient()
			local panel = hud(parts).Trails
			useStation(session, parts, "Trails")
			local list = rows(panel)
			local leaf = list.Leaf.Action
			expect.equal(list.Leaf.TrailName.Text, "Leaf Trail")
			expect.truthy(string.find(list.Leaf.Boost.Text, "x1.5</font> Stamina", 1, true), list.Leaf.Boost.Text)
			-- "Lvl 1 Common", the rarity word in its colour.
			local level = list.Leaf.Rarity.Text
			expect.truthy(string.find(level, "Lvl 1 <font", 1, true) and string.find(level, ">Common<", 1, true), level)
			expect.truthy(string.find(list.Rainbow.Rarity.Text, "Lvl 11 ", 1, true), list.Rainbow.Rarity.Text)
			-- A grid of little squares on the card and in its cream picture box, with sparkles behind the runner.
			expect.truthy(list.Leaf.Frame:FindFirstChild("Grid"), "the card's squares")
			expect.truthy(list.Leaf.PictureBox:FindFirstChild("Grid") and list.Leaf.PictureBox.Sparkle1, "the box")
			expect.truthy(list.Leaf.Frame.BackgroundColor3 ~= list.Bubble.Frame.BackgroundColor3, "own colours")
			-- The Eternal card's rainbow turns while the panel is open.
			local turned = list.Rainbow.Frame.UIGradient.Rotation
			session:renderFrame(0.5)
			expect.truthy(list.Rainbow.Frame.UIGradient.Rotation ~= turned, "the rainbow turns")
			-- The nine trails and the packs' two, cheapest first, each with a 3D picture of a runner and its trail;
			-- the plain first trail has no particles in it.
			expect.equal(list.Molten.LayoutOrder, 5, "the x5 Molten Trail sits between the x4 and x6 trails")
			expect.equal(list.Crystal.LayoutOrder, 7)
			expect.equal(list.Rainbow.LayoutOrder, 11)
			local cards = 0
			for _, child in list:GetChildren() do
				if child:IsA("Frame") and child:FindFirstChild("Picture") then
					cards += 1
					expect.equal(child.Picture.ClassName, "ViewportFrame")
					expect.equal(#child.Picture.Runner:GetChildren(), 6, "torso, head, two arms, two legs")
					-- Every block outlined along its 12 edges, and an aura round it: a band hugging the figure (an
					-- outline copy and a bright copy of each block) and tongues of flame.
					expect.equal(#child.Picture.Outline:GetChildren(), 6 * 12, child.Name .. " outline")
					local band, flames = 0, 0
					for _, part in child.Picture.Aura:GetChildren() do
						if part.Name == "Band" then
							band += 1
						elseif part.Name == "Flame" then
							flames += 1
						end
					end
					expect.equal(band, 6 * 2, child.Name .. " aura band")
					expect.truthy(flames > 0, child.Name .. " flames")
				end
			end
			expect.equal(cards, 11)
			-- The packs' trails are for sale here too, like any other.
			expect.truthy(string.find(list.Molten.Rarity.Text, "Lvl 5 <font", 1, true), list.Molten.Rarity.Text)
			expect.truthy(string.find(list.Molten.Rarity.Text, ">Mythic<", 1, true), list.Molten.Rarity.Text)
			expect.equal(buttonText(list.Molten.Action), "$125K")
			expect.equal(buttonText(list.Crystal.Action), "$1M")
			expect.truthy(list.Leaf.Picture:FindFirstChild("Ribbon"), "the ribbon")
			expect.falsy(list.Leaf.Picture:FindFirstChild("Speck1"), "no particles")
			expect.truthy(list.Rainbow.Picture:FindFirstChild("Halo") and list.Rainbow.Picture.Speck1, "the works")
			expect.equal(buttonText(leaf), "$100")
			expect.equal(buttonText(list.Rainbow.Action), "$750M")
			local tooExpensive = leaf.Face.BackgroundColor3

			session:fromServer("DollarsChanged", 600, 0)
			session:renderFrame(1 / 60)
			expect.truthy(leaf.Face.BackgroundColor3 ~= tooExpensive, "affordable trails light up")

			session:fromServer("TrailsUpdated", { "Leaf" }, "Leaf")
			session:renderFrame(1 / 60)
			expect.equal(buttonText(leaf), "Equipped")
			expect.equal(buttonText(list.Sunbeam.Action), "$1K")
			-- Like the reference, the panel has no line of small print under the cards.
			expect.falsy(panel:FindFirstChild("Footer"))
			expect.equal(panel.TitleBar.Title.Text, "TRAILS")

			session:fromServer("TrailsUpdated", { "Leaf", "Sunbeam" }, "Sunbeam")
			session:renderFrame(1 / 60)
			expect.equal(buttonText(leaf), "Equip")
			expect.equal(buttonText(list.Sunbeam.Action), "Equipped")
			-- The card being worn has a thicker, gold outline.
			expect.equal(list.Sunbeam.Frame.UIStroke.Thickness, 5)
			expect.equal(list.Leaf.Frame.UIStroke.Thickness, 3)
			expect.truthy(list.Sunbeam.Frame.UIStroke.Color ~= list.Leaf.Frame.UIStroke.Color, "gold, not navy")
		end)

		it("asks the server to buy and equip trails, and says how it went", function()
			local session, parts = startClient()
			local list = rows(hud(parts).Trails)
			useStation(session, parts, "Trails")
			session.invokeHandlers.BuyTrail = function(trailId)
				if trailId == "Rainbow" then
					return false, "NotEnoughDollars"
				end
				return true, "BoughtAndEquipped"
			end
			session.invokeHandlers.EquipTrail = function()
				return true, "Equipped"
			end

			click(session, list.Sunbeam.Action)
			expect.equal(session:lastSent("BuyTrail", "server").args[1], "Sunbeam")
			expect.equal(hud(parts).Toast.Text, "Sunbeam Trail equipped! Stamina x2")

			click(session, list.Rainbow.Action)
			expect.equal(hud(parts).Toast.Text, "Not enough dollars")

			-- Owned trails are equipped instead of bought; the one already equipped does nothing.
			session:fromServer("TrailsUpdated", { "Leaf", "Sunbeam" }, "Sunbeam")
			session:renderFrame(1 / 60)
			click(session, list.Leaf.Action)
			expect.equal(session:lastSent("EquipTrail", "server").args[1], "Leaf")
			click(session, list.Sunbeam.Action)
			expect.equal(#session:sent("EquipTrail", "server"), 1)
			expect.equal(#session:sent("BuyTrail", "server"), 2)
		end)

		it("welcomes a player back with their offline earnings, to claim or triple", function()
			local session, parts = startClient()
			local root = hud(parts)
			expect.equal(root.WelcomeBack.Visible, false)
			session:fromServer("OfflineEarnings", { amount = 153.5e9, away = 3 * 3600 })
			session:renderFrame(1 / 60)
			local card = root.WelcomeBack.Card
			expect.equal(root.WelcomeBack.Visible, true)
			expect.equal(card.Heading.Text, "OFFLINE EARNINGS:")
			expect.equal(card.Amount.Text, "$153B")
			expect.equal(card.Away.Text, "You were away 3h 0m (your first hour counts)")
			expect.truthy(string.find(card.Price.Label.Text, "49", 1, true), card.Price.Label.Text)
			expect.equal(buttonText(card.ClaimTriple), "Claim x3")
			-- Claim x3 asks the server for Roblox's purchase prompt; the popup stays until the purchase goes through.
			click(session, card.ClaimTriple)
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "OfflineTriple")
			expect.equal(root.WelcomeBack.Visible, true)
			-- Claim! takes them at x1 and closes it.
			click(session, card.Claim)
			expect.equal(#session:sent("ClaimOffline", "server"), 1)
			expect.equal(root.WelcomeBack.Visible, false)
			-- So does the close button.
			session:fromServer("OfflineEarnings", { amount = 500, away = 600 })
			session:renderFrame(1 / 60)
			expect.equal(card.Away.Text, "Your pets earned this in the 10m you were away")
			session:fromServer("OfflineEarnings", { amount = 50, away = 12 })
			session:renderFrame(1 / 60)
			expect.equal(card.Away.Text, "Your pets earned this in the 12s you were away", "a quick rejoin")
			click(session, card.TitleBar.Close)
			expect.equal(#session:sent("ClaimOffline", "server"), 2)
			expect.equal(root.WelcomeBack.Visible, false)
			-- The server closes it once a Claim x3 purchase has paid.
			session:fromServer("OfflineEarnings", { amount = 500, away = 600 })
			session:renderFrame(1 / 60)
			expect.equal(root.WelcomeBack.Visible, true)
			session:fromServer("OfflineEarnings", nil)
			session:renderFrame(1 / 60)
			expect.equal(root.WelcomeBack.Visible, false)
		end)

		-- The inventory the Sell stall and fuse machine tests use: `pets` and `eggs` as the server sends them.
		local function sendInventory(session, pets, eggs, mount)
			session:fromServer("InventoryChanged", {
				eggs = eggs or {},
				hatching = {},
				pets = pets or {},
				penLevel = 1,
				eggCapacity = 2,
				petCapacity = 10,
				mount = mount or "",
			})
			session:renderFrame(1 / 60)
		end

		local function petOf(uid, kind, zone, rarity, egg, fields)
			local pet = {
				uid = uid,
				kind = kind,
				egg = egg,
				zone = zone,
				rarity = rarity,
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

		it("shows the Sell stall as cards to pick and sells the picked ones together", function()
			local session, parts = startClient()
			local panel = hud(parts).Sell
			useStation(session, parts, "Sell")
			sendInventory(session, {
				petOf("p1", "Fox", 1, "Uncommon", "Foxtail"),
				petOf("p2", "Bear", 1, "Epic", "Bear", { inPen = true }),
				petOf("p3", "Owl", 1, "Rare", "Toadstool"),
				petOf("p4", "MossStag", 1, "Legendary", "MossStag"),
			}, {
				{ uid = "a", zone = 2, rarity = "Mythic", kind = "Sphinx", kg = 50000, claimedAt = 0 },
				{ uid = "b", zone = 1, rarity = "Common", kind = "Leafy", kg = 50000, claimedAt = 0 },
			}, "p3")
			local cards = panel.Body.Scroll
			local footer = panel.Body.Footer
			local tabs = panel.Body.Tabs
			-- The Pets tab first: pets out of the pen; never pets in the pen or the one ridden, and no eggs.
			expect.equal(panel.TitleBar.Title.Text, "Sell Pets")
			expect.equal(tabs.PetsTab.Label.Text, "Pets (2)")
			expect.equal(tabs.EggsTab.Label.Text, "Eggs (2)")
			expect.equal(panel.Body.Empty.Visible, false)
			expect.truthy(cards:FindFirstChild("Pet_p1") and cards:FindFirstChild("Pet_p4"), "pets out of the pen")
			expect.falsy(cards:FindFirstChild("Egg_a"), "eggs are on their own tab")
			expect.falsy(cards:FindFirstChild("Pet_p2"), "the pen pet")
			expect.falsy(cards:FindFirstChild("Pet_p3"), "the ridden pet")
			local fox = cards.Pet_p1
			expect.equal(fox.PetName.Text, "Fox")
			expect.equal(fox.Income.Text, "$1.6/s")
			expect.equal(fox.Price.Value.Text, "$240")
			expect.truthy(string.find(fox.Tags.Text, "UNCOMMON", 1, true), fox.Tags.Text)
			expect.truthy(string.find(fox.Tags.Text, "NORMAL", 1, true), "its size")
			-- By value: the Moss Stag ($975) before the Fox ($240).
			expect.truthy(cards.Pet_p4.LayoutOrder < fox.LayoutOrder, "dearest first")

			-- Tapping cards picks them: a green tick, the total, and the count on the button.
			expect.equal(footer.SellButton.Label.Text, "Sell (0)")
			click(session, fox)
			expect.equal(fox.Tick.Visible, true)
			expect.equal(footer.Total.Text, "$240")
			expect.equal(footer.SellButton.Label.Text, "Sell (1)")
			click(session, panel.Body.Side.SelectAll)
			expect.equal(footer.SellButton.Label.Text, "Sell (2)")
			expect.equal(panel.Body.Side.SelectAll.Box.Mark.Visible, true)
			click(session, panel.Body.Side.SelectAll)
			expect.equal(footer.SellButton.Label.Text, "Sell (0)")
			expect.equal(footer.Total.Text, "$0")

			-- The Eggs tab: only eggs, and changing tab drops the picks.
			click(session, fox)
			click(session, tabs.EggsTab)
			expect.equal(panel.TitleBar.Title.Text, "Sell Eggs")
			expect.equal(footer.SellButton.Label.Text, "Sell (0)", "picks dropped")
			expect.truthy(cards:FindFirstChild("Egg_a") and cards:FindFirstChild("Egg_b"), "eggs")
			expect.falsy(cards:FindFirstChild("Pet_p1"), "pets are on their own tab")
			expect.equal(cards.Egg_a.Income.Text, "EGG")
			expect.equal(cards.Egg_a.Price.Value.Text, "$900")
			-- By value the Sphinx Egg ($900) before the Leafy Egg ($25), and by rarity too (Mythic).
			expect.truthy(cards.Egg_a.LayoutOrder < cards.Egg_b.LayoutOrder, "dearest first")
			click(session, panel.Body.Side.Rarity)
			expect.truthy(cards.Egg_a.LayoutOrder < cards.Egg_b.LayoutOrder, "rarest first")

			click(session, cards.Egg_b)
			session.invokeHandlers.SellItems = function(pets, eggs)
				return #pets + #eggs, 25
			end
			click(session, footer.SellButton)
			local request = session:lastSent("SellItems", "server")
			expect.equal(#request.args[1], 0)
			expect.equal(request.args[2][1], "b")
			expect.equal(hud(parts).Toast.Text, "Sold 1 item for $25!")
			expect.equal(footer.SellButton.Label.Text, "Sell (0)", "picks cleared")

			-- With nothing left to sell, the panel says so.
			sendInventory(session, {}, {})
			expect.equal(panel.Body.Empty.Visible, true)
			expect.equal(panel.Body.Empty.Text, "No eggs to sell yet! Eggs you are carrying show up here.")
			click(session, tabs.PetsTab)
			expect.falsy(cards:FindFirstChild("Pet_p1"), "sold cards are gone")
		end)

		it("fills the fuse machine's three slots from a picker, shows the odds, and fuses", function()
			local session, parts = startClient()
			local panel = hud(parts).Fuse
			useStation(session, parts, "Fuse")
			sendInventory(session, {
				petOf("f1", "Fox", 1, "Uncommon", "Foxtail", { variant = "Gold" }),
				petOf("f2", "Fox", 1, "Uncommon", "Foxtail"),
				petOf("f3", "Fox", 1, "Uncommon", "Foxtail"),
				petOf("b1", "Bunny", 1, "Common", "Cottontail"),
				petOf("f4", "Fox", 1, "Uncommon", "Foxtail", { inPen = true }),
			})
			local body = panel.Body
			expect.equal(panel.Visible, true)
			expect.equal(panel.TitleBar.Title.Text, "Fuse Machine")
			expect.truthy(string.find(body.Heading.Text, "same Pets to Fuse", 1, true), body.Heading.Text)
			expect.equal(body.FuseButton.Label.Text, "3 Pets Left")
			expect.equal(body.Slot1.Label.Text, "Empty")
			expect.equal(body.Slot1.Fits.Text, "ANY SIZE")
			-- The card beside the machine goes once read.
			expect.equal(panel.Explainer.Visible, true)
			click(session, panel.Explainer.Ok)
			expect.equal(panel.Explainer.Visible, false)

			-- "+" opens the picker: the pets out of the pen.
			click(session, body.Slot1.Add)
			local picker = body.Picker
			expect.equal(picker.Visible, true)
			for _, uid in { "f1", "f2", "f3", "b1" } do
				expect.truthy(picker.Scroll:FindFirstChild("Pet_" .. uid), uid)
			end
			expect.falsy(picker.Scroll:FindFirstChild("Pet_f4"), "not a pen pet")
			click(session, picker.Scroll.Pet_f1)
			expect.equal(picker.Visible, false)
			expect.equal(body.Slot1.Label.Text, "Fox")
			expect.equal(body.Slot1.Fits.Text, "NORMAL")
			expect.equal(body.FuseButton.Label.Text, "2 Pets Left")
			-- Then only the same kind, and not the one already in.
			click(session, body.Slot2.Add)
			expect.falsy(picker.Scroll:FindFirstChild("Pet_b1"), "another kind")
			expect.falsy(picker.Scroll:FindFirstChild("Pet_f1"), "already in")
			click(session, picker.Scroll.Pet_f2)
			click(session, body.Slot3.Add)
			click(session, picker.Scroll.Pet_f3)
			expect.equal(body.FuseButton.Label.Text, "Fuse!")
			local odds = body.Result.Odds
			expect.equal(odds.Visible, true)
			expect.truthy(string.find(odds.Text, "BIG</font> 100%", 1, true), odds.Text)
			expect.truthy(string.find(odds.Text, "GOLD</font> 33%", 1, true), odds.Text)
			-- Tapping a full slot takes its pet out.
			click(session, body.Slot3)
			expect.equal(body.Slot3.Label.Text, "Empty")
			click(session, body.Slot3.Add)
			click(session, picker.Scroll.Pet_f3)

			session.invokeHandlers.FusePets = function(_uids)
				return true, { kind = "Foxtail", zone = 1, rarity = "Uncommon", kg = 200000 }
			end
			click(session, body.FuseButton)
			local request = session:lastSent("FusePets", "server")
			expect.equal(#request.args[1], 3)
			expect.equal(request.args[1][1], "f1")
			expect.truthy(string.find(hud(parts).Toast.Text, "Fused!", 1, true), hud(parts).Toast.Text)
			expect.equal(body.Slot1.Label.Text, "Empty", "the slots empty again")
			expect.equal(body.Result.Egg.Visible, true, "the egg it made shows in the box")

			-- A refusal says why.
			session.invokeHandlers.FusePets = function()
				return false, "InPen"
			end
			for index, uid in { "f1", "f2", "f3" } do
				click(session, body["Slot" .. index].Add)
				click(session, picker.Scroll["Pet_" .. uid])
			end
			click(session, body.FuseButton)
			expect.equal(hud(parts).Toast.Text, "Take the pets out of your pen first")
		end)
	end)

	describe("Client: Index", function()
		local function click(session, button)
			session:fire(button, "Activated")
			session:renderFrame(1 / 60)
		end

		it("opens from its tab, shows found pets and their rewards, and claims them", function()
			local session, parts = startClient()
			local root = hud(parts)
			local state = { discovered = { "Fox/Normal", "Squirrel/Gold" }, claimed = { "pet:Squirrel" } }
			session.invokeHandlers.GetIndex = function()
				return state
			end
			session.invokeHandlers.ClaimIndex = function(key)
				state = { discovered = state.discovered, claimed = { "pet:Squirrel", key } }
				return true, { dollars = 160, stamina = 8, count = 1 }, state
			end
			click(session, root.Tabs.Index)
			expect.equal(root.Index.Visible, true)
			expect.equal(root.Index.TitleBar.Title.Text, "Pet Index")
			-- It asks the server again a moment after opening.
			task.wait(0.7)
			session:renderFrame(1 / 60)

			local forest = root.Index.Body.Scroll.Page_Forest
			expect.equal(forest.ZoneCard.ZoneName.Text, "Forest")
			expect.equal(forest.Pets.Pet_Fox.PetName.Text, "Fox")
			expect.equal(forest.Pets.Pet_Bunny.PetName.Text, "???", "not found yet")
			expect.equal(forest.Pets.Pet_Fox.Waiting.Visible, true, "its reward waits")
			expect.equal(forest.Pets.Pet_Squirrel.Waiting.Visible, false, "claimed")
			expect.equal(forest.ZoneCard.Complete.Claim.Label.Text, "FIND ALL")
			-- Like the owner's references: square cards four to a row, criss-crossed with thin lines, and under them
			-- a green bar of how many of the page's pets are found.
			expect.equal(forest.Pets.UIGridLayout.CellSize.X.Scale, 0.25)
			expect.equal(#forest.Pets.Pet_Fox.Pattern:GetChildren(), 6)
			expect.equal(forest.Bar.Label.Text, "2/8")
			expect.equal(forest.Bar.Fill.Size.X.Scale, 0.25)
			expect.equal(root.Index.Body.Scroll.Page_Desert.Bar.Fill.Visible, false, "none found there")
			expect.truthy(root.Index.Body.Scroll:FindFirstChild("Page_GolemEgg"), "the Golem Egg's page")
			expect.truthy(
				string.find(root.Index.Body.Progress.Track.Label.Text, "Unlocked: 2/", 1, true),
				root.Index.Body.Progress.Track.Label.Text
			)
			expect.equal(root.Tabs.Index.Badge.Visible, true)
			expect.equal(root.Tabs.Index.Badge.Count.Text, "1")
			expect.equal(root.Index.TitleBar.ClaimAll.Label.Text, "CLAIM ALL (1)")

			click(session, forest.Pets.Pet_Fox)
			local detail = root.Index.Body.Detail
			expect.equal(detail.Card.PetName.Text, "Fox")
			expect.equal(detail.Card.Rarity.Text, "Uncommon")
			expect.equal(detail.Card.Income.Text, "$1.6/s")
			expect.equal(detail.Card.Mutations.Count.Text, "MUTATIONS 1/4")
			expect.equal(detail.Rewards.Tiles.Cash.Amount.Text, "$160")
			expect.equal(detail.Rewards.Tiles.Stamina.Amount.Text, "+8")
			expect.equal(detail.Rewards.Claim.Label.Text, "CLAIM!")
			click(session, detail.Rewards.Claim)
			expect.equal(session:lastSent("ClaimIndex", "server").args[1], "pet:Fox")
			expect.equal(detail.Rewards.Claim.Label.Text, "CLAIMED!")
			expect.equal(root.Toast.Text, "+$160 and +8 Max Stamina!")
			expect.equal(root.Tabs.Index.Badge.Visible, false, "nothing left to claim")

			click(session, forest.Pets.Pet_Bunny)
			expect.equal(detail.Card.PetName.Text, "???")
			expect.equal(detail.Rewards.Claim.Label.Text, "NOT FOUND")
			click(session, root.Index.TitleBar.Close)
			expect.equal(root.Index.Visible, false)
		end)

		it("names each zone's saddle with its rarity, and equips it from the claimed page's button", function()
			local session, parts = startClient()
			local root = hud(parts)
			local state = {
				discovered = {},
				claimed = { "page:Forest", "page:Desert" },
				saddles = { "Desert", "Forest" },
				saddle = "Forest",
			}
			session.invokeHandlers.GetIndex = function()
				return state
			end
			session.invokeHandlers.EquipSaddle = function(id)
				state = { discovered = {}, claimed = state.claimed, saddles = state.saddles, saddle = id }
				return true, state
			end
			click(session, root.Tabs.Index)
			task.wait(0.7)
			session:renderFrame(1 / 60)
			local scroll = root.Index.Body.Scroll
			local forest, desert = scroll.Page_Forest.ZoneCard, scroll.Page_Desert.ZoneCard
			expect.equal(forest.Saddle.Text, "+ Forest Saddle\nCOMMON +5% ⚡")
			expect.equal(desert.Saddle.Text, "+ Desert Saddle\nUNCOMMON +10% ⚡")
			expect.falsy(scroll.Page_GolemEgg.ZoneCard:FindFirstChild("Saddle"), "the Giants Egg gives none")
			-- A small picture of each saddle beside its button.
			expect.truthy(forest.Complete:FindFirstChild("SaddlePicture"), "the Forest Saddle's picture")
			expect.falsy(scroll.Page_GolemEgg.ZoneCard.Complete:FindFirstChild("SaddlePicture"))
			expect.equal(forest.Complete.Claim.Label.Text, "EQUIPPED!")
			expect.equal(desert.Complete.Claim.Label.Text, "EQUIP!")
			expect.equal(scroll.Page_Snow.ZoneCard.Complete.Claim.Label.Text, "FIND ALL")
			click(session, desert.Complete.Claim)
			expect.equal(session:lastSent("EquipSaddle", "server").args[1], "Desert")
			expect.equal(desert.Complete.Claim.Label.Text, "EQUIPPED!")
			expect.equal(forest.Complete.Claim.Label.Text, "EQUIP!")
			expect.truthy(string.find(root.Toast.Text, "Desert Saddle on!", 1, true), root.Toast.Text)
			-- Tapping the one on takes it off.
			click(session, desert.Complete.Claim)
			expect.equal(session:lastSent("EquipSaddle", "server").args[1], "")
			expect.equal(desert.Complete.Claim.Label.Text, "EQUIP!")
		end)

		it("shows each zone's painted picture on its card, in place of its egg", function()
			local session, parts = startClient()
			local root = hud(parts)
			session.invokeHandlers.GetIndex = function()
				return { discovered = {}, claimed = {} }
			end
			click(session, root.Tabs.Index)
			local card = root.Index.Body.Scroll.Page_Forest.ZoneCard
			expect.falsy(card:FindFirstChild("Emblem"), "no egg any more")
			-- A painted picture of the zone fills the card (Config/Index.PAINTINGS; painted, not 3D, decided
			-- 1 Dec 2026), darkening towards the foot, under the name and the box. No 3D view is made.
			local Index = session:require(session:service("ReplicatedStorage").Shared.Config.Index)
			expect.equal(Index.PICTURES, "Painted")
			expect.equal(card.Painting.Image, Index.PAINTINGS.Forest)
			expect.equal(card.Painting.ScaleType, roblox.Enum.ScaleType.Crop)
			expect.equal(card.Painting.Visible, true)
			expect.falsy(card:FindFirstChild("Scene"), "no 3D view")
			expect.truthy(card.Shade.ZIndex > card.Painting.ZIndex and card.Complete.ZIndex > card.Shade.ZIndex)
			for _, page in session:require(session:service("ReplicatedStorage").Shared.Collection).Pages do
				expect.truthy(string.match(Index.PAINTINGS[page.id] or "", "^rbxassetid://%d+$"), `{page.id} painted`)
				expect.truthy(root.Index.Body.Scroll[`Page_{page.id}`].ZoneCard:FindFirstChild("Painting"), page.id)
			end
			-- The switch the owner compared the two with in Studio is gone.
			expect.falsy(root.Index.TitleBar:FindFirstChild("Pictures"))
			expect.truthy(root.Index.TitleBar:FindFirstChild("ClaimAll"))
		end)

		it("can still draw the shelved 3D view of a zone, under its sky", function()
			local session, parts = startClient()
			-- A stand-in for the scenes the server builds while Config/Index.PICTURES is "Views" (Map/IndexScenes):
			-- the Forest's, with its sky.
			local scenes = roblox.Instance.new("Folder")
			scenes.Name = "IndexScenes"
			local forestScene = roblox.Instance.new("Model")
			forestScene.Name = "Forest"
			local tree = roblox.Instance.new("Part")
			tree.Name = "Tree"
			tree.Parent = forestScene
			local skyTop, skyBottom = roblox.Color3.fromRGB(96, 178, 255), roblox.Color3.fromRGB(206, 236, 255)
			forestScene:SetAttribute("SkyTop", skyTop)
			forestScene:SetAttribute("SkyBottom", skyBottom)
			forestScene:SetAttribute("Eye", roblox.Vector3.new(0, 5, 0))
			forestScene:SetAttribute("Target", roblox.Vector3.new(0, 18, 100))
			forestScene:SetAttribute("FieldOfView", 44)
			forestScene.Parent = scenes
			scenes.Parent = session:service("ReplicatedStorage")

			-- The view as a card shows it (150 by 288, its bottom 101 behind the box), and one for a page with no scene
			-- yet.
			local Ui = session:service("StarterPlayer").StarterPlayerScripts.Client.Ui
			local ZonePictures = session:require(Ui.ZonePictures)
			local scope = session:require(Ui.UiState).scope
			local gui = roblox.Instance.new("ScreenGui")
			gui.Name = "Views"
			local view = ZonePictures.view(scope, {
				Name = "Scene",
				Scene = "Forest",
				Card = roblox.Vector2.new(150, 288),
				Bottom = 101,
			})
			view.Parent = gui
			local empty = ZonePictures.view(scope, {
				Name = "Empty",
				Scene = "Desert",
				Card = roblox.Vector2.new(150, 288),
				Bottom = 101,
			})
			empty.Parent = gui
			gui.Parent = parts.playerGui
			-- The pictures are looked at a few times a second.
			for _ = 1, 3 do
				session:renderFrame(0.25)
			end
			expect.truthy(view:IsA("ViewportFrame"), "a 3D picture filling the card")
			expect.equal(view.Visible, true)
			expect.truthy(view:FindFirstChild("Forest"), "the Forest's scene in it")
			-- A camera on it, standing on the path and looking down it into the zone; it takes in the scene's 44
			-- degrees above the "COMPLETE:" box, and more below, behind the box.
			local camera = view:FindFirstChildOfClass("Camera")
			expect.truthy(camera.CFrame.LookVector.Z > 0.8, "looking into the zone")
			expect.equal(camera.CFrame.Position, roblox.Vector3.new(0, 5, 0), "from where the scene says")
			expect.truthy(camera.FieldOfView > 44, `more than the shot, behind the box ({camera.FieldOfView})`)
			-- A page with no scene yet keeps an empty picture.
			expect.equal(#empty:GetChildren(), 2, "a camera and corners")
			-- The zone cards take their sky from the scenes (it shows behind a painting while it loads).
			local sky = hud(parts).Index.Body.Scroll.Page_Forest.ZoneCard.UIGradient.Color.Keypoints
			expect.equal(sky[1].Value, skyTop, "the Forest's sky at the top")
			expect.equal(sky[#sky].Value, skyBottom, "and at the horizon")
		end)
	end)

	describe("Client: Golem Egg", function()
		local function click(session, button)
			session:fire(button, "Activated")
			session:renderFrame(1 / 60)
		end

		it("sells the limited Golem Egg in the shop with each golem's chance, and shows what it opened into", function()
			local session, parts = startClient()
			local root = hud(parts)
			session:fire(root.Tabs.Shop, "Activated")
			session:renderFrame(1 / 60)
			local card = shopBody(parts).Featured.GolemEgg
			expect.equal(card.Visible, true)
			expect.equal(card.Header.Title.Text, "TITAN EGG")
			expect.equal(card.Header.Ribbon.Band.Label.Text, "★ LIMITED TIME! ★")
			expect.truthy(string.find(card.Header.Tagline.Text, "DIVINE", 1, true), card.Header.Tagline.Text)
			expect.truthy(string.find(card.Ends.Label.Text, "Ends in ", 1, true), card.Ends.Label.Text)
			expect.equal(card.New.Label.Text, "NEW!")
			local golems = card.Golems
			expect.equal(golems.Golem_CoralGolem.Chance.Label.Text, "45%")
			expect.equal(golems.Golem_ClockworkGolem.Chance.Label.Text, "5%")
			expect.equal(golems:FindFirstChild("Golem_ClockTowerTitan"), nil, "taken out again, 3 Dec 2026")
			expect.equal(golems:FindFirstChild("Golem_OrreryTitan"), nil)
			local fortress = golems.Golem_FortressGolem
			expect.equal(fortress.Chance.Label.Text, "1%")
			expect.equal(fortress.Banner.Label.Text, "★ DIVINE ★")
			expect.equal(fortress:FindFirstChild("Mutation"), nil, "the Divine titan is shown as it is, not Molten")
			expect.truthy(fortress.Size.Y.Offset > golems.Golem_CoralGolem.Size.Y.Offset, "the Divine is the big tile")
			-- The Molten mutation's own tile beside it, as big (3 Dec 2026): every titan in turn, Molten, at its 1%.
			local molten = golems.Mutation_Molten
			expect.truthy(molten.LayoutOrder > fortress.LayoutOrder, "after the Fortress Titan")
			expect.equal(molten.Size, fortress.Size)
			expect.equal(molten.Banner.Label.Text, "★ MOLTEN ★")
			expect.equal(molten.Chance.Label.Text, "1%")
			local sharedFolder = session:service("ReplicatedStorage").Shared
			local GolemEgg = session:require(sharedFolder.Config.GolemEgg)
			local PetModels = session:require(sharedFolder.PetModels)
			local titanNames = {}
			for _, entry in GolemEgg.pets do
				titanNames[PetModels.describe(entry.pet).name] = true
			end
			expect.truthy(titanNames[molten.NameBand.GolemName.Text], molten.NameBand.GolemName.Text)
			-- Seven tiles are drawn a little smaller to fit the card the six were laid out for.
			local rowScale = golems:FindFirstChildOfClass("UIScale")
			expect.truthy(
				rowScale and rowScale.Scale < 0.85 and rowScale.Scale > 0.8,
				"the row is drawn a little smaller"
			)
			expect.truthy(string.find(card.Buy.GolemEgg50.Buy.Label.Text, "3150", 1, true))
			expect.truthy(string.find(card.Buy.GolemEgg50.Was.Text, "4,950", 1, true))
			expect.equal(card.Buy.GolemEgg50.Save.Label.Text, "SAVE 36%")
			expect.truthy(string.find(card.Buy.GolemEgg1.Buy.Label.Text, "90", 1, true))
			expect.equal(card.Buy.GolemEgg10.Buy.Count.Text, "10 EGGS")
			expect.truthy(card.LayoutOrder < shopBody(parts).Featured.StickUpgrade.LayoutOrder, "first in Featured")

			-- Tapping a golem stands it on the pedestal in place of the egg; tapping the pedestal brings the egg back.
			expect.equal(card.Pedestal.Caption.Visible, false)
			click(session, fortress)
			expect.equal(card.Pedestal.Caption.Visible, true)
			expect.equal(card.Pedestal.Caption.GolemName.Text, "Fortress Titan")
			expect.truthy(string.find(card.Pedestal.Caption.Odds.Text, "DIVINE", 1, true))
			-- Tapping the Molten tile stands the titan it shows on the pedestal, Molten, with the mutation's chance.
			click(session, molten)
			expect.equal(card.Pedestal.Caption.GolemName.Text, "Molten " .. molten.NameBand.GolemName.Text)
			expect.truthy(string.find(card.Pedestal.Caption.Odds.Text, "MOLTEN</font>  1%", 1, true))
			click(session, card.Pedestal)
			expect.equal(card.Pedestal.Caption.Visible, false)

			click(session, card.Buy.GolemEgg10.Buy)
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "GolemEgg10")
			click(session, card.Buy.GolemEgg3.Gift)
			expect.equal(root.Toast.Text, "Gifting is coming soon!")

			-- Opening: the egg shakes first, then what came out, the rarest first.
			session:fromServer("GolemEggsOpened", {
				{ uid = "g1", kind = "CoralGolem", variant = "Normal", rarity = "Mythic" },
				{ uid = "g2", kind = "CoralGolem", variant = "Normal", rarity = "Mythic" },
				{ uid = "g3", kind = "FortressGolem", variant = "Molten", rarity = "Divine" },
			})
			session:renderFrame(1 / 60)
			local opened = root.GolemEggsOpened
			expect.equal(opened.Visible, true)
			expect.equal(opened.Egg.Visible, true, "the egg shakes")
			expect.equal(opened.Card.Visible, false)
			task.wait(1.7)
			session:renderFrame(1 / 60)
			expect.equal(opened.Egg.Visible, false)
			expect.equal(opened.Card.Visible, true)
			expect.equal(opened.Card.Heading.Text, "3 TITAN EGGS OPENED!")
			expect.equal(opened.Card.BestName.Text, "Molten Fortress Titan")
			expect.equal(opened.Card.BestRarity.Text, "DIVINE!")
			local coral = opened.Card.Golems["Golem_CoralGolem/Normal"]
			expect.equal(coral.Count.Text, "x2")
			expect.equal(opened.Card.Golems["Golem_FortressGolem/Molten"].Count.Visible, false)
			expect.truthy(
				opened.Card.Golems["Golem_FortressGolem/Molten"].LayoutOrder < coral.LayoutOrder,
				"the rarest first"
			)
			click(session, opened.Card.Awesome)
			expect.equal(opened.Visible, false)
		end)
	end)

	describe("Client: shop", function()
		it("opens and closes from the Shop tab, the close button, and the backdrop", function()
			local session, parts = startClient()
			local root = hud(parts)
			session:fire(root.Tabs.Shop, "Activated")
			expect.equal(root.ShopPanel.Visible, true)
			expect.equal(root.Backdrop.Visible, true)
			session:fire(root.ShopPanel.TitleBar.Close, "Activated")
			expect.equal(root.ShopPanel.Visible, false)

			session:fire(root.Tabs.Shop, "Activated")
			session:fire(root.Backdrop, "Activated")
			expect.equal(root.ShopPanel.Visible, false)

			-- A click on the panel itself reaches the backdrop too, but leaves the panel open (fixed 30 Nov 2026);
			-- only a click outside it closes it.
			session:fire(root.Tabs.Shop, "Activated")
			root.ShopPanel.AbsolutePosition = Vector2.new(300, 100)
			root.ShopPanel.AbsoluteSize = Vector2.new(600, 500)
			session:fire(root.Backdrop, "Activated", { Position = Vector3.new(400, 300, 0) })
			expect.equal(root.ShopPanel.Visible, true, "clicked on the panel")
			session:fire(root.Backdrop, "Activated", { Position = Vector3.new(100, 300, 0) })
			expect.equal(root.ShopPanel.Visible, false, "clicked outside it")

			-- The Settings tab swaps one panel for the other; pressing it again closes it.
			session:fire(root.Tabs.Shop, "Activated")
			session:fire(root.Tabs.Settings, "Activated")
			expect.equal(root.ShopPanel.Visible, false)
			expect.equal(root.SettingsPanel.Visible, true)
			session:fire(root.Tabs.Settings, "Activated")
			expect.equal(root.SettingsPanel.Visible, false)
		end)

		it("opens at the right section from the + next to dollars and stamina", function()
			local session, parts = startClient()
			local root = hud(parts)
			local chips = root.ShopPanel.Body.Sections
			-- The packs come first, so their chip starts lit.
			local packsColor = chips.Packs.Face.BackgroundColor3
			expect.truthy(packsColor ~= chips.Featured.Face.BackgroundColor3, "Packs chip lit")
			session:fire(root.Wallet.Dollars.Content.Add, "Activated")
			expect.equal(root.ShopPanel.Visible, true)
			task.wait(0.1)
			expect.truthy(chips.Dollars.Face.BackgroundColor3 ~= chips.Luck.Face.BackgroundColor3, "Dollars chip lit")
			expect.truthy(chips.Packs.Face.BackgroundColor3 ~= packsColor, "Packs chip no longer lit")
			expect.truthy(root.Wallet.FriendBoost.Content:FindFirstChild("Add"), "the Friend Boost's + is there")
		end)

		it("lists every item with its price, and asks the server to buy it", function()
			local session, parts = startClient()
			local body = shopBody(parts)
			local robux = utf8.char(0xE002)

			local dollars = body.Dollars.Grid.Dollars1
			expect.equal(dollars.Title.Text, "+$5K")
			expect.equal(buttonText(dollars.Buy), robux .. " 39")
			session:fire(dollars.Buy, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "Dollars1")

			expect.truthy(body.Stamina.Grid.Stamina3.Badge, "best value tag")
			expect.equal(body.Luck.Grid.Luck2.Badge.Label.Text, "15 MIN")

			local pen = body.Featured.PenUpgrade
			expect.equal(pen.Current.Level.Text, "LEVEL 1")
			expect.equal(pen.Next.Level.Text, "LEVEL 2")
			expect.equal(pen.Next.Capacity.Text, "11 pets")
			expect.equal(buttonText(pen.Buttons.BuyDollars), "750")
			session:fire(pen.Buttons.BuyDollars, "Activated")
			expect.equal(session:lastSent("BuyWithDollars", "server").args[1], "PenUpgrade")
			session:fire(pen.Buttons.BuyRobux, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "PenUpgrade")

			local pass = body.Passes.List.DoubleDollars
			expect.equal(pass.Owned.Visible, false)
			session:fire(pass.Buy, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "DoubleDollars")
		end)

		it("follows dollars, pen level, and passes from the server", function()
			local session, parts =
				startClient(nil, { shop = { dollars = 12500, penLevel = 3, passes = {}, luck = {} } })
			local root = hud(parts)
			local pen = shopBody(parts).Featured.PenUpgrade
			expect.equal(root.Wallet.Dollars.Content.Value.Text, "$12.5K")
			expect.equal(pen.Current.Level.Text, "LEVEL 3")
			expect.equal(buttonText(pen.Buttons.BuyDollars), "30K")

			session:fromServer("PlayerStateUpdated", { dollars = 0, penLevel = 9, passes = { "DoubleDollars" } })
			expect.equal(root.Wallet.Dollars.Content.Value.Text, "$0")
			expect.equal(pen.Headline.Text, "YOUR PEN IS MAXED!")
			expect.equal(pen.Buttons.Visible, false)
			expect.equal(pen.Next.Visible, false)
			local pass = shopBody(parts).Passes.List.DoubleDollars
			expect.equal(pass.Owned.Visible, true)
			expect.equal(pass.Buy.Visible, false)
		end)

		it("shows the stamina doubling, from x1 up to maxed out at x1024", function()
			local session, parts = startClient()
			local card = shopBody(parts).Stamina.StaminaDoubling
			local robux = utf8.char(0xE002)
			expect.equal(card.Multipliers.From.Text, "x1")
			expect.equal(card.Multipliers.To.Text, "x2")
			expect.equal(buttonText(card.Buy), robux .. " 3")
			session:fire(card.Buy, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "StaminaDoubling")

			session:fromServer("PlayerStateUpdated", { staminaMultiplier = 32 })
			expect.equal(card.Multipliers.From.Text, "x32")
			expect.equal(card.Multipliers.To.Text, "x64")
			expect.equal(buttonText(card.Buy), robux .. " 139", "the sixth step")
			expect.equal(card.Maxed.Visible, false)

			session:fromServer("PlayerStateUpdated", { staminaMultiplier = 1024 })
			expect.equal(card.Title.Text, "STAMINA MAXED OUT!")
			expect.equal(card.Multipliers.From.Text, "x1024")
			expect.equal(card.Multipliers.To.Visible, false)
			expect.equal(card.Buy.Visible, false)
			expect.equal(card.Maxed.Visible, true)
		end)

		it("keeps a quick-buy on top of the wallet naming the next stamina doubling, until it is maxed out", function()
			local session, parts = startClient()
			local deal = hud(parts).Wallet.StaminaDeal
			local button = deal.Button
			local robux = utf8.char(0xE002)
			session:renderFrame(1 / 60)
			expect.equal(deal.Visible, true)
			expect.equal(button.Banner.Title.Text, "x2 Stamina")
			expect.equal(button.Price.Text, `ONLY {robux}3`)
			session:fire(button, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "StaminaDoubling")

			-- Bought: it names the next step (decided 2 Dec 2026: "If someone bought the 2x, they should see it as 4x").
			session:fromServer("PlayerStateUpdated", { staminaMultiplier = 2 })
			expect.equal(button.Banner.Title.Text, "x4 Stamina")
			expect.equal(button.Price.Text, `ONLY {robux}9`)
			session:fromServer("PlayerStateUpdated", { staminaMultiplier = 32 })
			expect.equal(button.Banner.Title.Text, "x64 Stamina")
			expect.equal(button.Price.Text, `ONLY {robux}139`, "the sixth step")
			session:fromServer("PlayerStateUpdated", { staminaMultiplier = 512 })
			expect.equal(button.Banner.Title.Text, "x1024 Stamina", "the last step")
			session:fromServer("PlayerStateUpdated", { staminaMultiplier = 1024 })
			expect.equal(deal.Visible, false, "maxed out")
		end)

		it("shows how each purchase went", function()
			local session, parts = startClient()
			session:fromServer("PurchaseResult", "Dollars1", true, "+$5K!")
			expect.equal(hud(parts).Toast.Text, "+$5K!")
			expect.equal(hud(parts).Toast.Visible, true)
		end)

		it("counts down a server luck boost", function()
			local session, parts = startClient()
			local root = hud(parts)
			session:fromServer("LuckChanged", { { multiplier = 2, endsAt = session.clock + 90 } })
			session:renderFrame(1 / 60)
			expect.equal(root.Luck.Visible, true)
			expect.equal(root.Luck.Label.Text, "🍀 x2 LUCK  1:30")
			expect.equal(shopBody(parts).Luck.Grid.Luck2.Badge.Label.Text, "ON  1:30")
			expect.equal(shopBody(parts).Luck.Grid.Luck4.Badge.Label.Text, "15 MIN")

			session:renderFrame(1, 91)
			expect.equal(root.Luck.Visible, false)
			expect.equal(shopBody(parts).Luck.Grid.Luck2.Badge.Label.Text, "15 MIN")
		end)

		it("shows each pack with its pet, what is in it, what that is worth, and its price", function()
			local session, parts = startClient()
			local robux = utf8.char(0xE002)
			local packs = shopBody(parts).Packs.List
			local epic = packs.EpicPack
			expect.equal(epic.Info.Title.Text, "EPIC PACK")
			expect.equal(epic.Info.PetName.Text, "MOLTEN SABERTOOTH CAT")
			expect.equal(epic.Badge.Label.Text, "MOST POPULAR")
			local items = epic.Info.Items
			expect.equal(items.Pet.Value.Text, "$13K/s", "a pack pet weighs 1M kg, earning x2")
			expect.equal(items.Cash.Value.Text, "+$250K")
			expect.equal(items.Stamina.Value.Text, "x8")
			expect.equal(items.Stamina.Tag.Label.Text, "FOREVER")
			expect.equal(items.Trail.Value.Text, "MOLTEN")
			expect.equal(items.Revives.Value.Text, "+2")
			expect.falsy(items:FindFirstChild("Luck"), "no luck in the Epic Pack")
			expect.equal(packs.SuperPack.Info.Items.Luck.Tag.Label.Text, "15 MIN")
			expect.equal(epic.Info.Worth.Old.Text, `{robux} 326`)
			expect.equal(epic.Info.Discount.Label.Text, "-54%")
			expect.equal(buttonText(epic.Info.Buy), robux .. " 149")
			session:fire(epic.Info.Buy, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "EpicPack")

			-- Opening the shop puts each pack's pet on its card, turning.
			session:fire(hud(parts).Tabs.Shop, "Activated")
			session:renderFrame(1 / 60)
			expect.truthy(epic.PetView.World:FindFirstChild("SabertoothCat"), "the pet")
			expect.equal(epic.PetView.World.SabertoothCat:GetAttribute("Variant"), "Molten")
			expect.truthy(epic.PetView:FindFirstChildOfClass("Camera"), "a camera on it")

			session:fromServer("PlayerStateUpdated", { packs = { "EpicPack" }, revives = 1 })
			expect.equal(epic.Info.Owned.Visible, true)
			expect.equal(epic.Info.Buy.Visible, false)
			expect.equal(packs.SuperPack.Info.Buy.Visible, true)
			expect.equal(shopBody(parts).Revives.Have.Text, "💖 You have 1 revive")
			expect.equal(buttonText(shopBody(parts).Revives.Grid.Revives1.Buy), robux .. " 19")
		end)
	end)

	describe("Client: falling off the edge", function()
		-- Decided 25 Nov 2026: "remove the fence on the sides of all zones, player should be able to fall off and die,
		-- riding their pets, an egg, or just jumping off".

		-- The first gap in the Forest's banks on the left (+lateral), its middle, and the runway's half-width there.
		local function firstLeftGap(session)
			local runway = shared(session).Runway
			for _, gap in runway.wallGaps(1) do
				if gap.side == 1 then
					return gap, (gap.startZ + gap.endZ) / 2, runway.zoneWidth(1) / 2
				end
			end
			error("no gap")
		end

		-- Somewhere in the chasm beside the runway at `z`, `drop` studs below the runway.
		local function inChasm(session, z, half, drop)
			local runway = shared(session).Runway
			return Vector3.new(runway.worldX(half + 20, z), runway.surfaceY(z) - drop, z)
		end

		it(
			"throws a rider out over the drop when their egg reaches the edge at a gap, to fall to their death",
			function()
				local session, parts = startClient()
				noObstacles(session)
				local modules = shared(session)
				local runway = modules.Runway
				local _, middle, half = firstLeftGap(session)
				-- A Common egg in the middle of the gap, near its left side.
				local spec = modules.EggSpec.get(1, "Common")
				local age = (middle - spec.startZ) / spec.rollSpeed
				local egg = eggData(session, 1, 1, "Common", age, runway.maxLateral(spec.halfLength, middle, 1) - 3)
				session:fromServer("EggSpawned", egg)
				startRide(session, egg)
				session.moveVector = Vector3.new(-1, 0, 0)
				for _ = 1, 60 do
					session:renderFrame(1 / 30)
					if session:lastSent("ReportEdge", "server") then
						break
					end
				end
				expect.truthy(session:lastSent("ReportEdge", "server"), "told the server")
				session:renderFrame(1 / 60)
				expect.equal(hud(parts).Toast.Text, "Over the edge!")
				expect.equal(parts.root.Anchored, false, "off the egg")
				local velocity = parts.root.AssemblyLinearVelocity
				expect.near(velocity.X, modules.Tuning.FALL_OFF_OUT_SPEED, 1e-3, "thrown out over the drop")
				local force = parts.root:FindFirstChild("LeapForce")
				expect.falsy(force and force.Enabled, "falling, not a floaty leap")
				expect.equal(parts.humanoid.Health, 100, "not yet")

				-- Down in the chasm: they have fallen off.
				parts.root.Position = inChasm(session, middle, half, modules.Tuning.FALL_OFF_DROP + 1)
				session:heartbeat(1 / 60)
				session:renderFrame(1 / 60)
				expect.equal(parts.humanoid.Health, 0)
				expect.equal(hud(parts).Toast.Text, "Fell off the edge!")
			end
		)

		it("lets a leaping player fall off the side at a gap, to their death", function()
			local session, parts = startClient()
			local tuning = shared(session).Tuning
			local _, middle, half = firstLeftGap(session)
			-- Leaping, then drifting off the side over the chasm: only just below the runway, still falling.
			parts.root.Position = Vector3.new(0, 40, 30)
			session:heartbeat(1 / 60)
			parts.root.Position = inChasm(session, middle, half, tuning.FALL_OFF_DROP - 2)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 100, "still falling")
			parts.root.Position = inChasm(session, middle, half, tuning.FALL_OFF_DROP + 1)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 0)
		end)

		it("lets a pet rider run off the edge at a gap: the pet goes on without them, and they die", function()
			local session, parts = startClient()
			local tuning = shared(session).Tuning
			local _, middle, half = firstLeftGap(session)
			session:fromServer("MountChanged", "p", 30)
			parts.root.Position = inChasm(session, middle, half, tuning.FALL_OFF_DROP + 1)
			session:heartbeat(1 / 60)
			expect.equal(session:lastSent("RidePet", "server").args[1], "", "off the pet")
			expect.equal(parts.humanoid.Health, 0)
		end)

		it("offers a revive to a player who falls off, and puts them back over the runway", function()
			local session, parts = startClient()
			local modules = shared(session)
			local runway = modules.Runway
			session:fromServer("PlayerStateUpdated", { revives = 1 })
			local _, middle, half = firstLeftGap(session)
			parts.root.Position = inChasm(session, middle, half, modules.Tuning.FALL_OFF_DROP + 1)
			session:heartbeat(1 / 60)
			session:renderFrame(1 / 60)
			expect.equal(parts.humanoid.Health, 100)
			expect.equal(parts.root.Anchored, true, "held where they fell")
			expect.truthy(session:lastSent("MissedLeap", "server"), "asked the server")
			expect.equal(hud(parts).Toast.Text, "Fell off the edge!")
			-- No egg near: back in the air, over the runway beside where they went over.
			session:fromServer("Revived", 0)
			-- (The stand-in keeps Position and CFrame apart; Roblox keeps them in step.)
			local position = parts.root.CFrame.Position
			expect.truthy(math.abs(runway.lateralOf(position.X, position.Z)) < half, "over the runway")
			expect.truthy(position.Y > runway.surfaceY(middle), "above it")
			expect.equal(parts.humanoid.Health, 100)
		end)

		it("never counts a player beside a bank, or at the hub, as fallen off", function()
			local session, parts = startClient()
			local tuning = shared(session).Tuning
			-- Below the hub's level, at the hub (as if in a dip): not the runway.
			parts.root.Position = Vector3.new(0, -40, -100)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 100)
			-- Leaping high over the runway near its edge: fine until they come down on it.
			local _, middle, half = firstLeftGap(session)
			parts.root.Position = Vector3.new(shared(session).Runway.worldX(half - 5, middle), 60, middle)
			session:heartbeat(1 / 60)
			expect.equal(parts.humanoid.Health, 100)
			expect.truthy(tuning.FALL_OFF_DROP < tuning.FALL_KILL_DEPTH, "before the server's own catch")
		end)
	end)

	describe("Client: revives", function()
		-- A player in the air over the runway who has `revives` revives, about to touch it.
		local function aboutToMiss(revives)
			local session, parts = startClient()
			session:fromServer("PlayerStateUpdated", { revives = revives })
			local runway = shared(session).Runway
			parts.root.Position = Vector3.new(0, 40, 30)
			session:heartbeat(1 / 60)
			parts.root.Position = Vector3.new(0, runway.surfaceY(30) + 3, 30)
			session:heartbeat(1 / 60)
			session:renderFrame(1 / 60)
			return session, parts
		end

		it("offers a revive to a player who misses their leap, holding them where they fell", function()
			local session, parts = aboutToMiss(2)
			expect.equal(parts.humanoid.Health, 100)
			expect.equal(parts.root.Anchored, true)
			expect.truthy(session:lastSent("MissedLeap", "server"), "asked the server")
			local revive = hud(parts).Revive
			expect.equal(revive.Visible, true)
			expect.equal(revive.Card.Heart.Count.Text, "x2")
			expect.equal(revive.Card.Question.Text, "Use a revive and carry on?  6")
			expect.equal(hud(parts).Toast.Text, "Missed the egg!")

			-- REVIVE: the server agrees, and the player is put back in the air just above the nearest egg.
			local egg = eggData(session, 1, 1, "Common", 2)
			session:fromServer("EggSpawned", egg)
			session:fire(revive.Card.Use, "Activated")
			expect.truthy(session:lastSent("UseRevive", "server"), "asked to use one")
			session:fromServer("Revived", 1)
			session:renderFrame(1 / 60)
			expect.equal(revive.Visible, false)
			expect.equal(parts.root.Anchored, false)
			-- (The stand-in keeps Position and CFrame apart; Roblox keeps them in step.)
			local center = eggCenter(session, egg)
			local position = parts.root.CFrame.Position
			expect.near(position.Z, center.Z, 2)
			expect.near(position.X, center.X, 2)
			expect.truthy(position.Y > center.Y, "above the egg")
			expect.truthy(parts.root:FindFirstChild("LeapForce").Enabled, "a fresh leap")
			expect.equal(parts.humanoid.Health, 100)
			expect.equal(hud(parts).Toast.Text, "Revived! Land on an egg!")
		end)

		it("sends the player back to the hub when they say no, or the server has no revive for them", function()
			local session, parts = aboutToMiss(1)
			session:fire(hud(parts).Revive.Card.Decline, "Activated")
			expect.truthy(session:lastSent("DeclineRevive", "server"), "told the server")
			expect.equal(parts.humanoid.Health, 0)
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Revive.Visible, false)

			session, parts = aboutToMiss(1)
			session:fromServer("ReviveOffer", nil)
			expect.equal(parts.humanoid.Health, 0)
		end)

		it("goes straight back to the hub without a revive", function()
			local session, parts = aboutToMiss(0)
			expect.equal(parts.humanoid.Health, 0)
			expect.falsy(session:lastSent("MissedLeap", "server"))
			expect.equal(hud(parts).Revive.Visible, false)
		end)
	end)

	describe("Client: leaderboards", function()
		it("writes the player's own score and place under each board", function()
			local session, parts = startClient()
			local workspace = session:service("Workspace")
			local map = workspace:FindFirstChild("Map") or roblox.Instance.new("Folder")
			map.Name = "Map"
			map.Parent = workspace
			local folder = roblox.Instance.new("Folder")
			folder.Name = "Leaderboards"
			folder.Parent = map
			for _, id in { "Stamina", "Collectors", "Earners" } do
				local model = roblox.Instance.new("Model")
				model.Name = id
				local strip = roblox.Instance.new("Part")
				strip.Name = "YouStrip"
				strip.Parent = model
				model.Parent = folder
			end
			parts.player:SetAttribute("LeaderboardStaminaScore", 1250)
			parts.player:SetAttribute("LeaderboardStaminaRank", 4)
			parts.player:SetAttribute("LeaderboardEarnersScore", 3000)
			parts.player:SetAttribute("LeaderboardEarnersRank", 250)
			session:heartbeat(1.1)

			local stamina = parts.playerGui:FindFirstChild("LeaderboardStamina")
			expect.truthy(stamina, "a strip for the Stamina board")
			expect.equal(stamina.Adornee, folder.Stamina.YouStrip)
			expect.equal(stamina.Line.Yours.Text, "YOUR STAMINA")
			expect.equal(stamina.Line.Value.Text, "1.25K")
			expect.equal(stamina.Line.Rank.Text, "#4")
			local earners = parts.playerGui.LeaderboardEarners
			expect.equal(earners.Line.Value.Text, "$3K")
			expect.equal(earners.Line.Rank.Text, "#100+")
			expect.equal(parts.playerGui.LeaderboardCollectors.Line.Rank.Text, "-")

			parts.player:SetAttribute("LeaderboardStaminaRank", 1)
			session:heartbeat(1.1)
			expect.equal(stamina.Line.Rank.Text, "#1")
		end)
	end)

	describe("Client: settings", function()
		local function settingsRow(parts, key)
			return hud(parts).SettingsPanel.Body.Scroll[key]
		end

		local function press(session, button, x)
			session:fire(button, "InputBegan", {
				UserInputType = Enum.UserInputType.MouseButton1,
				Position = Vector3.new(x, 0, 0),
			})
		end

		it("shows the saved settings and applies the volumes", function()
			local session, parts = startClient(nil, { settings = { MusicVolume = 0.3, ShowOthersPets = false } })
			task.wait(0.05)
			expect.equal(settingsRow(parts, "MusicVolume").Slider.Percent.Text, "30%")
			expect.equal(settingsRow(parts, "EffectsVolume").Slider.Percent.Text, "100%")
			expect.equal(settingsRow(parts, "ShowOthersPets").Toggle.State.Text, "OFF")
			expect.equal(settingsRow(parts, "ShowMyPets").Toggle.State.Text, "ON")
			local sound = session:service("SoundService")
			expect.near(sound.Music.Volume, 0.3, 1e-6)
			expect.near(sound.Effects.Volume, 1, 1e-6)
			expect.truthy(sound:FindFirstChild("Nature"), "Nature sound group")
		end)

		it("turns Performance Mode on and off: shadows, bloom, the fog and the eggs' clouds", function()
			-- Decided 30 Nov 2026. On a computer it starts off.
			local session, parts = startClient()
			local Shared = session:service("ReplicatedStorage").Shared
			local Performance = session:require(Shared.Config.Performance)
			local EggDust = session:require(Shared.EggDust)
			local Lighting = session:service("Lighting")
			local bloom = roblox.Instance.new("BloomEffect")
			bloom.Name = "Bloom"
			bloom.Parent = Lighting
			local scroll = hud(parts).SettingsPanel.Body.Scroll
			expect.falsy(scroll:FindFirstChild("PerformanceModeTouch"), "the phone's switch is not shown on a computer")
			local toggle = settingsRow(parts, "PerformanceMode").Toggle
			expect.equal(toggle.State.Text, "OFF", "off at first on a computer")

			local egg = eggData(session, 1, 1, "Common", 5, 0)
			cameraAt(session, eggCenter(session, egg))
			session:renderFrame(1 / 60)
			local fogEnd = Lighting.FogEnd
			session:fromServer("EggSpawned", egg)
			local cloud = parts.eggFolder.Egg1.Dust.Dust
			local layers = EggDust.layers(1, shared(session).EggSpec.get(1, "Common").radius)
			expect.near(cloud.Rate, layers[1].rate, 1e-6)

			session:fire(toggle, "Activated")
			expect.equal(toggle.State.Text, "ON")
			session:renderFrame(1 / 60)
			expect.equal(Lighting.GlobalShadows, false, "no shadows")
			expect.equal(bloom.Enabled, false, "no glow")
			expect.near(Lighting.FogEnd, fogEnd * Performance.MODE.fogScale, 1e-3, "the fog closer in")
			expect.near(cloud.Rate, layers[1].rate * Performance.MODE.dustRate, 1e-6, "a thinner cloud")
			-- An egg goes without fading.
			session:fromServer("EggRemoved", 1, "Faded")
			expect.falsy(parts.eggFolder:FindFirstChild("Egg1"), "gone at once")

			session:fire(toggle, "Activated")
			session:renderFrame(1 / 60)
			expect.equal(Lighting.GlobalShadows, true, "shadows back")
			expect.equal(bloom.Enabled, true, "glow back")
			expect.near(Lighting.FogEnd, fogEnd, 1e-3)
			task.wait(1.7)
			local saves = session:sent("SaveSettings", "server")
			expect.equal(saves[#saves].args[1].PerformanceMode, false, "saved")
		end)

		it("starts Performance Mode on on a phone or tablet, with a switch of its own", function()
			local session, parts = startClient(nil, { touch = true })
			task.wait(0.05)
			local scroll = hud(parts).SettingsPanel.Body.Scroll
			expect.truthy(scroll:FindFirstChild("PerformanceModeTouch"), "the phone's switch")
			expect.falsy(scroll:FindFirstChild("PerformanceMode"), "not the computer's")
			expect.equal(settingsRow(parts, "PerformanceModeTouch").Toggle.State.Text, "ON")
			expect.equal(session:service("Lighting").GlobalShadows, false, "on at first")

			-- A phone player who turned it off has it off.
			local other = startClient(nil, { touch = true, settings = { PerformanceModeTouch = false } })
			task.wait(0.05)
			expect.equal(other:service("Lighting").GlobalShadows, true)
		end)

		it("slides, switches, and saves a moment later", function()
			local session, parts = startClient()
			local sound = session:service("SoundService")
			local slider = settingsRow(parts, "MusicVolume").Slider
			slider.Track.AbsolutePosition = Vector2.new(100, 0)
			slider.Track.AbsoluteSize = Vector2.new(200, 44)

			-- Press a quarter of the way along, then drag to three quarters and let go.
			press(session, slider.Track, 150)
			expect.equal(slider.Percent.Text, "25%")
			expect.near(sound.Music.Volume, 0.25, 1e-6)
			local userInput = session:service("UserInputService")
			session:fire(userInput, "InputChanged", {
				UserInputType = Enum.UserInputType.MouseMovement,
				Position = Vector3.new(250, 0, 0),
			})
			expect.equal(slider.Percent.Text, "75%")
			session:fire(userInput, "InputEnded", { UserInputType = Enum.UserInputType.MouseButton1 })
			session:fire(userInput, "InputChanged", {
				UserInputType = Enum.UserInputType.MouseMovement,
				Position = Vector3.new(120, 0, 0),
			})
			expect.equal(slider.Percent.Text, "75%", "no longer dragging")

			local toggle = settingsRow(parts, "ShowMyPets").Toggle
			session:fire(toggle, "Activated")
			expect.equal(toggle.State.Text, "OFF")

			expect.equal(#session:sent("SaveSettings"), 0, "waits before saving")
			task.wait(1.7)
			local saves = session:sent("SaveSettings", "server")
			expect.equal(#saves, 1, "one save for all the changes")
			expect.equal(saves[1].args[1].MusicVolume, 0.75)
			expect.equal(saves[1].args[1].ShowMyPets, false)
		end)

		it("keeps changes made before the saved settings arrive, and saves them", function()
			local session, parts = startClient(nil, {
				settings = { MusicVolume = 0.3, ShowOthersPets = false },
				settingsDelay = 0.3,
			})
			local sound = session:service("SoundService")
			local slider = settingsRow(parts, "MusicVolume").Slider
			slider.Track.AbsolutePosition = Vector2.new(100, 0)
			slider.Track.AbsoluteSize = Vector2.new(200, 44)

			-- The player moves the slider while the server is still answering.
			press(session, slider.Track, 250)
			expect.equal(slider.Percent.Text, "75%")

			task.wait(0.4)
			-- The player's change wins; saved settings they did not touch are loaded.
			expect.equal(slider.Percent.Text, "75%")
			expect.near(sound.Music.Volume, 0.75, 1e-6)
			expect.equal(settingsRow(parts, "ShowOthersPets").Toggle.State.Text, "OFF")

			task.wait(1.7)
			local saves = session:sent("SaveSettings", "server")
			expect.equal(#saves, 1, "the early change is saved")
			expect.equal(saves[1].args[1].MusicVolume, 0.75)
			expect.equal(saves[1].args[1].ShowOthersPets, false)
		end)
	end)
	describe("Client: training stick", function()
		local CFrame = roblox.CFrame
		local ROBUX = utf8.char(0xE002)

		-- Builds plots on this device as the server would: plot 1 is the local player's, plot 2 someone else's.
		local function buildPlots(session)
			local PlotModels = session:require(session:service("ServerScriptService").Server.Map.PlotModels)
			local map = roblox.Instance.new("Folder")
			map.Name = "Map"
			local plots = roblox.Instance.new("Folder")
			plots.Name = "Plots"
			plots.Parent = map
			map.Parent = session:service("Workspace")
			local mine = PlotModels.buildPlot(plots, 1)
			mine:SetAttribute("Owner", LOCAL_USER_ID)
			local theirs = PlotModels.buildPlot(plots, 2)
			theirs:SetAttribute("Owner", 99)
			return mine.TrainingStick, theirs.TrainingStick
		end

		local function modules(session)
			local folder = session:service("ReplicatedStorage").Shared
			return {
				Plots = session:require(folder.Plots),
				StickModels = session:require(folder.StickModels),
			}
		end

		local function start(session, level)
			session:fromServer("TrainingStarted", { level = level or 1, plot = 1, startedAt = session.clock })
			session:renderFrame(1 / 60)
		end

		local function popupTexts(parts)
			local texts = {}
			for _, gui in parts.playerGui.TrainingPopups:GetChildren() do
				table.insert(texts, gui.Amount.Text)
			end
			return texts
		end

		it(
			"shows the stick's prompts only on the player's own plot, and opens the upgrade panel from the sign",
			function()
				local session, parts = startClient()
				local mine, theirs = buildPlots(session)
				session:renderFrame(1 / 60)
				expect.equal(mine.Seat.Train.Enabled, true)
				expect.equal(mine.Sign.Board.Upgrade.Enabled, true)
				expect.equal(theirs.Seat.Train.Enabled, false)
				expect.equal(theirs.Sign.Board.Upgrade.Enabled, false)

				local m = modules(session)
				local x, z = m.Plots.point(1, m.Plots.STICK_SIGN_SPOT[1] - 3, m.Plots.STICK_SIGN_SPOT[2])
				parts.root.CFrame = CFrame.new(x, 13, z)
				session:fire(
					session:service("ProximityPromptService"),
					"PromptTriggered",
					mine.Sign.Board.Upgrade,
					parts.player
				)
				session:heartbeat(1 / 60)
				session:renderFrame(1 / 60)
				expect.equal(hud(parts).Stick.Visible, true)
				-- All eight tiers, in a row under the card.
				local chips = 0
				for _, child in hud(parts).Stick.Body.Scroll.Ladder:GetChildren() do
					if child:IsA("Frame") then
						chips += 1
					end
				end
				expect.equal(chips, 8)

				-- Walking away closes it.
				parts.root.CFrame = CFrame.new(0, 13, 0)
				session:heartbeat(1 / 60)
				expect.equal(hud(parts).Stick.Visible, false)
			end
		)

		it("shows the training card while rolling, floats a +1 over the player for each rep, and stops", function()
			local session, parts = startClient()
			local mine = buildPlots(session)
			local card = hud(parts).Training.Card
			expect.equal(hud(parts).Training.Visible, false)

			start(session)
			expect.equal(hud(parts).Training.Visible, true)
			expect.equal(card.TierName.Text, "STICK")
			expect.equal(card.Rate.Text, "⚡ +1 a roll  •  +4/s")
			expect.equal(mine.Seat.Train.Enabled, false, "no prompt while rolling")

			session:fromServer("TrainingRep", 1, false)
			session:fromServer("TrainingRep", 1, false)
			session:renderFrame(1 / 60)
			expect.equal(table.concat(popupTexts(parts), ","), "+1,+1")
			expect.equal(card.Gained.Text, "+2 Max Stamina so far")
			-- They float up and are gone within a second.
			session:renderFrame(0.1, 12)
			expect.equal(#popupTexts(parts), 0)

			-- The Stop button, or a jump, gets off (asking once).
			session:fire(card.Stop, "Activated")
			expect.equal(#session:sent("StopTraining", "server"), 1)
			session:fire(card.Stop, "Activated")
			expect.equal(#session:sent("StopTraining", "server"), 1)
			session:fromServer("TrainingEnded", "Stopped")
			session:renderFrame(1 / 60)
			expect.equal(hud(parts).Training.Visible, false)
			expect.equal(mine.Seat.Train.Enabled, true)

			start(session)
			session:fire(session:service("UserInputService"), "JumpRequest")
			expect.equal(#session:sent("StopTraining", "server"), 1, "the jump that got them on is ignored")
			task.wait(0.45)
			session:fire(session:service("UserInputService"), "JumpRequest")
			expect.equal(#session:sent("StopTraining", "server"), 2)
		end)

		it("puts up 2x bubbles to tap, and shows the boost", function()
			local session, parts = startClient()
			buildPlots(session)
			start(session)
			local training = hud(parts).Training

			session:fromServer("TrainingBubble", 1, session.clock + 2.5)
			session:renderFrame(1 / 60)
			expect.equal(training.Bubble.Visible, true)
			session:fire(training.Bubble.Tap, "Activated")
			expect.equal(session:lastSent("ClaimTrainingBoost", "server").args[1], 1)
			session:fire(training.Bubble.Tap, "Activated")
			expect.equal(#session:sent("ClaimTrainingBoost", "server"), 1, "tapped once")
			session:renderFrame(0.1, 4)
			expect.equal(training.Bubble.Visible, false, "popped")

			session:fromServer("TrainingBoost", session.clock + 1.5)
			session:renderFrame(1 / 60)
			expect.equal(training.Card.Boost.Visible, true)
			expect.equal(training.Card.Rate.Text, "⚡ +2 a roll  •  +8/s")
			expect.equal(hud(parts).Toast.Text, "2x STAMINA!")
			session:fromServer("TrainingRep", 2, true)
			session:renderFrame(1 / 60)
			expect.equal(popupTexts(parts)[1], "2x +2")
			session:renderFrame(0.1, 16)
			expect.equal(training.Card.Boost.Visible, false, "the boost runs out")

			-- A bubble nobody taps goes when its time is up.
			session:fromServer("TrainingBubble", 2, session.clock + 0.5)
			session:renderFrame(1 / 60)
			expect.equal(training.Bubble.Visible, true)
			session:renderFrame(0.1, 6)
			expect.equal(training.Bubble.Visible, false)
		end)

		it("spins the roller under a rider and runs them on it, as on an egg, then lets them go", function()
			local session, parts = startClient()
			local mine, theirs = buildPlots(session)
			local m = modules(session)

			-- An R15 character: a joint for each part the pose turns.
			parts.humanoid.RigType = Enum.HumanoidRigType.R15
			parts.humanoid.HipHeight = 2
			parts.root.Size = Vector3.new(2, 2, 1)
			local motors = {}
			for _, name in
				{
					"Root",
					"Waist",
					"Neck",
					"LeftHip",
					"RightHip",
					"LeftKnee",
					"RightKnee",
					"LeftAnkle",
					"RightAnkle",
					"LeftShoulder",
					"RightShoulder",
					"LeftElbow",
					"RightElbow",
				}
			do
				local motor = roblox.Instance.new("Motor6D")
				motor.Name = name
				-- Roblox always has one; Lune has none until it is set.
				motor.Transform = CFrame.identity
				motor.Parent = parts.root.Parent
				motors[name] = motor
			end
			-- Held on top of the roller, as TrainingService does.
			parts.root.CFrame = m.StickModels.riderCFrame(1, 1, 3)
			local rest = mine.Roller.PrimaryPart.CFrame
			local theirRest = theirs.Roller.PrimaryPart.CFrame
			-- Splashes and other riders' reps only show near the camera.
			cameraAt(session, m.StickModels.standCFrame(1).Position)
			mine:SetAttribute("Rider", LOCAL_USER_ID)
			start(session)
			session:renderFrame(1 / 30, 15)
			local turned = mine.Roller.PrimaryPart.CFrame
			expect.near((turned.Position - m.StickModels.axleCFrame(1, 1).Position).Magnitude, 0, 1e-3)
			expect.truthy(turned.UpVector:Dot(rest.UpVector) < 0.999, "the roller turns")
			-- Running on the spot as on an egg: leaning forward, the legs taking turns to swing forward (-Z). The
			-- joints rest at C0 = identity, so a limb's turn is C0 * Transform (Roblox's animations set Transform).
			local function turned(motor)
				return motor.C0 * motor.Transform
			end
			expect.truthy(turned(motors.Root).LookVector.Y < -0.1, "leaning forward")
			local most, least = -math.huge, math.huge
			for _ = 1, 24 do
				session:renderFrame(1 / 60)
				local left = turned(motors.LeftHip):VectorToWorldSpace(Vector3.new(0, -1, 0))
				local right = turned(motors.RightHip):VectorToWorldSpace(Vector3.new(0, -1, 0))
				most, least = math.max(most, right.Z - left.Z), math.min(least, right.Z - left.Z)
			end
			expect.truthy(most > 0.5 and least < -0.5, `legs take turns: {least} to {most}`)
			expect.equal(mine.SplashFx.Splash.Enabled, true, "splashing")
			expect.equal(theirs.Roller.PrimaryPart.CFrame, theirRest, "nobody on theirs, so it stays still")

			-- Another player rolling on their own stick: their "+5"s show here too, worked out on this device.
			local other = session:addPlayer(99, "Other")
			other.Character.HumanoidRootPart.CFrame = m.StickModels.riderCFrame(2, 1, 3)
			theirs:SetAttribute("Rider", 99)
			theirs:SetAttribute("RepGain", 5)
			cameraAt(session, m.StickModels.standCFrame(2).Position)
			session:renderFrame(0.13, 4)
			local fives = 0
			for _, text in popupTexts(parts) do
				if text == "+5" then
					fives += 1
				end
			end
			expect.truthy(fives >= 1, "the other rider's reps")

			-- Off the stick: the joints blend back to the character's own animations, and are put back as they were.
			mine:SetAttribute("Rider", 0)
			session:renderFrame(1 / 30, 15)
			for _, motor in motors do
				expect.equal(motor.C0, CFrame.identity, motor.Name)
			end
			expect.equal(mine.SplashFx.Splash.Enabled, false)
		end)

		it("offers the next tier in the shop, for Robux or dollars, until the stick is maxed", function()
			local session, parts = startClient()
			local card = shopBody(parts).Featured.StickUpgrade
			expect.equal(card.Current.TierName.Text, "Stick")
			expect.equal(card.Next.TierName.Text, "Plank")
			expect.truthy(card.Current.Preview:FindFirstChild("Stick"), "the stick in 3D")
			expect.truthy(card.Next.Preview:FindFirstChild("Plank"), "the plank in 3D")
			expect.equal(card.Gain.Text, "+2 STAMINA\nPER ROLL")
			expect.equal(buttonText(card.Buttons.BuyDollars), "$500")
			expect.equal(buttonText(card.Buttons.BuyRobux), ROBUX .. " 29")
			session:fire(card.Buttons.BuyDollars, "Activated")
			expect.equal(session:lastSent("BuyWithDollars", "server").args[1], "StickUpgrade")
			session:fire(card.Buttons.BuyRobux, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "StickUpgrade")

			-- The pen upgrade is still there, after it.
			expect.truthy(shopBody(parts).Featured.PenUpgrade.LayoutOrder > card.LayoutOrder, "stick first")

			session:fromServer("PlayerStateUpdated", { stickLevel = 4 })
			session:renderFrame(1 / 60)
			expect.equal(card.Current.TierName.Text, "Tree Trunk")
			expect.equal(card.Next.TierName.Text, "Metal Pipe")
			expect.truthy(card.Next.Preview:FindFirstChild("MetalPipe"), "the new preview")
			expect.equal(buttonText(card.Buttons.BuyDollars), "$500K")

			session:fromServer("PlayerStateUpdated", { stickLevel = 8 })
			expect.equal(card.Headline.Text, "STICK MAXED OUT!")
			expect.equal(card.Buttons.Visible, false)
			expect.equal(card.Next.Visible, false)
			expect.equal(card.Maxed.Visible, true)
		end)
	end)

	describe("Client: server events (the Titanic Egg and Magma Rain)", function()
		it("counts down to the next event, and shows the one on with the time it has left", function()
			local session, parts = startClient()
			local workspace = session:service("Workspace")
			local CycleClock = session:require(session:service("ReplicatedStorage").Shared.CycleClock)
			session:renderFrame(1 / 60)
			local timer = hud(parts).EventTimer
			local nextEvent = CycleClock.nextEvent(workspace:GetServerTimeNow())
			local title = if nextEvent == "Titan" then "TITANIC EGG" else "MAGMA RAIN"
			-- The event's name small, and the time big: "in 6m 16s" (after the owner's reference, 2 Dec 2026).
			expect.equal(timer.Title.Text, title)
			expect.truthy(timer.Label.Text:find("^in %d+[ms]"), timer.Label.Text)
			expect.equal(timer.Icon.Text, if nextEvent == "Titan" then "🥚" else "☄️")

			workspace:SetAttribute("ServerEvent", "Titan")
			workspace:SetAttribute("TitanZones", "3")
			session:renderFrame(1 / 60)
			expect.equal(timer.Title.Text, "TITANIC EGG • Snow")
			expect.truthy(timer.Label.Text:find("^%d+[ms].* left$"), timer.Label.Text)
			-- Two Titan eggs, and Magma Rain on with them.
			workspace:SetAttribute("TitanZones", "3,4")
			workspace:SetAttribute("ServerEvent", "Titan,MagmaRain")
			session:renderFrame(1 / 60)
			expect.equal(timer.Title.Text, "TITANIC EGG + MAGMA RAIN • Snow, Jungle")
			expect.truthy(timer.Label.Text:find(" left$"), timer.Label.Text)
			workspace:SetAttribute("ServerEvent", "MagmaRain")
			session:renderFrame(1 / 60)
			expect.equal(timer.Title.Text, "MAGMA RAIN")
			expect.truthy(timer.Label.Text:find("^%d+[ms].* left$"), timer.Label.Text)
		end)

		it("puts a big splash up as an event begins, and a line a minute before", function()
			local session, parts = startClient()
			local splash = hud(parts).EventSplash
			session:renderFrame(1 / 60)
			expect.equal(splash.Visible, false)
			session:fromServer("EventNotice", "Titan", "Landed", {
				zone = 7,
				rarity = "Eternal",
				kind = "LunarDragon",
				kg = 75_000_000,
			})
			session:renderFrame(1 / 60)
			expect.equal(splash.Visible, true)
			expect.equal(splash.Title.Text, "TITANIC EGG!")
			expect.truthy(splash.Line.Text:find("Titanic Eternal"), splash.Line.Text)
			expect.truthy(splash.Line.Text:find("Prehistoric"), splash.Line.Text)
			session:fromServer(
				"EventNotice",
				"Titan",
				"Claimed",
				{ winner = "Sam", rarity = "Eternal", kind = "LunarDragon" }
			)
			session:renderFrame(1 / 60)
			expect.equal(splash.Title.Text, "TITANIC EGG WON!")
			expect.truthy(splash.Line.Text:find("^Sam claimed"), splash.Line.Text)

			session:fromServer("EventNotice", "MagmaRain", "Soon", { seconds = 60 })
			session:renderFrame(1 / 60)
			local said = false
			for _, line in hud(parts).Announcements:GetChildren() do
				if line:IsA("TextLabel") and line.Text == "MAGMA RAIN begins in 60s!" then
					said = true
				end
			end
			expect.truthy(said, "a line a minute before")
		end)

		it("draws a Titan egg huge and labelled, and a magma egg rebuilt in a burst when a meteor turns it", function()
			local session, parts = startClient()
			local workspace = session:service("Workspace")
			local titan = eggData(session, 1, 7, "Epic", 3, 0)
			titan.kg = 80_000_000
			local titanZ = shared(session).EggSpec.get(7, "Epic", titan.kg).startZ + 150
			cameraAt(session, Vector3.new(shared(session).Runway.worldX(0, titanZ), 0, titanZ))
			session:fromServer("EggSpawned", titan, false)
			session:renderFrame(1 / 60)
			local model = parts.eggFolder:FindFirstChild("Egg1")
			expect.truthy(model, "drawn")
			local label = model.Root.Label
			expect.equal(label:FindFirstChildOfClass("TextLabel").Text, "TITANIC Epic")
			expect.truthy(model.Root.Size.Y > 60, `{model.Root.Size.Y} studs tall`)

			local egg = eggData(session, 2, 1, "Common", 1, 0)
			local eggZ = shared(session).EggSpec.get(1, "Common").startZ + 30
			cameraAt(session, Vector3.new(shared(session).Runway.worldX(0, eggZ), 0, eggZ))
			session:fromServer("EggSpawned", egg, false)
			session:renderFrame(1 / 60)
			local before = parts.eggFolder:FindFirstChild("Egg2")
			expect.truthy(before)
			session:fromServer("EggMutated", 2, "Molten")
			session:renderFrame(1 / 60)
			local after = parts.eggFolder:FindFirstChild("Egg2")
			expect.truthy(after and after ~= before, "rebuilt")
			expect.equal(after.Root.Label:FindFirstChildOfClass("TextLabel").Text, "Magma Common")
			local neon = 0
			for _, part in after:GetChildren() do
				if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
					neon += 1
				end
			end
			expect.truthy(neon > 0, "glowing cracks")
			expect.truthy(workspace:FindFirstChild("Eggs"))
		end)

		it("gives the admin panel a weight slider from 100 kg to 99 million kg", function()
			local session = startClient()
			local client = session:service("StarterPlayer").StarterPlayerScripts.Client
			local AdminPanel = session:require(client.Ui.AdminPanel)
			expect.equal(AdminPanel.weightAt(0), 100)
			expect.equal(AdminPanel.weightAt(1), 99_000_000)
			expect.equal(AdminPanel.weightAt(-1), 100, "kept on the slider")
			-- Along the scale of powers of ten, to three figures.
			local middle = AdminPanel.weightAt(0.5)
			expect.truthy(middle > 90_000 and middle < 110_000, `{middle} kg half way`)
			for step = 0, 20 do
				local kg = AdminPanel.weightAt(step / 20)
				local figures = #tostring(kg):gsub("0+$", "")
				expect.truthy(figures <= 3, `{kg} to three figures`)
				expect.near(AdminPanel.fractionOf(kg), step / 20, 0.01)
			end
		end)

		it("shows a meteor's marker where it will land, and its fall", function()
			local session, parts = startClient()
			local Runway = shared(session).Runway
			local z = 300
			cameraAt(session, Vector3.new(Runway.worldX(0, z), 0, z))
			session:fromServer(
				"MeteorFalling",
				{ id = 1, lateral = 0, z = z, landAt = session.clock + 2.6, radius = 9 }
			)
			session:renderFrame(1 / 60)
			local folder = session:service("Workspace").MagmaRain
			local marker = folder:FindFirstChild("MeteorMarker")
			expect.truthy(marker, "a marker")
			expect.near(marker.Rim.Size.Y, 18, 1e-6)
			expect.falsy(folder:FindFirstChild("Meteor"), "not falling yet")
			session.clock += 2
			session:renderFrame(1 / 60)
			expect.truthy(folder:FindFirstChild("Meteor"), "falling")
			session.clock += 1
			session:renderFrame(1 / 60)
			expect.falsy(folder:FindFirstChild("MeteorMarker"), "landed")
			expect.truthy(folder:FindFirstChild("Scorch"), "a scorch mark")
			expect.truthy(parts.eggFolder)
		end)
	end)

	describe("Client: the tutorial", function()
		it("hides every other egg and player until the starter egg is caught, then shows them again", function()
			local session, parts = startClient()
			local Performance = session:require(session:service("ReplicatedStorage").Shared.Config.Performance)
			local Tutorial = session:require(session:service("ReplicatedStorage").Shared.Config.Tutorial)
			cameraAt(session, Vector3.new(0, 13, 0))
			session:renderFrame(1 / 60)
			-- Someone else, with a tag over their head.
			local _, otherHumanoid, otherRoot = session:addPlayer(8, "Other")
			local nameDisplay = otherHumanoid.DisplayDistanceType
			local tag = roblox.Instance.new("BillboardGui")
			tag.Parent = otherRoot
			local starter = eggData(session, 1, 1, "Common", 1, 0)
			starter.starter = LOCAL_USER_ID
			session:fromServer("EggSpawned", starter)
			session:fromServer("EggSpawned", eggData(session, 2, 1, "Common", 1, 8))
			expect.truthy(parts.eggFolder:FindFirstChild("Egg2"), "drawn before the tutorial")

			-- Before the catch: only their own egg, and nobody else.
			session:fromServer("TutorialStep", "Jump", { eggId = 1, plot = 1 })
			session:renderFrame(1 / 60, Performance.HIDDEN_CHECK_FRAMES)
			expect.truthy(parts.eggFolder:FindFirstChild("Egg1"), "their own egg shows")
			expect.falsy(parts.eggFolder:FindFirstChild("Egg2"), "no other egg")
			session:fromServer("EggSpawned", eggData(session, 3, 1, "Common", 1, -8))
			session:renderFrame(1 / 60, Performance.HIDDEN_CHECK_FRAMES)
			expect.falsy(parts.eggFolder:FindFirstChild("Egg3"), "nor a new one")
			expect.equal(otherRoot.LocalTransparencyModifier, 1)
			expect.equal(otherRoot.CanCollide, false, "nothing invisible to bump into")
			expect.equal(tag.Enabled, false)
			expect.equal(otherHumanoid.DisplayDistanceType, Enum.HumanoidDisplayDistanceType.None)

			-- The bubble: small, at the top right, under Skip, with the first line.
			local bubble = parts.playerGui:FindFirstChild("TutorialBubble", true)
			expect.truthy(bubble and bubble.Visible, "the bubble shows")
			expect.equal(bubble.AnchorPoint, Vector2.new(1, 0))
			expect.truthy(bubble.Size.X.Offset <= 360, "narrow")
			expect.equal(bubble.Line.Text, Tutorial.LINES.Jump[1])
			expect.falsy(session:service("Workspace"):FindFirstChild("Pip", true), "no guide any more")

			-- Caught: everything comes back.
			session:fromServer("TutorialStep", "Home", { plot = 1 })
			session:renderFrame(1 / 60, Performance.HIDDEN_CHECK_FRAMES)
			expect.truthy(parts.eggFolder:FindFirstChild("Egg2"), "the other eggs are back")
			expect.truthy(parts.eggFolder:FindFirstChild("Egg3"))
			expect.equal(otherRoot.LocalTransparencyModifier, 0)
			expect.equal(otherRoot.CanCollide, true)
			expect.equal(tag.Enabled, true)
			expect.equal(otherHumanoid.DisplayDistanceType, nameDisplay)
		end)
	end)

	describe("Client: the reward tiles, the Lucky Wheel and the Daily Rewards", function()
		-- What the reward systems hold, as the server sends it (Logic/Rewards.state): day 2 of the loop due if
		-- `daily`, and `spins` spins, one of them free.
		local function rewardsState(session, daily: boolean, spins: number)
			local now = math.floor(session.clock)
			return {
				now = now,
				nextDayAt = now + 3600,
				daily = { next = 2, ready = daily, claims = 1 },
				playtime = { played = 0, counting = true, claimed = {} },
				wheel = { free = math.min(spins, 1), spins = spins },
				boosts = {},
			}
		end

		-- The button of the reward tile `name` (Daily, Gifts or Spin).
		local function tile(root, name: string)
			return root.RewardTiles[name].Holder:FindFirstChildOfClass("TextButton")
		end

		it(
			"puts the tiles in the top right corner and spins a wheel of ten prizes, the drake's egg upright on it",
			function()
				local session, parts = startClient()
				local root = hud(parts)
				local tiles = root.RewardTiles
				expect.equal(tiles.AnchorPoint.X, 1, "lined up on the right")
				expect.equal(tiles.Position.X.Scale, 1, "at the right edge")
				expect.truthy(tiles.Position.X.Offset >= -10, "right in the corner")
				expect.equal(tiles.Position.Y.Scale, 0, "at the top")
				expect.truthy(tiles.Position.Y.Offset <= 8, "right at the top")

				session.invokeHandlers.SpinWheel = function()
					return true, 3, rewardsState(session, false, 1), false
				end
				session:fromServer("RewardsChanged", rewardsState(session, false, 2))
				session:fire(tile(root, "Spin"), "Activated")
				session:renderFrame(1 / 30, 10)
				local panel = root.WheelPanel
				expect.equal(panel.Visible, true, "the tile opens the wheel")
				local wheel = panel:FindFirstChild("LuckyWheel", true)
				local face = wheel.Face
				local labels = 0
				for index = 1, 16 do
					if face:FindFirstChild(`Label{index}`, true) then
						labels += 1
					end
				end
				expect.equal(labels, 10, "ten prizes")
				local egg = wheel.DrakeEgg
				expect.truthy(egg:FindFirstChildOfClass("ViewportFrame"), "the drake's egg drawn in 3D")
				expect.truthy(
					panel:FindFirstChild("Jackpot", true):FindFirstChild("Egg", true),
					"and on the jackpot card"
				)

				-- The big button beside the wheel (the wheel's hub, also named Spin, spins it too).
				local button = panel:FindFirstChild("Body", true).Spin.Button
				expect.equal(button.Label.Text, "🎡 FREE SPIN!")
				local angle, eggAt = face.Rotation, egg.Position
				session:fire(button, "Activated")
				expect.truthy(session:lastSent("SpinWheel", "server"), "asks the server, which picks the prize")
				session:renderFrame(1 / 30, 20)
				expect.equal(button.Label.Text, "SPINNING...")
				expect.truthy(face.Rotation ~= angle, "the wheel turns")
				expect.truthy(egg.Position ~= eggAt, "the egg goes round with its slice")
				expect.equal(egg.Rotation, 0, "but stays upright")
			end
		)

		it("claims the day's reward from the Daily Rewards and shows what it gave", function()
			local session, parts = startClient()
			local root = hud(parts)
			session.invokeHandlers.ClaimDaily = function()
				return true, 2, rewardsState(session, false, 0)
			end
			session:fromServer("RewardsChanged", rewardsState(session, true, 0))
			session:renderFrame(1 / 30)
			expect.equal(tile(root, "Daily").Parent.Parent.Under.Text, "CLAIM!", "the tile says it is due")
			session:fire(tile(root, "Daily"), "Activated")
			session:renderFrame(1 / 30, 10)
			local panel = root.DailyPanel
			expect.equal(panel.Visible, true)
			local button = panel:FindFirstChild("Claim", true).Button
			expect.equal(button.Label.Text, "🎁 CLAIM DAY 2!")
			session:fire(button, "Activated")
			expect.truthy(session:lastSent("ClaimDaily", "server"))
			session:renderFrame(1 / 30, 10)
			local won = root.RewardWon
			expect.equal(won.Visible, true, "a pop-up shows the prize")
			expect.equal(won.Popup.Heading.Text, "DAY 2: POCKET MONEY")
			session:fire(won.Popup:FindFirstChild("Ok", true), "Activated")
			session:renderFrame(1 / 30)
			expect.equal(won.Visible, false, "and closes")
		end)
	end)

	describe("Client: the Plot button, the x2 Speed pass and the Titan Egg card's clock", function()
		it("has a small Plot button at the top in the middle that asks to go to the player's plot", function()
			local session, parts = startClient()
			local root = hud(parts)
			local holder = root.PlotButton
			expect.equal(holder.Visible, true)
			expect.equal(holder.Position.X.Scale, 0.5, "in the middle")
			expect.equal(holder.Position.Y.Scale, 0, "at the top")
			expect.truthy(holder.Size.Y.Offset < 60, "small")
			local button = holder.Plot
			expect.equal(button.Label.Text, "Plot")
			expect.truthy(button.Face:FindFirstChild("HousePicture", true), "a house on it")
			expect.truthy(
				root.Announcements.Position.Y.Offset >= holder.Position.Y.Offset + holder.Size.Y.Offset,
				"the rare-egg alert comes under it"
			)
			session:fire(button, "Activated")
			expect.truthy(session:lastSent("GoToPlot", "server"), "asks the server")
		end)

		it("sells the x2 Speed pass in the shop's Passes", function()
			local session, parts = startClient()
			session:fire(hud(parts).Tabs.Shop, "Activated")
			session:renderFrame(1 / 60)
			local pass = shopBody(parts).Passes.List.DoubleSpeed
			expect.equal(pass.Title.Text, "x2 SPEED")
			expect.equal(pass.Seal.Icon.Text, "👟")
			expect.truthy(pass.LayoutOrder > shopBody(parts).Passes.List.DoubleDollars.LayoutOrder)
			session:fire(pass.Buy, "Activated")
			expect.equal(session:lastSent("RequestPurchase", "server").args[1], "DoubleSpeed")
		end)

		it(
			"moves the Titan Egg card only while the shop is open, adding nothing new to its clock each frame",
			function()
				local session, parts = startClient()
				local client = session:service("StarterPlayer").StarterPlayerScripts.Client
				local GolemEggCard = session:require(client.Ui.GolemEggCard)
				local peek = session:require(client.Ui.UiState).Fusion.peek
				session:renderFrame(1 / 60)
				local shut = peek(GolemEggCard.clock)
				task.wait(0.02)
				session:renderFrame(1 / 60, 3)
				expect.equal(peek(GolemEggCard.clock), shut, "still while the shop is shut")

				session:fire(hud(parts).Tabs.Shop, "Activated")
				session:renderFrame(1 / 60, 3)
				local function dependents(): number
					local count = 0
					for _ in GolemEggCard.clock.dependentSet do
						count += 1
					end
					return count
				end
				local before = dependents()
				local moved = peek(GolemEggCard.clock)
				task.wait(0.02)
				session:renderFrame(1 / 60, 20)
				expect.truthy(peek(GolemEggCard.clock) > moved, "moving while the shop is open")
				-- Until 4 Dec 2026 each twinkling star added a new one every frame, so the shop slowed down the longer it
				-- was open.
				expect.equal(dependents(), before, "nothing new hangs on the clock")
			end
		)
	end)

	describe("Client: upgrade shows", function()
		-- Builds plots on this device as the server would: plot 1 is the local player's, plot 2 someone else's.
		local function buildPlots(session)
			local PlotModels = session:require(session:service("ServerScriptService").Server.Map.PlotModels)
			local map = roblox.Instance.new("Folder")
			map.Name = "Map"
			local plots = roblox.Instance.new("Folder")
			plots.Name = "Plots"
			plots.Parent = map
			map.Parent = session:service("Workspace")
			local mine = PlotModels.buildPlot(plots, 1)
			mine:SetAttribute("Owner", LOCAL_USER_ID)
			local theirs = PlotModels.buildPlot(plots, 2)
			theirs:SetAttribute("Owner", 99)
			return mine, theirs
		end

		local function modules(session)
			local folder = session:service("ReplicatedStorage").Shared
			local map = session:service("ServerScriptService").Server.Map
			return {
				PlotModels = session:require(map.PlotModels),
				TrainingStand = session:require(map.TrainingStand),
				Plots = session:require(folder.Plots),
				StickModels = session:require(folder.StickModels),
			}
		end

		local function splash(parts)
			return parts.playerGui.UpgradeSplash.Card
		end

		-- A title's letters without their colours.
		local function plain(text)
			return (string.gsub(text, "<[^>]+>", ""))
		end

		-- How many effect parts are in the world now (only those with `name`, if given).
		local function effects(session, name)
			local count = 0
			for _, part in session:service("Workspace").UpgradeFx:GetChildren() do
				if name == nil or part.Name == name then
					count += 1
				end
			end
			return count
		end

		local function banners(session)
			local count = 0
			for _, gui in session:service("Workspace").UpgradeFx:GetDescendants() do
				if gui.Name == "UpgradeBanner" then
					count += 1
				end
			end
			return count
		end

		it("brings the player's new roller up out of the pool, with a beam, a banner and a splash on screen", function()
			local session, parts = startClient()
			local mine = buildPlots(session)
			local m = modules(session)
			local stand = mine.TrainingStick
			cameraAt(session, m.StickModels.standCFrame(1).Position)
			session:renderFrame(1 / 60)
			expect.equal(splash(parts).Visible, false)

			-- The server puts up the next tier and marks the upgrade, and says how the purchase went.
			m.TrainingStand.setLevel(stand, 1, 2)
			local posts = {}
			for _, part in stand.Frame:GetChildren() do
				posts[part] = part.CFrame
			end
			stand:SetAttribute("UpgradedAt", session.clock)
			session:fromServer("PurchaseResult", "StickUpgrade", true, "Your stick is now a Plank! +2 Stamina a roll")
			expect.equal(hud(parts).Toast.Visible, true)
			session:renderFrame(1 / 60)

			-- On this screen: what was upgraded, the new tier, its level and what a roll gives, in place of the
			-- purchase's one-line message (taken down, and one arriving just after never shows).
			expect.equal(splash(parts).Visible, true)
			expect.equal(hud(parts).Toast.Visible, false)
			session:fromServer("PurchaseResult", "StickUpgrade", true, "Your stick is now a Plank! +2 Stamina a roll")
			expect.equal(hud(parts).Toast.Visible, false)
			expect.equal(plain(splash(parts).Title.Text), "STICK UPGRADED!")
			expect.equal(splash(parts).Subtitle.Text, "Plank")
			expect.equal(splash(parts).Level.Text.Text, "LEVEL 2")
			expect.equal(splash(parts).Detail.Text, "+2 Stamina a roll")
			expect.truthy(#parts.playerGui.UpgradeSplash.Confetti:GetChildren() > 10, "confetti")

			-- In the world: the roller and its posts start down under the water, with a flash, a shockwave and a geyser.
			local axle = m.StickModels.axleCFrame(1, 2)
			local root = stand.Roller.PrimaryPart
			expect.truthy(root.CFrame.Position.Y < axle.Position.Y - 2, "the roller starts in the pool")
			for part, home in posts do
				expect.truthy(part.CFrame.Position.Y < home.Position.Y - 1, part.Name .. " starts down")
			end
			expect.truthy(effects(session, "Flash") >= 1)
			expect.truthy(effects(session, "Ring") >= 20)
			expect.truthy(effects(session, "Holder") >= 2, "the geyser")

			-- Half a second on: coming up under a beam of light, the banner over it.
			session:renderFrame(0.05, 10)
			expect.equal(effects(session, "Beam"), 1)
			expect.equal(banners(session), 1)
			expect.truthy(root.CFrame.Position.Y > axle.Position.Y - 2, "coming up")

			-- Once it has stopped: on its axle, turned whole turns, the posts exactly where they were built.
			session:renderFrame(0.1, 20)
			expect.near((root.CFrame.Position - axle.Position).Magnitude, 0, 1e-4)
			expect.truthy(root.CFrame.UpVector:Dot(axle.UpVector) > 0.9999, "at rest the way it was")
			for part, home in posts do
				expect.equal(part.CFrame, home, part.Name)
			end
			-- And then every effect and the splash are gone.
			session:renderFrame(0.1, 15)
			expect.equal(splash(parts).Visible, false)
			expect.equal(#parts.playerGui.UpgradeSplash.Confetti:GetChildren(), 0)
			expect.equal(effects(session), 0)
		end)

		it("raises the player's new pen behind two sparks round the fence, and ends it exactly as built", function()
			local session, parts = startClient()
			local mine = buildPlots(session)
			local m = modules(session)
			local x, z = m.Plots.center(1)
			cameraAt(session, Vector3.new(x, 10, z))
			session:renderFrame(1 / 60)

			-- The server builds the bigger pen and marks the upgrade.
			m.PlotModels.sizePen(mine, 1, 3)
			local homes = {}
			for _, part in mine.Pen:GetDescendants() do
				if part:IsA("BasePart") then
					homes[part] = { cframe = part.CFrame, size = part.Size, collide = part.CanCollide }
				end
			end
			local gatePosts = {}
			for _, child in mine:GetChildren() do
				if child.Name == "GatePost" then
					gatePosts[child] = child.CFrame
				end
			end
			mine:SetAttribute("PenUpgradedAt", session.clock)
			session:renderFrame(1 / 60)

			expect.equal(plain(splash(parts).Title.Text), "PEN UPGRADED!")
			expect.equal(splash(parts).Subtitle.Text, "Picket Pen")
			expect.equal(splash(parts).Level.Text.Text, "LEVEL 3")
			expect.equal(splash(parts).Detail.Text, "Room for 4 eggs and 12 pets")

			-- At first the new fence is under the ground, the floor still the old pen's size, and the sparks at the gate.
			local lowered = 0
			for part, home in homes do
				if part.CFrame.Position.Y < home.cframe.Position.Y - 1 then
					lowered += 1
				end
			end
			expect.truthy(lowered > 20, `{lowered} pieces start under the ground`)
			for post, home in gatePosts do
				expect.truthy(post.CFrame.Position.Y < home.Position.Y - 1, "the gate posts too")
			end
			local floor = mine.Pen.Floor
			local floorHome = homes[floor]
			expect.truthy(floor.Size.X + floor.Size.Z < floorHome.size.X + floorHome.size.Z - 5, "the old floor")
			expect.equal(effects(session, "Spark"), 2)

			-- Half way round: the gate is up, the back is still to come.
			session:renderFrame(0.05, 15)
			for post, home in gatePosts do
				expect.equal(post.CFrame, home, "the gate posts are up")
			end
			local stillDown = 0
			for part, home in homes do
				if part.CFrame.Position.Y < home.cframe.Position.Y - 1 then
					stillDown += 1
				end
			end
			expect.truthy(stillDown > 0 and stillDown < lowered, `{stillDown} of {lowered} pieces still to come up`)
			expect.truthy(banners(session) == 1, "the banner over the pen")

			-- Once round: every piece exactly where the server built it, the floor its new size.
			session:renderFrame(0.1, 15)
			for part, home in homes do
				expect.equal(part.CFrame, home.cframe, part.Name)
				expect.equal(part.Size, home.size, part.Name)
				-- Not solid while it came up (it never shoves a player over it), solid again now.
				expect.equal(part.CanCollide, home.collide, part.Name)
			end
			-- Fireworks, confetti and the banner done, everything is cleared away.
			session:renderFrame(0.1, 35)
			expect.equal(effects(session), 0)
			expect.equal(splash(parts).Visible, false)
		end)

		it("shows another player's upgrade in the world only, and never one already marked or a stale one", function()
			local session, parts = startClient()
			local mine, theirs = buildPlots(session)
			local m = modules(session)
			-- Marked before this device first looked: it happened before.
			mine.TrainingStick:SetAttribute("UpgradedAt", session.clock)
			mine:SetAttribute("PenUpgradedAt", session.clock)
			cameraAt(session, m.StickModels.standCFrame(2).Position)
			session:renderFrame(1 / 60)
			expect.equal(splash(parts).Visible, false)
			expect.equal(effects(session), 0)

			-- A mark from long ago (a device catching up late) is not played either.
			theirs.TrainingStick:SetAttribute("UpgradedAt", session.clock - 10)
			session:renderFrame(1 / 60)
			expect.equal(effects(session), 0)

			-- Someone else's fresh upgrades: the shows in the world, but no splash on this screen.
			m.TrainingStand.setLevel(theirs.TrainingStick, 2, 3)
			theirs.TrainingStick:SetAttribute("UpgradedAt", session.clock)
			m.PlotModels.sizePen(theirs, 2, 2)
			theirs:SetAttribute("PenUpgradedAt", session.clock)
			session:renderFrame(1 / 60)
			expect.equal(effects(session, "Spark"), 2, "the pen's show")
			expect.equal(effects(session, "Ring"), 40, "a shockwave for each")
			expect.equal(splash(parts).Visible, false)
			session:renderFrame(0.1, 55)
			expect.equal(effects(session), 0)
		end)
	end)
end
