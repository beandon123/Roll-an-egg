-- Riding pets: a player picks one of their pets to ride (the Ride button on its card) and it appears under them,
-- carrying them at its own speed (Shared/PetWorth: rarer pets, and Gold, Diamond and Rainbow ones, are faster).
--
-- The pet is welded under the character's root part, so wherever the player runs it comes along, on every screen.
-- The character is lifted (Humanoid.HipHeight) so the pet's feet are on the ground and the rider sits on its back,
-- and runs at the pet's speed (Humanoid.WalkSpeed). Clients make it walk when its rider moves and seat the rider
-- (MountController).
--
-- Riding a pet costs stamina every second, more for rarer and bigger pets (Shared/PetWorth.rideDrain; the runway
-- rules keep everyone's stamina: RunwayService), so the more Max Stamina a player has, the longer they can ride. When
-- it runs out, the pet bucks them off. A player who is too tired cannot get on.
--
-- A pet running into an obstacle costs its rider stamina and is slowed for a moment, like an egg (decided 26 Nov
-- 2026; RunwayService checks, the rider's device slows it). Obstacles are solid to nobody, so a pet never climbs one.
--
-- A pet carries its rider onto the runway and down it (decided 23 Nov 2026); jumping off it there leaps for an egg
-- (the client's RideController). A pet is only ever called out at the hub, so it cannot catch a player who missed a
-- leap or fell off the edge. Getting on an egg sends the pet away, and it stays away until they call it again. A pet
-- run off the edge at a gap in the banks falls with its rider (decided 25 Nov 2026), who lets go of it as they fall
-- off: it runs on and fades where it was left.
--
-- Getting off a pet is done with the jump button (decided 23 Nov 2026: the client sends Ride ""). A pet its rider
-- leaves on the runway (leaping off it, bucked off, or onto an egg) keeps running on down the runway for a couple of
-- seconds, then slows to a stop and fades away; one left at the hub (jumped off, bucked off, or onto the training
-- stick) walks back to its owner's pen and fades away there (decided 23 Nov 2026: Shared/LeftPet; see leaveBehind).
-- One whose pet was sold, or whose rider respawned or left the game, goes at once.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local LeftPet = require(Shared.LeftPet)
local Net = require(Shared.Net)
local PetRig = require(Shared.PetRig)
local PetWorth = require(Shared.PetWorth)
local Saddles = require(Shared.Config.Saddles)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)
local Hatchery = require(script.Parent.Parent.Logic.Hatchery)

-- How far above the pet's seat the rider's root part sits: in its saddle (Shared/PetRig).
local SEAT_RISE = 1.5 + PetRig.SADDLE_HEIGHT
local TIRED_COLOR = { 255, 190, 90 }
-- A pet left going slower than this (studs per second, across the ground) was standing still.
local STANDING_SPEED = 2

local MountService = {}

-- Told when a player gets on (true) or off (false) their pet, and on getting on, what riding it costs a second;
-- returns false to keep them off (too tired). Set by RunwayService, which keeps everyone's stamina.
local ridingChanged: ((Player, boolean, number?) -> boolean)? = nil
-- The rider's own walking speed, given back to their character when they get off (WalkSpeedService). Without it, the
-- speed they had when they got on is put back.
local ownWalkSpeed: ((Player) -> number)? = nil

type Riding = {
	-- The player wants to be on their pet (they pressed Ride and have not got off).
	wants: boolean,
	model: Model?,
	-- The humanoid's own numbers, put back when the pet goes.
	hipHeight: number,
	walkSpeed: number,
	-- Bumped whenever the pet is sent away, so a pending return can tell it is out of date.
	token: number,
}

local riding: { [Player]: Riding } = {}
local folder: Folder

local function stateOf(player: Player): Riding
	local state = riding[player]
	if state == nil then
		state = { wants = false, model = nil, hipHeight = 0, walkSpeed = 16, token = 0 }
		riding[player] = state
	end
	return state
end

local function humanoidAndRoot(player: Player): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

local function tell(player: Player, uid: string, speed: number)
	Net.MountChanged:FireClient(player, uid, speed)
end

-- Whether a character's root part at `position` is past the start of the runway: over it, or fallen off its side
-- into the chasm at a gap in the banks (decided 25 Nov 2026: no railings). The hub lies wholly before it.
local function isPastStart(position: Vector3): boolean
	return position.Z >= 0
end

-- A pet `player` has left, where their character's root part is now (`root`, going at its velocity), with a top
-- speed of `topSpeed`. Its root part is held where it was left here; every device moves it on from there and fades it
-- (the client's MountController, with Shared/LeftPet), from when it was left (LeftAt) and:
--   * on the runway (or with no plot to go to): the way it was going (LeftDirection, across the ground) and how fast
--     (LeftSpeed): it runs on, then slows to a stop as it fades;
--   * at the hub: the plot it walks home to (LeftPlot).
-- It goes once it has faded.
local function leaveBehind(player: Player, model: Model, root: BasePart?, topSpeed: number)
	local petRoot = model.PrimaryPart
	if petRoot then
		local weld = petRoot:FindFirstChild("MountWeld")
		if weld then
			weld:Destroy()
		end
		-- The rest of the pet hangs from its root by its joints, so it all stays together.
		petRoot.Anchored = true
	end
	model:SetAttribute("Rider", nil)
	model:SetAttribute("LeftAt", Workspace:GetServerTimeNow())

	local plot = PlotService.GetPlot(player)
	local at = if petRoot then petRoot.CFrame.Position else (if root then root.Position else Vector3.zero)
	local lifetime
	if plot and root and not isPastStart(root.Position) then
		model:SetAttribute("LeftPlot", plot)
		lifetime = LeftPet.homeLifetime(plot, at.X, at.Z)
	else
		local velocity = if root then root.AssemblyLinearVelocity else Vector3.zero
		local across = Vector3.new(velocity.X, 0, velocity.Z)
		local speed = math.min(across.Magnitude, topSpeed)
		if speed < STANDING_SPEED then
			speed = 0
		end
		model:SetAttribute("LeftSpeed", speed)
		model:SetAttribute("LeftDirection", if speed > 0 then across.Unit else Vector3.zero)
		lifetime = LeftPet.lifetime()
	end
	task.delay(lifetime, function()
		model:Destroy()
	end)
end

-- Sends the pet away (if it is out) and puts the rider back on their own feet. `left`: the rider left it (jumped
-- off, bucked off, onto an egg or their training stick), so it runs on or walks home and fades away (leaveBehind);
-- otherwise it goes at once.
local function unsummon(player: Player, left: boolean?)
	local state = stateOf(player)
	state.token += 1
	if state.model then
		local humanoid, root = humanoidAndRoot(player)
		if left then
			leaveBehind(player, state.model, root, if humanoid then humanoid.WalkSpeed else 0)
		else
			state.model:Destroy()
		end
		state.model = nil
		if humanoid then
			humanoid.HipHeight = state.hipHeight
			humanoid.WalkSpeed = if ownWalkSpeed then ownWalkSpeed(player) else state.walkSpeed
		end
		if ridingChanged then
			ridingChanged(player, false)
		end
	end
	tell(player, "", 0)
end

-- Brings the player's chosen pet out under them.
local function summon(player: Player)
	local state = stateOf(player)
	local data = DataService.GetData(player)
	local pet = data and Hatchery.mount(data)
	local humanoid, root = humanoidAndRoot(player)
	if pet == nil or humanoid == nil or root == nil then
		return
	end
	if state.model then
		unsummon(player)
	end
	if isPastStart(root.Position) then
		-- Pets come out at the hub (and ride onto the runway from there), never under a player leaping for an egg or
		-- falling off the edge.
		state.wants = false
		tell(player, "", 0)
		Net.Notice:FireClient(player, "Call your pet at the hub, then ride it onto the runway!", TIRED_COLOR)
		return
	end
	-- Drawn at its weight's size (Shared/Weight).
	local model = PetRig.build(pet.kind, pet.variant, pet.kg)
	if model == nil then
		return
	end
	if ridingChanged and not ridingChanged(player, true, PetWorth.rideDrain(pet)) then
		model:Destroy()
		state.wants = false
		tell(player, "", 0)
		Net.Notice:FireClient(player, "Too tired to ride! Rest a moment first.", TIRED_COLOR)
		return
	end
	-- A saddle on its back for the rider, moving with the limb they sit on (Shared/PetRig): the zone saddle they picked
	-- in the Index, if any (Config/Saddles).
	PetRig.addSaddle(model, Saddles.equippedOf(data))
	local petRoot = model.PrimaryPart :: BasePart
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanQuery = false
			part.Massless = true
		end
	end
	local seat = (model:GetAttribute("SeatOffset") or Vector3.zero) :: Vector3
	local groundOffset = (model:GetAttribute("GroundOffset") or 0) :: number
	-- The pet's seat just under the rider, facing the way they face. The pet is not in the Workspace yet, so its joints
	-- do not hold: every part is moved (PivotTo), not just the root, or the rest of it would be left behind.
	model:PivotTo(root.CFrame * CFrame.new(-seat - Vector3.new(0, SEAT_RISE, 0)))
	local weld = Instance.new("WeldConstraint")
	weld.Name = "MountWeld"
	weld.Part0 = root
	weld.Part1 = petRoot
	weld.Parent = petRoot
	model.Name = pet.kind
	model:SetAttribute("Rider", player.UserId)
	model.Parent = folder

	state.model = model
	state.hipHeight = humanoid.HipHeight
	state.walkSpeed = humanoid.WalkSpeed
	-- High enough that the pet's feet touch the ground with the rider on its back.
	humanoid.HipHeight = math.max(state.hipHeight, groundOffset + seat.Y + SEAT_RISE - root.Size.Y / 2)
	local speed = PetWorth.mountSpeed(pet)
	humanoid.WalkSpeed = speed
	tell(player, pet.uid, speed)
end

-- The player asked to ride a pet (its uid), or to get off (""). Riding a pet chooses it as the one they ride.
function MountService.Ride(player: Player, uid: string)
	local data = DataService.GetData(player)
	if data == nil then
		return
	end
	local state = stateOf(player)
	if uid == "" then
		-- They jumped off it: on the runway it runs on and fades away, at the hub it walks home to their pen.
		state.wants = false
		unsummon(player, true)
		return
	end
	if not Hatchery.setMount(data, uid) then
		return
	end
	state.wants = true
	summon(player)
end

-- Whether the player is on their pet right now.
function MountService.IsMounted(player: Player): boolean
	return stateOf(player).model ~= nil
end

-- The root part of the pet the player is riding (the size of the whole pet, facing the way it runs), if they are on
-- one. RunwayService checks it against the obstacles.
function MountService.GetPetRoot(player: Player): BasePart?
	local model = stateOf(player).model
	return if model and model:GetAttribute("Rider") ~= nil then model.PrimaryPart else nil
end

-- After the player's pets change (one was sold): sends away a pet they no longer have.
function MountService.Refresh(player: Player)
	local data = DataService.GetData(player)
	if data and Hatchery.mount(data) == nil then
		stateOf(player).wants = false
		unsummon(player)
	end
end

-- Called by RunwayService when the player gets on an egg: the pet runs on a moment and fades away, and does not come
-- back until they call it again at the hub.
function MountService.OnRideStarted(player: Player)
	MountService.GetOff(player)
end

-- Takes the player off their pet, as if they had jumped off it (TrainingService does this when they get on their
-- training stick, and the pet walks home to their pen).
function MountService.GetOff(player: Player)
	local state = stateOf(player)
	state.wants = false
	if state.model then
		unsummon(player, true)
	end
end

-- The player's stamina ran out while they rode their pet: it bucks them off, then runs on and fades away (on the
-- runway) or walks home (at the hub). Their device tosses them and says why.
function MountService.Buck(player: Player)
	local state = stateOf(player)
	local kind = if state.model then state.model.Name else ""
	state.wants = false
	unsummon(player, true)
	Net.PetBucked:FireClient(player, kind)
end

-- A Titan egg or a meteor (`by`: "Titan" or "Meteor") knocked the player off their pet (decided 1 Dec 2026): it runs on
-- and fades away, and their device throws them into a leap and says why.
function MountService.KnockOff(player: Player, by: string)
	local state = stateOf(player)
	local kind = if state.model then state.model.Name else ""
	state.wants = false
	unsummon(player, true)
	Net.PetBucked:FireClient(player, kind, by)
end

-- Tells this service who to ask before a player gets on a pet, and to tell when they get off. `changed(player, on,
-- drain)` (drain: the stamina a second riding this pet costs, when getting on) returns false to keep them off (too
-- tired).
-- How fast a rider walks on their own feet, to give back to their character when they get off (WalkSpeedService).
function MountService.OwnWalkSpeed(speedOf: (Player) -> number)
	ownWalkSpeed = speedOf
end

function MountService.OnRidingChanged(changed: (Player, boolean, number?) -> boolean)
	ridingChanged = changed
end

function MountService.Init()
	folder = Instance.new("Folder")
	folder.Name = "Mounts"
	folder.Parent = Workspace

	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			local state = stateOf(player)
			-- The old character's pet went with it; a new character gets it back shortly.
			if state.model then
				state.model:Destroy()
				state.model = nil
				if ridingChanged then
					ridingChanged(player, false)
				end
			end
			if state.wants then
				state.token += 1
				local token = state.token
				task.delay(1, function()
					if state.token == token and state.wants then
						summon(player)
					end
				end)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local state = riding[player]
		if state and state.model then
			state.model:Destroy()
		end
		riding[player] = nil
	end)
end

return MountService
