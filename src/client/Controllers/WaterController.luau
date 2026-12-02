-- Makes the Ocean's water move on this device (decided 24 Nov 2026: it looked flat and still). Map/ZoneDressing
-- paints its walls of water and its surface with a net of pale rings, like light rippling through water, and broad
-- faint bands of light; this drifts the nets and sways the bands, all from the clock, so nothing is sent anywhere.
--
-- It also shows each net only where it belongs (decided 25 Nov 2026: from outside, the surface's net showed through
-- the wall's, "clipping over itself"): a face marked "Inside" only to a camera in the water, one marked "Outside" only
-- to a camera out of it, and either only to a camera in front of it. So from outside you see the wall's net and
-- nothing behind it, and from inside you see the surface overhead and the inside of the walls.
--
-- The water (a Model the map keeps loaded on every device) is looked for until it turns up.
--
-- Its light is drawn, and moves, only for a camera near the water (Config/Performance.WATER_RANGE, decided
-- 30 Nov 2026: it moved every frame on every device, even at the hub). In Performance Mode it holds still.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Performance = require(ReplicatedStorage.Shared.Config.Performance)
local ZoneMoods = require(ReplicatedStorage.Shared.ZoneMoods)

local PerformanceController = require(script.Parent.PerformanceController)

local WaterController = {}

-- How far (pixels on the water's face) and how fast each net drifts, and how far its bands of light sway (a fraction
-- of the face).
local NET_DRIFT = Vector2.new(16, 10)
local NET_SPEED = Vector2.new(0.45, 0.33)
local BAND_SWAY = 0.12
local BAND_SPEED = 0.28
-- How often to look for the water while it has not turned up.
local LOOK_EVERY = 1

type Net = { frame: Frame, home: UDim2, phase: number }
type Band = { gradient: UIGradient, phase: number }
-- A face with a net on it: where its face is and which way it looks, and which side of the water it is seen from.
type Face = { gui: SurfaceGui, point: Vector3, normal: Vector3, inside: boolean }

local FACE_NORMALS = {
	[Enum.NormalId.Front] = Vector3.new(0, 0, -1),
	[Enum.NormalId.Back] = Vector3.new(0, 0, 1),
	[Enum.NormalId.Top] = Vector3.new(0, 1, 0),
	[Enum.NormalId.Bottom] = Vector3.new(0, -1, 0),
	[Enum.NormalId.Right] = Vector3.new(1, 0, 0),
	[Enum.NormalId.Left] = Vector3.new(-1, 0, 0),
}

local water: Instance? = nil
local nets: { Net } = {}
local bands: { Band } = {}
local faces: { Face } = {}
local nextLook = 0
-- Whether every face's light is off because the camera is far from the water.
local facesHidden = false

local function track(item: Instance)
	local count = #nets + #bands
	local phase = count * 1.37
	if item:IsA("Frame") and item.Name == "Net" then
		table.insert(nets, { frame = item, home = item.Position, phase = phase })
	elseif item:IsA("UIGradient") and item.Parent and item.Parent.Name == "Bands" then
		table.insert(bands, { gradient = item, phase = phase })
	elseif item:IsA("SurfaceGui") and item.Name == "WaterPattern" then
		local part = item.Parent
		if part and part:IsA("BasePart") then
			local localNormal = FACE_NORMALS[item.Face]
			local normal = part.CFrame:VectorToWorldSpace(localNormal)
			local half = (part.Size * localNormal).Magnitude / 2
			table.insert(faces, {
				gui = item,
				point = part.CFrame.Position + normal * half,
				normal = normal,
				inside = item:GetAttribute("Seen") == "Inside",
			})
			-- (Shown or hidden on the next frame, like the rest.)
			facesHidden = false
		end
	end
end

local function find(): Instance?
	local map = Workspace:FindFirstChild("Map")
	local ocean = map and map:FindFirstChild("Ocean")
	local dressing = ocean and ocean:FindFirstChild("Dressing")
	return dressing and dressing:FindFirstChild("Water")
end

-- Shows each net only to a camera on its side of the water and in front of its face.
local function showFaces()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	local inWater = ZoneMoods.inWater(eye.X, eye.Y, eye.Z)
	for _, face in faces do
		local show = face.inside == inWater and (eye - face.point):Dot(face.normal) > 0
		if face.gui.Enabled ~= show then
			face.gui.Enabled = show
		end
	end
end

local function update()
	local now = os.clock()
	if water == nil or (water :: Instance).Parent == nil then
		if now < nextLook then
			return
		end
		nextLook = now + LOOK_EVERY
		local found = find()
		if found == nil then
			return
		end
		water = found
		nets, bands, faces = {}, {}, {}
		for _, item in found:GetDescendants() do
			track(item)
		end
		-- The rest of it, as it arrives.
		found.DescendantAdded:Connect(track)
	end
	-- Far from the water nothing of its light is drawn, or moved.
	local camera = Workspace.CurrentCamera
	local fromZ, toZ = ZoneMoods.waterSpan()
	local eyeZ = if camera then camera.CFrame.Position.Z else math.huge
	if eyeZ < fromZ - Performance.WATER_RANGE or eyeZ > toZ + Performance.WATER_RANGE then
		if not facesHidden then
			facesHidden = true
			for _, face in faces do
				face.gui.Enabled = false
			end
		end
		return
	end
	facesHidden = false
	showFaces()
	if PerformanceController.IsOn() then
		return
	end
	for _, net in nets do
		net.frame.Position = net.home
			+ UDim2.fromOffset(
				math.sin(now * NET_SPEED.X + net.phase) * NET_DRIFT.X,
				math.cos(now * NET_SPEED.Y + net.phase) * NET_DRIFT.Y
			)
	end
	for _, band in bands do
		band.gradient.Offset = Vector2.new(math.sin(now * BAND_SPEED + band.phase) * BAND_SWAY, 0)
	end
end

function WaterController.Start()
	RunService.RenderStepped:Connect(update)
end

return WaterController
