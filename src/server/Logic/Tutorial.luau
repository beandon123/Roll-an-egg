--!strict
-- The rules of the tutorial for brand-new players (decided 3 Dec 2026, changed 4 Dec; Config/Tutorial): who gets it,
-- and which step a player is on. Like the other Logic modules this holds rules only, with no players, parts or
-- remotes, so it is covered by tests that run outside Studio. TutorialService wires it to players, the runway and
-- their pen.
--
-- The save keeps only how far they got (data.Tutorial: Config/Tutorial's UNSEEN, STARTED, CAUGHT or DONE). Before the
-- catch the step comes from what they are doing (beforeCatch): on the START ZONE (Jump) or riding (Ride). Leaving
-- before the catch starts it over next time. After the catch it comes from where the egg is
-- (afterCatch), so leaving then picks it up where it was, and nobody gets two free eggs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local Config = require(Shared.Config.Tutorial)
local HatchMath = require(Shared.HatchMath)

-- The parts of a player's saved data the tutorial looks at (Logic/Hatchery has the full shapes).
export type Egg = { uid: string, starter: boolean? }
export type Growing = {
	uid: string,
	zone: number?,
	rarity: string,
	kg: number?,
	placedAt: number,
	bonus: number,
	inward: number,
	along: number,
	starter: boolean?,
}
export type Data = {
	Tutorial: string?,
	Eggs: { Egg },
	Hatching: { Growing },
	Pets: { any },
	Stats: { EggsClaimed: number? }?,
}

local Tutorial = {}

-- Whether a player is brand new: they have never claimed an egg, and have no eggs, nothing growing and no pets.
function Tutorial.isNew(data: Data): boolean
	local claimed = if data.Stats then data.Stats.EggsClaimed or 0 else 0
	return claimed == 0 and #data.Eggs == 0 and #data.Hatching == 0 and #data.Pets == 0
end

-- Looks at a save as it loads, and returns how far its player has got. One the tutorial has not looked at yet (a
-- brand-new save, or one from before the tutorial) starts it if the player is brand new, and counts as done
-- otherwise, so players who were already playing never see it.
function Tutorial.onLoad(data: Data): string
	local status = data.Tutorial
	if status ~= Config.STARTED and status ~= Config.CAUGHT and status ~= Config.DONE then
		status = if Tutorial.isNew(data) then Config.STARTED else Config.DONE
		data.Tutorial = status
	end
	return status :: string
end

-- The step before the catch: riding an egg (Ride), or not (Jump: they start on the START ZONE, and go back there if
-- they miss).
function Tutorial.beforeCatch(riding: boolean): string
	return if riding then "Ride" else "Jump"
end

-- The step after the catch, from where the egg is: in their inventory (Plant), growing in their pen (Grow), ready to
-- open (Open), or hatched into their first pet (Pet; also once it has gone some other way, sold, say). The starter
-- egg is looked for first. An egg they caught instead of it counts just the same, until they have a pet. Also returns
-- the egg in the pen, for Grow and Open.
function Tutorial.afterCatch(data: Data, now: number): (string, Growing?)
	for _, item in data.Eggs do
		if item.starter then
			return "Plant", nil
		end
	end
	for _, entry in data.Hatching do
		if entry.starter then
			return Tutorial.growingStep(entry, now), entry
		end
	end
	if #data.Pets > 0 then
		return "Pet", nil
	end
	if #data.Eggs > 0 then
		return "Plant", nil
	end
	local growing = data.Hatching[1]
	if growing then
		return Tutorial.growingStep(growing, now), growing
	end
	return "Pet", nil
end

-- Grow while an egg in the pen is still growing, Open once it is ready.
function Tutorial.growingStep(entry: Growing, now: number): string
	return if HatchMath.timeLeft(entry, now) > 0 then "Grow" else "Open"
end

-- When an egg in the pen will be ready, on the shared clock (at normal speed: a runway closure makes it sooner).
function Tutorial.readyAt(entry: Growing, now: number): number
	return now + HatchMath.timeLeft(entry, now)
end

return Tutorial
