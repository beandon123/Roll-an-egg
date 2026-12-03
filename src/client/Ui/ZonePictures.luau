-- The Index's zone pictures (decided 29 Nov 2026: each zone card shows the zone's look instead of its egg; recomposed
-- 30 Nov 2026 as tall views down a path into the zone, after the owner's references): a ViewportFrame filling the
-- card, over the zone's sky, showing the view of that zone the server builds into ReplicatedStorage.IndexScenes
-- (Map/IndexScenes). The scene is copied in once the card is on screen. Shelved 1 Dec 2026, when the owner chose
-- painted pictures for the cards (Config/Index: PICTURES, PAINTINGS): a card shows its 3D view only while PICTURES is
-- "Views" (the server builds the scenes only then) or when its page has no painting.
--
-- Each scene says where the camera stands (Eye), what it looks at (Target) and how many degrees it takes in
-- (FieldOfView) from the top of the card to its reward box; the camera takes in that much more below, behind the box,
-- so the shot looks the same however tall the card is. A picture scrolled out of the Index's list is hidden, so only
-- the pages in sight are drawn.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiState = require(script.Parent.UiState)

local Fusion = UiState.Fusion
local Children = Fusion.Children

local ZonePictures = {}

-- Must match the server's Map/IndexScenes.
ZonePictures.FOLDER = "IndexScenes"

local CHECK_EVERY = 0.2
local BUILDS_PER_CHECK = 2
local LIGHT_DIRECTION = Vector3.new(-0.5, -1, 0.7)
-- The shot when a scene does not say.
local EYE = Vector3.new(0, 5, 0)
local TARGET = Vector3.new(0, 18, 100)
local FIELD_OF_VIEW = 50

-- Whether the server's scenes have arrived (the cards' skies follow them).
ZonePictures.ready = UiState.scope:Value(false)

type Job = {
	viewport: ViewportFrame,
	camera: Camera,
	scene: string,
	-- The card's size in pixels, and how much of its bottom its reward box covers.
	card: Vector2,
	bottom: number,
	model: Model?,
}

local jobs: { [ViewportFrame]: Job } = {}
local started = false
local sinceCheck = 0

local function folder(): Instance?
	return ReplicatedStorage:FindFirstChild(ZonePictures.FOLDER)
end

-- A page's scene, once the server's scenes are here.
function ZonePictures.sceneOf(id: string): Model?
	local scenes = folder()
	local scene = scenes and scenes:FindFirstChild(id)
	return if scene and scene:IsA("Model") then scene else nil
end

-- A page's sky: its colour at the top and at the horizon, or nil until the scenes are here.
function ZonePictures.skyOf(id: string): (Color3?, Color3?)
	local scene = ZonePictures.sceneOf(id)
	if scene == nil then
		return nil, nil
	end
	return scene:GetAttribute("SkyTop"), scene:GetAttribute("SkyBottom")
end

-- Where the camera goes, and its field of view, to show a scene in a card `card` pixels big with `bottom` pixels of it
-- covered by its reward box.
function ZonePictures.cameraFor(scene: Model, card: Vector2, bottom: number): (CFrame, number)
	local eye = scene:GetAttribute("Eye")
	local target = scene:GetAttribute("Target")
	local fieldOfView = scene:GetAttribute("FieldOfView")
	eye = if typeof(eye) == "Vector3" then eye else EYE
	target = if typeof(target) == "Vector3" then target else TARGET
	fieldOfView = if typeof(fieldOfView) == "number" then fieldOfView else FIELD_OF_VIEW
	local height = math.max(card.Y, 1)
	local clear = math.clamp(card.Y - bottom, 1, height)
	-- The shot fills the part above the box; the whole card takes in that much more below it.
	local tanAll = math.tan(math.rad(fieldOfView / 2)) * height / clear
	-- Tilted down so what it looks at sits in the middle of the part above the box.
	local below = (clear / 2 - height / 2) / (height / 2)
	local tilt = math.atan(below * tanAll)
	return CFrame.lookAt(eye, target) * CFrame.Angles(tilt, 0, 0), math.deg(2 * math.atan(tanAll))
