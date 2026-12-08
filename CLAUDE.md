# Roll an Egg: notes for Claude

Read this before starting work. It gathers what earlier Claude sessions (all in the cloud, 5-21 Nov 2026) learned about
the project and how its owner likes to work. The game itself is described in two files that stay the real source of
truth:

- `docs/REQUEST.md`: the agreed design. Items marked **(decided)** were confirmed by the owner; **(proposed)** items
  are defaults that can still change. Anything built is recorded there too.
- `README.md`: what works so far, controls, how each system works, project layout, tests.

Then read `docs/HANDOFF.md`: where the work stands right now (which branch, what is committed, pushed and merged,
what still needs the owner's check) and what to do next. Keep it up to date when you finish a piece of work.

## Working with the owner

- The owner is building their first Roblox game with Claude and is not a programmer. Explain in plain words, give
  exact step-by-step instructions (which window, which button), and put any command they should run in its own code
  block. They use **Windows** with PowerShell and Roblox Studio.
- They often send **reference screenshots** from other Roblox games to show the look or feel they want. Match the
  idea in the game's own original style; never copy another game's names, art or characters.
- When a request is ambiguous (odds, sizes, which egg they mean), build the most likely reading, then ask a short
  question naming the alternative. Record the answer as (decided) in `docs/REQUEST.md`.
- After a change, tell them what to look for in a Studio play test. The automated tests cannot check physics,
  animation, input or how things look.
- Retired content is **shelved, not deleted** (for example the shelved eggs) so it can come back later, unless the
  owner asks for it to be removed outright (as they did with the pets' old looks and the shelved pets and their eggs).

## How changes reach Studio

The code syncs into Studio with **Rojo** (`default.project.json`). There are two ways:

- **Live sync (preferred):** run `rojo serve` in the repo folder, open the place in Studio and press **Connect** in
  the Rojo plugin. Every file change shows up in Studio at once, whatever branch is checked out. Install the plugin
  once with `rojo plugin install`.
- **Rebuild:** `rojo build -o RollAnEgg.rbxl`, then open it with *File > Open from File*.

In a session on the owner's own computer, edits reach Studio straight away and nothing needs merging or pushing to
test them. Edits made in a cloud session reach Studio only once they are pushed and pulled into the local folder.
Publishing to the live game is done from Studio (*File > Publish to Roblox*) and has nothing to do with git.

Tools are pinned in `rokit.toml` (Rojo 7.7.1, Selene, StyLua, Lune); `rokit install` gets them all.

## Before you finish a change

```bash
lune run tests/run
```

```bash
stylua src tests
```

```bash
selene src tests
```

- All tests must pass. Add or update rule tests in `tests/specs/` for any rule or number you change.
- Update `docs/REQUEST.md` (mark what was decided or built) and `README.md` (what works, how it works) in the same
  change.
- Commit messages are one plain sentence saying what changed for the player, for example "Make riders run on their
  eggs, reacting to steering, bumps and stamina".

## Ground rules in the code

- **The server decides everything that matters** (mounts, stamina, claims, purchases, prices, saved data). Clients
  only ask and steer, and never send currency, rarity or time values. Every remote is in `src/shared/Net.luau`.
- **Rules live in `src/server/Logic/` and `src/shared/`** as plain Luau with no Roblox objects, so Lune can test them
  outside Studio. Services in `src/server/Services/` wire them to players, data and remotes.
- **Balance numbers live in config** (`src/shared/Config/`, especially `Tuning.luau`), not scattered in code.
- **Eggs are not server parts.** Each device draws them from the shared server clock (`Shared/EggMotion`). A ridden
  egg also carries a drive (where its rider had it, which way it faced, when; `EggMotion.driveAt`).
- **The hub stands above the runway** (since 4 Dec 2026): things on the hub go at `Runway.HUB_Y`, the runway's at
  `Runway.BASE_Y`, and `Runway.groundY(x, z)` gives the ground anywhere, the short ramp at the runway's start
  (z from 0 to `Runway.RAMP_LENGTH`, where eggs roll down from the hub's edge) included.
- **Every egg and pet has a weight** (`kg`, `Shared/Weight`, numbers in `Config/Weights`): it sets an egg's size and
  stamina requirement, whether it tramples obstacles, and a pet's drawn size, income and riding cost. Pass it along
  wherever an egg or pet is created, saved, sent or drawn (`EggSpec.get(zone, rarity, kg)`, `PetRig.build(kind,
  variant, kg)`).
- **Timers are timestamps**, never running counters, so hatching and offline progress survive restarts.
- **Models are built from parts in code**: eggs in `src/shared/EggModels` in a blocky voxel style, pets in
  `src/shared/PetModels` in a chunky showpiece style (blocks turned to follow curves, drawn with
  `PetModels/Segmented` and `PetModels/Common`, one file a zone, and the Titan Egg's titans in `PetModels/Golems`). No meshes beyond sphere meshes. The rarer the pet,
  the more detail and glow; Secret and Eternal pets are the grandest. The pets' first, sculpted-voxel looks, and
  the shelved pets still drawn that way, were deleted at the owner's request (23 Nov 2026). Egg part budgets and
  each pet's least detail by rarity are enforced by the tests.
- Preview pages for checking looks without Studio: `lune run tools/egg-gallery`, `tools/map-preview`,
  `tools/ui-preview`, `tools/rider-preview`. The game's icon and thumbnails (`thumbnails/`) are drawn by
  `lune run tools/thumbnails`, which serves a page at localhost:8766; its scenes are in `tools/thumbnail-scenes.js`.
  The Index's zone cards show painted pictures (the owner chose them over 3D views, 1 Dec 2026): painted by
  `lune run tools/index-paintings` (localhost:8768, saved in `paintings/`), uploaded to Roblox as images, and listed
  by id in `Config/Index.luau`.
- The Robux egg is shown to players as the **Titan Egg** (the Golem Egg, then the Giants Egg; renamed 2 Dec 2026)
  through `GolemEgg.NAME`, and its pets as **titans** (`GolemEgg.PET_WORD`; each titan's name is in its design, such
  as "Coral Titan"). Its code, ids (`GolemEgg`, `CoralGolem`...), remotes and saved data still say golem. Never put its
  name in a string by hand. It holds six titans (the Clock Tower and Orrery Titans were in it for a day, 3 Dec 2026,
  then deleted). Its shop card shows the Fortress Titan as it is and, beside it, a Molten tile with every titan in turn.
- The server event players see as the **Titanic Egg** (the Titan Egg until 2 Dec 2026) is still "Titan" in the code
  (`Config/Events.TITAN`, `spec.titan`, `RunwaySim.startTitan`). Don't mix it up with the Robux Titan Egg.
- `vendor/` (Fusion, ProfileStore) is copied in unchanged. Don't edit it.
- Audience is ages 8-14: keep everything under-13 compliant (filtered text, cartoon splats, no off-platform links).

## Branches (as of 7 Dec 2026)

- The default branch is **`claude/epic-hamilton-ggi63x`**. There is no `main`. Finished work is merged into it,
  usually through a pull request.
- The newest work is on **`claude/faster-eggs-flicker-stamina-prices`**, on the owner's PC: 14 commits (22 Nov to
  2 Dec), pushed to GitHub and open as pull request
  [beandon123/Roll-an-egg#5](https://github.com/beandon123/Roll-an-egg/pull/5), **not merged**. On top of them, one
  commit (7 Dec) holds all the work from the evening of 2 Dec to 7 Dec (about 140 files: tutorial, daily rewards and
  the Lucky Wheel, hatching in the pen, the Inventory, upgrade shows, leaps, the raised hub and more). It is **not
  pushed yet**, so a cloud session can't see it. `docs/HANDOFF.md` lists what is there and what to do next (first: ask
  about pushing it, then about merging the pull request).
- Every other `claude/...` branch is already contained in the default branch (the Jungle zone and the Secret egg
  alerts included). The local branch `claude/mutation-picker-silver-removal` is fully merged and can be deleted.

## Not built yet

From `README.md` and `docs/REQUEST.md`: egg duels (PvP), other upgrades, teleport pads, the packs' and the Titan
Egg's gift buttons, sound beyond the Secret egg alert, and the Divine rarity. Built 29 Nov 2026: the limited-time
Titan Egg in the shop,
the working fuse machine, the Sell stall's cards, and the Index (see `README.md`). Built 1 Dec 2026: the Titanic Egg and
Magma Rain server events, taking turns every 30 minutes (`Config/Events.luau`; README "Server events"). Built 4 Dec
2026: the tutorial for new players, who start on the START ZONE with only their starter egg in sight (no guide: Pip
the chick was deleted at the owner's request; README "The tutorial"; the smoke tests switch
it off unless a test asks for it, and an account that already plays sees it only through the admin panel's Restart
tutorial button). Built 5-7 Dec 2026: daily rewards, playtime gifts and the Lucky Wheel with the
Obsidian Drake's egg, upgrade shows for the pen and the training stick, hatching in the pen (the cutscene version,
`HatchShowController`, is shelved), egg stacks, Skip at the egg and the Inventory (README has each).
