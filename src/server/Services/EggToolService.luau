-- Puts each player's claimed eggs in their Roblox inventory (the Backpack, shown in the hotbar at the bottom of the
-- screen): one Tool for each stack of eggs that are exactly the same (Shared/EggStacks: the same kind, mutation and
-- weight; decided 5 Dec 2026), named for the egg, its weight and how many of it they have ("Molten Acorn Egg (1.2K kg)
-- x3"). Holding one shows the egg standing upright in the player's hand, as big as its weight makes it
-- (Shared/EggSizes); clicking (or tapping) a spot in their own pen puts one down there to hatch (the client's
-- EggToolController asks; InventoryService and Logic/Hatchery decide).
--
-- The tools are only a view of the saved eggs (the player's data, Logic/Hatchery's Eggs list), rebuilt from it
-- whenever it changes (InventoryService calls Sync) and whenever the player respawns, since Roblox gives them a new,
-- empty Backpack then.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EggModels = require(Shared.EggModels)
local EggRig = require(Shared.EggRig)
local EggSizes = require(Shared.EggSizes)
local EggStacks = require(Shared.EggStacks)

local DataService = require(script.Parent.DataService)
local Hatchery = require(script.Parent.Parent.Logic.Hatchery)

local EggToolService = {}

-- The attributes on an egg Tool (EggToolController and the Inventory panel read them): the egg's kind (its design
-- name, such as "MossStag"), its stack (Shared/EggStacks.key), how many of it the player holds, its weight, rarity and
-- mutation ("" for none).
EggToolService.KIND_ATTRIBUTE = "EggKind"
EggToolService.STACK_ATTRIBUTE = "EggStack"
EggToolService.COUNT_ATTRIBUTE = "EggCount"
EggToolService.KG_ATTRIBUTE = "EggKg"
EggToolService.RARITY_ATTRIBUTE = "EggRarity"
EggToolService.VARIANT_ATTRIBUTE = "EggVariant"

local TOOL_TIP = "Click a spot in your pen to put it down"
-- How far below the egg's bottom the hand holds it (studs): a little way up its shell, so it sits in the palm.
local HOLD_DEPTH = 0.35
-- How much of the egg's radius past this is pushed out along the arm, so a big egg clears the player's body.
local CLEAR_RADIUS = 0.9
-- Egg models kept to copy from, at most (each kind, mutation and size is its own).
local TEMPLATE_LIMIT = 120

-- Finished tool models, copied for every stack that looks the same.
local templates: { [string]: Tool } = {}
local templateCount = 0

local function eggName(kind: string): string
	local about = EggModels.describe(kind)
	return if about then about.name else "Egg"
end

-- The name shown in the hotbar: the stack's mutation, the egg, its weight, and how many there are if more than one.
function EggToolService.toolName(stack: EggStacks.Stack): string
	return EggStacks.label(eggName(stack.kind), stack)
end

