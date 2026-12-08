-- How fast each player walks on foot (Logic/WalkSpeed): 32 studs a second for everyone, twice that with the x2 Speed
-- game pass (ShopService tells this when a player has it), or what an admin picked on the admin panel. Set on the
-- server, which passes it on to the player's device: when their character appears, when they buy the pass, when an
-- admin picks a speed, and when they get off a pet (MountService gives a ridden pet's speed to its rider's character,
-- and asks this for the rider's own afterwards).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local AdminTools = require(Shared.Config.AdminTools)
local Tuning = require(Shared.Config.Tuning)

local MountService = require(script.Parent.MountService)
local WalkSpeed = require(script.Parent.Parent.Logic.WalkSpeed)

local WalkSpeedService = {}

-- Players who own the x2 Speed pass (game passes belong to the Roblox account: looked up on join, never saved).
local speedPass: { [Player]: boolean } = {}

-- How fast a player walks on foot now.
function WalkSpeedService.Of(player: Player): number
	local adminSpeed = player:GetAttribute(AdminTools.WALK_SPEED)
	return WalkSpeed.of(speedPass[player] == true, if typeof(adminSpeed) == "number" then adminSpeed else nil)
end

local function setOn(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = WalkSpeedService.Of(player)
	end
end

-- Gives the player's character their walking speed, unless they are riding a pet (its speed counts while they ride;
-- MountService puts theirs back when they get off).
function WalkSpeedService.Apply(player: Player)
	if not MountService.IsMounted(player) then
		setOn(player)
	end
end

-- The player has the x2 Speed pass (ShopService, when they join with it or buy it).
function WalkSpeedService.SetSpeedPass(player: Player, owned: boolean)
	speedPass[player] = if owned then true else nil
	WalkSpeedService.Apply(player)
end

local function watch(player: Player)
	-- A new character is never on a pet (the old one's pet went with it), so it gets the speed straight away.
	player.CharacterAdded:Connect(function()
		setOn(player)
	end)
	if player.Character then
		WalkSpeedService.Apply(player)
	end
end

function WalkSpeedService.Init()
	-- Every new character starts at the base speed, before the server has set it.
	StarterPlayer.CharacterWalkSpeed = Tuning.WALK_SPEED
	MountService.OwnWalkSpeed(WalkSpeedService.Of)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		speedPass[player] = nil
	end)
end

return WalkSpeedService
