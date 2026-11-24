-- The local player's side of riding: asking to jump onto eggs, steering, hopping off, being thrown off, and
-- running into obstacles or the side of the runway (spotted here at once and reported; the server has the final say
-- and checks on its own). Nothing on the runway kills: a hit costs stamina and may slow the egg down, and the side
-- of the runway bounces the egg back.
--
-- While the player is in the air, a red circle shows the egg they are heading for, and once they get close to it they
-- are drawn onto it like a magnet, so landing never takes pixel-perfect timing (Shared/JumpAim).
--
-- The server decides everything that matters (whether a mount counts, stamina, claims). This controller only
-- asks, steers, and makes the result feel immediate.
--
-- Players never walk on the runway. Stepping onto it past the start zone on foot launches them into a long, floaty
-- leap, and so does jumping off an egg; they have Tuning.LEAP_TIME seconds to land on an egg. Touching the runway
-- first, or running out of time, sends them back to the hub. (Only an admin flying is spared. The server does it too
-- if this device does not; see RunwayService.)
--
-- A pet carries its rider onto the runway and down it, touching the ground as it runs (decided 23 Nov 2026).
-- Jumping is how a rider gets off their pet: there it leaps them off it for an egg, and the pet goes away; so does a
-- pet that bucks its rider off (out of stamina), and the rider leaps for an egg just the same. At the hub, jumping
-- just hops them off.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local AdminTools = Load.shared("Config", "AdminTools")
local EggModels = Load.shared("EggModels")
local EggMotion = Load.shared("EggMotion")
local Net = Load.shared("Net")
local NumberFormat = Load.shared("NumberFormat")
local Obstacles = Load.shared("Obstacles")
local Rarities = Load.shared("Config", "Rarities")
local Runway = Load.shared("Runway")
local Tuning = Load.shared("Config", "Tuning")

local EggController = require(script.Parent.EggController)
local InventoryController = require(script.Parent.InventoryController)
local MountController = require(script.Parent.MountController)
local RiderAnimationController = require(script.Parent.RiderAnimationController)
local UiState = require(script.Parent.Parent.Ui.UiState)

local localPlayer = Players.LocalPlayer

-- Seconds between mount requests while a jumping player is near an egg.
local MOUNT_REQUEST_INTERVAL = 0.25
-- After jumping off an egg, ignore that same egg for this long so the player does not land straight back on it.
local SAME_EGG_IGNORE_TIME = 1
-- A jump press only counts as "hop off" once the jump input that got the player onto the egg has been released.
local JUMP_RELEASE_GAP = 0.15
local MIN_RIDE_BEFORE_HOP = 0.3

local RideController = {}

local controls = nil
local agility = Tuning.BASE_AGILITY

-- os.clock() times
local stunnedUntil = 0
local lastMountRequestAt = 0
local lastLateralSentAt = 0
local lastJumpRequestAt = 0
local rideStartedAt = 0
local awaitingJumpRelease = false

local lastLeftEggId: number? = nil
local lastLeftAt = 0

-- While in the air: the egg the player is heading for (circled in red), and the one the magnet has hold of, if any.
local targetEggId: number? = nil
local magnetEggId: number? = nil

local function clearAim()
	targetEggId, magnetEggId = nil, nil
	EggController.ShowTarget(nil, false)
end

-- Obstacles this ride has hit, so each one counts once.
local rideHits: { [number]: boolean } = {}
-- Where the egg was last frame, to notice it being carried back one loop (its obstacles can then be hit again).
local rideLastZ: number? = nil

local BUMP_COLOR = Color3.fromRGB(255, 190, 90)
local OUCH_COLOR = Color3.fromRGB(255, 110, 110)
local SLOW_COLOR = Color3.fromRGB(255, 150, 70)

