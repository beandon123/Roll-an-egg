--!strict
-- First-pass gameplay numbers that are not tied to a zone or rarity. Adjust these in playtests.
-- Pure data (no Roblox APIs) so the test runner can load it outside Studio.

local Tuning = {}

-- Walking (Logic/WalkSpeed)
-- How fast every player walks on foot, in studs a second (decided 4 Dec 2026: 32 for everyone; Roblox's own is 16).
Tuning.WALK_SPEED = 32
-- The x2 Speed game pass (Config/Shop) multiplies it by this, for good (decided 4 Dec 2026).
Tuning.SPEED_PASS_MULTIPLIER = 2

-- Stamina
Tuning.BASE_MAX_STAMINA = 100
-- Fraction of Max Stamina regained per second while not riding.
Tuning.STAMINA_REGEN_FRACTION = 0.12
-- Riding an egg to a full claim drains this fraction of the egg's stamina requirement.
-- 0.8 leaves a player who exactly meets the requirement a 20% buffer for mistakes.
Tuning.DRAIN_FRACTION = 0.8

-- Eggs
-- Eggs lie on their side and roll like a barrel. How big an egg is comes from its weight (Config/Weights).
-- How much longer the egg is (side to side) than its rolling diameter.
Tuning.EGG_LENGTH_RATIO = 1.3
-- Each zone rolls a lineup of eggs at sunrise (the start of each cycle): one egg for every LINEUP_EGG_SPACING studs
-- the zone is long (Shared/Runway), so the long zones are as full of eggs as the short ones: 13 in the Forest, up to
-- 47 in the Prehistoric zone (EggSpec.lineupSize). (Eggs were made 20% more plentiful on 22 Nov 2026, decided: it was
-- one for every 75 studs, and a mid-cycle drop every 30 seconds.) Each lineup egg rolls from the start of its zone to
-- a quarter of the way into the next zone (Runway.fadeZ), fades out, and appears at the start of its zone again, over
-- and over until the runway closes. One that is claimed comes back on its next lap; one that cracks comes back
-- EGG_RESPAWN_DELAY later.
Tuning.LINEUP_EGG_SPACING = 75 / 1.2
-- Seconds between lineup eggs leaving the start of their zone at sunrise. (Less in a zone with so many eggs that
-- the first would be round again before the last had left: EggSpec.lineupGap.)
Tuning.LINEUP_LAUNCH_GAP = 5
-- There is always an egg at the start of every zone to jump on: whenever no egg has left a zone's start for this
-- many seconds, the zone's lineup egg due next leaves now instead (Logic/RunwaySim).
Tuning.START_EGG_GAP = 4
-- The first zone's start, at the foot of the ramp down from the hub, always has one or two eggs on it to jump on
-- (decided 4 Dec 2026: "1-2 eggs spawning from the first zones starting point at all times"; the numbers are
-- proposed). An egg counts as on it while it is less than `reach` studs past the zone's start. Whenever fewer than
-- `max` are, and at least `gap` seconds have gone by since the last left, the zone's lineup egg due next leaves now;
-- and while `max` are already on it, the zone's lineup eggs wait their turn (Logic/RunwaySim). `gap` is shorter than the
-- fastest Forest egg takes to roll `reach` studs, so there is never none.
Tuning.START_POOL = { zone = 1, reach = 120, max = 2, gap = 1.2 }
-- Mid-cycle drops: now and then a zone drops an extra egg that rolls once and fades. It is rolled like a lineup egg
-- (so never a Secret or rarer one: those come only from RARE_EGGS below).
Tuning.WILD_DROP_INTERVAL = 30 / 1.2
Tuning.WILD_DROP_MAX = 3

-- Secret and rarer eggs (decided 22 Nov 2026). The ordinary rolls never make them (Config/Zones has no drop weight
-- for them); they come from two rolls of their own, in every zone that has an egg of that rarity:
--   sunrise   the chance, as each cycle begins, that one of the zone's lineup eggs is one (it takes the place of an
--             ordinary lineup egg and rolls lap after lap all day). Each rarity is rolled on its own, so a zone can
--             get a Secret and an Eternal the same morning.
--   dayEvery  by day, every RARE_ROLL_INTERVAL seconds while the runway is open (until the closing warning), every
--             zone with one rolls a very small chance of dropping one at its start (it rolls once and fades). There
--             is no limit on how many come up at once. The chance is worked out (EggSpec.daytimeRareChance) so that,
--             at normal luck, one drops somewhere on the runway once every `dayEvery` cycles on average (decided: a
--             Secret every 2-3 cycles, an Eternal every 8-12, a Divine every 35-40; these are the middles). Those
--             are for the daytime rolls alone, on top of the sunrise chances (decided).
--   luckShare how much of a server luck boost (Shared/LuckBoost) counts: both chances are multiplied by
--             1 + luckShare x (luck - 1). Secrets and Eternals get all of it (x4 luck makes them 4 times as likely);
--             Divines get half (decided 22 Nov 2026: x2 luck counts as x1.5, x4 as x2.5), so they stay exceptional.
-- Divine eggs are not in the game yet: their numbers wait here, and do nothing until a zone has a Divine egg.
Tuning.RARE_ROLL_INTERVAL = 10
Tuning.RARE_EGGS = {
	Secret = { sunrise = 0.15, dayEvery = 2.5, luckShare = 1 },
	Eternal = { sunrise = 0.05, dayEvery = 10, luckShare = 1 },
	Divine = { sunrise = 0.015, dayEvery = 37.5, luckShare = 0.5 },
} :: { [string]: { sunrise: number, dayEvery: number, luckShare: number } }
-- Eggs appear on the ground at the start of their zone. This is the gap in studs between the zone's start line
-- and the back of a new egg.
Tuning.EGG_SPAWN_GAP = 2
-- New eggs appear at least this many studs in from where an egg would touch the side walls.
Tuning.EGG_SPAWN_EDGE_MARGIN = 4
-- When a rider runs out of stamina the egg makes one small bounce, then cracks open.
Tuning.CRACK_BOUNCE_TIME = 0.6
Tuning.CRACK_BOUNCE_HEIGHT = 2.5
-- Seconds after an egg cracks before the same egg appears again at the start of its zone.
Tuning.EGG_RESPAWN_DELAY = 5
-- An egg about to disappear (at its fade line, or as the runway closes) flickers for its last EGG_FLICKER_TIME
-- seconds: it blinks out and back EGG_FLICKER_START_RATE times a second at first, speeding up to EGG_FLICKER_END_RATE
-- (Shared/EggMotion.flickerOut).
Tuning.EGG_FLICKER_TIME = 2.5
Tuning.EGG_FLICKER_START_RATE = 3
Tuning.EGG_FLICKER_END_RATE = 9
-- Studs an egg bounces back toward the middle when its rider steers it into the side of the runway.
Tuning.WALL_KNOCKBACK = 6
-- An egg cannot bounce off the side again for this many seconds (so one knock is never counted twice).
Tuning.WALL_BOUNCE_COOLDOWN = 0.75

