-- Connects the runway rules (Logic/RunwaySim) to the real game: it feeds the rules the clock and what players
-- ask to do, and turns the events that come back into remotes, saved data, and character changes.
--
-- Eggs are not parts on the server. Each client draws them itself from the shared clock (see the client's
-- EggController), so the server only ever sends "an egg appeared / was mounted / was left / is gone".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local AdminTools = require(Shared.Config.AdminTools)
local CycleClock = require(Shared.CycleClock)
local EggModels = require(Shared.EggModels)
local Net = require(Shared.Net)
local Obstacles = require(Shared.Obstacles)
local Rarities = require(Shared.Config.Rarities)
local Runway = require(Shared.Runway)
local StaminaMath = require(Shared.StaminaMath)
local Tuning = require(Shared.Config.Tuning)
local Weight = require(Shared.Weight)
local Zones = require(Shared.Config.Zones)

local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local MountService = require(script.Parent.MountService)
local Revives = require(script.Parent.Parent.Logic.Revives)
local RunwaySim = require(script.Parent.Parent.Logic.RunwaySim)
local Stats = require(script.Parent.Parent.Logic.Stats)

-- Fastest a client may report steering; extra reports are dropped.
local MIN_LATERAL_INTERVAL = 1 / 30

local RunwayService = {}

local rng = Random.new()
-- Every egg is rolled a weight as it drops (Shared/Weight): 100 kg to 49,999,999 kg, most of them 10K to 1M kg.
local sim = RunwaySim.new(
	function()
		return rng:NextNumber()
	end,
	nil,
	function()
		return Weight.rollEgg(rng:NextNumber())
	end
)

