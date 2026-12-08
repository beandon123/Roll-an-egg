--!nocheck
-- Runs every test. From the repository root:
--     lune run tests/run
-- Or only the spec files whose names contain any of the words given (the smoke tests take minutes):
--     lune run tests/run shared offline

local process = require("@lune/process")

local harness = require("./harness")

local specs = {
	"./specs/config.spec",
	"./specs/shared.spec",
	"./specs/eggModels.spec",
	"./specs/petModels.spec",
	"./specs/runwaySim.spec",
	"./specs/hatchery.spec",
	"./specs/hubLayout.spec",
	"./specs/pens.spec",
	"./specs/stalls.spec",
	"./specs/fuse.spec",
	"./specs/weights.spec",
	"./specs/eggDust.spec",
	"./specs/training.spec",
	"./specs/packs.spec",
	"./specs/golemEgg.spec",
	"./specs/rewards.spec",
	"./specs/events.spec",
	"./specs/offline.spec",
	"./specs/friends.spec",
	"./specs/tutorial.spec",
	"./specs/walkSpeed.spec",
	"./specs/leap.spec",
	"./specs/upgradeShow.spec",
	"./specs/eggStacks.spec",
	"./specs/server.smoke.spec",
	"./specs/client.smoke.spec",
}

local function wanted(spec: string): boolean
	if #process.args == 0 then
		return true
	end
	for _, word in process.args do
		if string.find(spec, word, 1, true) then
			return true
		end
	end
	return false
end

for _, spec in specs do
	if wanted(spec) then
		require(spec)(harness)
	end
end

process.exit(harness.finish())