-- Riding
-- On the runway, eggs and pets always roll or run forward, the way they face, and their rider turns them (decided
-- 4 Dec 2026: "players can always steer, but their pet and egg would always be moving forwards", and "if they so chose
-- to turn around they should"). The stick or keys say which way to go, as when walking (relative to the camera), and
-- the egg or pet turns toward it at up to this many degrees a second; let go, and it keeps going the way it faces.
-- (Proposed: a U-turn on an egg takes about a second.) At the hub, pets are ridden freely, as before.
Tuning.EGG_TURN_RATE = 200
Tuning.PET_TURN_RATE = 260
-- (A leaping player turned in the air at LEAP_TURN_RATE, 220 degrees a second, until 5 Dec 2026; now they steer across
-- the runway instead: LEAP_STRAFE_SPEED below.)
-- Studs per second a rider can steer the egg sideways before upgrades. Tuned with the eggs' roll speeds
-- (Config/Rarities): the faster eggs roll, the sooner the next row of obstacles arrives, so the quicker a rider has to
-- be able to move over. (Scaled up with the Common egg's speed, so the rarer, faster eggs are harder to steer through:
-- 32 until the eggs were made 30% faster on 22 Nov 2026, then 42 until they were made 25% faster again on 24 Nov.)
Tuning.BASE_AGILITY = 53
-- How close (studs beyond the egg's radius) a jumping player must be for the client to ask to mount. (2.5 until
-- 5 Dec 2026: "make it easier to snap onto eggs".)
Tuning.MOUNT_REACH = 4
-- How far (studs beyond the egg's radius) the server lets the player be from the egg when it checks a mount.
-- Looser than MOUNT_REACH to forgive network delay (the fastest eggs roll 88 studs a second) and the reach of the
-- jump magnet (JUMP_MAGNET_RANGE). (24 until the eggs were made 30% faster, then 31 until they were made 25% faster
-- again.)
Tuning.MOUNT_TOLERANCE = 39
-- Landing on an egg (Shared/JumpAim). While a player is in the air, the egg they will come down nearest gets a red
-- circle round it, if it is within JUMP_AIM_RANGE studs of its footprint (looking up to JUMP_AIM_LOOKAHEAD seconds
-- ahead). Another egg takes over only if it is JUMP_AIM_SWITCH studs nearer, so the circle does not flicker.
-- (The lookahead covers a whole leap, now they last over 5 seconds: it was 3 until 4 Dec 2026. The range was 14 until
-- 5 Dec 2026: "make it easier to snap onto eggs".)
Tuning.JUMP_AIM_RANGE = 20
Tuning.JUMP_AIM_LOOKAHEAD = 6
Tuning.JUMP_AIM_SWITCH = 3
-- The magnet: within JUMP_MAGNET_RANGE studs of that egg's footprint across the ground, and no more than
-- JUMP_MAGNET_HEIGHT studs above where they would sit on it, a jumping player is drawn onto it: they move with the egg,
-- plus a pull toward its top of JUMP_MAGNET_PULL times the distance per second, at most JUMP_MAGNET_SPEED. (The height
-- reaches the top of a leap, about 32 studs up, since 4 Dec 2026: it was 20.) Any egg they come that close to takes
-- hold of them, not only the one they would come down on, except the one they just jumped off (decided 5 Dec 2026:
-- "make it easier to snap onto eggs"; the range was 10, the pull 9 and the speed 70 until then).
Tuning.JUMP_MAGNET_RANGE = 14
Tuning.JUMP_MAGNET_HEIGHT = 36
Tuning.JUMP_MAGNET_PULL = 10
Tuning.JUMP_MAGNET_SPEED = 90
-- A Titan egg (Config/Events) stands far taller than a leap reaches: the magnet takes hold from any height beside it and
-- draws the jumper up its side onto its top at up to this many studs a second (proposed).
Tuning.JUMP_MAGNET_TALL_SPEED = 160
-- Minimum seconds between mount requests the server will accept from one player.
Tuning.MOUNT_REQUEST_COOLDOWN = 0.2
-- Seconds a player cannot mount after being thrown off.
Tuning.STUN_TIME = 1.5
-- Land on a new egg within this many seconds of jumping off one to get the hop bonus.
Tuning.HOP_COMBO_WINDOW = 1.0
-- Fraction of Max Stamina refunded by a hop.
Tuning.HOP_COMBO_REFUND = 0.10
-- How often the rider's client reports where it has the egg and which way it faces (per second).
Tuning.LATERAL_SEND_RATE = 10
-- The server takes a report as sent when the rider's device says, but never longer ago than this (seconds).
Tuning.DRIVE_REPORT_SLACK = 1

-- Leaping. Players never walk on the runway: stepping onto it from the hub, or jumping off an egg, starts a long,
-- floaty leap, and they must land on an egg before touching the runway or before LEAP_TIME runs out.
-- A leap lasts over 5 seconds (decided 4 Dec 2026: "the jumps must last at least 5 seconds"): a leap from the runway
-- stays in the air 2 x LEAP_UP_SPEED / (196.2 x LEAP_GRAVITY) = 5.2 seconds, about 32 studs high at the top, and one
-- from the top of an egg longer. LEAP_TIME allows for a leap off the biggest eggs (tests/specs/leap.spec.luau).
Tuning.LEAP_TIME = 7.5
-- Upward speed at the start of a leap, and the fraction of normal gravity during it. (45 and 0.2 until 4 Dec 2026: a
-- leap of 2.3 seconds.)
Tuning.LEAP_UP_SPEED = 25
Tuning.LEAP_GRAVITY = 0.049
-- How fast a leap carries a player down the runway (decided 5 Dec 2026, replacing "the speed of their pets" from 4 Dec:
-- "make it so you jump slightly faster than the fastest egg in a zone, if your pet is at least as fast as that egg. If
-- not, then whatever egg your pet is as fast as or faster, your jump would always be slightly faster to catch up"):
-- LEAP_CATCH_UP studs a second faster than the fastest egg of the zone they leap in that their pet (Shared/PetWorth
-- .mountSpeed; the one picked with Ride, or else their fastest) is at least as fast as. With no pet, or one slower than
-- every egg there, the zone's slowest egg. Never slower than they were already going off an egg (Shared/Leap.speed).
-- The amount is proposed: a Forest leap goes 54 to 85 studs a second, a Prehistoric one up to 98.
Tuning.LEAP_CATCH_UP = 10
-- Steering in the air (decided 5 Dec 2026: "make it easier to control"; the numbers are proposed). A leap carries the
-- player down the runway like the eggs, following its bends; steering left or right moves them across it at up to
-- LEAP_STRAFE_SPEED studs a second without slowing them down, and steering back (toward the hub) slows them by up to
-- LEAP_BRAKE of their speed, so the eggs behind catch up. Letting go carries them straight on. Their speed moves toward
-- what they steer for at LEAP_STEER_RESPONSE per second (about a third of a second to get there). Shared/Leap.steer.
Tuning.LEAP_STRAFE_SPEED = 50
Tuning.LEAP_BRAKE = 0.6
Tuning.LEAP_STEER_RESPONSE = 6
-- A character whose root part is lower than this above the runway is standing on it.
Tuning.STANDING_HEIGHT = 3.4
-- Extra seconds the server allows before it kills a player who is still on the runway without an egg (the
-- player's own device normally does it first, the moment they touch the runway).
Tuning.LEAP_SERVER_GRACE = 1.5

-- Revives (bought in the shop, and in its packs). A player who misses their leap and has a revive is held where
-- they fell, and gets REVIVE_OFFER_TIME seconds to use one; if they do, they are put back in the air just above the
-- nearest egg they could land on (REVIVE_DROP_HEIGHT studs over where they would stand on it), with a fresh leap.
-- If nobody can be landed on within REVIVE_SEARCH_RANGE studs, they leap again from where they fell, from
-- REVIVE_LIFT studs up. If they let the time run out, or say no, they go back to the hub as usual. The server
-- allows LEAP_SERVER_GRACE more before it sends them back itself.
Tuning.REVIVE_OFFER_TIME = 6
Tuning.REVIVE_DROP_HEIGHT = 6
Tuning.REVIVE_SEARCH_RANGE = 160
Tuning.REVIVE_LIFT = 20

-- Falling off the edge (decided 25 Nov 2026: "remove the fence on the sides of all zones, player should be able to
-- fall off and die, riding their pets, an egg, or just jumping off"). The gaps in the banks have no railing: a rider
-- who steers their egg into the edge there goes over it with the egg, and anyone who leaps, runs their pet or is
-- thrown off past the edge falls into the chasm below. Once they have dropped FALL_OFF_DROP studs below the runway
-- beside it, they have fallen off: just like a missed leap, they may use a revive (put back over the runway) or go
-- back to the hub. The server offers a revive to a player up to FALL_OFF_REACH studs past the edge. (Amounts
-- proposed.)
Tuning.FALL_OFF_DROP = 24
Tuning.FALL_OFF_REACH = 80
-- How fast a rider whose egg goes over the edge is thrown out from it, and up, in studs a second: enough to clear the
-- edge from the biggest egg.
Tuning.FALL_OFF_OUT_SPEED = 36
Tuning.FALL_OFF_UP_SPEED = 20

-- Riding a pet (round the hub and down the runway) costs stamina every second, so the more Max Stamina a player has,
-- the longer they can ride. When it runs out, the pet bucks them off. A Common pet of a typical weight costs
-- PET_RIDE_DRAIN a second; rarer and heavier pets cost more (decided 23 Nov 2026; the numbers are proposed):
-- PET_RIDE_RARITY_COST times as much for the pet's rarity, and Config/Weights.PET_RIDE_COST times that for its weight.
-- A player with less than PET_RIDE_MIN_SECONDS of riding left is too tired to get on (PetWorth.rideDrain).
Tuning.PET_RIDE_DRAIN = 5
Tuning.PET_RIDE_RARITY_COST = {
	Common = 1,
	Uncommon = 1.5,
	Rare = 2,
	Epic = 3,
	Legendary = 4,
	Mythic = 6,
	Secret = 8,
	Eternal = 10,
	Divine = 13,
} :: { [string]: number }
Tuning.PET_RIDE_MIN_SECONDS = 2
-- A pet its rider leaves on the runway (leaping off it, bucked off, or onto an egg) keeps running on down the runway,
-- following its bends, for PET_LEFT_RUN seconds, then slows to a stop and fades away over PET_LEFT_FADE seconds. One
-- left at the hub (jumped off, bucked off, or onto the training stick) walks back to its owner's pen at
-- PET_HOME_SPEED studs a second, in through the gate, and fades away there over PET_LEFT_FADE seconds (decided 23 Nov
-- 2026; the times and speed are proposed). Shared/LeftPet works out where it is.
Tuning.PET_LEFT_RUN = 2
Tuning.PET_LEFT_FADE = 1.5
Tuning.PET_HOME_SPEED = 24
-- How long a player bucked off their pet staggers.
Tuning.BUCKED_STAGGER_TIME = 0.8

-- Obstacles and the sides of the runway (see Config/Obstacles). Nothing on the runway kills: running into
-- something costs the rider `stamina` (a fraction of the egg's stamina requirement; nothing on an egg already
-- claimed) and slows the egg for `slow` seconds. "Wall" is steering into the side of the runway.
-- Every obstacle slows its rider (decided 26 Nov 2026: "they temporarily should slow anyone"), so a Bump does too.
Tuning.HIT_EFFECTS = {
	Bump = { stamina = 0.1, slow = 0.6 },
	Crash = { stamina = 0.2, slow = 1.2 },
	Slow = { stamina = 0.12, slow = 2 },
	Wall = { stamina = 0.1, slow = 0.6 },
} :: { [string]: { stamina: number, slow: number } }
-- How fast a slowed egg rolls, and a slowed pet runs, as a fraction of its usual speed.
Tuning.SLOW_FACTOR = 0.4
-- A pet rider who runs into an obstacle pays its HIT_EFFECTS share of PET_HIT_BASIS seconds of their pet's riding, as
-- if the pet were an egg that took that long to claim (proposed): a Bump costs 1.2 seconds of riding (6 stamina on a
-- Common pet), a Crash 2.4 (12) and a Slow 1.44 (7.2). They are slowed for the same time as an egg would be.
Tuning.PET_HIT_BASIS = 12
-- The rider's device spots hits; the server accepts its report if the egg was near the obstacle within this many
-- seconds of when the report arrived.
Tuning.HIT_REPORT_SLACK = 0.75
-- The server also checks on its own, but it only knows where the rider steered a moment ago, so it counts a hit
-- only when the egg is this many studs into the obstacle (a near miss on the rider's screen is not a hit).
Tuning.HIT_BACKUP_INSET = 4
-- How much the rider's device forgives a graze, in studs.
Tuning.HIT_GRAZE = 0.6

-- Hatching (times are per rarity, in Config/Rarities)
-- How many times as fast eggs hatch while the runway is closed.
Tuning.HATCH_BOOST = 30
-- The most pets a player can own, pen and inventory together (decided; it can't be upgraded). At the limit eggs still
-- grow, but a ready egg can't be opened until a pet is sold.
Tuning.MAX_PETS = 100

-- Offline earnings (Logic/Offline). Coming back, a player gets the dollars their pen would have earned in their first
-- OFFLINE_CAP seconds away (decided: one hour, and nothing for any time beyond it), shown in a "Welcome Back!" popup,
-- every time they log in (decided: no minimum time away, OFFLINE_MIN_AWAY = 0), whenever their pets earned anything.
-- "Claim x3", a Robux product (Config/Shop), pays OFFLINE_CLAIM_MULTIPLIER times as much.
Tuning.OFFLINE_CAP = 3600
Tuning.OFFLINE_MIN_AWAY = 0
Tuning.OFFLINE_CLAIM_MULTIPLIER = 3

-- Friend Boost (decided 2 Dec 2026, from the owner's reference: "Friend Boost: 0%" in the HUD, with a button to
-- invite friends; Logic/Friends). It raises pen income (decided 2 Dec 2026, over luck or Max Stamina): each of a
-- player's Roblox friends in the same server adds FRIEND_BOOST_PER_FRIEND to what their pen earns, counting up to
-- FRIEND_BOOST_MAX_FRIENDS friends (proposed: +10% each, up to +50%). It counts only while they play together, so
-- offline earnings leave it out.
Tuning.FRIEND_BOOST_PER_FRIEND = 0.1
Tuning.FRIEND_BOOST_MAX_FRIENDS = 5

-- Characters
Tuning.RESPAWN_TIME = 2
-- A character this many studs below the runway surface has fallen out of the world and starts again at the hub.
Tuning.FALL_KILL_DEPTH = 45

return Tuning