-- Players whose data has loaded, by UserId (the rules know riders only by that number).
local playersByUserId: { [number]: Player } = {}
local lastLateralAt: { [Player]: number } = {}
-- When each player was first seen on the runway on foot, without an egg under them (see checkLeaps).
local offEggSince: { [Player]: number } = {}
-- Told when the Titan Egg event's egg lands or is won (EventService puts it on everyone's screen).
local titanListener: ((stage: string, info: { [string]: any }) -> ())? = nil
-- Players who missed their leap and are being offered a revive (Logic/Revives), by UserId.
local reviveOffers: Revives.Offers = {}
-- Told when a player claims an egg (TutorialService: the tutorial's catch), with whether it was a starter egg.
local claimListeners: { (Player, boolean) -> () } = {}

-- While a player rides, their character is held in place on their own device, so the server's copy of it stays
-- where they got on. Streaming would then load the map around the wrong spot. So every player gets an invisible
-- part that is always where they really are (on their egg while riding, at their character otherwise), and that
-- part is used as their streaming focus.
local focusFolder: Folder
local focusParts: { [Player]: Part } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function createFocus(player: Player)
	local part = Instance.new("Part")
	part.Name = "Focus_" .. player.UserId
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = Vector3.new(0, Runway.HUB_Y, -Runway.HUB_LENGTH / 2)
	part.Parent = focusFolder
	focusParts[player] = part
	player.ReplicationFocus = part
end

local function updateFocusParts(time: number)
	for player, part in focusParts do
		local rider = sim:getRider(player.UserId)
		local egg = if rider and rider.eggId then sim:getEgg(rider.eggId) else nil
		if egg then
			local x, y, z = sim:eggCenter(egg, time)
			part.Position = Vector3.new(x, y, z)
		else
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				part.Position = root.Position
			end
		end
	end
end

-- Max Stamina from what the player owns (Logic/Stats): Max Stamina bought, doublings, and their trail's boost.
local function maxStaminaOf(player: Player): number
	local data = DataService.GetData(player)
	if data == nil then
		return Tuning.BASE_MAX_STAMINA
	end
	return Stats.maxStamina(data)
end

local function killCharacter(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = 0
	end
end

local function eggName(rarity: string, kind: string): string
	local about = EggModels.describe(kind)
	return `{rarity} {if about then about.name else "egg"}`
end

local function withArticle(phrase: string): string
	return (if string.match(phrase, "^[AEIOU]") then "an " else "a ") .. phrase
end

-- At sunrise, tells everyone about the rarest eggs in the new lineup (Secret and up), rarest first.
local function announceLineup(eggs: { { zone: number, rarity: string, kind: string } })
	local seen = {}
	local notable = {}
	for _, entry in eggs do
		if Rarities.Info[entry.rarity].announce and not seen[entry.kind] then
			seen[entry.kind] = true
			table.insert(notable, entry)
		end
	end
	if #notable == 0 then
		return
	end
	table.sort(notable, function(a, b)
		local orderA, orderB = Rarities.Info[a.rarity].order, Rarities.Info[b.rarity].order
		if orderA ~= orderB then
			return orderA > orderB
		end
		return a.zone < b.zone
	end)
	local parts = {}
	for index = 1, math.min(2, #notable) do
		local entry = notable[index]
		table.insert(parts, `{withArticle(eggName(entry.rarity, entry.kind))} in the {Zones.List[entry.zone].name}`)
	end
	local text = "Sunrise! Rolling today: " .. table.concat(parts, " and ")
	if #notable > 2 then
		text ..= ` (+{#notable - 2} more)`
	end
	Net.Announce:FireAllClients(text, Rarities.Info[notable[1].rarity].color)
end

-- Turns what the rules say happened into remotes and saved data.
local function dispatch(events)
	for _, event in events do
		local kind = event.type
		if kind == "EggSpawned" then
			-- With `announce`, every client puts up the message saying where and when a Secret or rarer egg spawned,
			-- in the player's own time zone (see the client's EggController).
			Net.EggSpawned:FireAllClients(event.egg, event.announce)
		elseif kind == "LineupRolled" then
			announceLineup(event.eggs)
		elseif kind == "ObstacleHit" then
			local player = playersByUserId[event.rider]
			if player then
				Net.ObstacleHit:FireClient(player, event.obstacle, event.tier)
			end
		elseif kind == "PetHit" then
			local player = playersByUserId[event.rider]
			if player then
				Net.PetHit:FireClient(player, event.obstacle, event.tier)
			end
		elseif kind == "ObstacleKnocked" then
			Net.ObstacleKnocked:FireAllClients(event.obstacle, event.time)
		elseif kind == "EdgeHit" then
			Net.EggLateral:FireAllClients(event.id, event.lateral, event.z, event.heading, event.time)
			local player = playersByUserId[event.rider]
			if player then
				Net.EdgeHit:FireClient(player, event.lateral, event.z, event.heading)
			end
		elseif kind == "EggSlowed" then
			Net.EggSlowed:FireAllClients(event.id, event.slow)
		elseif kind == "EggRemoved" then
			Net.EggRemoved:FireAllClients(event.id, event.reason, event.by)
		elseif kind == "EggMounted" then
			Net.EggMounted:FireAllClients(event.id, event.rider, event.time)
		elseif kind == "EggLeft" then
			Net.EggLeft:FireAllClients(event.id, event.time, event.lateral, event.cracking, event.z)
		elseif kind == "EggDriven" then
			Net.EggLateral:FireAllClients(event.id, event.lateral, event.z, event.heading, event.time)
		elseif kind == "RideStarted" then
			local player = playersByUserId[event.rider]
			if player then
				-- A pet the player was riding goes away while they ride the egg.
				MountService.OnRideStarted(player)
				Net.RideStarted:FireClient(player, event.id, {
					startTime = event.startTime,
					startStamina = event.startStamina,
					drain = event.drain,
					claimTime = event.claimTime,
					combo = event.combo,
				})
			end
		elseif kind == "RideEnded" then
			local player = playersByUserId[event.rider]
			if player then
				Net.RideEnded:FireClient(player, event.reason, {
					eggId = event.id,
					zone = event.zone,
					rarity = event.rarity,
					kind = event.kind,
				})
			end
		elseif kind == "PetBucked" then
			local player = playersByUserId[event.rider]
			if player then
				MountService.Buck(player)
			end
		elseif kind == "PetKnocked" then
			-- A Titan egg or a meteor knocked them off their pet.
			local player = playersByUserId[event.rider]
			if player then
				MountService.KnockOff(player, event.by)
			end
		elseif kind == "MeteorFalling" then
			Net.MeteorFalling:FireAllClients(event.meteor)
		elseif kind == "EggMutated" then
			Net.EggMutated:FireAllClients(event.id, event.variant)
		elseif kind == "EggRestarted" then
			-- A tutorial starter egg set off, or went back to wait where it started.
			Net.EggRestarted:FireAllClients(event.id, event.spawnTime, event.lateral)
		elseif kind == "TitanLanded" then
			if titanListener then
				titanListener("Landed", event)
			end
		elseif kind == "TitanClaimed" then
			if titanListener then
				local player = playersByUserId[event.rider]
				titanListener("Claimed", {
					titanId = event.titanId,
					zone = event.zone,
					rarity = event.rarity,
					kind = event.kind,
					kg = event.kg,
					winner = if player then player.DisplayName else "Someone",
				})
			end
		elseif kind == "StaminaChanged" then
			local player = playersByUserId[event.rider]
			if player then
				Net.StaminaChanged:FireClient(player, event.value, event.time, event.rate, event.max)
				-- So everyone sees a rider tiring as their stamina is about to run out (cleared when it stops
				-- running down: the claim, or the end of the ride).
				player:SetAttribute(StaminaMath.RUNS_OUT_AT, StaminaMath.runsOutAt(event.value, event.time, event.rate))
			end
		elseif kind == "Claimed" then
			-- Into the inventory now; the rider keeps rolling on the egg until they get off.
			local player = playersByUserId[event.rider]
			if player then
				-- (A tutorial starter egg grows fast and hatches Normal: Logic/Hatchery.)
				InventoryService.AddEgg(
					player,
					event.zone,
					event.rarity,
					event.kind,
					nil,
					event.kg,
					event.variant,
					event.starter
				)
				for _, listener in claimListeners do
					task.spawn(listener, player, event.starter)
				end
			end
			Net.EggClaimed:FireAllClients(event.id, event.rider, event.rarity, event.kind)
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- Requests from players. Nothing a client sends is trusted: types are checked here, and the rules decide.

local function onRequestMount(player: Player, eggId: unknown)
	if typeof(eggId) ~= "number" or eggId ~= eggId then
		return
	end
	local egg = sim:getEgg(eggId)
	if egg == nil then
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return
	end

	-- The player must really be next to the egg, with some slack for network delay. In the endless last zone, the
	-- egg's copy nearest the player is the one they see.
	local time = now()
	local x, y, z = sim:eggCenter(egg, time)
	z = Runway.nearestImage(z, root.Position.Z)
	local offset = root.Position - Vector3.new(x, y, z)
	local across = Vector3.new(offset.X, 0, offset.Z).Magnitude
	-- A Titan egg stands far taller than a leap: it can be got onto from low down its side.
	local below = if egg.spec.titan then egg.spec.radius + Tuning.MOUNT_TOLERANCE else Tuning.MOUNT_TOLERANCE
	local inReach = across <= egg.spec.halfLength + Tuning.MOUNT_TOLERANCE
		and offset.Y <= egg.spec.radius + Tuning.MOUNT_TOLERANCE
		and offset.Y >= -below

	sim:requestMount(player.UserId, eggId, time, inReach)
end

local function onRequestDismount(player: Player)
	sim:requestDismount(player.UserId, now())
end

-- Where the player's pet is, as the server sees it, if they are riding one over the runway (RunwaySim.PetSpot). All
-- of it is worked out here from the server's own copy of the pet; nothing comes from the player.
local function petSpot(player: Player): RunwaySim.PetSpot?
	local petRoot = MountService.GetPetRoot(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if petRoot == nil or humanoid == nil or humanoid.Health <= 0 then
		return nil
	end
	local cframe = petRoot.CFrame
	local position = cframe.Position
	if position.Z < 0 then
		return nil
	end
	local look = cframe.LookVector
	local size = petRoot.Size
	local reachX, reachZ = Obstacles.petReach(size.X, size.Z, look.X, look.Z)
	return {
		lateral = Runway.lateralOf(position.X, position.Z),
		z = position.Z,
		reachX = reachX,
		reachZ = reachZ,
		speed = humanoid.WalkSpeed,
		-- How big it is drawn (its weight sets that): it tramples obstacles around its size or smaller.
		bulk = Obstacles.petBulk(size.X, size.Y, size.Z),
	}
end

-- The player's device saw their egg, or the pet they ride, run into an obstacle.
local function onReportHit(player: Player, obstacleId: unknown)
	if typeof(obstacleId) ~= "number" or obstacleId ~= obstacleId then
		return
	end
	if RunwayService.IsRiding(player) then
		sim:reportHit(player.UserId, obstacleId, now())
		return
	end
	local spot = petSpot(player)
	if spot then
		sim:reportPetHit(player.UserId, obstacleId, spot, now())
	end
end

-- Where every player is, for Magma Rain's meteors to fall near them (RunwaySim.setWatchers): at their egg while they
-- ride one (their character is held on it on their own device, not here), else where their character is.
local function watchers(time: number): { RunwaySim.Watcher }
	local list = {}
	for userId, player in playersByUserId do
		local rider = sim:getRider(userId)
		local egg = if rider and rider.eggId then sim:getEgg(rider.eggId) else nil
		if egg then
			local x, _, z = sim:eggCenter(egg, time)
			table.insert(list, { id = userId, lateral = Runway.lateralOf(x, z), z = z })
		else
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local position = root.Position
				table.insert(list, { id = userId, lateral = Runway.lateralOf(position.X, position.Z), z = position.Z })
			end
		end
	end
	return list
end

-- The server's own check on everyone riding a pet down the runway.
local function checkPets(time: number)
	for _, player in playersByUserId do
		local spot = petSpot(player)
		if spot then
			sim:checkPet(player.UserId, spot, time)
		end
	end
end

local function onReportEdge(player: Player)
	sim:reportEdge(player.UserId, now())
end

-- The rider's device says where it has their egg: `x` across the runway, and (since 4 Dec 2026, when eggs could be
-- turned) `z` down it, which way it faces (`heading`) and when it was there (`at`, server time). Everyone else draws it
-- from there (Shared/EggMotion.driveAt).
local function onRideLateral(player: Player, x: unknown, z: unknown, heading: unknown, at: unknown)
	if typeof(x) ~= "number" then
		return
	end
	local time = now()
	local last = lastLateralAt[player]
	if last and time - last < MIN_LATERAL_INTERVAL then
		return
	end
	lastLateralAt[player] = time

	local egg = if typeof(z) == "number" and typeof(heading) == "number"
		then sim:setDrive(player.UserId, z, x, heading, if typeof(at) == "number" then at else nil, time)
		else sim:setLateral(player.UserId, x, time)
	local drive = egg and egg.drive
	if egg and drive then
		Net.EggLateral:FireAllClients(egg.id, drive.lateral, drive.z, drive.heading, drive.time)
	end
end

-- Whether the player's character is alive, over the runway (not the hub), or fallen off its side into the chasm at a
-- gap (up to Tuning.FALL_OFF_REACH studs past the edge), and not riding an egg: someone who could have missed their
-- leap or fallen off.
local function isLeaping(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return false
	end
	local position = root.Position
	return position.Z >= 0
		and math.abs(Runway.lateralOf(position.X, position.Z)) <= Runway.halfWidthAt(position.Z) + Tuning.FALL_OFF_REACH
		and not RunwayService.IsRiding(player)
end

-- The player's device saw them miss their leap, or fall off the edge: offer them a revive if they have one (their
-- device holds them where they fell meanwhile). Without one, they go back to the hub as usual.
local function onMissedLeap(player: Player)
	local data = DataService.GetData(player)
	if data == nil or not isLeaping(player) then
		Net.ReviveOffer:FireClient(player, nil)
		return
	end
	local time = now()
	local endsAt = Revives.offer(reviveOffers, data, player.UserId, time)
	if endsAt then
		offEggSince[player] = nil
	end
	Net.ReviveOffer:FireClient(player, endsAt)
end

local function onUseRevive(player: Player)
	local data = DataService.GetData(player)
	if data == nil or not isLeaping(player) then
		return
	end
	if Revives.use(reviveOffers, data, player.UserId, now()) then
		-- A fresh leap: the backstop's clock starts again.
		offEggSince[player] = nil
		Net.Revived:FireClient(player, Revives.count(data))
	end
end

local function onDeclineRevive(player: Player)
	if reviveOffers[player.UserId] ~= nil then
		Revives.cancel(reviveOffers, player.UserId)
		killCharacter(player)
	end
end

-- What a client needs when it starts: every egg on the runway and its own numbers.
local function onGetSnapshot(player: Player)
	local time = now()
	local rider = sim:getRider(player.UserId)
	local data = DataService.GetData(player)
	return {
		eggs = sim:snapshot(),
		-- Obstacles someone ran into that are not back yet: { obstacle = original id, time }.
		knocked = sim:knockedObstacles(time),
		-- Magma Rain's meteors still falling: { id, lateral, z, landAt, radius }.
		meteors = sim:meteorsFalling(),
		stamina = if rider
			then {
				value = rider.staminaValue,
				time = rider.staminaTime,
				rate = rider.staminaRate,
				max = rider.maxStamina,
			}
			else nil,
		agility = if rider then rider.agility else Tuning.BASE_AGILITY,
		inventory = InventoryService.GetState(player),
		dollars = if data then data.Dollars else 0,
		serverTime = time,
	}
end

----------------------------------------------------------------------------------------------------------------
-- Players

local function hookCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			Revives.cancel(reviveOffers, player.UserId)
			sim:killRider(player.UserId, now())
		end)
	end
end

local function onDataLoaded(player: Player, _data)
	playersByUserId[player.UserId] = player
	createFocus(player)
	sim:addRider(player.UserId, maxStaminaOf(player), Tuning.BASE_AGILITY, now())

	player.CharacterAdded:Connect(function(character)
		hookCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		Revives.cancel(reviveOffers, player.UserId)
		sim:killRider(player.UserId, now())
	end)
	if player.Character then
		task.spawn(hookCharacter, player, player.Character)
	end
end

local function onPlayerRemoving(player: Player)
	sim:removeRider(player.UserId, now())
	playersByUserId[player.UserId] = nil
	lastLateralAt[player] = nil
	offEggSince[player] = nil
	Revives.cancel(reviveOffers, player.UserId)
	local part = focusParts[player]
	if part then
		focusParts[player] = nil
		part:Destroy()
	end
end

-- Players never walk on the runway: once past the start zone they must be on an egg, on their pet (pets carry their
-- riders down the runway: MountService), or leaping to an egg. Each player's own device kills them the moment they
-- touch the runway on foot (see the client's RideController); this is the server's backstop, in case that does not
-- happen. Only an admin flying (the admin panel) is spared.
local function checkLeaps(time: number)
	-- Players offered a revive who let it run out go back to the hub.
	for _, userId in Revives.expire(reviveOffers, time) do
		local player = playersByUserId[userId]
		if player then
			killCharacter(player)
		end
	end
	for _, player in playersByUserId do
		if Revives.isWaiting(reviveOffers, player.UserId, time) then
			-- Held where they fell while they decide.
			offEggSince[player] = nil
			continue
		end
		local rider = sim:getRider(player.UserId)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local onFoot = humanoid ~= nil
			and humanoid.Health > 0
			and root ~= nil
			and root:IsA("BasePart")
			and root.Position.Z >= 0
			and math.abs(Runway.lateralOf(root.Position.X, root.Position.Z)) <= Runway.halfWidthAt(root.Position.Z)
			and not (rider and rider.eggId ~= nil)
			and not MountService.IsMounted(player)
			and player:GetAttribute(AdminTools.FLYING) ~= true
		if not onFoot then
			offEggSince[player] = nil
		else
			local since = offEggSince[player] or time
			offEggSince[player] = since
			if time - since > Tuning.LEAP_TIME + Tuning.LEAP_SERVER_GRACE then
				offEggSince[player] = nil
				killCharacter(player)
			end
		end
	end
end

----------------------------------------------------------------------------------------------------------------
-- For other services

-- Works a player's Max Stamina out again from what they own. Call after anything that changes it.
function RunwayService.RefreshMaxStamina(player: Player)
	sim:setMaxStamina(player.UserId, maxStaminaOf(player), now())
end

-- Server luck for every egg dropped from now on (1 = normal). See Shared/LuckBoost.
function RunwayService.SetLuck(luck: number)
	sim:setLuck(luck)
end

-- Sets a player's Max Stamina directly, ignoring what they own (only the admin panel does this).
function RunwayService.SetMaxStamina(player: Player, maxStamina: number)
	sim:setMaxStamina(player.UserId, maxStamina, now())
end

-- Whether the player is riding an egg (their character is then on the egg, wherever the server last saw it).
function RunwayService.IsRiding(player: Player): boolean
	local rider = sim:getRider(player.UserId)
	return rider ~= nil and rider.eggId ~= nil
end

function RunwayService.GetMaxStamina(player: Player): number
	local rider = sim:getRider(player.UserId)
	return if rider then rider.maxStamina else Tuning.BASE_MAX_STAMINA
end

-- Drops an egg of a chosen rarity in a zone, if that rarity can drop there. Returns whether it did.
-- `kind` picks one particular egg of the zone (its rarity then comes from the zone's lineup). `placement`
-- ({ z, lateral }) drops it somewhere on the runway other than the zone's chute. `kg` gives it that weight instead of a
-- rolled one.
function RunwayService.DropEgg(
	zoneId: number,
	rarity: string?,
	kind: string?,
	placement: RunwaySim.Placement?,
	kg: number?
): boolean
	return sim:spawnEgg(zoneId, now(), rarity, kind, placement, kg) ~= nil
end

-- Removes every egg nobody is riding, as a closure does. Returns how many went.
function RunwayService.ClearEggs(): number
	return sim:clearUnridden()
end

-- Fills a player's stamina to their Max Stamina.
function RunwayService.RefillStamina(player: Player)
	sim:refillStamina(player.UserId, now())
end

-- Takes a player off the egg they are riding, as if they had hopped off. Does nothing if they are not riding.
function RunwayService.Dismount(player: Player)
	sim:requestDismount(player.UserId, now())
end

-- Lands a Titan egg of the Titan Egg event (one more, if some are on already): `kind` (one of the zone's eggs of
-- `rarity`), weighing `kg`, lands at the start of zone `zoneId` now (RunwaySim.startTitan). Returns whether it landed.
function RunwayService.StartTitan(zoneId: number, rarity: string, kind: string, kg: number): boolean
	return sim:startTitan(zoneId, rarity, kind, kg, now()) ~= nil
end

-- Ends the Titan Egg event: its eggs land no more (and go now, unless someone is riding one).
function RunwayService.StopTitan()
	sim:stopTitan()
end

-- The Titan Egg event's eggs still to be won ({ titanId, zone, rarity, kind, kg, ... }), oldest first.
function RunwayService.GetTitans(): { RunwaySim.Titan }
	return sim:getTitans()
end

-- Starts or stops Magma Rain's meteors.
function RunwayService.SetMagmaRain(on: boolean)
	sim:setMagmaRain(on, now())
end

-- `listener(stage, info)` is told when the Titan Egg event's egg lands ("Landed": { id, zone, rarity, kind, kg,
-- first }) or is won ("Claimed": { zone, rarity, kind, kg, winner }).
function RunwayService.OnTitan(listener: (stage: string, info: { [string]: any }) -> ())
	titanListener = listener
end

-- The tutorial's starter eggs (Config/Tutorial; the rules in Logic/RunwaySim). TutorialService puts one down for each
-- new player, starts it when they leap, sends it back to wait when they miss it, and takes it away at the end.

-- Puts a starter egg down for `player`, waiting just past the START ZONE. Returns its id.
function RunwayService.AddStarterEgg(player: Player): number?
	local egg = sim:addStarterEgg(player.UserId, now())
	return if egg then egg.id else nil
end

-- A starter egg's state: whether it is still waiting for its player to leap, and whether someone is riding it. Nil if
-- it is gone (a closure, or the end of its lap).
function RunwayService.GetStarterEgg(eggId: number): { waiting: boolean, ridden: boolean }?
	local egg = sim:getEgg(eggId)
	if egg == nil or egg.starterFor == nil then
		return nil
	end
	return { waiting = sim:isWaiting(egg, now()), ridden = egg.riderId ~= nil }
end

-- Its player has leapt: the starter egg sets off.
function RunwayService.StartStarterEgg(eggId: number): boolean
	return sim:startStarterEgg(eggId, now())
end

-- The starter egg, rolling with nobody on it, goes back to wait where it started.
function RunwayService.ResetStarterEgg(eggId: number): boolean
	return sim:resetStarterEgg(eggId, now())
end

-- Takes the starter egg away, unless someone is riding it.
function RunwayService.RemoveStarterEgg(eggId: number): boolean
	return sim:removeStarterEgg(eggId)
end

-- `listener(player, starter)` is told whenever a player claims an egg (`starter`: it was their starter egg).
function RunwayService.OnClaimed(listener: (Player, boolean) -> ())
	table.insert(claimListeners, listener)
end

-- The zone a player's character is standing in (1 when they are at the hub).
function RunwayService.GetZoneOf(player: Player): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return Runway.zoneAt(root.Position.Z) or 1
	end
	return 1
end

function RunwayService.Init()
	focusFolder = Instance.new("Folder")
	focusFolder.Name = "StreamingFocus"
	focusFolder.Parent = Workspace

	Net.RequestMount.OnServerEvent:Connect(onRequestMount)
	Net.RequestDismount.OnServerEvent:Connect(onRequestDismount)
	Net.ReportHit.OnServerEvent:Connect(onReportHit)
	Net.ReportEdge.OnServerEvent:Connect(onReportEdge)
	Net.RideLateral.OnServerEvent:Connect(onRideLateral)
	Net.MissedLeap.OnServerEvent:Connect(onMissedLeap)
	Net.UseRevive.OnServerEvent:Connect(onUseRevive)
	Net.DeclineRevive.OnServerEvent:Connect(onDeclineRevive)
	Net.GetSnapshot.OnServerInvoke = onGetSnapshot

	DataService.OnLoaded(onDataLoaded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	-- Riding a pet costs stamina (more for rarer and heavier pets), and a player too tired cannot get on. A pet heavy
	-- enough tramples obstacles.
	MountService.OnRidingChanged(function(player, onPet, drain)
		return sim:setOnPet(player.UserId, onPet, now(), drain)
	end)
end

function RunwayService.Start()
	RunService.Heartbeat:Connect(function()
		local time = now()
		sim:setPhase(CycleClock.getState(time).phase)
		if sim:isMagmaRain() then
			sim:setWatchers(watchers(time))
		end
		sim:step(time)
		checkPets(time)
		dispatch(sim:takeEvents())
		updateFocusParts(time)
		checkLeaps(time)
	end)
end

return RunwayService
