# Handoff: 7 Dec 2026 (evening)

For the next Claude session on Roll an Egg. It replaces the 1 Dec handoff, which a dozen sessions kept adding to
until 7 Dec (its 2 Dec copy is in git history at `a744284`). Read `CLAUDE.md` first (how the owner works,
the Studio workflow, the ground rules), then this. `docs/REQUEST.md` (the design: decided, proposed, built) and
`README.md` (what works and how) stay the source of truth for the game; this file says where the work stands and
what to do next.

**Usage:** the owner's weekly Claude usage was at **92%** at about 18:00 on 7 Dec (it resets 9 Dec 2026, 08:00 UTC).
The owner's rule: stop all work once it reaches 97% (check `get_usage` during long tasks). Work in small, finished
pieces and keep this file current.

## The short version

- Work happens on the owner's Windows PC, in `C:\Users\jimen\Roll-an-egg`, on branch
  **`claude/faster-eggs-flicker-stamina-prices`**. Work there directly: **not in a worktree, not in the cloud** (Rojo
  serves this folder, so only edits here reach Studio; a worktree or cloud session starts from what is on GitHub).
  Keep using this branch; open a new pull request into the default branch when the next batch of work is ready.
- **Merged (7 Dec, at the owner's request):** pull request
  [beandon123/Roll-an-egg#5](https://github.com/beandon123/Roll-an-egg/pull/5) brought all this branch's work (22 Nov
  to 7 Dec) into the default branch by a fast-forward, so both branches point at the same commit, here and on GitHub,
  and cloud sessions start from the newest code.
- **One commit (7 Dec, at the owner's request) holds everything from the evening of 2 Dec to 7 Dec** (`3de6e6a`): 103
  changed files (about 8,400 lines added and 2,100 removed) and 38 new files, from about a dozen sessions, listed under
  [The 2 to 7 Dec work](#the-2-to-7-dec-work-newest-commit-newest-first). It passed a full test run on 7 Dec (797
  passed). Nothing is left uncommitted, unpushed or unmerged.
- **First job:** walk the owner through the Studio checks, newest first, and ask the open questions (the Titan Egg's
  end date first). See [Next steps](#next-steps).
- **No session was working** at 18:00 on 7 Dec; every session in this folder was idle. The owner runs **several
  sessions in this folder at once**, sometimes on the same request. Before editing, check running sessions
  (`list_sessions`) and file times (`ls -lt`) so you don't overwrite someone else's edit. Sessions also share the
  test folder (`tests/.tmp/`): two full test runs at the same time clash, so ask any running session before starting
  one.
- Nothing from 2 to 7 Dec has been tried by the owner in a play test. Claude saw some of it in Studio
  (marked in each entry).

## Git and branches

- **Default branch:** `claude/epic-hamilton-ggi63x` (there is no `main`). Since 7 Dec it holds everything below:
  pull request #5 was merged by a fast-forward from `c08d2da`, so it points at the same commit as the checked-out
  branch, locally and on GitHub.
- **Checked out:** `claude/faster-eggs-flicker-stamina-prices`, the same as its copy on `origin` and as the default
  branch. Its commits since `c08d2da`, all now in the default branch:
    - `3b36288` (22 Nov) eggs flicker before they vanish, more and faster eggs, pets faster than eggs, stamina doubling
      prices
    - `5d7fb75` (23 Nov) every pet in the chunky glowing style, grander pen levels, Trails cards and hub restyled,
      Secret and Eternal eggs rolled on their own, pets ride onto the runway
    - `96d46e2`, `58e0bfe`, `8498792` (23 Nov) old pet looks, the five shelved old-style pets and their eggs deleted
    - `3a7e877` (24 Nov) every zone restyled (Ocean under the sea), wider and longer runway, towering walls, bigger
      obstacles, jump to get off a pet
    - `e04ae5b`, `1c44d34` (24 Nov) handoff notes
    - `055ee6d` (25 Nov) railings off (fall into a chasm), wider wall gaps, Ocean stones and wrecks, Prehistoric giant
      trees, zone lengths 800 / 2,000 / 2,200 / 2,400 / 2,600 / 2,800 / 3,000
    - `99fe0f2` (28 Nov) obstacles slow and drain then vanish, runway fog, weights for every egg and pet, pets trample
      obstacles their size, the Golem Egg's golems and new zone pets, Molten redrawn, themed egg clouds, saddles and
      pet runs, the pet moves page, the thumbnails
    - `cd66efe` (29 Nov) two out-of-date tests fixed, all 586 passed
    - `7012552` (2 Dec) all the 29 Nov to 1 Dec work in one commit (see
      [Committed, still to check](#committed-still-to-check-in-studio))
    - `f3c79e6` (2 Dec) Giants Egg odds, Sell tabs, zone saddles each of its own design (picked in the Index,
      boosting Max Stamina by rarity), the Crowned Toad Egg recoloured, an admin button for a whole zone's pets, the
      Rojo launcher restarting itself after a crash
    - `a744284` (2 Dec) handoff note: the branch backed up on GitHub
    - `3de6e6a` (7 Dec): all the 2 to 7 Dec work below, in one commit
    - `05de525` (7 Dec) handoff note: that work pushed to GitHub
    - the newest commit (7 Dec): handoff note: pull request #5 merged
- **One stash:** `stash@{0}`, "Fortress Golem made grander (2 Dec 2026), reverted at the owner's request". Bring it
  back only if the owner asks: `git checkout stash@{0} -- src/shared/PetModels/Golems.luau`.
- The local branch `claude/mutation-picker-silver-removal` is already in the default branch and can be deleted.
  `core.autocrlf` is true, so "LF will be replaced by CRLF" warnings are harmless.
- Git-ignored: `tests/.tmp/` (the smoke tests' built place) and `tools/out/` (preview pages, pictures, test logs,
  measuring scripts, the old paintings in `tools/out/index-paintings-old/`).

## Checks

- Last full test run: **797 passed, 0 failed** (7 Dec, about 14:40 on the owner's clock, by the "Daily rewards"
  session, with all the 2 to 7 Dec work in the folder). After it only the day 4 daily reward changed
  (`Config/Rewards`, `tests/specs/rewards.spec.luau`); the rewards and config specs passed.
- StyLua clean; Selene 0 errors and the 2 old warnings about shadowed names in `tests/specs/client.smoke.spec.luau`
  (checked 7 Dec, 18:00).
- The "Instance has been destroyed" lines near the end of a test run come from Fusion closing each test's worlds, not
  from a failure.

## The 2 to 7 Dec work (newest commit; newest first)

Each piece, with what to look for in a Studio play test. `README.md` and `docs/REQUEST.md` have the details.

- **Daily rewards, playtime gifts and the Lucky Wheel (5 to 7 Dec; session "Daily rewards, playtime rewards and spin
  wheel", started from "Egg capture gameplay mechanics"; not tried in Studio):** README "Daily rewards, gifts and the
  Lucky Wheel"; REQUEST Retention and Monetization. New files: `Config/Rewards`, `Logic/Rewards`,
  `Services/RewardService`, `PetModels/Prizes` (the Obsidian Drake, and the shelved Jackpot Jackalope),
  `Controllers/RewardController`, `Ui/RewardsState`, `Ui/RewardPanels`, `Ui/RewardPictures`,
  `tests/specs/rewards.spec.luau`; small edits to HatchMath, Hatchery, Training, TrainingService, InventoryService,
  PlotService, HatchController, ShopService, Config/Shop, ShopController, Net, DataService's template, Hud, HudIcons,
  IconButton, AdminTools, AdminService, AdminPanel, Stalls, StationPanels, PetModels init and both init scripts.
    - Three tiles in the top right corner (Daily, Gifts, Wheel), with ADMIN under them. Luck prizes boost the whole
      server (decided 5 Dec).
    - The panels were redrawn the same evening ("much better and way cooler"): gold pulsing cards for what waits, green
      ticked ones, turning rays; the wheel big and bright with blinking bulbs, a clicking pointer, a SPIN hub; the
      **YOU GOT!** pop-up over a dimmed screen. `RewardsState.time` moves only while a reward panel or the pop-up is
      open. `tools/ui-preview` scenes `daily`, `gifts`, `wheel`, `won`.
    - The wheel has **ten prizes** (owner, 7 Dec): the rarest (0.5%) is the **Obsidian Drake's egg**, then 30 minutes
      of cash (2.5%) and x4 luck (1.5%) in gold; each slice's words read along it; the prize list runs most likely
      first; the egg wears a DRAKE EGG tag.
    - The Drake: an Eternal dark glass drake with violet cracks, horns and spines (the owner chose the fourth design,
      "prowler", 5 Dec). Its egg (`EggModels/Designs` `ObsidianDrake`) goes into the player's eggs and hatches as
      usual, always counts as Prehistoric (decided), has a random weight, and during Magma Rain 5% of them are magma
      eggs that hatch Molten. The Sell stall doesn't buy it (proposed).
    - **Daily rewards** set by the owner on 7 Dec: day 1 x2 training 5 min; 2 ten minutes of income; 3 x2 luck 5 min;
      4 +1 revive and +1 wheel spin; 5 x2 training and money 10 min; 6 x2 hatching 15 min; 7 fifteen minutes of
      income, x4 luck 5 min and 2 spins (its card lists the three prizes one a row).
    - Check: each panel and its animation; claim day 1, then admin **Me > Rewards > New day** for the next (and the
      day 4 card); Gifts: **+5 min play**, claim; spin and watch the bulbs chase, the pointer click, the wheel land
      under the pointer on the prize the pop-up names, the egg staying upright as it turns; the boost timers at the top
      left (**All boosts x2**) and that they really work (income doubling in the wallet, training reps doubling, pen
      eggs growing faster); buying spins and gifts (free in Studio); admin **Me > Rewards > Drake egg** and **Magma
      drake egg**, put each down, **Hatch eggs now**, look at the Drake (normal and Molten) and ride it; spin during
      Magma Rain (**Events > Start Magma Rain**).
- **Hatching in the pen, no cutscene (6 Dec; session "Egg hatching animation and inventory"; not seen running):** the
  owner asked for no cutscene: "the egg shakes, cracks a couple times ... and hatches there". New
  `Controllers/HatchAnimationController` (started in place of `HatchShowController`, which is shelved, not deleted):
  when PlotService marks an egg hatched (with `HatchedPet` "Kind:Variant:Kg" and `HatchedRarity`), every device near it
  copies the egg and plays the rocking, two cracks, burst and the pet springing out and landing under its name, then
  hands the pet to `PenController.adopt`, which walks it off. PenController keeps pets in place when the pen's list
  changes and holds a hatching pet back (`hold`). The "hatched!" toast waits for the landing (`revealIn`).
  HatchController lost its old quick burst (the new controller does it when the setting is off or the egg is far
  away). Check: open a ready egg at the egg and one from the Eggs tab; the rocking, cracks, light, burst and landing; a
  Legendary for the confetti and pillar; a Molten pet; the pet walking off (no second copy, other pets not jumping); a
  full pen (the pet shrinks away); the setting **Hatch Animation** off; another player's egg hatching nearby; a big
  (heavy) egg and pet. Claude's Studio play test showed nothing: Studio drew no frames while in the background.
- **Skip at the egg, egg stacks, held eggs and the Inventory (5 to 6 Dec; same session; seen in Studio by Claude):**
  the owner asked to "skip egg timers on the egg itself while its growing", for eggs to be "separately stacked unless
  somehow exactly the same", for "an egg/pet/items inventories", and to fix eggs held "upside down" and size them by
  weight. New files: `Shared/EggStacks`, `Shared/EggSizes`, `Ui/InventoryPanel`, `tests/specs/eggStacks.spec.luau`,
  and the shelved cutscene `Controllers/HatchShowController`. Rewritten: `Services/EggToolService` (one tool a stack,
  named with the weight, held upright at its size: `gripFor`) and `Controllers/HatchController` (the SKIP button and
  Skip Growth prompt on growing eggs). Small edits: EggToolController, PlotModels, Panels (the Bag tile), HudIcons,
  UiState, PetPictures, PetAnimationController, Config/Settings, the client init script and both smoke specs.
  Check (admin **Me > Hatch eggs now** is quickest; give eggs of several weights from the Eggs tab first):
    - **Held eggs**: a light and a heavy egg from the hotbar each stand upright (top up), the heavy one much bigger and
      held out from the body (R15 and R6 if possible).
    - **Stacks**: eggs of different weights or a Molten one each get their own hotbar slot, named like "Acorn Egg
      (1.2K kg) x2"; the rest are in the Backpack (the ` key) and the Inventory.
    - **Skip at the egg**: under a growing egg's countdown a green **SKIP R$..** button, and walking up shows a **Skip
      Growth** prompt (E). Either opens the Robux purchase (free in Studio) and the egg turns ready. Neither shows on
      other players' eggs or during the tutorial.
    - **Inventory**: the green backpack tile at the top of the right edge. Eggs tab: HOLD. Pets tab: PUT IN PEN / TAKE
      OUT and RIDE. Items tab: a saddle (EQUIP / TAKE OFF), a trail (EQUIP), revives and spins. The 3D pictures should
      fill their cards.
    - Claude saw held eggs, stacks, the Inventory's tabs and the SKIP buttons working in Studio on 6 Dec.
- **Upgrade shows and no name sign on the pen (5 Dec; session "Upgrade animation and name sign removal"; seen in
  Studio by Claude):** the owner asked for "an animation for every time you upgrade your rolling stick and pen space,
  make it look excellent" and to "remove the players name sign on the pen" (README "Upgrade shows"). New files:
  `Shared/UpgradeShow`, `Controllers/UpgradeController`, `tests/specs/upgradeShow.spec.luau`; edits to
  TrainingController, PlotService (`PenUpgradedAt`), TrainingService (`UpgradedAt`), PlotModels and PenModels (the
  "Sign" board and `PlotModels.signText` gone; the Royal Garden's gold board frame gone, the Golden Palace's crowned
  arch kept), `UiState.hideToast`, the client init script, `tools/map-preview` and both smoke specs. Check: admin
  **Dollars > +$1B**, press the green button at the pen a few times from in front of the gate (sparks round the
  fence, the fence rising, fireworks, the banner, the card); upgrade the stick from its sign (or admin **Training
  stick > Level +**) standing by it, and again while rolling on it; a second player (Test > 2 players) watching the
  other's upgrade (world show, no card); the gate has no name board. No sound yet.
- **Leap speed, steering and snapping (5 Dec; session "Jump speed pet mechanics"; not tried in Studio):** a leap at
  the pet's speed (up to 298) was far too fast. Now a leap goes 10 studs a second faster than the fastest egg of its
  zone that the player's pet keeps up with (`Shared/Leap.speed`, from `RideController.leapSpeedFor`;
  `Tuning.LEAP_CATCH_UP`), and a leap off a pet goes at that speed too. Steering moves the player across the runway
  without slowing them; steering back slows them (`Leap.steer`; `LEAP_STRAFE_SPEED`, `LEAP_BRAKE`,
  `LEAP_STEER_RESPONSE`). Any egg within the magnet's reach pulls the player on (`JumpAim.pick`'s `reach`), except the
  egg they jumped off, for that whole leap (`leapIgnoreEggId`); longer reaches and a faster pull. All numbers
  proposed. Check: leap off the START ZONE and from egg to egg in a couple of zones, with no pet and with a fast one;
  steer left/right and back in the air; passing close by an egg pulls you on; hopping off an egg doesn't drop you
  straight back on it; the tutorial's first leap onto the starter egg. The tutorial still says "You can float for 3
  seconds" (leaps last 5 s since 4 Dec): not changed yet.
- **Turning eggs, pets that run on, 5-second leaps, the raised hub and ramp, the stamina ring, 1-2 eggs at the start
  (4 Dec, evening; session "Egg riding and runway changes"; not tried in Studio):** README "The runway" ("Riding down
  the runway", "The stamina ring"), "The hub's look".
    - A ridden egg carries a **drive** (`EggMotion.driveAt`). Its rider's device turns it (`RideController.steer`) and
      sends `RideLateral(lateral, z, heading, time)`; the server checks it (`RunwaySim.setDrive`) and passes it on as
      `EggLateral`. The old one-number `RideLateral(x)` still works (`setLateral`). `EggLeft` and `EdgeHit` carry z
      (and heading); the egg rolls on from where its rider left it (`EggMotion.startZFrom`).
    - Pets auto-run on the runway and leaps are steered in the air (`RideController.driveCharacter`, a RenderStep after
      Roblox's controls; the smoke tests' fake records `Move` in `session.humanoidMoves`).
    - The hub is at `Runway.HUB_Y` (6 above `BASE_Y`), flat to its front edge (z = 0) with the START ZONE along it and
      a pale kerb; the runway starts with a 20-stud studded ramp down from that edge (`MapService.buildRamp`, a stone
      wedge `RampFill` under it), where the Forest's eggs roll down and stepping onto it launches a leap. The ramp's
      size was confirmed by the owner ("Size is right"). `Cliffs.build`'s "OuterGround" leaves a gap for the ramp (a
      smoke test checks nothing lies over it).
    - `Tuning.START_POOL` keeps 1-2 eggs on the Forest's first 120 studs (`RunwaySim.eggsAtStart`).
    - The ring: `Controllers/StaminaRingController`, `Shared/StaminaRing`. Tests: `tests/specs/leap.spec.luau` and
      cases in shared, runwaySim and both smoke specs.
    - Check: the START ZONE and ramp (match the reference? the hub's front cliff seen from the runway?); walk off the
      edge on foot and with a pet chosen and steer in the air; ride an egg, turn it right round toward the hub and into
      a bank; ride a pet letting go of the keys (it keeps running); the green ring beside you on the runway (gone at
      the hub), turning red when low; always one or two eggs at the Forest's start; eggs rolling down the ramp.
- **Grow times by rarity, zone and weight (4 Dec, afternoon; session "Egg hatch time balancing"):** the owner's
  ranges (Common 10-20 s up to Eternal 2-6 h, Divine 8 h) in `Config/Rarities.hatchTime`, spread from each rarity's
  first zone to its last (`HatchMath.baseTime`), times `Config/Weights.HATCH_TIME` (0.5x at 100 kg, 1 at 50,000 kg,
  about 4.3x for the heaviest runway eggs, 7x for the heaviest Titanic egg; decided 4 Dec). README "Hatching" has every
  zone's time. `HatchMath.progress`/`timeLeft` take the nest itself; pen eggs carry a `Zone` attribute; eggs already
  growing switch to the new times at once. Check: a Forest Common egg (about 10 s) and a heavy one, and that the board
  over the egg and the Growing Eggs panel agree.
- **Walking speed, x2 Speed pass, Plot button, shop lag (4 Dec; session "Player speed, plot teleport, shop lag"):**
  README "Walking" and "The Titan Egg". New `Logic/WalkSpeed`, `Services/WalkSpeedService`,
  `tests/specs/walkSpeed.spec.luau`. Check: walking at 32 everywhere; Shop > Passes > **x2 SPEED** (free in Studio)
  and walking at 64; riding a pet and jumping off (back to 64); respawning (still 64); the admin walk speed still
  overrides it. The orange **Plot** button at the top in the middle (kept there by the owner): from the runway, the
  training stick and while riding; does it sit well with the rare-egg alert lines and the zone pop-up? The shop open
  on the Titan Egg card for a minute should stay smooth (was 117 ms a frame and worsening; measured 13 ms after).
- **The tutorial for new players (3 to 4 Dec; session "New player tutorial plan"; not tried in Studio):** a new player
  starts on the START ZONE, sees no other eggs or players until they catch their own starter egg, then plants, grows
  and hatches it; the lines are in a small bubble at the top right under Skip (the guide Pip was deleted at the
  owner's request). README "The tutorial" has the steps and files (`Config/Tutorial`, `Logic/Tutorial`,
  `TutorialService`, `TutorialController`, `Ui/TutorialUi`, `src/client/HideOthers.luau`, remotes `TutorialStep`,
  `SkipTutorial`, `EggRestarted`; saved as `Tutorial`: "Started", "Caught", "Done"). The smoke tests switch it off
  unless a test asks for it. Check with admin **Me > Restart tutorial** (the owner's account already plays):
    - The bubble (small enough? readable on a phone?), tapping through its lines, Skip (two taps).
    - Starting on the START ZONE, and again after a reset; the starter egg's rocking, ring and YOURS! sign.
    - With 2 players (Test > Clients and Servers): before the catch no other egg or player shows, nothing invisible
      bumps you, no name tags, chat bubbles or player list; all back on the catch.
    - Missing the egg (back on the START ZONE in a puff), riding it into obstacles and against the side at a gap,
      CAUGHT IT! confetti, the puff home after jumping off.
    - The hotbar arrow, the glowing spot in the pen, the 10 s growth, OPEN ME!, NEW PET!, the tabs and wallet popping
      back in.
- **Titans (2 to 3 Dec; session "Titan naming and clockwork designs"; not tried in Studio):** renamed at the owner's
  request: the Robux egg is the **Titan Egg** (`GolemEgg.NAME`), its pets **titans** (`GolemEgg.PET_WORD` /
  `PETS_WORD`), the server event the **Titanic Egg**. Only names players see changed; ids, remotes, saved data and
  the event's code name `Titan` stay, so saves and the 4 products still work. The Clock Tower and Orrery Titans were
  added and deleted the same day; a save holding one gets a Clockwork Titan (`Hatchery` `RENAMED_PETS`). The shop card
  shows the Fortress Titan as it is and, beside it, a **Molten tile** (`GolemEggCard` `mutationTile`) showing each
  titan in turn, Molten, for 2.5 s, with "1%"; tapping it shows that titan Molten on the pedestal. Check: the card
  (tile names readable?), tapping the Molten tile, opening some Titan Eggs, the Titanic Egg event's banner and buttons.
- **Leaderboards, riderless eggs, Magma Rain (2 Dec, evening; session "Leaderboards, egg physics, meteor event"; seen
  in Studio by Claude):**
    - Leaderboards moved to `HubLayout.LEADERBOARD_Z = -25` (the first zone's bank cliff cut through them) and drawn as
      arcade halls of fame (`Map/LeaderboardModels`, new): marquee bulbs, crown on first place, a YOU strip with the
      player's face and rank. Check: no wall through them, bulbs chasing, names and faces readable.
    - Eggs nobody rides roll straight through obstacles (`Config/Obstacles.RIDERLESS_PASS_THROUGH`); getting onto an
      egg halfway through an obstacle costs nothing (`Obstacles.touching`). Check: jump on one mid-rock and nothing
      hits you; steer into the next one and it does.
    - Magma Rain made cooler: a volcanic sky (a shell of glowing parts round each camera), a bigger meteor with fire
      and smoke, a spinning-ring marker, a landing with flash, shockwave, rocks and a cooling crater
      (`MagmaRainController`, `DayNightController.MAGMA`). Meteors land on a random egg's path: three in four in front
      of a player, one in four anywhere (`RunwaySim._meteorTarget`); a hit riderless egg turns magma 40% of the time.
      Check: start Magma Rain from the admin panel, look up, watch landings, the sky going back to blue at the end.
- **HUD additions from the owner's reference screenshots (2 Dec, evening; session "HUD friend boost / stamina
  quick-buy / event timer / zone pop-up"; not tried in Studio):**
    - **Friend Boost** at the bottom of the wallet ("Friend Boost: 20%") with a green "+" opening Roblox's invite
      window (Studio refuses invites and says so). Each friend in the server adds +10% pen income, up to +50% (proposed;
      `Services/FriendService`, `Logic/Friends`, `Tuning.FRIEND_BOOST_*`; raising pen income was decided). The boost
      itself needs a live server with a friend.
    - **Stamina quick-buy** on top of the wallet: names the next step ("x2 Stamina"...), one tap buys it. The wallet's
      rows are slimmer and the eggs count is gone.
    - **Event timer** restyled (bottom right, above the day and night clock).
    - **Zone pop-up** across the top on entering a zone ("Volcano", "Recommended: 140K Stamina"; `Ui/ZoneBanner`,
      `Controllers/ZoneController`); the gate arches are shelved (`Zones.GATES`). Check: walk onto the runway, ride
      into the next zone.

## Committed, still to check in Studio

In commits `7012552` and `f3c79e6` (the 29 Nov to 2 Dec work); none of it confirmed by the owner in a play test yet.

- **2 Dec changes (`f3c79e6`):** Titan Egg odds Divine 1%, Eternal 5% (decided; since 3 Dec split between three
  titans), Coral 45%, Treant 27%, Mossy Ruins 14%, Lava 8% (proposed); the Sell stall's **Pets** and **Eggs** tabs;
  **zone saddles** (`Config/Saddles`, `Shared/SaddleDesigns`): completing a zone's Index page gives its saddle, each of
  its own design, with a rarity rising zone by zone that sets its Max Stamina boost (+5% to +40%, proposed); the
  player equips one in the Index. Check: admin Pets tab, pick a zone, **Give all this zone's pets**, claim the page,
  equip the saddle, call and ride a pet, look at the saddle and Max Stamina. The Crowned Toad Egg recoloured. The
  Fortress Golem's grander look was reverted (kept in the stash).
- **Events (1 Dec):** admin **Events > Start a Titanic Egg** (each press lands one more, in a random zone): the drop
  and thud, size and label, jumping on it from beside it, being trampled on an egg and on a pet, claiming it, the
  splash. **Start Magma Rain**: the light stays day, ash, meteors and markers, being knocked off, eggs turning magma, a
  magma egg's pet hatching Molten. Both at once: the countdown ("TITANIC EGG + MAGMA RAIN") lists both and each Stop
  button stops only its own. The **weight slider** on the Eggs and Pets tabs. The countdown on a phone-sized window.
  Then the numbers in `Config/Events`.
- **Index:** the five repainted zone cards and the Titan Egg name everywhere (shop card, opening show, Index page).
- **Performance:** ride from the Jungle to the Prehistoric zone through a nightfall (eggs only appear out of the fog);
  Settings > Graphics > Performance Mode; the Ocean's light; stations with fewer shadows.
- **Pets and Growing Eggs panels:** on a phone-sized window; the Open prompt at an egg in the pen.
- **From 24-28 Nov:** obstacles (is the 30 s return right?), runway fog thickness, trampling and weights with the
  admin Weight picker (is 1.2x the right leeway? should the giant trees be bigger now that the heaviest pets outsize
  the smallest?), the new pets and titans, Molten pets, egg clouds in every zone, riding (saddles, the six runs, the
  Kraken and a giant Leviathan), falling off the edge, jumping off a pet.

## Questions still open

Record each answer as (decided) in `docs/REQUEST.md`.

- **The Titan Egg's end date: 20 Dec 2026** (proposed). It leaves the shop then unless the owner changes it; ask soon.
- Titans at zone 7 income? Saddles won at a random rarity instead of one fixed rarity a zone?
- Should other players see a player's tutorial starter egg (built: they see it but can't land on it)? Should the chat
  window hide during the tutorial (built: it stays)? Change the tutorial's "float for 3 seconds" to 5?
- "Recommended" in the zone pop-up: the zone's easiest eggs' stamina (built) or the range? Friend Boost +10% a friend
  and +50% at most?
- The stamina ring: beside the player (built) or fixed on the screen? (The 4 Dec question about a 66 floor for leap
  speed was overtaken by the 5 Dec leap change.)
- Obstacles' 30 s return, the 1.2x trample leeway, bigger giant trees (see the 24-28 Nov check).

## Next steps

1. Check nobody else is editing (`list_sessions`, `ls -lt`).
2. (Done 7 Dec: the 2 to 7 Dec work committed, pushed, and merged into the default branch with pull request #5.)
3. Walk the owner through the Studio checks above, newest first, and ask the open questions (the Titan Egg's end date
   first).
4. Keep committing each finished piece with their OK, push it, and open a new pull request into the default branch
   when a batch is ready, so nothing sits uncommitted for days again. After a merge, update the "Branches" section of
   `CLAUDE.md` and this file.

## Owner to-dos (outside the code)

- Every Robux item in `src/shared/Config/Shop.luau` has `productId = 0` (about 65 developer products: the originals,
  the 4 Titan Egg products and the 44 Skip Growth steps) and the two game passes `gamePassId = 0` (x2 Dollars, and x2
  Speed since 4 Dec 2026: make it at 30 Robux). Studio grants them free; a live game refuses them until each is
  created on the Creator Dashboard and its id pasted in. Name the 4 Titan Egg products "Titan Egg" there (it was the
  Golem Egg, then the Giants Egg).
- The reward panels' five developer products (`Config/Rewards.Products`), also `productId = 0`: Lucky Wheel spins (1
  for 29 Robux, 5 for 119, 15 for 299) and playtime gifts sooner (next gift 19, all gifts 99).
- Upload the chosen icon and thumbnails (`thumbnails/icon-ride.png`, `thumb-ride.png`) in Studio's Game Settings >
  Basic Info once the game is published.

## Decided but not built

Egg duels (the Titanic egg will be duelled for once they exist), more obstacle kinds (rolling logs, swinging vines,
giant snowballs, ice patches, crashing waves, falling rocks, dino herds), other upgrades, teleport pads, the packs'
and Titan Egg's gift buttons, sound (beyond the Secret egg alert; the upgrade shows have none), a Divine look in the
Pets panel. Shiny Hour is on hold. The tutorial was built apart from the rider's air punch on the catch.

## Built with proposed numbers (confirm before treating as final)

Everything marked "(proposed)" in `docs/REQUEST.md`, mainly: runway mouth, wall heights, obstacle sizes and the slow,
hit cost and 30 s knock; trample margin 1.2; rarity size multipliers; pets 10% faster than eggs; the left pet's run
and walk home; Divine's numbers; the fused-weight rule; the Titan Egg end date and the Molten tile's 2.5 s; every number
in `Config/Events`, `Config/Performance` and `Config/Rewards` (but the owner's own daily rewards and wheel prizes);
`Tuning.JUMP_MAGNET_TALL_SPEED`; the leap's catch-up, strafe, brake and steering numbers and the magnet's reaches
(`LEAP_*`, `JUMP_*`, `MOUNT_REACH`); the Friend Boost; the saddles' boosts.

**Watch the map's size:** about 103,000 parts (30 Nov). If the game feels slow, especially on phones, cut the wall
layers and the bank props first.

## Tips for working on the owner's PC

- **Rojo:** `rojo serve` is normally running with Studio connected (a running play test must be restarted to pick up
  edits). The owner can start it with `Start Rojo.bat`, which restarts Rojo after a crash (Rojo 7.7.1 can crash on a
  file-removed event whose folder it cannot find); it only gives up when Rojo stops within 15 seconds of starting, for
  example when the port is already taken. If Studio has stale code, restart `rojo serve` in the background and ask
  the owner to press **Connect** in the Rojo plugin.
- **Roblox Studio MCP** works, with limits:
    - `screen_capture` is white when Studio is minimized. Check with PowerShell user32 `IsIconic` on
      RobloxStudioBeta's `MainWindowHandle`, restore with `ShowWindow(h, 4)`, capture, put back with
      `ShowWindow(h, 7)`. ViewportFrames built while Studio is minimized stay blank, and Studio draws no frames at all
      while in the background (RenderStepped stops), so client animations don't run then.
    - Play-test captures don't show client lighting (fog, tint, exposure). To judge it, build the zone in Edit
      (`require(ServerScriptService.Server.Map.Scenery).buildZone(folder, 5)`), set Lighting by hand, capture, then
      delete the folder and restore Lighting (FogColor 0.75 grey, FogStart 0, FogEnd 100000, ClockTime 14).
    - In a play test, move the player near the spot first (streaming radius 1024): set their `Flying` attribute,
      anchor the root, set its CFrame from the Server datamodel, wait about 5 s. In a fresh play test, fire
      `SkipTutorial` first.
    - A scripted camera far from the player must set `Camera.Focus` too, or Roblox doesn't draw the faraway scene.
    - Popups: fire their remote from the Server datamodel. Runway cycle: Workspace attribute `CycleOffset`. Station
      panels: `InputHoldBegin/End` on the ProximityPrompt with attribute `Station`. Events: the admin panel's Events
      section, or `StartEvent` with an optional `zone`.
    - Pets in Edit: clone `ReplicatedStorage.Shared` into ServerStorage, `require(clone.PetRig).build(kind)` on a
      temporary floor with a temporary BloomEffect, capture, delete it all. Don't stage a whole roster at once
      (captures time out; the MCP then drops for about a minute). Edit particles need the camera parked on them.
    - Uploading images: Studio MCP's `upload_image` from a localhost URL; check they load with
      `ContentProvider:PreloadAsync`.
- **Preview pages** without Studio, all with `lune run`: `tools/egg-gallery`, `tools/map-preview`,
  `tools/ui-preview <scene> <out.html>` (scenes include `pets`, `growing`, `titan`, `magma`, `daily`, `gifts`,
  `wheel`, `won`), `tools/rider-preview`, `tools/pet-preview <zone> <out>`, `tools/pet-moves` (:8767),
  `tools/thumbnails` (:8766), `tools/index-paintings` (:8768). Screenshot UI pages with headless Edge from PowerShell
  (`Start-Process -Wait`; from Git Bash it writes nothing): `msedge.exe --headless=new --disable-gpu
  --window-size=1280,720 --screenshot=<file.png> file:///<path>.html` (in
  `C:\Program Files (x86)\Microsoft\Edge\Application\`). For 3D pages, serve them over localhost and open in the
  built-in browser (it cannot open `file://`).
- **Tests:** about 13 minutes in full (run in the background); `lune run tests/run <words>` runs matching spec files
  only. Sessions share `tests/.tmp/`, so don't start a run while another session's is going. The Studio stand-in in
  `tests/studio.luau` can't read derived properties like `Part.Position`: use `CFrame.Position`. Tests needing the pet
  animator must fire `ChildAdded`/`DescendantAdded` by hand. The stand-in's clock starts in cycle 601 so test servers
  don't launch a Titanic egg.
- Run `stylua src tests`, never on `tools/`. There is no Python: use Lune or PowerShell. Write big files with the
  Write tool, not shell heredocs.
- The owner wants UI matched closely to their reference screenshots (layout, colours, fonts), vivid and saturated, in
  the game's own art; loosely inspired designs were rejected three times.
