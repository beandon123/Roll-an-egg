--!nocheck
-- Checks the pen looks (Config/PenLooks, built by Server/Map/PenModels): one look per pen level, each with its own
-- name; every level builds within a part budget, grander than the starter pen; and nothing a look adds gets in the
-- way of the game: the gate stays open, nothing solid stands where eggs can go, and nothing reaches into a
-- neighbour's plot. Run in the Studio stand-in (tests/studio) on a plot of each kind: one facing the runway and one
-- on the left of the plaza (whose plot directions are mirrored).

local roblox = require("@lune/roblox")

local Studio = require("../studio")

return function(harness)
	local describe, it, expect = harness.describe, harness.it, harness.expect
	harness.afterEach(Studio.closeAll)

	local Economy = harness.load("src/shared/Config/Economy")
	local PenLooks = harness.load("src/shared/Config/PenLooks")

	-- The most parts one pen may have, whatever its level: eight of them stand round the hub at once.
	local PART_BUDGET = 900

	describe("Pen looks", function()
		it("names one look for every pen level, each different", function()
			expect.equal(#PenLooks.List, Economy.MAX_PEN_LEVEL)
			local seen = {}
			for level, look in PenLooks.List do
				expect.truthy(#look.name > 0 and #look.about > 0, `level {level} is described`)
				expect.falsy(seen[look.name], `{look.name} is used once`)
				seen[look.name] = true
				expect.equal(PenLooks.get(level), look)
			end
			expect.equal(PenLooks.get(0), PenLooks.List[1])
			expect.equal(PenLooks.get(99), PenLooks.List[#PenLooks.List])
		end)

		local place, reason = Studio.buildPlace()
		if place == nil then
			print(`SKIPPED pen look tests: {reason}`)
			return
		end

		local function open()
			local session = Studio.open(place, { isServer = true, isStudio = true })
			local shared = session:service("ReplicatedStorage").Shared
			local server = session:service("ServerScriptService").Server
			return session,
				session:require(server.Map.PlotModels),
				session:require(server.Map.PenModels),
				session:require(shared.Plots)
		end

		-- Where a part reaches on a plot: its inward, along and height (above the pen floor) ranges.
		local function extent(Plots, PenModels, index, part)
			local half = part.Size / 2
			local low = { math.huge, math.huge, math.huge }
			local high = { -math.huge, -math.huge, -math.huge }
			for _, x in { -1, 1 } do
				for _, y in { -1, 1 } do
					for _, z in { -1, 1 } do
						local corner = part.CFrame * roblox.Vector3.new(half.X * x, half.Y * y, half.Z * z)
						local inward, along = Plots.toLocal(index, corner.X, corner.Z)
						local values = { inward, along, corner.Y - PenModels.FLOOR_TOP }
						for axis = 1, 3 do
							low[axis] = math.min(low[axis], values[axis])
							high[axis] = math.max(high[axis], values[axis])
						end
					end
				end
			end
			return low, high
		end

		it("builds every level of pen, each within the part budget and grander than the starter pen", function()
			local session, PlotModels, _, Plots = open()
			local plots = roblox.Instance.new("Folder")
			plots.Parent = session:service("Workspace")
			local starter = 0
			for _, index in { 2, 5 } do
				local plot = PlotModels.buildPlot(plots, index)
				for level = 1, Economy.MAX_PEN_LEVEL do
					PlotModels.sizePen(plot, index, level)
					local pen = plot.Pen
					expect.near(pen.Floor.Size.X, Plots.penWidth(level), 1e-6, `level {level} floor`)
					expect.equal(plot:GetAttribute("PenLevel"), level)
					expect.equal(plot:GetAttribute("PenLook"), PenLooks.get(level).name)
					local parts = 0
					for _, child in pen:GetDescendants() do
						if child:IsA("BasePart") and child.Name ~= "Square" then
							parts += 1
						end
					end
					expect.truthy(parts <= PART_BUDGET, `level {level} has {parts} parts`)
					if level == 1 then
						starter = parts
					else
						expect.truthy(parts > starter * 1.5, `level {level} ({parts} parts) is grander than level 1`)
					end
					-- Only one pen at a time: the old one is gone.
					local pens = 0
					for _, child in plot:GetChildren() do
						if child.Name == "Pen" then
							pens += 1
						end
					end
					expect.equal(pens, 1, "one pen")
				end
			end
			expect.equal(#session.warnings, 0, "warnings: " .. table.concat(session.warnings, "; "))
		end)

		it("keeps the gate open, leaves the egg ground clear and stays on its own plot", function()
			local session, PlotModels, PenModels, Plots = open()
			local plots = roblox.Instance.new("Folder")
			plots.Parent = session:service("Workspace")
			local half = Plots.DEPTH / 2
			for _, index in { 2, 5 } do
				local plot = PlotModels.buildPlot(plots, index)
				for level = 1, Economy.MAX_PEN_LEVEL do
					PlotModels.sizePen(plot, index, level)
					local width = Plots.penWidth(level)
					local margin = Plots.EGG_MARGIN
					for _, part in plot.Pen:GetDescendants() do
						if part:IsA("BasePart") and part.Name ~= "Floor" then
							local low, high = extent(Plots, PenModels, index, part)
							local label =
								`plot {index} level {level} {part.Name} at {math.round(low[1])}, {math.round(low[2])}`
							-- On the plot, or no more than a tower's half-width off it.
							expect.truthy(low[1] >= -4 and high[1] <= Plots.WIDTH + 4, label .. " stays on the plot")
							expect.truthy(low[2] >= -half - 4 and high[2] <= half + 4, label .. " stays on the plot")
							if part.CanCollide then
								-- Nothing solid in the gateway, below the board over it.
								local inGate = high[2] > -Plots.GATE_HALF_WIDTH + 0.01
									and low[2] < Plots.GATE_HALF_WIDTH - 0.01
									and high[1] > -3
									and low[1] < 3
									and low[3] < 9
								expect.falsy(inGate, label .. " blocks the gate")
								-- Nothing solid where eggs can go.
								local onEggs = high[1] > margin + 0.01
									and low[1] < width - margin - 0.01
									and high[2] > -half + margin + 0.01
									and low[2] < half - margin - 0.01
								expect.falsy(onEggs, label .. " stands where eggs go")
							else
								-- Anything lying where eggs go is flat on the floor.
								local onEggs = high[1] > margin
									and low[1] < width - margin
									and high[2] > -half + margin
									and low[2] < half - margin
								if onEggs then
									expect.truthy(high[3] < 0.3, label .. " lies flat")
								end
							end
						end
					end
				end
			end
		end)
	end)
end
