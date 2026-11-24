-- Makes the Ocean's water move on this device (decided 24 Nov 2026: it looked flat and still). Map/ZoneDressing
-- paints its walls of water and its surface with a net of pale rings, like light rippling through water, and broad
-- faint bands of light, and lines the top of each wall with wave crests; this drifts the nets and the bands and bobs
-- the crests up and down, all from the clock, so nothing is sent anywhere. The water (a Model the map keeps loaded on
-- every device) is looked for until it turns up.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local WaterController = {}

-- How far (pixels on the water's face) and how fast each net drifts, how far its bands of light sway (a fraction of
-- the face), and how high (studs) and how fast the crests bob.
local NET_DRIFT = Vector2.new(16, 10)
local NET_SPEED = Vector2.new(0.45, 0.33)
local BAND_SWAY = 0.12
local BAND_SPEED = 0.28
local CREST_BOB = 1.3
local CREST_SPEED = 1.8
-- How often to look for the water while it has not turned up.
local LOOK_EVERY = 1

type Net = { frame: Frame, home: UDim2, phase: number }
type Band = { gradient: UIGradient, phase: number }
type Crest = { part: BasePart, home: CFrame, phase: number }

local water: Instance? = nil
local nets: { Net } = {}
local bands: { Band } = {}
local crests: { Crest } = {}
local nextLook = 0

local function track(item: Instance)
	local count = #nets + #bands + #crests
	local phase = count * 1.37
	if item:IsA("Frame") and item.Name == "Net" then
		table.insert(nets, { frame = item, home = item.Position, phase = phase })
	elseif item:IsA("UIGradient") and item.Parent and item.Parent.Name == "Bands" then
		table.insert(bands, { gradient = item, phase = phase })
	elseif item:IsA("BasePart") and item.Name == "Crest" then
		table.insert(crests, { part = item, home = item.CFrame, phase = phase })
	end
end

local function find(): Instance?
	local map = Workspace:FindFirstChild("Map")
	local ocean = map and map:FindFirstChild("Ocean")
	local dressing = ocean and ocean:FindFirstChild("Dressing")
	return dressing and dressing:FindFirstChild("Water")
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
		nets, bands, crests = {}, {}, {}
		for _, item in found:GetDescendants() do
			track(item)
		end
		-- The rest of it, as it arrives.
		found.DescendantAdded:Connect(track)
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
	for _, crest in crests do
		crest.part.CFrame = crest.home + Vector3.new(0, math.sin(now * CREST_SPEED + crest.phase) * CREST_BOB, 0)
	end
end

function WaterController.Start()
	RunService.RenderStepped:Connect(update)
end

return WaterController
