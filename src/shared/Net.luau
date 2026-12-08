-- Every remote in the game, in one place. The server creates them; clients wait for them.
--
-- Rule for server handlers: never trust what a client sends. Check the type and range of every argument, and
-- never accept dollars, rarities, or times from a client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Reliable, ordered messages.
local EVENTS = {
	-- Server -> everyone
	"EggSpawned", -- (egg, announce): with announce, show the message for a Secret or rarer egg
	"EggRemoved", -- (eggId, reason, byUserId?): Faded, Cracked, Claimed, Closure, Fell (over the edge)
	"EggMounted", -- (eggId, userId, time)
	"EggLeft", -- (eggId, time, lateral, cracking, z): rider gone, at z; if cracking, the egg bounces once then cracks
	"EggClaimed", -- (eggId, userId, rarity, kind): in that player's inventory now; they may still be riding it
	"EggSlowed", -- (eggId, slow): the egg ran into something and slows down for a moment (Shared/EggMotion)
	"ObstacleKnocked", -- (originalId, time): someone ran into it; it and its copies shake and go (Shared/Obstacles)
	"Announce", -- (text, colorRgb?)
	"LuckChanged", -- (boosts): see LuckBoost
	-- (event, stage, info): a server event (Config/Events) is coming ("Soon", in info.seconds), has begun ("Started"),
	-- its Titan egg has landed or been won ("Landed", "Claimed"), or it is over ("Ended"). info: { zone?, rarity?,
	-- kind?, kg?, seconds?, winner? }. Every device shows it on screen.
	"EventNotice",
	"MeteorFalling", -- (meteor { id, lateral, z, landAt, radius }): Magma Rain; show its marker and its fall
	"EggMutated", -- (eggId, variant): a meteor turned an egg nobody was riding into a magma egg ("Molten")
	-- (eggId, spawnTime, lateral): a tutorial starter egg sets off (spawnTime now) or goes back to wait where it started
	-- (spawnTime far ahead), from `lateral`
	"EggRestarted",
	-- Server -> one player
	"RideStarted", -- (eggId, { startTime, startStamina, drain, claimTime, combo })
	-- (reason, { eggId, zone, rarity, kind }): Dismount, ThrownOff, FellOff (over the edge), Died, Left, Knocked (a
	-- meteor), Trampled (a Titan egg)
	"RideEnded",
	"StaminaChanged", -- (value, time, rate, max): see StaminaMath
	"ObstacleHit", -- (obstacleId, tier): the rider's egg hit an obstacle (Shared/Obstacles)
	"PetHit", -- (obstacleId, tier): the player's pet ran into an obstacle; their device slows it for a moment
	"EdgeHit", -- (lateral, z, heading): the rider's egg bounced off the side of the runway, back to `lateral`, turned
	"InventoryChanged", -- ({ eggs, hatching, pets, penLevel, ... }): see Logic/Hatchery's state()
	"PetHatched", -- (pet): one of the player's eggs has hatched
	"DollarsChanged", -- (dollars, incomePerSecond)
	"Notice", -- (text, colorRgb?): a message for this player alone
	"MountChanged", -- (petUid or "", speed): the pet the player is riding now, if any
	-- (petKind, by?): the player's stamina ran out on their pet, and it bucked them off; or (by "Titan" or "Meteor") a
	-- Titan egg or a meteor knocked them off it
	"PetBucked",
	"PlayerStateUpdated", -- ({ dollars, penLevel, stickLevel, staminaMultiplier, passes, packs, revives }): on change
	"PurchaseResult", -- (itemId, ok, message)
	"TrailsUpdated", -- (ownedTrailIds, equippedTrailId): "" when none is equipped
	"TrainingStarted", -- ({ level, plot }): the player is rolling on their training stick (Config/Sticks)
	"TrainingEnded", -- (reason): Stopped, Died, Left, Moved
	"TrainingRep", -- (gain, boosted): one rep; gain is the Max Stamina it added, multipliers and all
	"TrainingBubble", -- (bubbleId, endsAt): a "2x" bubble to tap before endsAt (server time)
	"TrainingBoost", -- (endsAt): the bubble was tapped in time; reps count double until endsAt
	"ReviveOffer", -- (endsAt or nil): the player may use a revive until endsAt (server time); nil: they have none
	"Revived", -- (revivesLeft): a revive was used; the player's device puts them back in the air above an egg
	"OfflineEarnings", -- ({ amount, away } or nil): show the Welcome Back popup (Logic/Offline); nil: close it, paid
	"GolemEggsOpened", -- (pets): the Golem Eggs the player bought have opened into these golems (Logic/GolemEggs)
	-- (step, info): the tutorial step the player is on (Config/Tutorial.STEPS, or "Done"), and what the client needs for
	-- it: { plot, eggId?, penLevel?, x?, z?, readyAt?, pet?, variant? } (TutorialService)
	"TutorialStep",
	-- (state): the daily rewards, playtime gifts, Lucky Wheel and personal boosts, as Logic/Rewards.state gives them
	-- (RewardService): on joining and whenever they change
	"RewardsChanged",
	-- Player -> server
	"RequestMount", -- (eggId)
	"RequestDismount", -- ()
	"ReportHit", -- (obstacleId): the player's device saw their egg, or the pet they ride, hit an obstacle
	"ReportEdge", -- (): the rider's device saw their egg hit the side of the runway (or go over it at a gap)
	"PlaceEgg", -- (eggUid, x, z): put an egg from the inventory down at that spot in the player's pen
	"SetInPen", -- (petUid, inPen): put a pet in the pen or take it out
	"EquipBest", -- (): fill the pen with the player's best pets
	"SellPet", -- (petUid)
	"RidePet", -- (petUid or ""): ride a pet, or get off
	"RequestPurchase", -- (itemId) a Robux item from Config/Shop; the server shows Roblox's purchase prompt
	"BuyWithDollars", -- (itemId) an item with a dollar price: the next pen level or training stick tier
	"SaveSettings", -- ({ [key]: value }) see Config/Settings
	"StopTraining", -- (): get off the training stick
	"ClaimTrainingBoost", -- (bubbleId): the player tapped a "2x" bubble
	"MissedLeap", -- (): the player's device saw them miss their leap; asks for a revive offer (Logic/Revives)
	"UseRevive", -- (): yes, use a revive
	"DeclineRevive", -- (): no thanks; go back to the hub
	"ClaimOffline", -- (): take the offline earnings at x1 ("Claim!" on the Welcome Back popup, or closing it)
	"OpenEgg", -- (eggUid): open a ready egg in the player's pen (the Growing Eggs panel's Open button)
	"SkipTutorial", -- (): the Skip button on the tutorial
	"GoToPlot", -- (): the HUD's Plot button: take the player to their own plot (TeleportService)
}

