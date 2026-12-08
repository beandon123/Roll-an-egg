--!strict
-- Settings the admin panel (client) and AdminService (server) share. Who is an admin is decided on the server only
-- (ServerScriptService.Server.Config.Admins).
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.

local AdminTools = {}

-- Player attributes the server sets.
AdminTools.IS_ADMIN = "IsAdmin" -- true for admins: shows them the panel
AdminTools.FLYING = "Flying" -- true while the admin flies (Client/Controllers/FlyController)
AdminTools.FLY_SPEED = "FlySpeed" -- studs per second
AdminTools.WALK_SPEED = "WalkSpeed" -- studs per second on foot

-- The speeds the panel offers, in studs per second.
AdminTools.FLY_SPEEDS = { 40, 80, 160, 320 }
AdminTools.DEFAULT_FLY_SPEED = 80
AdminTools.WALK_SPEEDS = { 16, 32, 64, 120 }
-- Shown picked until the admin picks one: everyone's own speed (Config/Tuning.WALK_SPEED).
AdminTools.DEFAULT_WALK_SPEED = 32

-- Max Stamina the panel's "Max" button sets.
AdminTools.MAX_STAMINA = 1e7

-- Dollars the panel can add at a click, and the most a player can be given that way.
AdminTools.DOLLAR_AMOUNTS = { 1e3, 1e6, 1e9 }
AdminTools.MAX_DOLLARS = 1e15

-- "Welcome back": shows the offline earnings popup as if the admin had been away this many seconds.
AdminTools.OFFLINE_AWAY = 3600

-- Server luck boosts the panel can start (they last as long as the shop's, Config/Shop.LUCK_DURATION).
AdminTools.LUCK_MULTIPLIERS = { 2, 4 }

-- Most of one kind of egg or pet given at once, and most kept in an inventory in total, so a stuck button cannot
-- fill a player's saved data.
AdminTools.MAX_GIVE = 10
AdminTools.MAX_INVENTORY = 500

-- Most pets spawned in the world at once; the oldest go first.
AdminTools.MAX_SPAWNED_PETS = 40

-- The mutations the Pets tab can give and spawn pets in: Normal, the ones that hatch, and the shop packs' Molten.
-- Each must be a variant in Config/Economy (the server checks, and so do the tests). Shelved ones (Crystal) are left
-- out.
AdminTools.MUTATIONS = { "Normal", "Gold", "Diamond", "Rainbow", "Molten" }

-- The weights (kg) the Eggs and Pets tabs can give eggs and pets (Shared/Weight); 0 is a rolled one, like a runway
-- egg's. 99 million is the heaviest, a Titanic egg's.
AdminTools.WEIGHTS = { 0, 100, 10_000, 1_000_000, 10_000_000, 50_000_000, 99_000_000 }

-- The reward systems (Config/Rewards): play the Rewards section's "+ play" button adds towards the playtime gifts,
-- spins its "+ spins" button adds, and how long its "All boosts" button runs x2 Money, Training and Hatch.
AdminTools.REWARD_PLAYTIME = 300
AdminTools.REWARD_SPINS = 10
AdminTools.REWARD_BOOST_SECONDS = 300

-- Where a teleport can go, besides a zone (by number) and another player.
AdminTools.PLACES = { "Hub", "Showroom", "Cliff" }

return AdminTools
