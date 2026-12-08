-- Everything the HUD shows, as Fusion values. Controllers write to these; the HUD redraws itself when they change.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Fusion"))

local Load = require(script.Parent.Parent.Load)
local Settings = Load.shared("Config", "Settings")

local scope = Fusion.scoped(Fusion)

-- One line of the rare-egg alert (see UiState.showAnnouncement).
export type Announcement = { id: number, text: string, shownAt: number, endsAt: number }

-- One value per setting, starting at its default until the saved settings arrive.
local settings = {}
for _, setting in Settings.List do
	settings[setting.key] = scope:Value(setting.default)
end

local UiState = {
	Fusion = Fusion,
	scope = scope,

	-- Dollars, and how many a second the pets in the pen earn.
	dollars = scope:Value(0),
	income = scope:Value(0),
	eggCount = scope:Value(0),

	stamina = scope:Value(100),
	maxStamina = scope:Value(100),

	-- "Open" | "Warning" | "Closed", and whole seconds until the next change.
	cyclePhase = scope:Value("Open"),
	cycleSeconds = scope:Value(0),

	-- Day or night (each runway cycle is one day), and whole seconds until that changes.
	isDay = scope:Value(true),
	dayNightSeconds = scope:Value(0),

	-- The server event running now ("Titan" or "MagmaRain"), or nil.
	serverEvent = scope:Value(nil :: string?),

	riding = scope:Value(false),
	rideTitle = scope:Value(""),
	claimProgress = scope:Value(0),
	-- True once the egg being ridden is claimed (already in the inventory); the rest of the ride is for show.
	rideClaimed = scope:Value(false),

	-- While leaping onto the runway or off an egg: whole tenths of a second left to land on an egg.
	leaping = scope:Value(false),
	leapSecondsLeft = scope:Value(0),
	-- True while the rider's stamina will run out before the claim finishes.
	rideDoomed = scope:Value(false),

	-- The player's inventory (see the server's Logic/Hatchery for the shapes): eggs held, eggs hatching in their
	-- pen, hatched pets, and the pen's size.
	eggs = scope:Value({}),
	hatching = scope:Value({}),
	pets = scope:Value({}),
	penLevel = scope:Value(1),
	eggCapacity = scope:Value(2),
	petCapacity = scope:Value(10),
	-- The pet chosen to ride (its uid, "" for none), and the one being ridden right now ("" when on foot).
	mountChoice = scope:Value(""),
	riddenPet = scope:Value(""),
	-- Which panel is open on the right: "None", "Growing" (the eggs in the pen; the Eggs tab opens it) or "Pets". Eggs
	-- not yet put down are in the Roblox inventory and the Inventory panel's Eggs tab (Ui/InventoryPanel).
	panel = scope:Value("None"),
	-- Pets hatched since the Pets panel was last opened.
	newPets = scope:Value(0),
	-- True while the hatch show plays (Controllers/HatchShowController, shelved 6 Dec 2026): the HUD is hidden behind it.
	hatchShowing = scope:Value(false),
	-- The shared clock, refreshed a few times a second, for countdowns.
	clock = scope:Value(0),

	-- Which panel is open in the middle: "Shop" or "Settings" (the tabs on the left), "Inventory" (the Bag tile on the
	-- right: Ui/InventoryPanel), a hub station's ("Trails",
	-- "Sell", "Fuse"), the training stick's upgrade panel ("Stick", from the sign beside it), or nil. Opening one closes the Eggs or Pets panel on the right, and back.
	openPanel = scope:Value(nil :: string?),
	-- A shop section to scroll to when the shop opens (the "+" buttons next to dollars and stamina set this).
	shopSection = scope:Value(nil :: string?),

	-- Shop state from the server (the pen level is above, with the inventory).
	-- "Double your Max Stamina": 1, 2, 4 ... 1024.
	staminaMultiplier = scope:Value(1),
	-- passId -> true
	ownedPasses = scope:Value({} :: { [string]: boolean }),
	-- packId -> true: the shop's packs bought (each can be bought once).
	ownedPacks = scope:Value({} :: { [string]: boolean }),
	-- Revives left (Config/Tuning): each lets the player carry on after missing their leap.
	revives = scope:Value(0),
	-- True while the player, having missed their leap, is offered a revive; whole seconds left to answer, and how much
	-- of the time is left (1 to 0).
	reviveOffered = scope:Value(false),
	reviveSeconds = scope:Value(0),
	reviveLeft = scope:Value(0),
	-- The Welcome Back popup's offline earnings ({ amount, away }: dollars, and seconds away), or nil when it is
	-- closed (Ui/WelcomeBack).
	offlineEarnings = scope:Value(nil :: { amount: number, away: number }?),
	-- itemId (or "PenLevel<n>", "StickLevel<n>", "StaminaDoubling<n>") -> Robux price, once loaded from Roblox. Until then the shop
	-- shows Config/Shop's.
	prices = scope:Value({} :: { [string]: number }),
	-- The server luck in effect, and whole seconds until it ends (0 when none).
	luck = scope:Value(1),
	luckSeconds = scope:Value(0),
	-- The Friend Boost: what the player's friends in the server add to their pen's earnings, as a whole percentage
	-- (the server's FriendService sets it on the player's "FriendBoost" attribute).
	friendBoost = scope:Value(0),

	-- Trails from the Trails stall: owned is a set of trail ids; equipped is a trail id or "".
	trailsOwned = scope:Value({} :: { [string]: boolean }),
	trailEquipped = scope:Value(""),

	-- The training stick (Config/Sticks): the tier the player has, and, while they roll on it, the session.
	stickLevel = scope:Value(1),
	training = scope:Value(false),
	-- Max Stamina gained since they got on, and the last rep's gain (multipliers and boost included).
	trainingGained = scope:Value(0),
	trainingLastGain = scope:Value(0),
	-- The "2x" bubble on screen ({ id, endsAt, x, y }, x and y as fractions of the screen), or nil; how much of its
	-- time is left (1 to 0), and how far through popping it is once tapped (0 to 1, or 0 when not popping).
	trainingBubble = scope:Value(nil :: { id: number, endsAt: number, x: number, y: number }?),
	bubbleLeft = scope:Value(1),
	bubblePop = scope:Value(0),
	-- How much of a running 2x boost is left (1 to 0; 0 when none is running).
	boostLeft = scope:Value(0),
	-- A gentle beat (-1 to 1) the bubble and boost bar pulse with.
	pulse = scope:Value(0),

	-- The tutorial for new players (Controllers/TutorialController, Ui/TutorialUi): the step they are on ("" when not
	-- in it; Config/Tutorial.STEPS), whether the HUD's tabs and wallet are tucked away until its end, the line in its
	-- bubble ("" for none) and whether tapping the bubble shows another line, whether the arrow points at the egg in
	-- the hotbar, the name of the first pet in big letters as it hatches ("" for none), and whether Skip was tapped once
	-- (tap again to skip).
	tutorialStep = scope:Value(""),
	tutorialHidesHud = scope:Value(false),
	tutorialLine = scope:Value(""),
	tutorialMore = scope:Value(false),
	tutorialHotbarArrow = scope:Value(false),
	tutorialSplash = scope:Value(""),
	tutorialSkipArmed = scope:Value(false),

	-- settingKey -> Value. See Config/Settings.
	settings = settings,

	toastText = scope:Value(""),
	toastColor = scope:Value(Color3.new(1, 1, 1)),
	toastVisible = scope:Value(false),

	-- The shiny white lines across the top of the screen when a Secret or rarer egg spawns ("Secret spawned
	-- in Volcano!"), oldest first: each new one goes beneath the others, and each leaves on its own when its time is
	-- up. `shownAt` and `endsAt` are os.clock() times.
	announcements = scope:Value({} :: { Announcement }),
	-- os.clock(), updated every frame while there are lines up (HudController): their pop-in, shine and fade-out
	-- are worked out from it.
	announceClock = scope:Value(0),
	-- os.clock(), updated every frame while the Trails stall's panel is open (StationController): its cards'
	-- twinkling sparkles and the Eternal card's turning rainbow are worked out from it.
	stationClock = scope:Value(0),
	-- os.clock(), updated every frame (HudController): the HUD's tab buttons bob and sway by it (Ui/IconButton).
	hudClock = scope:Value(0),

	-- Plain data (not shown directly): the numbers the stamina bar is worked out from each frame.
	-- See Shared/StaminaMath.
	staminaState = { value = 100, time = 0, rate = 0, max = 100 },
	-- When the current leap runs out (os.clock()), or nil when not leaping.
	leapEndsAt = nil :: number?,
	-- When the revive offer runs out (os.clock()), or nil when there is none.
	reviveEndsAt = nil :: number?,
	-- The local player's current ride, or nil: { eggId, startTime, claimTime, drain, claimed }
	ride = nil :: { eggId: number, startTime: number, claimTime: number, drain: number, claimed: boolean }?,
	-- Set by the tutorial while a missed leap costs nothing (before its first catch): RideController calls it on a
	-- missed leap, and it returns true when it has put the player back on the START ZONE instead of a splat.
	tutorialRetry = nil :: (() -> boolean)?,

	-- What the panels' buttons do, set by InventoryController, StationController and TrainingController.
	actions = {
		stopTraining = function() end,
		claimBubble = function(_id: number) end,
		buyTrail = function(_trailId: string) end,
		equipTrail = function(_trailId: string) end,
		sellEggs = function(_kind: string, _count: number) end,
		-- Puts one of the player's eggs of a kind (any kind, if nil) in their hand, ready to click a spot in their pen.
		holdEgg = function(_kind: string?) end,
		-- Puts one stack of eggs (Shared/EggStacks) in their hand (the Inventory panel's Hold button). Returns whether
		-- it could.
		holdStack = function(_key: string): boolean
			return false
		end,
		-- Equips a zone saddle ("" for none) from the Inventory panel's Items tab (IndexController).
		equipSaddle = function(_zone: string) end,
		openPanel = function(_panel: string) end,
		setInPen = function(_uid: string, _inPen: boolean) end,
		equipBest = function() end,
		sellPet = function(_uid: string) end,
		ridePet = function(_uid: string) end,
		-- The Growing Eggs panel: Open on a ready egg, Grow All, and Skip on one egg (InventoryController).
		openEgg = function(_uid: string) end,
		growAll = function() end,
		skipEgg = function(_uid: string) end,
		-- Answers a revive offer (RideController).
		useRevive = function() end,
		declineRevive = function() end,
		-- Takes the offline earnings at x1 ("Claim!", or closing the popup), or buys "Claim x3" (OfflineController).
		claimOffline = function() end,
		claimOfflineTriple = function() end,
		-- The tutorial: its bubble tapped (on to the next line), and its Skip button (TutorialController).
		nextTutorialLine = function() end,
		skipTutorial = function() end,
	},
	-- The server's luck boosts (Shared/LuckBoost); the HUD works the timer out from these each frame.
	luckBoosts = {} :: { { multiplier: number, endsAt: number } },

	-- The most rare-egg alert lines up at once.
	MAX_ANNOUNCEMENTS = 4,
}

-- Opens a panel on the left, or closes it if it is already open. The Eggs or Pets panel on the right closes.
function UiState.togglePanel(name: string)
	if Fusion.peek(UiState.openPanel) == name then
		UiState.openPanel:set(nil)
	else
		UiState.openPanel:set(name)
		UiState.panel:set("None")
	end
end

-- Opens the shop at one section.
function UiState.openShop(section: string?)
	UiState.openPanel:set("Shop")
	UiState.panel:set("None")
	-- Cleared first, so asking for the same section twice still scrolls to it.
	UiState.shopSection:set(nil)
	UiState.shopSection:set(section)
end

-- The player's trails, as the server sends them: a list of owned ids and the equipped id ("" for none).
function UiState.setTrails(owned: unknown, equipped: unknown)
	local set = {}
	if typeof(owned) == "table" then
		for _, id in owned :: { any } do
			if typeof(id) == "string" then
				set[id] = true
			end
		end
	end
	UiState.trailsOwned:set(set)
	UiState.trailEquipped:set(if typeof(equipped) == "string" then equipped else "")
end

local toastToken = 0
local toastQuietUntil = 0
local announcementCount = 0

-- Shows a short message near the top of the screen (unless a big splash has just taken its place: see hideToast).
function UiState.showToast(text: string, color: Color3?, seconds: number?)
	if os.clock() < toastQuietUntil then
		return
	end
	toastToken += 1
	local token = toastToken
	UiState.toastText:set(text)
	UiState.toastColor:set(color or Color3.new(1, 1, 1))
	UiState.toastVisible:set(true)
	task.delay(seconds or 2.5, function()
		if token == toastToken then
			UiState.toastVisible:set(false)
		end
	end)
end

-- Takes down the message showing, and lets no other show for `seconds`: for a big splash that says the same thing
-- (an upgrade's splash, UpgradeController, as the upgrade's own message arrives with it).
function UiState.hideToast(seconds: number?)
	toastToken += 1
	toastQuietUntil = os.clock() + (seconds or 0)
	UiState.toastVisible:set(false)
end

-- Adds a line to the rare-egg alert at the top of the screen, beneath any already up, for `seconds` (5 unless
-- given). Past MAX_ANNOUNCEMENTS lines, the oldest goes to make room.
function UiState.showAnnouncement(text: string, seconds: number?)
	announcementCount += 1
	local now = os.clock()
	local line: Announcement = {
		id = announcementCount,
		text = text,
		shownAt = now,
		endsAt = now + (seconds or 5),
	}
	local lines = table.clone(Fusion.peek(UiState.announcements))
	table.insert(lines, line)
	while #lines > UiState.MAX_ANNOUNCEMENTS do
		table.remove(lines, 1)
	end
	UiState.announceClock:set(now)
	UiState.announcements:set(lines)
	task.delay(seconds or 5, function()
		local current = Fusion.peek(UiState.announcements)
		local index = table.find(current, line)
		if index then
			local remaining = table.clone(current)
			table.remove(remaining, index)
			UiState.announcements:set(remaining)
		end
	end)
end

return UiState