-- Frequent messages where a lost one does not matter, because a newer one follows.
local UNRELIABLE_EVENTS = {
	"RideLateral", -- player -> server (x, z, heading, at): where the rider has their egg, which way it faces, when
	"EggLateral", -- server -> everyone (eggId, x, z, heading, time): where a ridden egg is, which way it faces
}

local FUNCTIONS = {
	"GetSnapshot", -- player -> server: () -> { eggs, knocked, inventory, ... }
	"GetShopState", -- player -> server: () -> { dollars, penLevel, stickLevel, passes, luck }
	"GetSettings", -- player -> server: () -> { [key]: value }
	"AdminCommand", -- player -> server: (command, args) -> (ok, message, data?); admins only (see AdminService)
	"GetTrails", -- player -> server: () -> { owned, equipped }
	"BuyTrail", -- player -> server: (trailId) -> (ok, result): see Logic/Stalls' TrailResult
	"EquipTrail", -- player -> server: (trailId) -> (ok, result)
	"SellEggs", -- player -> server: (eggKind, count) -> (sold, dollars)
	"SellItems", -- player -> server: ({ petUid }, { eggUid }) -> (sold, dollars): the Sell stall's "Sell (n)"
	"FusePets", -- player -> server: ({ petUid, petUid, petUid }) -> (ok, egg or reason): the fuse machine (Logic/Fuse)
	"GetIndex", -- player -> server: () -> { discovered, claimed }: the Index's state (Shared/Collection)
	"ClaimIndex", -- player -> server: (key or "All") -> (ok, { dollars, stamina, count }, state): an Index reward
	"EquipSaddle", -- player -> server: (saddleId or "") -> (ok, state): ride with a zone saddle won (Config/Saddles)
	-- The reward systems (Config/Rewards, RewardService). Each answers with the new state (Logic/Rewards.state).
	"GetRewards", -- player -> server: () -> state
	"ClaimDaily", -- player -> server: () -> (ok, day of the loop or reason, state)
	"ClaimGift", -- player -> server: (giftIndex) -> (ok, giftIndex or reason, state)
	"SpinWheel", -- player -> server: () -> (ok, slice or reason, state, magma): the server picks the slice; the device spins
	-- to it (magma: the drake's egg it gave is a magma egg)
}

local Net = {}

local isServer = RunService:IsServer()
local folder: Instance

if isServer then
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

local function get(name: string, className: string): Instance
	if isServer then
		local remote = folder:FindFirstChild(name)
		if remote == nil then
			remote = Instance.new(className)
			remote.Name = name
			remote.Parent = folder
		end
		return remote
	end
	return folder:WaitForChild(name)
end

for _, name in EVENTS do
	Net[name] = get(name, "RemoteEvent")
end
for _, name in UNRELIABLE_EVENTS do
	Net[name] = get(name, "UnreliableRemoteEvent")
end
for _, name in FUNCTIONS do
	Net[name] = get(name, "RemoteFunction")
end

if isServer then
	-- Parented last, so a client that finds the folder finds every remote inside it.
	folder.Parent = ReplicatedStorage
end

return Net
