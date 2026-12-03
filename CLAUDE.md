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
- **Eggs are not server parts.** Each device draws them from the shared server clock (`Shared/EggMotion`).
- **Every egg and pet has a weight** (`kg`, `Shared/Weight`, numbers in `Config/Weights`): it sets an egg's size and
  stamina requirement, whether it tramples obstacles, and a pet's drawn size, income and riding cost. Pass it along
  wherever an egg or pet is created, saved, sent or drawn (`EggSpec.get(zone, rarity, kg)`, `PetRig.build(kind,
  variant, kg)`).
- **Timers are timestamps**, never running counters, so hatching and offline progress survive restarts.
- **Models are built from parts in code**: eggs in `src/shared/EggModels` in a blocky voxel style, pets in
  `src/shared/PetModels` in a chunky showpiece style (blocks turned to follow curves, drawn with
  `PetModels/Segmented` and `PetModels/Common`, one file a zone, and the Giants Egg's golems in `PetModels/Golems`). No meshes beyond sphere meshes. The rarer the pet,
  the more detail and glow; Secret and Eternal pets are the grandest. The pets' first, sculpted-voxel looks, and
  the shelved pets still drawn that way, were deleted at the owner's request (23 Nov 2026). Egg part budgets and
  each pet's least detail by rarity are enforced by the tests.
- Preview pages for checking looks without Studio: `lune run tools/egg-gallery`, `tools/map-preview`,
  `tools/ui-preview`, `tools/rider-preview`. The game's icon and thumbnails (`thumbnails/`) are drawn by
  `lune run tools/thumbnails`, which serves a page at localhost:8766; its scenes are in `tools/thumbnail-scenes.js`.
  The Index's zone cards show painted pictures (the owner chose them over 3D views, 1 Dec 2026): painted by
  `lune run tools/index-paintings` (localhost:8768, saved in `paintings/`), uploaded to Roblox as images, and listed
  by id in `Config/Index.luau`.
- The Robux egg is shown to players as the **Giants Egg** (renamed from the Golem Egg, 1 Dec 2026) through
  `GolemEgg.NAME`; its code, ids, remotes and saved data still say GolemEgg. Never put its name in a string by hand.
- `vendor/` (Fusion, ProfileStore) is copied in unchanged. Don't edit it.
- Audience is ages 8-14: keep everything under-13 compliant (filtered text, cartoon splats, no off-platform links).

## Branches (as of 1 Dec 2026)

- The default branch is **`claude/epic-hamilton-ggi63x`**. There is no `main`. Finished work is merged into it,
  usually through a pull request.
- The newest work is on **`claude/faster-eggs-flicker-stamina-prices`**, on the owner's PC: 13 commits (22 Nov to
  2 Dec; the second-last holds the 29 Nov to 1 Dec work: Pets and Growing Eggs panels, HUD restyle, Sell, Fuse, the
  Index, the Giants Egg, Performance Mode, the Titan Egg and Magma Rain events; the last, the 2 Dec changes: zone
  saddles and more). It is **not merged** into the default branch and **pushed** to GitHub (2 Dec), so a cloud session
  can see it there. `docs/HANDOFF.md` lists what is there and what to do next (first: ask about merging it).
- Every other `claude/...` branch is already contained in the default branch (the Jungle zone and the Secret egg
  alerts included). The local branch `claude/mutation-picker-silver-removal` is fully merged and can be deleted.

## Not built yet

From `README.md` and `docs/REQUEST.md`: egg duels (PvP), other upgrades, teleport pads, the tutorial, the hatch rarity
reveal, Skip at the egg itself (it is on the Growing Eggs menu's rows), the packs' and the Giants Egg's gift buttons,
sound beyond the Secret egg alert, and the Divine rarity. Built 29 Nov 2026: the limited-time Giants Egg in the shop,
the working fuse machine, the Sell stall's cards, and the Index (see `README.md`). Built 1 Dec 2026: the Titan Egg and
Magma Rain server events, taking turns every 30 minutes (`Config/Events.luau`; README "Server events").
