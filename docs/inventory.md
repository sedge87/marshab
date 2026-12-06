# The pack and the lockers (5 Dec, for the user's go)

## Decided (5 Dec)
- **One inventory** replaces five scattered ones:
  - the 6-slot sample case;
  - the repair parts "in your pocket";
  - iron-rich rock carried in hand (30 kg);
  - drained cells;
  - odds like food bars.
- **The pack and lockers.** Your suit pack holds what you take out. Lockers at base hold more. One two-sided screen moves things between them.
- **Shaped slots, packed by hand.** Each item takes a shape on a grid. You drag, rotate (R) and fit them yourself, so packing well is a small skill and a full pack is a real decision.
- **On the slate.** It's a Pack page on the slate, opened straight from **I**, without going through the slate's menu.
- **What doesn't change:**
  - B's build list: rooms, furniture and machines are still placed from it.
  - The base's bulk stores: regolith, iron and salvage stay in kg, shown as piles in Storage rooms.

## How it plays
- **Picking up.** E on a sample, a part, a rock or a cell puts it in the first space it fits. If nothing fits: "No room in the pack", and it stays where it is. In the field you choose: drop the cracked sample to make room for the meteorite?
- **The Pack page (I).**
  - The grid, with each item drawn as a small picture at its real shape.
  - Drag to move, R to turn, right-click for its card (what it is, what it's for).
  - Drop it (Q) and it lands on the ground in front of you, where you can see it and pick it up again.
- **Belt, not grid.** The jump pack, the brush, the hammer, the corer and the slate stay on the belt. They're always with you and take no grid space; the jump pack shows its charges there.
- **At base.**
  - E on a locker opens both grids side by side, the pack on the left and the locker on the right. Drag across.
  - "Stow all" sends samples to the Sample Storage cabinet and rock to the ore store.
  - The Print Shop's hopper and the Lab take straight from the pack or a nearby locker.
- **Lockers.**
  - The General Module has a suit locker of 8 × 6.
  - Each Storage room adds a locker; bigger rooms get bigger lockers.
  - The crates' equipment lists still work: "Take it all" puts what fits in your pack and the rest in the hab's locker.

## Sizes (a first pass)

| Item | Shape |
|---|---|
| Relay, fuse, seal ring, food bar | 1 × 1 |
| Sample jar (chip, scoop, ice block) | 1 × 1 |
| Core tube | 1 × 3 |
| Drained cell, spare suit bottle | 1 × 2 |
| Iron-rich rock (about 10 kg a lump) | 2 × 2 |
| Meteorite fragment | 2 × 2, or an L |
| Scrap ("bad:" parts) | 1 × 1, marked |

- **The pack** starts at 6 × 4 (24 cells), about what the sample case and pockets hold today.
- **Bigger frames** come as print files: 6 × 6, then 8 × 6, the last found out in the world. Each one is a reward for exploring.

## Pieces
- **`scripts/pack.gd`:** a grid model with items, shapes, rotation, first-fit placement, save and load. The same grid serves the pack and every locker.
- **The Pack page on the slate** (`pda_screen.gd`), opened from I. It draws the grid; dragging, R to turn and Q to drop are handled there.
- **Changes to existing systems:**
  - `sample_tools.gd`: samples go into the pack, not the 6-slot case. The six pips on the visor become "pack full / room".
  - `repair_kit.gd`: `pocket` becomes items in the pack.
  - `materials.gd`: carried rock becomes lumps in the pack.
- **Lockers:**
  - a locker interactable in the General Module and in Storage rooms;
  - the two-sided screen;
  - "Stow all".
- **Dropped items:** something you drop lies in the world as a small pickup and is saved.
- **Old saves:** their case samples, pocket parts and carried rock move into the pack once, and anything that doesn't fit goes into the hab's locker.

## Build order
1. The grid and the Pack page, with samples, parts, rock and cells moved in, and old saves converted.
2. Lockers, the two-sided screen, Stow all, and the hopper and Lab taking from the pack (built 5 Dec).
3. Bigger pack frames as files, and dropped items in the world.

## As built: step 1 (5 Dec)
- **`scripts/pack.gd`** (preloaded as `MHPack`): the grid model.
  - The samples, parts and rock stay in their own systems.
  - The pack keeps where each thing sits, gives first fit, and answers `room_for(kind)`.
  - `sync()` places new things and frees the space of gone ones.
  - Iron-rich rock shows as one 2 × 2 lump per 10 kg.
- **Taking things:**
  - A sample, a rock lump or a pulled part is only taken if it fits. If not: "No room in the pack".
  - A part from a crate goes in regardless, loose if it must.
  - The old 30 kg rock limit is gone; the pack's space is the limit.
- **`scripts/pack_page.gd`** is the slate's Pack page, the sixth app.
  - It shows the grid, with each thing at its shape and coloured by kind.
  - Drag to move, R to turn (the held one, or the one under the mouse), Q to leave one behind, right-click for its card.
  - Loose things (no room) show below the grid.
- **I opens it** when you're not looking at something with a card. I again (or Tab) puts the slate down.
- **Saves:** the layout is saved under "pack". An old save's samples, parts and rock go in where they fit, and the rest show loose.
- **Tests:** `tests/pack_test.gd`. A look: `tools/pack_look.gd`.

## As built: step 2 (5 Dec)
- **Two real lockers** (Blender, HQ kit, house style; `asset_packs/outpost_lockers_v1/source/build_lockers.py`):
  - **Suit Locker** (1 cell, 8 × 6 inside): one tall door with an inspection window and an orange latch. Inside are soft stowage bags and bins on three shelves, gloves on a hook bar, a coiled tether and a warm strip light.
  - **Stores Locker** (2 × 1 cells, 10 × 6): two doors, deep shelves of bins and bags, and a pull-out drawer along the bottom.
  - The doors swing on the rig's hinge (`data/equipment_rigs.json`, secondary action). The door opens by itself when you open the locker.
- **Where they come from:**
  - The crew field kit crate brings one Suit Locker, placed with B.
  - More Suit Lockers are a Print Shop file. The Stores Locker file is sent with the first job. Both are on the Upkeep tab.
- **`scripts/locker.gd`** (preloaded as `MHLocker`):
  - Each placed locker keeps its own grid, under its placement id. It is saved under "lockers".
  - Unlike the pack, a locker holds its things itself: a sample's whole record, a part's kind, a 10 kg lump of rock.
- **The two-sided screen:** E on a locker brings the slate up on the Pack page, with the pack on the left and the locker on the right (`pack_page.gd`, `at_locker`).
  - Drag across: things land where you drop them. R turns. Q only works from the pack.
  - **Stow all:** the pack's samples go to the base's sample store and its rock to the ore store. Its parts go into this locker where they fit.
- **Reaching lockers** (within 16 m):
  - The Science Workbench and the sample cabinet take in samples from your pack and from nearby lockers ("Take in your samples").
  - The Print Shop's hopper and the smelter take rock from the store, your pack and nearby lockers.
- **Rock no longer unloads itself when you walk in.** It stays in the pack until you stow it or feed it in.
- **Crates:** a part from a crate goes in the pack if it fits, else into the base's first locker with room, else loose.
- **Tests:** `tests/locker_test.gd`; the opening test checks the kit crate's locker and the two-sided slate.
- **Looks:**
  - `tools/pack_look.gd -- out.png locker`
  - `docs/screens/locker_two_sided.png`
  - the model previews in `asset_packs/outpost_lockers_v1/previews/`.

## As built: step 3 (6 Dec, uncommitted)

**The user's answers:**
- The 6 × 6 frame is made at the equipment bench, with no drive needed.
- The 8 × 6 frame needs a data drive first.
- A frame grows the pack the moment it's made, with nothing to equip. Each one can only be made once.

**Pack frames** (in `scripts/equipment_bench.gd` `SELF`):

| Frame | Made from | How you get it |
|---|---|---|
| 6 × 6 | basalt 2, ore 1 | offered once you've held both materials |
| 8 × 6 | basalt 3, ore 2, copper 1 | its file is in the dead service hatch at the survey rover, s09 |

- A frame is a normal 20 s bench job. When it finishes, `MHPack.size` grows straight away. Items keep their places, and the new rows and columns are empty.
- Once your pack is that size, its bench row reads "Done".

**Dropped items** (in `scripts/item_field.gd`):
- Q on the pack page puts the thing down about 0.8 m in front of you, on the ground or on a cabin's or hab's floor (found with a ray down).
- It stays there and is saved under "dropped". E picks it up again if there's room.
- Samples keep their full record. Parts, iron-rich rock and items come back as they were.
- Materials use their loose-pickup models. Anything else gets a small stand-in box until a model is made.

**Test:** `tests/jump_and_frames_test.gd`.