-- Where the hand holds an egg of this size (a Tool's Grip). Roblox puts a held tool's handle at the hand's grip point
-- turned by the inverse of its Grip, in a frame where +Y points up out of the fist and -Z along the arm while the arm
-- is raised to hold it. The egg model lies with its top towards +X (Shared/EggRig), so it is turned a quarter round
-- to point its top up (+X to +Y; the first version turned it the other way, and players held their eggs upside down),
-- raised so its bottom sits in the palm, and pushed out along the arm as far as it is too big to clear the body.
function EggToolService.gripFor(size: EggSizes.Size): CFrame
	local up = size.halfLength - HOLD_DEPTH
	local out = math.max(0, size.radius - CLEAR_RADIUS)
	return (CFrame.new(0, up, -out) * CFrame.Angles(0, 0, math.pi / 2)):Inverse()
end

-- A tool holding one stack's egg. The egg's own model (Shared/EggRig) is the handle, welded together.
local function buildTemplate(kind: string, variant: string?, size: EggSizes.Size): Tool
	local tool = Instance.new("Tool")
	tool.Name = eggName(kind)
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = TOOL_TIP
	tool.Grip = EggToolService.gripFor(size)

	-- A magma egg (Magma Rain) looks it in the hand too.
	local egg = EggRig.build(kind, size, variant)
	local handle = egg:FindFirstChild("Root") :: BasePart
	handle.Name = "Handle"
	handle.Anchored = false
	handle.Massless = true
	handle.CanCollide = false
	handle.Parent = tool
	for _, part in egg:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.Massless = true
			part.CanCollide = false
			part.Parent = handle
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
	end
	egg:Destroy()
	return tool
end

local function newTool(stack: EggStacks.Stack): Tool
	local size = EggSizes.held(stack.kg, stack.rarity)
	-- Stacks a hair apart in size share a model.
	local look =
		`{stack.kind}|{if stack.variant == "Molten" then "Molten" else ""}|{math.floor(size.radius * 20 + 0.5)}`
	local template = templates[look]
	if template == nil then
		if templateCount >= TEMPLATE_LIMIT then
			for _, old in templates do
				old:Destroy()
			end
			table.clear(templates)
			templateCount = 0
		end
		template = buildTemplate(stack.kind, stack.variant, size)
		templates[look] = template
		templateCount += 1
	end
	local tool = template:Clone()
	tool:SetAttribute(EggToolService.KIND_ATTRIBUTE, stack.kind)
	tool:SetAttribute(EggToolService.STACK_ATTRIBUTE, stack.key)
	tool:SetAttribute(EggToolService.KG_ATTRIBUTE, stack.kg)
	tool:SetAttribute(EggToolService.RARITY_ATTRIBUTE, stack.rarity)
	tool:SetAttribute(EggToolService.VARIANT_ATTRIBUTE, stack.variant or "")
	return tool
end

-- Every egg tool the player has, by stack: in the Backpack, or in their hand. Spare copies of a stack, and tools from
-- before stacks, are removed.
local function toolsOf(player: Player): { [string]: Tool }
	local found: { [string]: Tool } = {}
	for _, container in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		if container then
			for _, child in container:GetChildren() do
				if child:IsA("Tool") and child:GetAttribute(EggToolService.KIND_ATTRIBUTE) ~= nil then
					local key = child:GetAttribute(EggToolService.STACK_ATTRIBUTE)
					if typeof(key) ~= "string" or found[key] then
						child:Destroy()
					else
						found[key] = child
					end
				end
			end
		end
	end
	return found
end

-- Makes the player's egg tools match the eggs they hold: one per stack, named with the count; tools for stacks they
-- no longer have are taken away. New tools go to the end of the hotbar, in the order the eggs were claimed.
function EggToolService.Sync(player: Player)
	local data = DataService.GetData(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if data == nil or backpack == nil then
		return
	end
	local stacks = EggStacks.group(data.Eggs, Hatchery.eggKindOf :: any)
	local wanted: { [string]: boolean } = {}
	for _, stack in stacks do
		wanted[stack.key] = true
	end

	local tools = toolsOf(player)
	for key, tool in tools do
		if not wanted[key] then
			tool:Destroy()
		end
	end
	for _, stack in stacks do
		local tool = tools[stack.key]
		if tool == nil then
			tool = newTool(stack)
			tool.Parent = backpack
		end
		tool.Name = EggToolService.toolName(stack)
		tool:SetAttribute(EggToolService.COUNT_ATTRIBUTE, stack.count)
	end
end

function EggToolService.Init()
	DataService.OnLoaded(function(player)
		-- Roblox gives a respawning player a new, empty Backpack: fill it again once it is there.
		player.ChildAdded:Connect(function(child)
			if child:IsA("Backpack") then
				task.defer(EggToolService.Sync, player)
			end
		end)
		player.CharacterAdded:Connect(function()
			task.defer(EggToolService.Sync, player)
		end)
		EggToolService.Sync(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		for _, tool in toolsOf(player) do
			tool:Destroy()
		end
	end)
end

return EggToolService