-- The words for each kind of hit, before the obstacle's name.
local HIT_WORDS = { Bump = "Bumped into", Crash = "Crashed into", Slow = "Slowed by" }
-- When the egg last bounced off the side of the runway here (the server's clock).
local lastEdgeAt = -math.huge

-- While leaping: when the time to land on an egg runs out (os.clock()), and the force that makes the leap floaty.
local leapEndsAt: number? = nil
local leapForce: VectorForce? = nil
-- A mount request is on its way: touching the runway does not count until the server has had time to answer.
local mountPendingUntil = 0
local MOUNT_PENDING_GRACE = 0.5
-- This character is about to go back to the hub (it missed its leap); nothing more to do.
local doomed = false
-- This character missed its leap and is held where it fell while the player decides whether to use a revive.
local downed = false
-- How far past the runway's sides still counts as over the runway (falling off the side is not a leap).
local RUNWAY_SLACK = 4

local function getCharacter(): (Humanoid?, BasePart?)
	local character = localPlayer.Character
	if character == nil then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

-- Left/right steering from -1 to 1, relative to the camera, from whatever the player is using
-- (keyboard, thumbstick, or gamepad).
local function readSteer(): number
	local move = Vector3.zero
	if controls then
		move = controls:GetMoveVector()
	end
	if move.Magnitude < 0.05 then
		return 0
	end
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return 0
	end
	-- Side to side on the runway is the world X axis.
	local world = camera.CFrame:VectorToWorldSpace(Vector3.new(move.X, 0, move.Z))
	return math.clamp(world.X, -1, 1)
end

-- Lighter gravity for the character while leaping.
local function setFloaty(root: BasePart, on: boolean)
	if on then
		if leapForce == nil or leapForce.Parent == nil then
			local attachment = Instance.new("Attachment")
			attachment.Name = "LeapAttachment"
			attachment.Parent = root
			local force = Instance.new("VectorForce")
			force.Name = "LeapForce"
			force.Attachment0 = attachment
			force.RelativeTo = Enum.ActuatorRelativeTo.World
			force.ApplyAtCenterOfMass = true
			force.Parent = root
			leapForce = force
		end
		local force = leapForce :: VectorForce
		force.Force = Vector3.new(0, root.AssemblyMass * Workspace.Gravity * (1 - Tuning.LEAP_GRAVITY), 0)
		force.Enabled = true
	elseif leapForce then
		leapForce.Enabled = false
	end
end

-- Launches the character into a leap: they have Tuning.LEAP_TIME seconds to land on an egg.
local function startLeap(humanoid: Humanoid, root: BasePart, velocity: Vector3)
	leapEndsAt = os.clock() + Tuning.LEAP_TIME
	UiState.leapEndsAt = leapEndsAt
	UiState.leaping:set(true)
	root.AssemblyLinearVelocity = velocity
	setFloaty(root, true)
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
end

local function endLeap(root: BasePart?)
	leapEndsAt = nil
	UiState.leapEndsAt = nil
	UiState.leaping:set(false)
	if root then
		setFloaty(root, false)
	elseif leapForce then
		leapForce.Enabled = false
	end
end

-- Takes the revive offer off the screen.
local function closeReviveOffer()
	downed = false
	UiState.reviveEndsAt = nil
	UiState.reviveOffered:set(false)
end

-- Back to the hub: the leap was missed and no revive is being used.
local function giveUp()
	closeReviveOffer()
	doomed = true
	local humanoid = getCharacter()
	if humanoid then
		humanoid.Health = 0
	end
end

local function missedLeap(humanoid: Humanoid, root: BasePart)
	endLeap(root)
	UiState.showToast("Missed the egg!", OUCH_COLOR)
	if UiState.Fusion.peek(UiState.revives) > 0 then
		-- Held where they fell while they choose (the server confirms they have a revive: Net.ReviveOffer).
		downed = true
		clearAim()
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = true
		UiState.reviveEndsAt = os.clock() + Tuning.REVIVE_OFFER_TIME
		UiState.reviveSeconds:set(Tuning.REVIVE_OFFER_TIME)
		UiState.reviveLeft:set(1)
		UiState.reviveOffered:set(true)
		Net.MissedLeap:FireServer()
		return
	end
	doomed = true
	humanoid.Health = 0
end

-- The server used one of the player's revives: back in the air with a fresh leap, just above the nearest egg they
-- could land on (the magnet takes hold at once), or straight up from where they fell if there is none near.
local function onRevived(revivesLeft: number?)
	if typeof(revivesLeft) == "number" then
		UiState.revives:set(revivesLeft)
	end
	if not downed then
		return
	end
	closeReviveOffer()
	local humanoid, root = getCharacter()
	if humanoid == nil or root == nil or humanoid.Health <= 0 then
		return
	end
	root.Anchored = false
	local now = Workspace:GetServerTimeNow()
	local _, target = EggController.NearestLandable(root.Position, now, Tuning.REVIVE_SEARCH_RANGE)
	local facing = CFrame.Angles(0, math.pi, 0)
	if target then
		local position = Vector3.new(target.x, target.seatY + Tuning.REVIVE_DROP_HEIGHT, target.z)
		root.CFrame = CFrame.new(position) * facing
		startLeap(humanoid, root, Vector3.new(target.vx or 0, 0, target.speed))
	else
		root.CFrame = CFrame.new(root.Position + Vector3.new(0, Tuning.REVIVE_LIFT, 0)) * facing
		startLeap(humanoid, root, Vector3.new(0, Tuning.LEAP_UP_SPEED * 0.5, Tuning.LEAP_FORWARD_SPEED))
	end
	UiState.showToast("Revived! Land on an egg!", Color3.fromRGB(255, 150, 190))
end

-- Whether a character root at `position` is standing on the runway (rather than in the air above it, or off the
-- side). The runway winds, so "across" is measured from its centre line there.
local function isOnRunway(position: Vector3): boolean
	return math.abs(Runway.lateralOf(position.X, position.Z)) <= Runway.halfWidthAt(position.Z)
		and position.Y - Runway.surfaceY(position.Z) < Tuning.STANDING_HEIGHT
end

-- Whether the player is flying (the admin panel).
local function isFlying(): boolean
	return localPlayer:GetAttribute(AdminTools.FLYING) == true
end

-- Whether the player is on their pet (the server says which pet they ride: Net.MountChanged).
local function onPet(): boolean
	return UiState.Fusion.peek(UiState.riddenPet) ~= ""
end

-- Whether a character root at `position` is over the runway: past the start zone, and between its sides (or only
-- just off them).
local function isOverRunway(position: Vector3): boolean
	return position.Z >= 0
		and math.abs(Runway.lateralOf(position.X, position.Z)) <= Runway.halfWidthAt(position.Z) + RUNWAY_SLACK
end

-- Every frame while not riding an egg: start a leap when the player steps onto the runway on foot (or the pet
-- carrying them there goes away), carry a leaping or pet-riding player back one loop at the end of the endless last
-- zone, and kill a leaping player if they touch the runway or run out of time.
local function updateLeap()
	if downed then
		-- Out of time to answer the revive offer.
		local endsAt = UiState.reviveEndsAt
		if endsAt and os.clock() >= endsAt then
			Net.DeclineRevive:FireServer()
			giveUp()
		end
		return
	end
	if doomed or UiState.ride ~= nil then
		return
	end
	local humanoid, root = getCharacter()
	if humanoid == nil or root == nil or humanoid.Health <= 0 then
		return
	end

	local position = root.Position
	if not isOverRunway(position) or isFlying() then
		-- Back over the hub, off the side (falling), or flying.
		if leapEndsAt ~= nil then
			endLeap(root)
		end
		return
	end
	if position.Z >= Runway.LOOP_END then
		-- (A pet is welded under its rider, so it comes too.)
		root.CFrame += Vector3.new(0, 0, -Runway.LOOP_LENGTH)
		position = root.Position
	end
	if onPet() then
		-- The pet carries them down the runway, its feet on the ground: no leap, and nothing to land on.
		if leapEndsAt ~= nil then
			endLeap(root)
		end
		return
	end

	if leapEndsAt == nil then
		-- Just stepped past the start zone onto the runway on foot, or the pet that carried them here went away.
		local velocity = root.AssemblyLinearVelocity
		startLeap(
			humanoid,
			root,
			if magnetEggId
				then velocity
				else Vector3.new(velocity.X, Tuning.LEAP_UP_SPEED, math.max(velocity.Z, Tuning.LEAP_FORWARD_SPEED))
		)
		return
	end

	local clock = os.clock()
	if clock < mountPendingUntil then
		return
	end
	if clock >= (leapEndsAt :: number) or isOnRunway(position) then
		missedLeap(humanoid, root)
	end
end

-- Lets go of the egg on this device. `reason` decides how the character leaves it.
local function release(reason: string)
	local ride = UiState.ride
	if ride == nil then
		return
	end
	local egg = EggController.GetEgg(ride.eggId)
	local eggSpeed = if egg then egg.spec.rollSpeed else 0

	UiState.ride = nil
	UiState.riding:set(false)
	UiState.rideClaimed:set(false)
	lastLeftEggId = ride.eggId
	lastLeftAt = os.clock()

	local humanoid, root = getCharacter()
	if humanoid == nil or root == nil then
		return
	end
	root.Anchored = false
	humanoid.Sit = false

	local side = if Runway.lateralOf(root.Position.X, root.Position.Z) >= 0 then 1 else -1
	if reason == "Dismount" then
		-- Leap forward off the egg, toward the next one.
		startLeap(humanoid, root, Vector3.new(0, Tuning.LEAP_UP_SPEED, eggSpeed + 4))
	elseif reason == "ThrownOff" then
		-- Lost their balance (ran out of stamina): tumble off to one side, stunned. Only a lucky landing on another
		-- egg saves them.
		stunnedUntil = os.clock() + Tuning.STUN_TIME
		humanoid.PlatformStand = true
		RiderAnimationController.Tumble(localPlayer.UserId)
		startLeap(humanoid, root, Vector3.new(side * 16, Tuning.LEAP_UP_SPEED * 0.6, eggSpeed * 0.5))
		task.delay(Tuning.STUN_TIME, function()
			if humanoid.Parent and humanoid.Health > 0 then
				humanoid.PlatformStand = false
				humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			end
		end)
	end
end

-- The player pressed jump while riding.
local function hopOff()
	if UiState.ride == nil then
		return
	end
	Net.RequestDismount:FireServer()
	-- Let go straight away rather than waiting for the server to answer; it always allows a hop off.
	release("Dismount")
end

-- The player pressed jump on their pet: the jump button is how they get off it (decided 23 Nov 2026). Over the
-- runway they leap off it for an egg, carried on at the pet's speed, and the pet runs on a moment and fades away; at
-- the hub they just hop off (Roblox's own jump), and the pet walks back to their pen. Either way they can call it
-- again at the hub. Returns whether they got off.
local function jumpOffPet(): boolean
	if UiState.ride ~= nil or doomed or downed or not onPet() or isFlying() then
		return false
	end
	local humanoid, root = getCharacter()
	if humanoid == nil or root == nil or humanoid.Health <= 0 then
		return false
	end
	UiState.actions.ridePet("")
	-- Off it here at once; the server's word (MountChanged) follows.
	UiState.riddenPet:set("")
	local velocity = root.AssemblyLinearVelocity
	local overRunway = isOverRunway(root.Position)
	MountController.LeaveLocally(velocity, overRunway)
	if overRunway then
		startLeap(
			humanoid,
			root,
			Vector3.new(velocity.X, Tuning.LEAP_UP_SPEED, math.max(velocity.Z, Tuning.LEAP_FORWARD_SPEED))
		)
	end
	return true
end

local function onRideStarted(eggId: number, info)
	local humanoid, root = getCharacter()
	if humanoid == nil or root == nil or humanoid.Health <= 0 then
		-- No character to put on the egg; give it back.
		Net.RequestDismount:FireServer()
		return
	end

	UiState.ride = {
		eggId = eggId,
		startTime = info.startTime,
		claimTime = info.claimTime,
		drain = info.drain,
		claimed = false,
	}
	rideStartedAt = os.clock()
	awaitingJumpRelease = true
	rideHits = {}
	rideLastZ = nil
	mountPendingUntil = 0
	endLeap(root)
	clearAim()

	-- Hold the character still; EggController stands it on top of the egg every frame. Seated, so the Humanoid
	-- does not try to walk or jump; RiderAnimationController makes it run on the egg instead of sitting.
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	humanoid.PlatformStand = false
	humanoid.Sit = true

	-- From here this device steers the egg, starting from wherever it was drawn.
	EggController.SetRider(eggId, localPlayer.UserId)
	local egg = EggController.GetEgg(eggId)
	if egg then
		local about = EggModels.describe(egg.kind)
		UiState.rideTitle:set(if about then `{egg.rarity} {about.name}` else `{egg.rarity} egg`)
	else
		UiState.rideTitle:set("Egg")
	end
	UiState.claimProgress:set(0)
	UiState.rideClaimed:set(false)
	UiState.riding:set(true)

	if info.combo and info.combo > 0 then
		UiState.showToast(`Hop combo x{info.combo}! +{math.floor(Tuning.HOP_COMBO_REFUND * 100)}% stamina`)
	end
end

-- The local player's claim meter filled: the egg is in their inventory. They stay on it, rolling, until they jump
-- off; the ride is just for show from now on.
local function onEggClaimed(eggId: number, userId: number, rarity: string, kind: string?)
	if userId ~= localPlayer.UserId then
		return
	end
	local info = Rarities.Info[rarity]
	local about = if kind then EggModels.describe(kind) else nil
	UiState.showToast(
		`CLAIMED! +1 {if about then about.name else rarity .. " egg"}`,
		if info then rgb(info.color) else nil,
		3
	)
	local ride = UiState.ride
	if ride and ride.eggId == eggId then
		ride.claimed = true
		UiState.rideClaimed:set(true)
		UiState.claimProgress:set(1)
	end
end

local function onRideEnded(reason: string, info)
	if reason == "ThrownOff" then
		UiState.showToast("Out of stamina!", OUCH_COLOR)
	end

	-- A hop off was already handled on this device when the button was pressed.
	local ride = UiState.ride
	if ride and ride.eggId == info.eggId then
		release(reason)
	end
end

-- The egg being ridden ran into an obstacle: spotted on this device (`lateral` nil: knock it clear here), or by
-- the server (`lateral`: where it knocked the egg).
local function onHit(obstacleId: number, lateral: number?)
	local ride = UiState.ride
	local obstacle = Obstacles.get(obstacleId)
	if ride == nil or obstacle == nil or rideHits[obstacleId] then
		return
	end
	rideHits[obstacleId] = true
	local egg = EggController.GetEgg(ride.eggId)
	if egg == nil then
		return
	end
	egg.lateral = lateral or Obstacles.clearLane(obstacle.row, egg.lateral, egg.spec.halfLength)
	egg.targetLateral = egg.lateral
	EggController.Wobble(egg.id)

	-- What it costs (as on the server): stamina, unless the egg is already claimed, and maybe a slow-down, shown
	-- here at once (the server's own slow-down follows).
	local kind = Obstacles.Config.Kinds[obstacle.kind]
	local effect = Tuning.HIT_EFFECTS[obstacle.tier]
	if effect and effect.slow > 0 and lateral == nil then
		EggController.SlowDown(egg.id, Workspace:GetServerTimeNow(), effect.slow)
	end
	local text = kind.hitText or `{HIT_WORDS[obstacle.tier] or "Into"} {kind.name}!`
	if effect and not ride.claimed then
		text ..= ` -{NumberFormat.abbreviate(egg.spec.requirement * effect.stamina)} stamina`
	end
	UiState.showToast(text, if obstacle.tier == "Bump" then BUMP_COLOR else SLOW_COLOR)
end

-- The egg being ridden bounced off the side of the runway: spotted on this device (`lateral` nil: bounce it here),
-- or by the server (`lateral`: where it bounced the egg to).
local function onEdge(lateral: number?)
	local ride = UiState.ride
	local egg = if ride then EggController.GetEgg(ride.eggId) else nil
	if ride == nil or egg == nil then
		return
	end
	local now = Workspace:GetServerTimeNow()
	if lateral ~= nil and now - lastEdgeAt < Tuning.WALL_BOUNCE_COOLDOWN + 0.5 then
		-- Already bounced here; just agree with the server about where the egg ended up.
		egg.lateral = lateral
		egg.targetLateral = lateral
		return
	end
	lastEdgeAt = now
	local side = if egg.lateral >= 0 then 1 else -1
	local z = Runway.wrapZ(EggMotion.zAt(egg.spawnTime, egg.startZ, egg.spec.rollSpeed, now, egg.slow))
	local limit = Runway.maxLateral(egg.spec.halfLength, z, side)
	egg.lateral = lateral or side * math.max(0, limit - Tuning.WALL_KNOCKBACK)
	egg.targetLateral = egg.lateral
	EggController.Wobble(egg.id)
	local effect = Tuning.HIT_EFFECTS.Wall
	if lateral == nil then
		EggController.SlowDown(egg.id, now, effect.slow)
	end
	local text = "Bounced off the wall!"
	if not ride.claimed then
		text ..= ` -{NumberFormat.abbreviate(egg.spec.requirement * effect.stamina)} stamina`
	end
	UiState.showToast(text, BUMP_COLOR)
end

-- The egg the player just jumped off, which they cannot land straight back on.
local function ignoredEgg(clock: number): number?
	return if clock - lastLeftAt < SAME_EGG_IGNORE_TIME then lastLeftEggId else nil
end

-- Every frame while in the air: pick the egg the player is heading for and circle it, and once they are close enough,
-- draw them onto it. (A flying admin is not pulled about.)
local function aim()
	if UiState.ride ~= nil or doomed or downed then
		clearAim()
		return
	end
	local humanoid, root = getCharacter()
	if humanoid == nil or root == nil or humanoid.Health <= 0 then
		clearAim()
		return
	end
	local clock = os.clock()
	local state = humanoid:GetState()
	if
		clock < stunnedUntil or (state ~= Enum.HumanoidStateType.Freefall and state ~= Enum.HumanoidStateType.Jumping)
	then
		clearAim()
		return
	end

	local now = Workspace:GetServerTimeNow()
	local ignore = ignoredEgg(clock)
	local carried = isFlying()
	local position = root.Position
	local velocity = root.AssemblyLinearVelocity
	-- Judged by where the jump is heading (the leap is floaty). Flying, by where they are now: flying holds them up,
	-- so they do not fall the way a jump does.
	local jumper = {
		x = position.X,
		y = position.Y,
		z = position.Z,
		vx = if carried then 0 else velocity.X,
		vy = if carried then 0 else velocity.Y,
		vz = if carried then 0 else velocity.Z,
		gravity = if carried then 0 else Workspace.Gravity * (if leapEndsAt then Tuning.LEAP_GRAVITY else 1),
	}

	if magnetEggId and not EggController.IsLandable(magnetEggId, ignore) then
		-- Someone else got there first.
		magnetEggId = nil
	end
	if magnetEggId == nil then
		targetEggId = EggController.FindTarget(jumper, now, ignore, targetEggId)
		if targetEggId and EggController.InMagnetRange(targetEggId, jumper, now) then
			magnetEggId = targetEggId
		end
	else
		targetEggId = magnetEggId
	end

	if magnetEggId and not carried then
		local pull = EggController.MagnetVelocity(magnetEggId, jumper, now)
		if pull then
			root.AssemblyLinearVelocity = pull
		end
	end
	EggController.ShowTarget(targetEggId, magnetEggId ~= nil)
end

-- While leaping next to an egg, ask the server to put us on it.
local function lookForEgg()
	if UiState.ride ~= nil or downed then
		return
	end
	local clock = os.clock()
	if clock < stunnedUntil or clock - lastMountRequestAt < MOUNT_REQUEST_INTERVAL then
		return
	end
	local humanoid, root = getCharacter()
	if humanoid == nil or root == nil or humanoid.Health <= 0 then
		return
	end
	local state = humanoid:GetState()
	if state ~= Enum.HumanoidStateType.Freefall and state ~= Enum.HumanoidStateType.Jumping then
		return
	end

	local ignore = ignoredEgg(clock)
	local now = Workspace:GetServerTimeNow()
	-- The egg the magnet has hold of, once it has drawn them onto it; else whichever egg they are touching.
	local eggId = magnetEggId
	if eggId == nil or not EggController.CanMountFrom(eggId, root.Position, now) then
		eggId = EggController.FindMountable(root.Position, now, ignore)
	end
	if eggId then
		lastMountRequestAt = clock
		mountPendingUntil = clock + MOUNT_PENDING_GRACE
		Net.RequestMount:FireServer(eggId)
	end
end

-- Runs every frame before the eggs are drawn: applies steering to the egg being ridden.
local function steer(deltaTime: number)
	local ride = UiState.ride
	if ride == nil then
		return
	end
	local egg = EggController.GetEgg(ride.eggId)
	if egg == nil then
		return
	end

	local humanoid = getCharacter()
	if humanoid and not humanoid.Sit then
		-- Pressing jump stands the character up; keep it seated for as long as the ride lasts.
		humanoid.Sit = true
	end

	local now = Workspace:GetServerTimeNow()
	local z = Runway.wrapZ(EggMotion.zAt(egg.spawnTime, egg.startZ, egg.spec.rollSpeed, now, egg.slow))
	egg.lateral = Runway.clampLateral(egg.lateral + readSteer() * agility * deltaTime, egg.spec.halfLength, z)
	egg.targetLateral = egg.lateral

	-- The side of the runway: the egg bounces back off it. Tell the server, and show it now.
	if Runway.isAtEdge(egg.lateral, egg.spec.halfLength, z) and now - lastEdgeAt >= Tuning.WALL_BOUNCE_COOLDOWN then
		Net.ReportEdge:FireServer()
		onEdge(nil)
	end

	-- Obstacles: report a hit straight away so the server can check it, and show it now.
	if rideLastZ and z < rideLastZ - Runway.LOOP_LENGTH / 2 then
		-- Carried back one loop: the obstacles ahead can be hit again (as on the server).
		rideHits = {}
	end
	rideLastZ = z
	local hit = Obstacles.hitAt(egg.lateral, z, egg.spec.halfLength, egg.spec.radius, now, Tuning.HIT_GRAZE)
	if hit and not rideHits[hit.id] then
		Net.ReportHit:FireServer(hit.id)
		onHit(hit.id, nil)
		if UiState.ride == nil then
			return
		end
	end

	local clock = os.clock()
	if clock - lastLateralSentAt >= 1 / Tuning.LATERAL_SEND_RATE then
		lastLateralSentAt = clock
		Net.RideLateral:FireServer(egg.lateral)
	end
end

local function onCharacterAdded(character: Model)
	-- A fresh character is never riding or leaping, and starts at the hub.
	UiState.ride = nil
	UiState.riding:set(false)
	UiState.rideClaimed:set(false)
	stunnedUntil = 0
	mountPendingUntil = 0
	doomed = false
	closeReviveOffer()
	leapForce = nil
	endLeap(nil)
	clearAim()

	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			doomed = true
			closeReviveOffer()
			endLeap(nil)
			if UiState.ride ~= nil then
				UiState.ride = nil
				UiState.riding:set(false)
				UiState.rideClaimed:set(false)
			end
			-- Let the body fall rather than hang where the egg was.
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				root.Anchored = false
			end
		end)
	end
end

function RideController.Init()
	Net.RideStarted.OnClientEvent:Connect(onRideStarted)
	Net.RideEnded.OnClientEvent:Connect(onRideEnded)
	Net.EggClaimed.OnClientEvent:Connect(onEggClaimed)

	-- Revives: the server's answer to a missed leap, the buttons on the offer, and a revive used.
	Net.ReviveOffer.OnClientEvent:Connect(function(endsAt)
		if downed and typeof(endsAt) ~= "number" then
			-- No revive after all (the server's count is the one that counts).
			giveUp()
		end
	end)
	Net.Revived.OnClientEvent:Connect(onRevived)
	UiState.actions.useRevive = function()
		if downed then
			Net.UseRevive:FireServer()
		end
	end
	UiState.actions.declineRevive = function()
		if downed then
			Net.DeclineRevive:FireServer()
			giveUp()
		end
	end

	Net.ObstacleHit.OnClientEvent:Connect(function(obstacleId: number, _tier: string, lateral: number)
		onHit(obstacleId, lateral)
	end)
	Net.EdgeHit.OnClientEvent:Connect(function(lateral: number)
		if typeof(lateral) == "number" then
			onEdge(lateral)
		end
	end)

	Net.StaminaChanged.OnClientEvent:Connect(function(value: number, time: number, rate: number, max: number)
		UiState.staminaState = { value = value, time = time, rate = rate, max = max }
		UiState.maxStamina:set(max)
		EggController.SetLocalMaxStamina(max)
	end)

	Net.Announce.OnClientEvent:Connect(function(text: string, color: { number }?)
		UiState.showToast(text, if color then rgb(color) else nil, 4)
	end)

	UserInputService.JumpRequest:Connect(function()
		local clock = os.clock()
		lastJumpRequestAt = clock
		if UiState.ride ~= nil and not awaitingJumpRelease and clock - rideStartedAt >= MIN_RIDE_BEFORE_HOP then
			hopOff()
		elseif UiState.ride == nil then
			jumpOffPet()
		end
	end)

	RunService.Heartbeat:Connect(function()
		if awaitingJumpRelease and os.clock() - lastJumpRequestAt > JUMP_RELEASE_GAP then
			awaitingJumpRelease = false
		end
		aim()
		lookForEgg()
		updateLeap()
	end)

	-- Before the eggs are drawn (EggController renders just before the camera).
	RunService:BindToRenderStep("RollAnEgg_Steer", Enum.RenderPriority.Input.Value + 1, steer)

	localPlayer.CharacterAdded:Connect(onCharacterAdded)
	if localPlayer.Character then
		task.spawn(onCharacterAdded, localPlayer.Character)
	end
end

function RideController.Start()
	-- The standard Roblox control scripts give us one movement reading for keyboard, touch, and gamepad.
	local ok, result = pcall(function()
		local playerScripts = localPlayer:WaitForChild("PlayerScripts")
		local playerModule = require(playerScripts:WaitForChild("PlayerModule") :: ModuleScript) :: any
		return playerModule:GetControls()
	end)
	if ok then
		controls = result
	else
		warn(`[RideController] could not load movement controls: {result}`)
	end

	-- Everything already on the runway, plus this player's own numbers.
	local gotSnapshot, snapshot = pcall(function()
		return Net.GetSnapshot:InvokeServer()
	end)
	if gotSnapshot and typeof(snapshot) == "table" then
		EggController.LoadSnapshot(snapshot.eggs)
		if snapshot.stamina then
			UiState.staminaState = snapshot.stamina
			UiState.maxStamina:set(snapshot.stamina.max)
			EggController.SetLocalMaxStamina(snapshot.stamina.max)
		end
		agility = snapshot.agility or agility
		InventoryController.Apply(snapshot.inventory)
		UiState.dollars:set(snapshot.dollars or 0)
	else
		warn(`[RideController] could not load the runway snapshot: {snapshot}`)
	end
end

return RideController
