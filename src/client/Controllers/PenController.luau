-- Draws the pets in every pen at the hub and walks them round. Which pets a pen holds comes from its plot's "Pets"
-- attribute ("Kind:Variant:Kg", set by the server's PlotService) and how big it is from "PenLevel"; the models
-- and their wandering exist only on this device, so the server never moves pets about. PetAnimationController
-- animates them (they live in Workspace.PenPets). Each pet is drawn at its weight's size (Shared/Weight): a pet too
-- big to walk about its pen just stands in the middle of it.
--
-- Each pet strolls to a random spot in the pen, stops for a while, and picks another. Pens far from the camera
-- are left empty, so only nearby pets cost anything. When the pen's pets change, the ones still there carry on where
-- they are; only the new ones are added. A pet hatching in the pen (HatchAnimationController) is held back until it
-- has sprung out of its egg, then joins the others from where it landed (PenController.hold, PenController.adopt).
--
-- Also shows the green "bigger pen" button's prompt on this player's own plot only.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Load = require(script.Parent.Parent.Load)
local PetAnimations = Load.shared("PetAnimations")
local PetModels = Load.shared("PetModels")
local PetRig = Load.shared("PetRig")
local Plots = Load.shared("Plots")
local Runway = Load.shared("Runway")

local PenController = {}

-- Pens closer than SHOW_DISTANCE to the camera get their pets; ones further than HIDE_DISTANCE lose them.
local SHOW_DISTANCE = 300
local HIDE_DISTANCE = 360
-- The top of a plot's floor.
local FLOOR_Y = Runway.HUB_Y + 0.4

type Roamer = {
	model: Model,
	root: BasePart,
	design: any,
	x: number,
	z: number,
	targetX: number,
	targetZ: number,
	facing: Vector3,
	speed: number,
	restUntil: number,
	area: { number },
	groundOffset: number,
	idleMove: string,
	walkMove: string,
	entry: string,
}

type Pen = { key: string, level: number, plot: Instance, roamers: { Roamer } }

local folder: Folder
local pens: { [number]: Pen } = {}
local templates: { [string]: Model } = {}
local templateCount = 0
-- Models kept to copy from, at most (each kind, variant and weight is its own).
local TEMPLATE_LIMIT = 200
local random = Random.new()
local clock = 0
-- Pets held back from a pen while they hatch: plot index -> "Kind:Variant:Kg" -> how many.
local held: { [number]: { [string]: number } } = {}

local function template(kind: string, variant: string, kg: number?): Model?
	local key = `{kind}:{variant}:{kg or ""}`
	local cached = templates[key]
	if cached == nil then
		local built = PetRig.build(kind, variant, kg)
		if built == nil then
			return nil
		end
		if templateCount >= TEMPLATE_LIMIT then
			for _, old in templates do
				old:Destroy()
			end
			table.clear(templates)
			templateCount = 0
		end
		templates[key] = built
		templateCount += 1
		cached = built
	end
	return cached
end

local function pickTarget(roamer: Roamer)
	local area = roamer.area
	roamer.targetX = random:NextNumber(area[1], area[2])
	roamer.targetZ = random:NextNumber(area[3], area[4])
end

-- Where the pet's root goes: standing where it has walked to, facing the way it is heading.
local function standing(roamer: Roamer): CFrame
	local position = Vector3.new(roamer.x, FLOOR_Y + roamer.groundOffset, roamer.z)
	return CFrame.lookAt(position, position + roamer.facing)
end

-- Moves a pet that is in the Workspace: its joints carry the rest of it along with its root.
local function place(roamer: Roamer)
	roamer.root.CFrame = standing(roamer)
end

local function clearPen(index: number)
	local pen = pens[index]
	if pen then
		for _, roamer in pen.roamers do
			roamer.model:Destroy()
		end
		pens[index] = nil
	end
end

-- Adds one pet ("Kind:Variant:Kg") to a pen: a copy of its kind's model, or `model`, one already built and in the
-- Workspace, which starts from where it stands. Returns whether it was added.
local function addRoamer(pen: Pen, index: number, entry: string, model: Model?): boolean
	local parts = string.split(entry, ":")
	local kind = parts[1]
	local variant = if parts[2] and parts[2] ~= "" then parts[2] else "Normal"
	local kg = tonumber(parts[3])
	local design = PetModels.get(kind)
	local source = if model then nil else template(kind, variant, kg)
	if design == nil or (model == nil and source == nil) then
		return false
	end
	local pet = model or (source :: Model):Clone()
	local root = pet.PrimaryPart :: BasePart
	-- Keep the whole pet inside the fence; one too big for that stays in the middle of the pen.
	local reach = math.max(root.Size.X, root.Size.Z) / 2 + 1
	local x0, x1, z0, z1 = Plots.roamArea(index, pen.level, reach)
	if x0 > x1 then
		x0 = (x0 + x1) / 2
		x1 = x0
	end
	if z0 > z1 then
		z0 = (z0 + z1) / 2
		z1 = z0
	end
	local moves = PetAnimations.movesOf(design.skeleton)
	local walkMove = PetAnimations.defaultMove(design.skeleton, design.gait)
	local at = root.CFrame.Position
	local facing = Vector3.new(0, 0, -1)
	if model then
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude > 0.1 then
			facing = look.Unit
		end
	end
	local roamer: Roamer = {
		model = pet,
		root = root,
		design = design,
		x = if model then math.clamp(at.X, x0, x1) else random:NextNumber(x0, x1),
		z = if model then math.clamp(at.Z, z0, z1) else random:NextNumber(z0, z1),
		targetX = 0,
		targetZ = 0,
		facing = facing,
		-- Bigger pets stride faster.
		speed = math.clamp(root.Size.Z * 0.35, 4, 9),
		restUntil = clock + random:NextNumber(if model then 1 else 0, 3),
		area = { x0, x1, z0, z1 },
		groundOffset = (pet:GetAttribute("GroundOffset") or 0) :: number,
		idleMove = if table.find(moves, "Idle") then "Idle" else walkMove,
		walkMove = walkMove,
		entry = entry,
	}
	pickTarget(roamer)
	pet:SetAttribute("Move", roamer.idleMove)
	if model then
		place(roamer)
	else
		-- Joints only hold once the pet is in the Workspace, so until then every part is moved (PivotTo). Moving
		-- just the root would leave the rest of the pet behind, to be dragged around at that distance.
		pet:PivotTo(standing(roamer))
	end
	pet.Parent = folder
	table.insert(pen.roamers, roamer)
	return true
end

-- The pets a pen should show: its plot's list, less any held back while they hatch.
local function shownEntries(index: number, pets: string): { string }
	local entries = {}
	local holding = table.clone(held[index] or {})
	for entry in string.gmatch(pets, "[^,]+") do
		if (holding[entry] or 0) > 0 then
			holding[entry] -= 1
		else
			table.insert(entries, entry)
		end
	end
	return entries
end

-- Brings a pen's pets in step with `entries`: the pets still there stay where they are, gone ones go and new ones are
-- added (all drawn afresh when the pen has changed size).
local function syncPen(index: number, plot: Instance, key: string, entries: { string }, level: number)
	local existing = pens[index]
	if existing and existing.level ~= level then
		clearPen(index)
		existing = nil
	end
	local pen: Pen = existing or { key = key, level = level, plot = plot, roamers = {} }
	pens[index] = pen
	pen.key = key
	local wanted: { [string]: number } = {}
	for _, entry in entries do
		wanted[entry] = (wanted[entry] or 0) + 1
	end
	for position = #pen.roamers, 1, -1 do
		local roamer = pen.roamers[position]
		if (wanted[roamer.entry] or 0) > 0 then
			wanted[roamer.entry] -= 1
		else
			roamer.model:Destroy()
			table.remove(pen.roamers, position)
		end
	end
	for _, entry in entries do
		if (wanted[entry] or 0) > 0 then
			wanted[entry] -= 1
			addRoamer(pen, index, entry, nil)
		end
	end
end

local function stepRoamer(roamer: Roamer, deltaTime: number)
	if clock < roamer.restUntil then
		return
	end
	local dx, dz = roamer.targetX - roamer.x, roamer.targetZ - roamer.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance < 0.5 then
		-- Arrived: rest a while, then head somewhere else.
		roamer.restUntil = clock + random:NextNumber(1.5, 4.5)
		roamer.model:SetAttribute("Move", roamer.idleMove)
		pickTarget(roamer)
		return
	end
	if roamer.model:GetAttribute("Move") ~= roamer.walkMove then
		roamer.model:SetAttribute("Move", roamer.walkMove)
	end
	local step = math.min(distance, roamer.speed * deltaTime)
	roamer.x += dx / distance * step
	roamer.z += dz / distance * step
	roamer.facing = Vector3.new(dx / distance, 0, dz / distance)
	place(roamer)
end

-- The green button's prompt works only for the plot's owner, so it is only shown to them.
local function showPrompt(plot: Instance)
	local button = plot:FindFirstChild("UpgradeButton")
	local pad = button and button:FindFirstChild("Pad")
	local prompt = pad and pad:FindFirstChild("Upgrade")
	if prompt and prompt:IsA("ProximityPrompt") then
		local mine = plot:GetAttribute("Owner") == Players.LocalPlayer.UserId
		prompt.Enabled = mine and plot:GetAttribute("Maxed") ~= true
	end
end

local function update(deltaTime: number)
	clock += deltaTime
	local map = Workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	local camera = Workspace.CurrentCamera
	if plots == nil then
		return
	end
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	for _, plot in plots:GetChildren() do
		local index = plot:GetAttribute("Index")
		if typeof(index) == "number" then
			showPrompt(plot)
			local pets = (plot:GetAttribute("Pets") or "") :: string
			local level = (plot:GetAttribute("PenLevel") or 1) :: number
			local entries = shownEntries(index, pets)
			local key = `{level}|{table.concat(entries, ",")}`
			local x, z = Plots.center(index)
			local distance = (Vector3.new(x, Runway.HUB_Y, z) - eye).Magnitude
			local pen = pens[index]
			local near = distance < (if pen then HIDE_DISTANCE else SHOW_DISTANCE)
			if not near then
				clearPen(index)
			else
				if pen == nil or pen.key ~= key then
					syncPen(index, plot, key, entries, level)
					pen = pens[index]
				end
				for _, roamer in (pen :: Pen).roamers do
					stepRoamer(roamer, deltaTime)
				end
			end
		end
	end
end

-- Holds a pet ("Kind:Variant:Kg") back from a pen while it hatches there.
function PenController.hold(index: number, entry: string)
	local holding = held[index] or {}
	held[index] = holding
	holding[entry] = (holding[entry] or 0) + 1
end

-- Lets a held pet into its pen. Given the hatched pet's `model` (in the Workspace, standing where it landed), the pen
-- takes it on as that pet, walking off from there, if the pen is drawn and has it. Returns whether it did: if not,
-- the caller still has the model to get rid of.
function PenController.adopt(index: number, entry: string, model: Model?): boolean
	local holding = held[index]
	if holding and holding[entry] then
		holding[entry] -= 1
		if holding[entry] <= 0 then
			holding[entry] = nil
		end
	end
	local pen = pens[index]
	if pen == nil or model == nil or model.PrimaryPart == nil then
		return false
	end
	local entries = shownEntries(index, (pen.plot:GetAttribute("Pets") or "") :: string)
	local wanted = 0
	for _, other in entries do
		if other == entry then
			wanted += 1
		end
	end
	for _, roamer in pen.roamers do
		if roamer.entry == entry then
			wanted -= 1
		end
	end
	if wanted <= 0 or not addRoamer(pen, index, entry, model) then
		return false
	end
	pen.key = `{pen.level}|{table.concat(entries, ",")}`
	return true
end

-- The folder the pens' pets are drawn in.
function PenController.folder(): Folder
	return folder
end

function PenController.Init()
	folder = Instance.new("Folder")
	folder.Name = "PenPets"
	folder.Parent = Workspace
end

function PenController.Start()
	RunService.RenderStepped:Connect(update)
end

return PenController
