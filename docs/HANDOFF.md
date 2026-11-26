# Handoff: 24 Nov 2026

For the next Claude session on Roll an Egg. It replaces the handoff of 21 Nov 2026 (still in git history at
`c08d2da`). Read `CLAUDE.md` first (how the owner works, the Studio workflow, the ground rules), then this.
`docs/REQUEST.md` (the design: what is decided, proposed and built) and `README.md` (what works and how) stay the
source of truth for the game; this file says where the work stands and what to do next.

## The short version

- Work happens on the owner's Windows PC, in `C:\Users\jimen\Roll-an-egg`, on branch
  **`claude/faster-eggs-flicker-stamina-prices`**.
- That branch has **6 commits (22-24 Nov) that are not merged** into the default branch and **not on GitHub**. The
  newest, `3a7e877`, is the zone visual upgrade and more (27 changed files and 6 new ones), committed on 24 Nov with
  the owner's OK after all tests passed. Nothing else is left uncommitted.
- **Next, with the owner's OK:** push the branch to GitHub as a backup, then merge it into the default branch (see
  [First things to do](#first-things-to-do)). Until it is pushed, only a session on the owner's PC can see this work.
  The owner said "not now" to pushing on 24 Nov.

## Where to work

Work directly in `C:\Users\jimen\Roll-an-egg` on `claude/faster-eggs-flicker-stamina-prices`, **not in a separate
worktree and not in the cloud**:

- Rojo serves this folder, so only edits made here reach Studio. A worktree (the app puts them in
  `.claude/worktrees` inside the project) is a separate copy that Studio never sees until it is merged back.
- A worktree or cloud session that starts from the default branch gets the old code and the old notes (the 21 Nov
  handoff and `CLAUDE.md`), so it would be misled. That stops being a risk once this branch is merged and pushed.

The earlier sessions in the app that did this work ("Pet pen visual design and upgrades" did the map and obstacles;
"Egg respawn flicker and speed tuning" did the speeds) ended saying "nothing is committed". That is out of date: it
was all committed as `3a7e877`.

## Git and branches

- **Default branch:** `claude/epic-hamilton-ggi63x` (there is no `main`). The local copy and GitHub (`origin`) agree,
  at `c08d2da` (the old handoff note).
- **Checked out:** `claude/faster-eggs-flicker-stamina-prices`, 6 commits ahead of the default branch (plus the
  commit holding this note), with no upstream (never pushed). The default branch has not moved since, so merging it
  in later is a fast-forward:
    - `3b36288` (22 Nov) Make eggs flicker before they disappear, send out 20% more eggs rolling 30% faster, run pets
      20% faster than eggs of their rarity, and reprice the stamina doublings from 3 Robux
    - `5d7fb75` (23 Nov) Draw every pet in a new chunky glowing style beside its old look, replace the Meerkat with a
      Horned Lizard, give each pen level a grander look of its own, restyle the Trails cards and the hub like the
      owner's references, roll Secret and Eternal eggs on their own, and let pets ride onto the runway at a stamina
      cost set by rarity
    - `96d46e2` (23 Nov) Make the new chunky glowing looks the only look of every pet and delete the old models, along
      with the admin panel's old-and-new comparison
    - `58e0bfe` (23 Nov) Delete the five shelved old-style pets (Chameleon, Morpho Queen, Silverback King, Titan Beetle
      and Eternal Phoenix) and the old sculpting tools only they used
    - `8498792` (23 Nov) Delete the five shelved eggs whose pets were deleted, and swap any a save still holds, with
      their pets, for what their zone gives at that rarity now
    - `3a7e877` (24 Nov) Restyle every zone in the chunky studded look of the owner's references with the Ocean under
      the sea, widen and lengthen the runway between towering walls with bigger obstacles, let a jump get you off a
      pet that then runs on or walks home, and speed up the eggs and each zone's pets (described below)
- **Every other branch is merged** into the default branch, including `claude/blissful-pascal-w94kha` (Jungle) and
  `claude/stoic-cerf-af3jxa` (Secret egg alerts). The local branch `claude/mutation-picker-silver-removal` points at
  `b85844d`, already in the default branch, and can be deleted.
- No stashes. `core.autocrlf` is true, so git prints "LF will be replaced by CRLF" warnings: harmless.
- `tests/.tmp/` (the smoke tests' built place) and `tools/out/` (preview pages) are git-ignored.

## Checks at `3a7e877` (24 Nov 2026)

- `lune run tests/run`: all 507 tests pass. The "Instance has been destroyed" lines printed near the end come from
  Fusion as each test's worlds are closed, not from a failure.
- `stylua --check src tests`: clean.
- `selene src tests`: 0 errors, 2 old warnings (shadowed names in `tests/specs/client.smoke.spec.luau`).

## The latest work: `3a7e877` (23-24 Nov 2026)

`README.md` and `docs/REQUEST.md` describe all of it (they were updated in the same commit). In short:

1. **Every zone restyled after the owner's reference screenshots** (decided 23 Nov): studded ground checkered in two
   colours, blocky checkered cliffs in sections of their own shapes, and a look of its own for each zone
   (README, "Each zone's look"):
    - **Snow:** white and pale blue ground with frozen ponds, frosted pines, great ice crystals. The owner found it
      "far too bright" (24 Nov): softer colours, and each device turns the light down and cools it through the zone.
    - **Jungle:** sand patched with grass, brown earth cliffs, blocky trees, purple rocks, leafy vines strung across
      the runway. The vines "looked like wires" and hung too low (24 Nov): now 3-4 studs thick and at least 46 high.
    - **Ocean: under the sea**, replacing the boardwalk (decided 23 Nov; the boardwalk is shelved in `Scenery`:
      `sea` on a palette brings it back). A wall of water across each end that riders pass straight through, the
      surface overhead, water down both sides, kelp, coral, bubbles, flags at the way in. While a device's camera is
      under the water the fog closes in sea blue with a blue tint (`Shared/ZoneMoods`). The water "looked like a
      blue wall" (24 Nov), so it now carries a drifting net of thin light lines and swaying bands that each device
      keeps moving (`WaterController`), and is clear enough to see the seabed through, like the owner's second
      reference.
    - **Volcano:** dark ground split by glowing cracks, lava pouring down the cliffs, trees of glowing orange leaves,
      lava cones, a smoky haze. Turned darker on 24 Nov ("a bit too bright").
    - **Prehistoric:** the tallest cliffs, fossils, giant footprints, giant trees, ferns and bones. Giant dinosaurs
      behind the cliffs were tried and **removed** (decided 24 Nov).
    - **Forest and Desert:** same style in green and sand, with no new reference (proposed).
    - Ground markings (ponds, patches, cracks, footprints) are decoration only (decided 23 Nov).
2. **Towering, varied walls** (decided 24 Nov: the first version was "lowered far too much"): 4-5 layers of studded
   blocks in sections of 48-112 studs, each its own shape; 34-86 studs beside the runway in the Forest, taller each
   zone (`wallScale` in `Scenery`'s palettes, well over 200 at the back in the Prehistoric zone). Near a gate no step
   tops 110 studs, so the gate's sign (raised to 120) passes over. An invisible wall runs along both edges. The night
   wall grew to 156 wide by 114 high (`HubLayout.NIGHT_WALL`). Ledge props are 1.6 times bigger or more.
3. **Wider and longer runway:** widths 140, 180, 200, 260, 320, 400, 500 studs ("wider everywhere", decided 23 Nov,
   `Runway.ZONE_WIDTHS`); the first three zones half as long again, 1,200, 1,740 and 2,280 (decided 24 Nov).
4. **Obstacles** (`Config/Obstacles.luau`, `Shared/Obstacles`, `Map/ObstacleModels`):
    - Restyled to the references (decided 23 Nov): ice crystals, heaps of purple rocks, kelp, stepped sea rock
      pillars, lava cones, giant rocks. **Shelved, not deleted** (models kept; add back to a zone's mix): snowmen, ice
      boulders, bamboo thickets, temple ruins, barrels, obsidian spikes and crags, and the Prehistoric zone's
      borrowed giant stumps and rock outcrops.
    - Each obstacle its own size, 0.8 to about 2 times its kind's (`sizeScale`), rows every 66-92 studs (were 54-74),
      and two colossal stretches of 260 studs in every zone with obstacles 1.3-1.9 times bigger (decided 24 Nov,
      amounts proposed).
5. **Getting off a pet** (decided 23 Nov): no Get Off button; **jump** gets you off (the RIDE button says JUMP TO GET
   OFF while riding). A pet left on the runway runs on for 2 s along the bends, then slows and fades over 1.5 s; one
   left at the hub walks back into its owner's pen at 24 studs a second and fades there. Each device works it out from
   when and where it was left (`Shared/LeftPet`, drawn by `MountController`; `PET_LEFT_RUN`, `PET_LEFT_FADE`,
   `PET_HOME_SPEED` in `Tuning.luau`).
6. **Speeds** (decided 24 Nov): eggs 25% faster (Common 44 up to Eternal 88 studs a second). That speed-up is for eggs
   only, so pets are measured against the egg speeds from before it (`PET_EGG_BASE_SPEED`); every pet still outruns
   eggs of its rarity by at least 10% (`PET_MIN_OVER_EGG`, proposed), and each zone's pets run 10% faster than the
   zone before's (`PET_ZONE_SPEEDUP`, up to 298 for a Prehistoric Eternal). The leap off the hub (66), steering
   (Agility 53) and the server's mount tolerance (39 studs) were scaled to match (proposed). Numbers in
   `Config/Economy.luau`, worked out by `PetWorth.mountSpeed`.

**New files:**

| File | What it does |
| --- | --- |
| `src/server/Map/Along.luau` | Helpers for building things that follow the winding runway, in short segments |
| `src/server/Map/Props.luau` | The trees, plants, rocks, crystals and bones on the banks and round the hub |
| `src/server/Map/ZoneDressing.luau` | Each zone's extras: ground patches, lava cracks, Jungle vines, the Ocean's water, footprints (all for show, nothing collides) |
| `src/shared/ZoneMoods.luau` | Per-zone light (underwater, Snow glare, Volcano haze), worked out from the camera's position |
| `src/shared/LeftPet.luau` | Where a pet its rider left goes: runs on and fades on the runway, walks home at the hub |
| `src/client/Controllers/WaterController.luau` | Keeps the Ocean's water moving on each device |

The biggest changed files are `src/server/Map/Scenery.luau` (largely rewritten), `src/server/Map/ObstacleModels.luau`,
`src/client/Controllers/MountController.luau`, `src/server/Services/MountService.luau` and the tests in
`tests/specs/server.smoke.spec.luau`, `client.smoke.spec.luau` and `shared.spec.luau`.

## First things to do

1. Ask the owner before pushing: `git push -u origin claude/faster-eggs-flicker-stamina-prices` backs the branch up
   on GitHub and lets a cloud session see it.
2. Then, if they want it in the default branch, open a pull request into `claude/epic-hamilton-ggi63x` or merge
   locally (a fast-forward). Update the "Branches" section of `CLAUDE.md` and this file once it is merged.
3. Ask the owner to play-test the list below in Studio.

Keep working on `claude/faster-eggs-flicker-stamina-prices` until it is merged, and commit each finished change
(with the owner's OK) so nothing sits uncommitted for long: a session that starts in its own worktree or in the cloud
begins from a commit (in the cloud, a pushed one) and does not see uncommitted work.

## Not confirmed by the owner yet

The owner looked at the 23 Nov round in Studio and asked for the 24 Nov fixes above. The agent that made the 24 Nov
map fixes checked them in a Studio play test itself; the owner was still play-testing them (they said "not yet" to
committing then) and has not said whether they are happy. Ask them about these, and after any related change:

- The Snow's and the Volcano's lower light. (The Ocean's underwater fog and tint: the owner said they look good, 25
  Nov.)
- The Ocean's water: the moving light lines, seeing through it from outside.
- The Jungle's vines (thickness and height).
- The taller walls in every zone, and that gate signs pass over them.
- The bigger, varied obstacles and the colossal stretches (zone 4 on: the owner said big ones "work well" there).
- **Owner's fixes, 25 Nov 2026** (this session; tests in `shared.spec`, `runwaySim.spec` and both smoke specs):
    - Some wall gaps 3-4 times larger: about a third are now 180-300 studs, at least one on each side of every zone
      (`Runway.WIDE_GAP_*`).
    - The water's "strange triangle shapes on its roof" and "clipping over itself": the wave crests are gone, the
      surface is flat tiles square to the world meeting edge to edge (the old pieces, turned to follow the bends,
      overlapped in triangles), the side water meets end to end, and `WaterController` shows each face's net only to
      a camera on its side of the water (`ZoneMoods.inWater`) and in front of it.
    - Obstacles in zones 1-3 small enough to dodge (`small` in `Config/Obstacles`): no colossal stretches, none past
      its kind's own size range or wider than a fifth of the runway, half the runway open in every row.
    - The Ocean's obstacles are stones (`SeaRock`, `SeaBoulders`, `ReefRock`), two shipwrecks (`Wreck`,
      `SunkenBow`) and an `Anchor`; coral, kelp and clams shelved, sea stones in place of the clams on the banks.
    - Ask the owner to check all four in Studio, especially the water from outside, from inside and looking up.
      The owner then said the looks are good (25 Nov) and asked for the next three.
    - The Snow's and the Volcano's obstacles slightly bigger: `scale = 1.25` on their zone mixes (proposed).
    - Giant trees in the Prehistoric zone (`GiantTree`, a big kind, so colossal ones too): 16-42 studs across and
      70-160 tall, up to about 80 across and over 250 tall in its colossal stretches. About 70 parts each.
    - **Falling off the edge** (decided 25 Nov: "remove the fence on the sides of all zones, player should be able to
      fall off and die, riding their pets, an egg, or just jumping off"): no railing or GapWall across the gaps; the
      ground and kerb stop at the edge there; beyond each gap a sheer cliff into a chasm 84-116 studs deep
      (`Scenery.buildChasm`, replacing the valley "vista"). An egg pressed against the edge at a gap goes over
      (`Runway.overGap`; RunwaySim ride end "FellOff", egg removed "Fell" and respawned like a cracked one; the client
      throws the rider out over the drop). Anyone 24 studs (`FALL_OFF_DROP`) below the runway beside it has fallen
      off: the client treats it like a missed leap (revive back over the runway, or the hub). The server accepts a
      revive up to `FALL_OFF_REACH` past the edge; MapService still kills at 45 down. Pets can only be called at the
      hub (z < 0), and one left in a chasm runs on and fades. Ask the owner to try all three ways of falling off.
    - **New zone lengths** (decided 25 Nov): 800, 2,000, 2,200, 2,400, 2,600, 2,800 and 3,000 (`Runway.ZONE_LENGTHS`;
      the Prehistoric zone's 3,000-stud lap, carrying on the pattern, confirmed 26 Nov). 15,800 in all (was 14,900),
      so the map has more parts; lineups are 13 eggs in the Forest up to 48 in the Prehistoric zone.
- The new speeds (eggs 25% faster; pets per zone) and the longer first three zones.
- Jumping off a pet on the runway (it runs on and fades) and at the hub (it walks home).
- **Bug fix, 25 Nov 2026:** the owner got stuck hovering over an egg on their pet (a big croc, at the Volcano's end).
  Carried into the air off an obstacle beside an egg, the jump magnet (`RideController.aim`) took hold of them, pet
  and all, and held them at the height they sit on the pet, too high to get on the egg. The red circle, the magnet
  and mount requests now leave a pet rider alone; they jump off first. Test: "never draws a pet rider onto an egg"
  in `tests/specs/client.smoke.spec.luau`. Ask the owner to check it in Studio.

**Watch the map's size.** The map is about 110,000 parts now (109,669 in `tools/map-preview`, 25 Nov), up from about
84,000, because of the extra wall layers and the longer zones (the chasms beyond the gaps take fewer parts than the
old valleys; the 25 Nov zone lengths, 900 studs more in all, added about 6,000). If the game feels slow, especially on phones, the wall layers and the props on the banks are the
easiest places to cut back.

## Decided but not built

- **Pets running into obstacles** (decided 23 Nov): the obstacle hit fades out slowly, and the rider loses stamina
  and slows for a moment. On hold for the owner's **obstacle redesign**; ask them what that redesign is. For now pets
  pass obstacles with nothing happening, and a big pet holds its rider above most of them.
- **Hatching is manual** (decided): a finished egg should wait in the pen to be opened. Today eggs hatch on their
  own when the timer ends.
- **Divine** rarity: numbers are in the config, waiting for the rarity and its eggs.
- More obstacle kinds: rolling logs, swinging vines, giant snowballs, ice patches, crashing waves, falling rocks,
  stampeding dino herds.

## Built with proposed numbers (confirm before treating as final)

The 140-stud runway mouth; wall heights; the Snow's and Volcano's light amounts; obstacle sizes, row spacing and the
colossal stretches; pets at least 10% faster than eggs; the leap, Agility and mount tolerance scaling; the left
pet's 2 s run, 1.5 s fade and 24 studs a second walk home; the Forest and Desert restyle; the 1 s nightfall. All are
marked "(proposed)" in `docs/REQUEST.md`; record the owner's answers there as "(decided)".

## Owner to-dos

- Every Robux item in `src/shared/Config/Shop.luau` still has `productId = 0` (17 developer products, including
  Claim x3 at 49 Robux and the stamina doublings), and the game pass has `gamePassId = 0`. Studio grants them free;
  a live game refuses them until the owner creates each one on the Creator Dashboard and pastes its ID in.

## Not built yet

Egg duels (PvP), other upgrades, teleport pads, the Titan Egg event, the tutorial, manual hatching, the Growing Eggs
menu with Grow All and Skip, a working fuse machine (rules exist in `src/server/Logic/Fuse.luau`), the packs' gift
button, and sound beyond the Secret egg alert.

## Tips for working on the owner's PC

- **Rojo:** `rojo serve` is normally running and Studio connected, so edits reach Studio at once (a running play test
  must be stopped and started again). The owner can start it by double-clicking `Start Rojo.bat`. If Studio has stale
  code, Rojo may have stopped: restart `rojo serve` in the background and ask the owner to press **Connect** in the
  Rojo plugin (they declined screen control for it).
- **Roblox Studio MCP** (`list_roblox_studios`, `start_stop_play`, `execute_luau`, `screen_capture`) works, with
  limits:
    - `screen_capture` is plain white when Studio is **minimized** (the owner often minimizes it). Check with
      PowerShell user32 `IsIconic` on RobloxStudioBeta's `MainWindowHandle`, restore it with `ShowWindow(h, 4)`,
      capture, then put it back with `ShowWindow(h, 7)`.
    - Play-test captures do not show lighting the client sets (fog, tint, exposure). To judge that, build just the
      zone in Edit (`require(ServerScriptService.Server.Map.Scenery).buildZone(folder, 5)`), set Lighting by hand,
      capture, then delete the folder and restore Lighting (Edit defaults: FogColor 0.75 grey, FogStart 0, FogEnd
      100000, ClockTime 14). The Edit-mode map is otherwise empty (MapService builds it at runtime).
    - In a play test, move the player near the spot first (streaming radius 1024): set their `Flying` attribute,
      anchor the root and set its CFrame from the Server datamodel, then wait about 5 s.
    - To show a popup, fire its remote from the Server datamodel (`ReplicatedStorage.Remotes.<Name>:FireClient`). To
      move the runway cycle, set the Workspace attribute `CycleOffset`. To open a station panel, call
      `InputHoldBegin/End` on the ProximityPrompt with attribute `Station`.
    - To look at pets in Edit: clone `ReplicatedStorage.Shared` into ServerStorage, `require(clone.PetRig).build(kind)`,
      place it on a temporary floor with a temporary BloomEffect, capture, then delete everything temporary. Don't
      stage a whole roster at once (captures time out). After a timeout the MCP often drops for about a minute.
- **Preview pages** without Studio: `lune run tools/egg-gallery`, `tools/map-preview`, `tools/ui-preview <scene>
  <out.html>`, `tools/rider-preview`, `tools/pet-preview <zone> <out>`. Screenshot UI pages with headless Edge from
  PowerShell (`Start-Process -Wait`; from Git Bash it silently writes nothing):
  `msedge.exe --headless=new --disable-gpu --window-size=1280,720 --screenshot=<file.png> file:///<path>.html` (Edge is
  in `C:\Program Files (x86)\Microsoft\Edge\Application\`). For 3D pet pages, serve `tools/out` with a small Lune
  `net.serve` static server and open `http://localhost:<port>/...` in the built-in browser (it cannot open
  `file://`).
- **Tests:** the full run takes about 13 minutes (run it in the background); `lune run tests/run <words>` runs only
  matching spec files. The Studio stand-in in `tests/studio.luau` cannot read derived properties such as
  `Part.Position`: use `CFrame.Position`.
- Run `stylua src tests`, never on `tools/` (it reformats tool files nobody meant to touch).
- There is no Python; use Lune or PowerShell for scripts. Write big files with the Write tool rather than shell
  heredocs.
- The owner wants UI matched closely to their reference screenshots (layout, colours, fonts), vivid and saturated,
  in the game's own art. Three rounds of loosely inspired designs were rejected before a close match was approved.
