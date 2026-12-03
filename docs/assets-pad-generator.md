# Asset brief: the landing pad's generator

> **NOT NEEDED: do not make this model (3 Dec 2026).** The generator was cut from the game (`docs/silent-outposts.md` §18). The pad's power unit now sits inside the beacon mast's base, with no model of its own. This brief is kept only as a record.

*For the user to build with ChatGPT, 2 Dec 2026. The scene is `docs/silent-outposts.md` §17 (the landing pad opening). The package rules are the same as chunk 1 (`docs/assets-chunk1.md`, "What every package needs"): .glb plus previews, metres at real size, house-role materials in the mesh names (`docs/house-style.md`), pivots where things move, empties for attach points, worn field hardware, and **no text, logos, numbers or symbols on the model** (no radiation trefoil either: the game says what it is).*

---

## Pad generator · new · the hero of the opening's repair

- **Why it earns its place:** it's the first machine you fix in the game. You follow a cable out from the landing pad's service post and find this squat, warm, humming thing whose cable has backed out of its socket. It has to read at a glance as **"this makes power, and it's still alive"**, and the loose plug has to read from 3–4 m.
- **What it is, for real:** a radioisotope power unit, like the MMRTG on NASA's Curiosity and Perseverance rovers (a finned cylinder that turns heat into about 110 W, for 14+ years, with no sun needed). Ours is a ground version for an unattended landing pad: the same idea, sat on its own plinth and built to stand on Mars for decades. Look up "MMRTG" for the finned cylinder; that's the core of the look.
- **Worth proper renders first:** two or three form options, rendered as properly modelled, real-look renders (not block-outs), before the final model.
- **Scale:** the unit is about 1.1 m tall and about 0.8 m across the fins, on a plinth about 1.4 × 1.4 m and 0.25 m high. The whole thing is waist to chest height on a person.
- **Parts:**
  - **the core cylinder** (graphite), with **8 radiating cooling fins** (graphite/frame) running its height: the MMRTG silhouette;
  - **end caps** top and bottom (metal), bolted, with lifting eyes on the top cap;
  - **a low mounting frame and plinth** (frame/dark alloy) that the cylinder sits in, with four bolted feet and a little dust drifted against one side;
  - **an output box** on one side at about knee height (shell, with a gasket seam), holding the **power socket**: a round, chunky, bayonet-style connector socket that faces outward;
  - **the cable's plug** (rubber boot, metal collar, one orange accent band on the collar): a separate mesh, because the game moves it between "backed out" and "seated";
  - **the cable**: a short heavy cable from the plug, about 1.5 m, laid on the ground and running away from the unit (the game continues it to the pad);
  - **a small status lamp** on the output box (`lamp_green` / `lamp_amber`): dark while the cable's out, then green;
  - **a protective cage or low guard rail** around the fins (optional; show it in one of the form options): thin frame tubes, so nobody leans on the hot fins;
  - **wear:** light dust on the upward faces, heat-darkened fin edges, and a clean ring where the fins have kept the frost off (it's warm).
- **States** (one model; the game moves nodes and swaps materials):
  1. **loose:** the plug hangs backed out of the socket by about a hand's width, tilted down on its cable, lamp dark;
  2. **seated:** the plug pushed home and twisted to lock, lamp green.
- **Moving and attach parts (nodes):**
  - `Plug`: the cable's plug end, with its pivot at the socket face so the game can slide it out and back along the socket's axis;
  - `Socket`: an empty at the socket's mouth, its -Z pointing out of the socket (where the player's hand goes);
  - `CableEnd`: an empty where the short cable leaves the model, so the game can run the rest of the cable on to the pad;
  - `StatusLamp`: the lamp lens (`lamp_green`);
  - `HeatGlow`: an empty at the fins' middle (the game may add a faint warm shimmer there);
  - `Front`: an empty marking the output box's side (the side the player works from).
- **Not wanted:** printed labels, warning stickers, stencilled numbers, the trefoil, glowing "nuclear" green, or anything sci-fi. It's a sober, heavy industrial unit, and its only bright colour is the one orange band on the plug collar.
- **Godot:** I'll do the plug sliding home, the lock twist, the lamp, the cable on to the pad and the warm shimmer. **Stand-in until it arrives:** the stand-in cask in `scripts/machine_piece.gd` (kind "generator").
