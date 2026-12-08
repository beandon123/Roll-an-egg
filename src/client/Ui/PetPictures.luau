-- 3D pictures of pets and eggs for the panels' cards (the Sell stall, the fuse machine, the Index, the Golem Egg's shop
-- card): a ViewportFrame each, whose model is built only once the card is on screen (in its scrolling list's window,
-- with its panel open), a few milliseconds' worth a frame, so a long list never stalls the game. A model is kept once
-- built, and built again only when the card shows something else. A picture that takes turns showing a few things
-- (the Titan Egg card's Molten tile and pedestal) can keep the last few it drew (`Keep`) and show them again at once.
--
-- Pets are seen three-quarters on from the front, eggs standing up. A pet not found yet in the Index is drawn as a
-- dark silhouette (`Locked`).

local RunService = game:GetService("RunService")

local Load = require(script.Parent.Parent.Load)
local EggRig = Load.shared("EggRig")
local PetRig = Load.shared("PetRig")

local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children

-- Models are built until this many seconds have gone in a frame (at least one is built), and how often the cards on
-- screen are looked for (seconds). A big titan takes 5-20 ms to build: two in one frame was a stutter (4 Dec 2026).
local BUILD_BUDGET = 0.006
local CHECK_EVERY = 0.12
-- How far outside a scrolling list's window a card may be and still count as on screen (pixels): a little ahead, so a
-- picture is there as it scrolls in.
local SCROLL_MARGIN = 60
local FIELD_OF_VIEW = 30
-- Where the camera looks from, round the model's middle: in front (pets face -Z), a little to the side and above.
local PET_VIEW = Vector3.new(0.55, 0.3, -0.78).Unit
-- An egg stood up shows its design's front (faces, chests: +z in Shared/EggModels/Designs) towards +Z.
local EGG_VIEW = Vector3.new(0.25, 0.12, 0.96).Unit
-- A zone saddle (the Index's zone cards) is seen from in front, to the side and from higher up, to show its top.
local SADDLE_VIEW = Vector3.new(0.62, 0.55, -0.56).Unit
-- An egg's size in its picture (studs; only the shape matters).
local EGG_SPEC = { radius = 2, halfLength = 2.6 }
local SILHOUETTE = Color3.fromRGB(22, 20, 32)

local PetPictures = {}

type Job = {
	viewport: ViewportFrame,
	camera: Camera,
	-- What it should show ("" for nothing), and what it shows now.
	want: string,
	shown: string,
	kind: string?,
	variant: string?,
	egg: boolean,
	-- A zone saddle (its Config/Saddles id in `kind`), not a pet.
	saddle: boolean,
	locked: boolean,
	zoom: number,
	model: Model?,
	-- Turning (radians a second round the model, 0 for still) and floating (how far it bobs, as a share of its size).
	spin: number,
	bob: number,
	angle: number,
	focus: Vector3?,
	distance: number,
	height: number,
	-- Whether it was on screen when last looked (turning only happens then).
	seen: boolean,
	-- How many models it drew before, besides the one it shows, it keeps to show again (`Keep`), and those models with
	-- their camera fits, by what they show (`want`), oldest first in `keptOrder`.
	keep: number,
	kept: { [string]: Kept },
	keptOrder: { string },
}

type Kept = { model: Model, focus: Vector3?, distance: number, height: number, cframe: CFrame }

local jobs: { [ViewportFrame]: Job } = {}
local started = false
local sinceCheck = 0

-- Whether a picture can be seen: it has a size, it and every frame round it are visible, it is inside the window of
-- any scrolling list it is in, and it is under an enabled ScreenGui.
local function onScreen(gui: GuiObject): boolean
	local size = gui.AbsoluteSize
	if size.X < 4 or size.Y < 4 or not gui.Visible then
		return false
	end
	local position = gui.AbsolutePosition
	local node = gui.Parent
	while node do
		if node:IsA("GuiObject") then
			if not node.Visible then
				return false
			end
			if node:IsA("ScrollingFrame") then
				local at, span = node.AbsolutePosition, node.AbsoluteSize
				if
					position.Y + size.Y < at.Y - SCROLL_MARGIN
					or position.Y > at.Y + span.Y + SCROLL_MARGIN
					or position.X + size.X < at.X - SCROLL_MARGIN
					or position.X > at.X + span.X + SCROLL_MARGIN
				then
					return false
				end
			end
		elseif node:IsA("LayerCollector") then
			return (node :: ScreenGui).Enabled
		end
		node = node.Parent
	end
	return false
end

-- Paints every part a flat dark colour, for a pet not found yet.
local function silhouette(model: Model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Color = SILHOUETTE
			part.Material = Enum.Material.SmoothPlastic
		end
	end
end

-- Lights and particles do nothing in a picture; taking them out keeps it light.
local function strip(model: Model)
	for _, item in model:GetDescendants() do
		if item:IsA("ParticleEmitter") or item:IsA("Light") or item:IsA("Trail") or item:IsA("Beam") then
			item:Destroy()
		end
	end
end

-- The corners of every visible part of a model, in world space.
local function cornersOf(model: Model): { Vector3 }
	local points = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local half = part.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						table.insert(
							points,
							part.CFrame:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
						)
					end
				end
			end
		end
	end
	return points
end

-- Puts the camera where the model just fills the picture: every visible part's corners are fitted inside the view,
-- across and up, for the picture's own shape, with the model centred. A turning picture is fitted for every way round
-- (the model's widest reach from its upright middle line), so nothing turns out of the frame.
local function fitCamera(job: Job, model: Model)
	local view = if job.egg then EGG_VIEW elseif job.saddle then SADDLE_VIEW else PET_VIEW
	local points = cornersOf(model)
	if #points == 0 then
		return
	end
	local size = job.viewport.AbsoluteSize
	local aspect = if size.X > 0 and size.Y > 0 then size.X / size.Y else 1
	local tanUp = math.tan(math.rad(FIELD_OF_VIEW / 2))
	local tanAcross = tanUp * aspect
	local distance, focus, height

	if job.spin > 0 then
		local low = Vector3.new(math.huge, math.huge, math.huge)
		local high = -low
		for _, point in points do
			low = low:Min(point)
			high = high:Max(point)
		end
		local middle = (low + high) / 2
		local reach = 0
		for _, point in points do
			local dx, dz = point.X - middle.X, point.Z - middle.Z
			reach = math.max(reach, math.sqrt(dx * dx + dz * dz))
		end
		local halfHeight = (high.Y - low.Y) / 2
		distance = math.max(reach + reach / tanAcross, reach + halfHeight / tanUp)
		focus = middle
		height = high.Y - low.Y
	else
		-- A frame at the origin looking the way the camera will, to measure the corners in.
		local frame = CFrame.lookAt(Vector3.zero, -view)
		local low = Vector3.new(math.huge, math.huge, math.huge)
		local high = -low
		local local_ = {}
		for _, point in points do
			local inFrame = frame:PointToObjectSpace(point)
			table.insert(local_, inFrame)
			low = low:Min(inFrame)
			high = high:Max(inFrame)
		end
		local middle = (low + high) / 2
		-- How far back the camera must be for every corner to be in view (depth measured towards the camera).
		distance = 0
		for _, point in local_ do
			local offset = point - middle
			distance =
				math.max(distance, offset.Z + math.abs(offset.X) / tanAcross, offset.Z + math.abs(offset.Y) / tanUp)
		end
		focus = frame:PointToWorldSpace(middle)
		height = high.Y - low.Y
	end
	distance = distance * 1.06 / job.zoom
	job.focus = focus
	job.distance = distance
	job.height = height
	job.camera.CFrame = CFrame.lookAt(focus + view * distance, focus)
end

-- Moves a turning picture's camera round its model, and bobs it, for this moment.
local function turn(job: Job, now: number)
	local focus = job.focus
	if focus == nil then
		return
	end
	local base = if job.egg then EGG_VIEW elseif job.saddle then SADDLE_VIEW else PET_VIEW
	local view = CFrame.Angles(0, job.angle, 0):VectorToWorldSpace(base)
	local lift = if job.bob > 0 then math.sin(now * 1.6) * job.bob * job.height else 0
	local target = focus + Vector3.new(0, -lift, 0)
	job.camera.CFrame = CFrame.lookAt(target + view * job.distance, target)
end

-- Takes the model it shows now out of the picture: kept to show again later if it keeps any (the oldest kept one goes
-- when there are too many), otherwise destroyed.
local function putAside(job: Job)
	local model = job.model
	if model == nil then
		return
	end
	job.model = nil
	if job.keep <= 0 or job.kept[job.shown] ~= nil then
		model:Destroy()
		return
	end
	model.Parent = nil
	job.kept[job.shown] = {
		model = model,
		focus = job.focus,
		distance = job.distance,
		height = job.height,
		cframe = job.camera.CFrame,
	}
	table.insert(job.keptOrder, job.shown)
	while #job.keptOrder > job.keep do
		local oldest = table.remove(job.keptOrder, 1) :: string
		local entry = job.kept[oldest]
		job.kept[oldest] = nil
		if entry then
			entry.model:Destroy()
		end
	end
end

-- Shows the model it kept for what it should show now, if it kept one. Returns whether it did.
local function takeBack(job: Job): boolean
	local entry = job.kept[job.want]
	if entry == nil then
		return false
	end
	job.kept[job.want] = nil
	local index = table.find(job.keptOrder, job.want)
	if index then
		table.remove(job.keptOrder, index)
	end
	entry.model.Parent = job.viewport
	job.model = entry.model
	job.focus, job.distance, job.height = entry.focus, entry.distance, entry.height
	job.camera.CFrame = entry.cframe
	return true
end

local function build(job: Job)
	putAside(job)
	job.shown = job.want
	if takeBack(job) then
		return
	end
	local kind = job.kind
	if kind == nil or kind == "" then
		return
	end
	local model: Model? = nil
	if job.egg then
		-- A magma egg (Magma Rain) is drawn as one.
		local ok, built = pcall(EggRig.build, kind, EGG_SPEC, if job.variant == "Molten" then "Molten" else nil)
		if ok and built then
			model = built
			built:PivotTo(CFrame.Angles(0, 0, math.pi / 2))
		end
	elseif job.saddle then
		model = PetRig.buildSaddle(kind)
	else
		model = PetRig.build(kind, job.variant)
	end
	if model == nil then
		return
	end
	strip(model)
	if job.locked then
		silhouette(model)
	end
	model.Parent = job.viewport
	job.model = model
	fitCamera(job, model)
end

local function step(deltaTime: number)
	-- Turning pictures move every frame, while they were on screen when last looked.
	local now = os.clock()
	for viewport, job in jobs do
		if job.spin > 0 and job.seen and job.model and viewport.Parent then
			job.angle += deltaTime * job.spin
			turn(job, now)
		end
	end

	sinceCheck += deltaTime
	if sinceCheck < CHECK_EVERY then
		return
	end
	sinceCheck = 0
	local built = 0
	local buildStart = os.clock()
	for viewport, job in jobs do
		if viewport.Parent == nil then
			continue
		end
		local wanted = job.shown ~= job.want
		if not wanted and job.spin <= 0 then
			continue
		end
		local ok, visible = pcall(onScreen, viewport)
		job.seen = ok and visible == true
		if wanted and job.seen and (built == 0 or os.clock() - buildStart < BUILD_BUDGET) then
			built += 1
			local done, problem = pcall(build, job)
			if not done then
				job.shown = job.want
				warn(`[PetPictures] could not draw {job.kind}: {problem}`)
			end
		end
	end
end

local function start()
	if started then
		return
	end
	started = true
	RunService.RenderStepped:Connect(step)
end

-- Lit from the front and above: pets face -Z, eggs show their fronts towards +Z.
local PET_LIGHT = Vector3.new(-0.6, -1.4, 0.9)
local EGG_LIGHT = Vector3.new(-0.6, -1.4, -0.9)

-- A 3D picture. props: Name, Size, Position, AnchorPoint, ZIndex, LayoutOrder, Visible, Rotation, and what it shows
-- (each a value or Fusion state): Kind (a pet or egg design name, or nil for nothing), Variant (a pet's mutation), Egg
-- (true for an egg), Locked (a silhouette), Saddle (a plain true: Kind is a zone saddle's id, Config/Saddles), Zoom
-- (1 fills the frame; more is closer). Plain values: Spin (radians a second it turns round, 0 for still), Bob (how far
-- it floats up and down, a share of its height), Keep (how many models it drew before it keeps, to show again at
-- once; 0, the default, for none).
function PetPictures.view(scope, props)
	local camera = scope:New("Camera")({ FieldOfView = FIELD_OF_VIEW })
	local isEgg = scope:Computed(function(use)
		return use(props.Egg) == true
	end)
	local viewport = scope:New("ViewportFrame")({
		Name = props.Name or "Picture",
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size or UDim2.fromScale(1, 1),
		LayoutOrder = props.LayoutOrder,
		Visible = props.Visible,
		ZIndex = props.ZIndex,
		Rotation = props.Rotation,
		BackgroundTransparency = 1,
		Ambient = props.Ambient or Color3.fromRGB(170, 166, 186),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = scope:Computed(function(use)
			return if use(isEgg) then EGG_LIGHT else PET_LIGHT
		end),
		CurrentCamera = camera,
		[Children] = { camera },
	}) :: ViewportFrame

	local job: Job = {
		viewport = viewport,
		camera = camera :: Camera,
		want = "",
		shown = "",
		kind = nil,
		variant = nil,
		egg = false,
		saddle = props.Saddle == true,
		locked = false,
		zoom = 1,
		model = nil,
		spin = props.Spin or 0,
		bob = props.Bob or 0,
		angle = 0,
		focus = nil,
		distance = 0,
		height = 0,
		seen = false,
		keep = props.Keep or 0,
		kept = {},
		keptOrder = {},
	}
	local wanted = scope:Computed(function(use)
		return {
			kind = use(props.Kind),
			variant = use(props.Variant),
			egg = use(props.Egg) == true,
			locked = use(props.Locked) == true,
			zoom = use(props.Zoom) or 1,
		}
	end)
	local function update()
		local now = Fusion.peek(wanted)
		job.kind = now.kind
		job.variant = now.variant
		job.egg = now.egg
		job.locked = now.locked
		job.zoom = now.zoom
		job.want = `{now.kind or ""}|{now.variant or ""}|{now.egg}|{now.locked}|{now.zoom}`
	end
	update()
	scope:Observer(wanted):onChange(update)
	jobs[viewport] = job
	table.insert(scope, function()
		jobs[viewport] = nil
		for _, entry in job.kept do
			entry.model:Destroy()
		end
		table.clear(job.kept)
		table.clear(job.keptOrder)
	end)
	start()
	return viewport
end

-- Whether a GUI object can be seen now: it has a size, it and every frame round it are visible, it is inside the window
-- of any scrolling list it is in, and it is under an enabled ScreenGui (needs the layout engine: not in the tests).
PetPictures.onScreen = onScreen

-- Whether a picture has its model yet (for tests and the preview pages).
function PetPictures.isDrawn(viewport: ViewportFrame): boolean
	local job = jobs[viewport]
	return job ~= nil and job.model ~= nil
end

return PetPictures
