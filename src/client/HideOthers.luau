-- Hides every other player on this device only (decided 4 Dec 2026: a new player sees nobody else until they have
-- caught their tutorial starter egg; TutorialController switches it on and off, and EggController hides the other
-- eggs). While on:
--   - other players' characters, and the pets anyone else rides (Workspace.Mounts), are see-through here, with their
--     name tags, effects and labels switched off, and the local player can't bump into them
--   - chat bubbles and Roblox's player list are put away
-- Switched off, everything is put back as it was. Nobody else's device changes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer

local HideOthers = {}

local on = false
-- What was hidden, and how to put it back: each part and whether it collided, each decal, each thing switched off
-- (name tags, labels, effects, lights) and whether it was on, and each humanoid's name display.
local parts: { [BasePart]: boolean } = {}
local decals: { [Decal]: true } = {}
local switched: { [Instance]: boolean } = {}
local names: { [Humanoid]: Enum.HumanoidDisplayDistanceType } = {}
local connections: { RBXScriptConnection } = {}
local playerListWas: boolean? = nil
local bubblesWere: boolean? = nil

local function hideOne(item: Instance)
	if item:IsA("BasePart") then
		if parts[item] == nil then
			parts[item] = item.CanCollide
		end
		item.LocalTransparencyModifier = 1
		item.CanCollide = false
	elseif item:IsA("Decal") then
		-- (Textures too: a Texture is a kind of Decal.)
		decals[item] = true
		item.LocalTransparencyModifier = 1
	elseif
		item:IsA("BillboardGui")
		or item:IsA("SurfaceGui")
		or item:IsA("ParticleEmitter")
		or item:IsA("Trail")
		or item:IsA("Beam")
		or item:IsA("Light")
	then
		local thing = item :: any
		if switched[item] == nil then
			switched[item] = thing.Enabled
		end
		thing.Enabled = false
	elseif item:IsA("Humanoid") then
		if names[item] == nil then
			names[item] = item.DisplayDistanceType
		end
		item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
end

-- Hides a model and all in it, and whatever is added to it later.
local function hideModel(model: Instance)
	hideOne(model)
	for _, item in model:GetDescendants() do
		hideOne(item)
	end
	table.insert(connections, model.DescendantAdded:Connect(hideOne))
end

local function watchPlayer(player: Player)
	if player == localPlayer then
		return
	end
	if player.Character then
		hideModel(player.Character)
	end
	table.insert(connections, player.CharacterAdded:Connect(hideModel))
end

-- A pet someone rides (or has just left): hidden unless the local player is on it.
local function watchMount(model: Instance)
	if model:GetAttribute("Rider") ~= localPlayer.UserId then
		hideModel(model)
	end
end

-- Roblox's own player list and chat bubbles: away while on, then back as they were.
local function setCoreHidden(hidden: boolean)
	-- (Asked in pcall: Roblox can refuse while its own scripts are still starting.)
	if hidden then
		local ok, shown = pcall(function()
			return StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
		end)
		playerListWas = if ok then shown else nil
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
	elseif playerListWas ~= nil then
		local shown = playerListWas
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, shown)
		end)
		playerListWas = nil
	end
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if bubbles == nil then
		return
	end
	if hidden then
		bubblesWere = bubbles.Enabled
		bubbles.Enabled = false
	elseif bubblesWere ~= nil then
		bubbles.Enabled = bubblesWere
		bubblesWere = nil
	end
end

local function showAll()
	for _, connection in connections do
		connection:Disconnect()
	end
	connections = {}
	for part, collided in parts do
		part.LocalTransparencyModifier = 0
		part.CanCollide = collided
	end
	for decal in decals do
		decal.LocalTransparencyModifier = 0
	end
	for item, enabled in switched do
		(item :: any).Enabled = enabled
	end
	for humanoid, display in names do
		humanoid.DisplayDistanceType = display
	end
	parts, decals, switched, names = {}, {}, {}, {}
	setCoreHidden(false)
end

-- Switches the hiding on or off.
function HideOthers.set(hide: boolean)
	if hide == on then
		return
	end
	on = hide
	if not hide then
		showAll()
		return
	end
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	table.insert(connections, Players.PlayerAdded:Connect(watchPlayer))
	local mounts = Workspace:FindFirstChild("Mounts")
	if mounts then
		for _, model in mounts:GetChildren() do
			watchMount(model)
		end
		table.insert(connections, mounts.ChildAdded:Connect(watchMount))
	end
	-- Roblox can switch a character's collisions back on: kept off every frame, before the physics.
	table.insert(
		connections,
		RunService.RenderStepped:Connect(function()
			for part, collided in parts do
				if collided and part.CanCollide then
					part.CanCollide = false
				end
			end
		end)
	)
	setCoreHidden(true)
end

-- Whether other players are hidden now.
function HideOthers.isOn(): boolean
	return on
end

return HideOthers