end

local function build(job: Job)
	local scene = ZonePictures.sceneOf(job.scene)
	if scene == nil then
		return
	end
	local model = scene:Clone()
	model.Parent = job.viewport
	job.model = model
	local ambient, light = scene:GetAttribute("Ambient"), scene:GetAttribute("LightColor")
	if typeof(ambient) == "Color3" then
		job.viewport.Ambient = ambient
	end
	if typeof(light) == "Color3" then
		job.viewport.LightColor = light
	end
	local cframe, fieldOfView = ZonePictures.cameraFor(scene, job.card, job.bottom)
	job.camera.CFrame = cframe
	job.camera.FieldOfView = fieldOfView
end

-- Whether the frames round the picture are all visible (the Index is open).
local function onScreen(gui: Instance?): boolean
	local node: Instance? = gui
	while node do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		elseif node:IsA("LayerCollector") then
			return (node :: ScreenGui).Enabled
		end
		node = node.Parent
	end
	return false
end

-- Whether the picture is inside the nearest frame round it that clips (the Index's scrolling list), so can be seen.
local function inView(viewport: ViewportFrame): boolean
	local node = viewport.Parent
	while node and node:IsA("GuiObject") do
		if node.ClipsDescendants then
			local size = node.AbsoluteSize
			if size.X <= 0 or size.Y <= 0 then
				return true
			end
			local at, from, extent = viewport.AbsolutePosition, node.AbsolutePosition, viewport.AbsoluteSize
			return at.X < from.X + size.X
				and at.X + extent.X > from.X
				and at.Y < from.Y + size.Y
				and at.Y + extent.Y > from.Y
		end
		node = node.Parent
	end
	return true
end

local function step(deltaTime: number)
	sinceCheck += deltaTime
	if sinceCheck < CHECK_EVERY then
		return
	end
	sinceCheck = 0
	if not Fusion.peek(ZonePictures.ready) then
		if folder() == nil then
			return
		end
		ZonePictures.ready:set(true)
	end
	local built = 0
	for viewport, job in jobs do
		local ok, open = pcall(onScreen, viewport.Parent)
		if ok and open then
			local seen, visible = pcall(inView, viewport)
			visible = not seen or visible
			if viewport.Visible ~= visible then
				viewport.Visible = visible
			end
			if visible and job.model == nil and built < BUILDS_PER_CHECK and ZonePictures.sceneOf(job.scene) then
				local done, problem = pcall(build, job)
				if not done then
					warn(`[ZonePictures] could not draw {job.scene}: {problem}`)
					job.model = Instance.new("Model")
				end
				-- A couple a check, so opening the Index never stalls.
				built += 1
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

-- A zone's picture filling a card. props: Name, Scene (the page's id), Card (the card's size in pixels), Bottom
-- (pixels of the card covered by its reward box), ZIndex.
function ZonePictures.view(scope, props)
	local camera = scope:New("Camera")({ FieldOfView = FIELD_OF_VIEW })
	local viewport = scope:New("ViewportFrame")({
		Name = props.Name or "Scene",
		Size = UDim2.fromScale(1, 1),
		ZIndex = props.ZIndex,
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(156, 160, 170),
		LightColor = Color3.fromRGB(255, 250, 236),
		LightDirection = LIGHT_DIRECTION,
		CurrentCamera = camera,
		[Children] = {
			camera,
			scope:New("UICorner")({ CornerRadius = UDim.new(0, 6) }),
		},
	}) :: ViewportFrame
	jobs[viewport] = {
		viewport = viewport,
		camera = camera :: Camera,
		scene = props.Scene,
		card = props.Card,
		bottom = props.Bottom or 0,
		model = nil,
	}
	table.insert(scope, function()
		jobs[viewport] = nil
	end)
	start()
	return viewport
end

-- Whether a picture has its scene yet (for tests).
function ZonePictures.isDrawn(viewport: ViewportFrame): boolean
	local job = jobs[viewport]
	return job ~= nil and job.model ~= nil
end

return ZonePictures
