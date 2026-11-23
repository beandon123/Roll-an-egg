# Handoff: 21 Nov 2026

For the next Claude session on Roll an Egg. Read `CLAUDE.md` first (how the owner works, the Studio workflow, ground
rules), then this. `docs/REQUEST.md` and `README.md` remain the source of truth for the design and what works.

## Where things stand

- **Branch:** `claude/epic-hamilton-ggi63x` (the default; there is no `main`), working tree clean.
- **Not pushed:** the local default branch is **2 commits ahead of GitHub** (`origin`). A session on the owner's PC
  sees them; a cloud session does not until they are pushed (`git push origin claude/epic-hamilton-ggi63x`, only
  with the owner's OK).
    - `7e92035` Remove Silver pets (saved ones turn Gold) and let admins give and spawn pets in any mutation
    - `b85844d` Add a moonlit 10-second night with a countdown wall across the runway, a Welcome Back popup for
      offline earnings with Claim x3, and Trails cards in rarity colours with 3D runners
- **Every other branch is merged.** The "Branches" section of `CLAUDE.md` is out of date (it still lists
  `claude/blissful-pascal-w94kha` and `claude/stoic-cerf-af3jxa` as unmerged; both are in). The leftover branch
  `claude/mutation-picker-silver-removal` points at the same commit and can be deleted.
- **Checks:** all 463 tests pass; `stylua src tests` is clean; `selene src tests` has 0 errors and 2 old warnings
  (shadowed names in `tests/specs/client.smoke.spec.luau`).

## What the last session built (b85844d)

1. **Night and the runway wall** (owner's screenshot of a white wall with a moon and "7s").
   - `src/shared/CycleClock.luau`: broad daylight all day (9 to 4 o'clock), night falls in 1 s (`NIGHTFALL`) as the
     runway closes, midnight for the rest of the 10 s, then day at once (no dawn). `nightWall(t)` gives the wall's
     rise (0-1) and seconds left.
   - `src/client/Controllers/DayNightController.luau`: lighter night (brighter ambient and outdoor light, soft blue
     fog, `ExposureCompensation` 0.35); builds the wall on each device (a client-only part, solid, so nobody walks
     onto the runway), springs it up over 0.6 s, shows a moon-in-clouds icon drawn from frames and the countdown on
     both faces, removes it when day comes. Size and place: `HubLayout.NIGHT_WALL` (z 1.5, 136 x 44 studs).
   - It reads the cycle offset that `HudController` sets each frame, so admin "Close the runway now" moves it too.
2. **Offline earnings** (owner's "Welcome Back!" screenshot).
   - Rules: `src/server/Logic/Offline.luau` (tested in `tests/specs/offline.spec.luau`). First hour away counts
     (`Tuning.OFFLINE_CAP`), shown only after 60 s away (`OFFLINE_MIN_AWAY`), Claim x3 (`OFFLINE_CLAIM_MULTIPLIER`).
     Saved data: `LastSeen` and `Offline = { amount, given, away }`. Unclaimed money is paid at x1 on leaving or on
     the next visit, so it is never lost; a late Claim x3 receipt still has something to triple.
   - `src/server/Services/OfflineService.luau`: `Welcome` runs from `ShopService` once game passes are known (the
     x2 Dollars pass counts); keeps `LastSeen` fresh every 10 s; `ClaimOffline` remote; `Triple` grants the product.
   - Claim x3 is the developer product `Shop.OfflineTriple` (29 Robux, `productId = 0`, so Studio grants it free and
     a live game refuses it until the owner creates the product and pastes its ID).
   - Client: `src/client/Ui/WelcomeBack.luau` (chest heaped with cash drawn from frames, gold amount, "Claim x3" with
     a Robux price tag, "Claim!", the X also claims at x1) and `src/client/Controllers/OfflineController.luau`.
   - Admin panel, Me tab: **Welcome back: show an hour of offline earnings** (nothing saves in Studio, so this is
     the only way to see the popup in a play test; needs a pet in the pen).
3. **Trails shop cards** (owner's "Grey/Green/Blue Trail" screenshot), in `src/client/Ui/StationPanels.luau`: cards
   in the rarity's colour (soft rainbow for Eternal) with a faint block pattern, name and rarity, a 3D ViewportFrame
   of a blocky runner in the trail's colours with the trail ribbon (plus halo and particles) sweeping behind,
   "xN Stamina", big button. Panel is 520 tall so cards clear the scroll bar.
4. Smaller: panel close buttons now draw their X from two bars (`Widgets.cross`; Roblox's FredokaOne font has no
   "✕", so it was invisible); `lune run tests/run <words>` runs only matching spec files; `tools/ui-preview welcome`
   scene; a lint fix in `src/server/Map/Cliffs.luau`.

## Not checked yet in Studio

The tools could not show the 3D world, so the owner has not confirmed these. Ask them after any related change:

- How bright the night feels, and the wall: its look, the pop-up, the countdown, that it blocks walking onto the
  runway and vanishes when day comes (admin panel, Events tab: **Close the runway now**).
- The 3D runners and trails on the Trails cards (walk to the Trails stall).

## Decided with the owner this session

- Night lasts 10 s, should not be that dark, and it is day immediately after (built).
- The wall covers the runway at night (built).
- Offline earnings popup like the reference, with Claim x3 (built).
- Trails cards look like the reference, but **trails keep boosting Max Stamina**, not Speed.

Later the same day (local session): Claim x3 is **49 Robux**; the popup shows on **every login** (no minimum time away,
seconds shown under a minute); the X claims at x1; rainbow Eternal cards stay (owner may change them); the night wall
is **60 studs tall**, just behind the Forest gate sign. The night, wall, popup and Trails cards were checked in a
Studio play test and work.

## Still only proposed (in `docs/REQUEST.md`; confirm with the owner before treating as final)

Offline earnings using the pen's income as you come back (x2 Dollars pass included), the 1 s nightfall.

## Owner to-dos

- Create a developer product for Claim x3 on the Creator Dashboard and paste its ID into `Shop.OfflineTriple` in
  `src/shared/Config/Shop.luau` (every other Robux item there is still 0 too).

## Not built yet

Egg duels (PvP), other upgrades, teleport pads, the Titan Egg event, the tutorial, the Growing Eggs menu with Grow All
and Skip, a working fuse machine (rules exist in `Logic/Fuse.luau`), and sound beyond the Secret egg alert.

## Tips for working on the owner's PC

- `rojo serve` is normally running and Studio is connected, so file edits reach Studio at once; a play test that is
  already running has to be stopped and started again to pick them up.
- The Roblox Studio MCP tools work (`list_roblox_studios`, `start_stop_play`, `execute_luau`, `screen_capture`), but
  `screen_capture` only draws the on-screen UI: the 3D world and ViewportFrames come out white. To show a popup,
  fire its remote from the Server datamodel (`game.ReplicatedStorage.Remotes.<Name>:FireClient(...)`); to move the
  runway cycle, set the Workspace attribute `CycleOffset`.
- To see UI including 3D previews: `lune run tools/ui-preview <scene> <out.html>`, then screenshot it with headless
  Edge from PowerShell (`Start-Process` with `-Wait`; from Git Bash it silently writes nothing):
  `msedge.exe --headless=new --disable-gpu --window-size=1280,720 --screenshot=<file.png> file:///<path>.html`
  (Edge is in `C:\Program Files (x86)\Microsoft\Edge\Application\`). The built-in browser cannot open file:// pages.
- There is no Python; use Lune or PowerShell for scripts.
- The full test run takes about 13 minutes (run it in the background); `lune run tests/run shared offline` runs a
  subset. The Studio stand-in in `tests/studio.luau` cannot read derived properties such as `Part.Position`: use
  `CFrame.Position`.
- Run `stylua src tests`, not on `tools/`: StyLua reformats tool files nobody meant to touch.
