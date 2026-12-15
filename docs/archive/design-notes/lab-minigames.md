# Lab minigames (agreed 29 Nov 2026)

From the 28 Nov playtest: the ice analysis felt flat. You clicked analyse and
learned nothing. These four instruments replace that click with short,
hands-on work at the Lab's own stations. Each one answers a different question
about the sample, and each answer changes what you do next.

**Agreed 29 Nov:**
- all four instruments;
- no fail state and no limit on tries: if a read isn't good enough, run it again (29 Nov);
- results change play, not only the Journal;
- 30–60 seconds each.

**Inspiration:**
- **Spider-Man's lab puzzles:** short, tactile, easy to read; you feel you did the science.
- **Return of the Obra Dinn and Outer Wilds:** what you learn is the reward, and it sends you somewhere.
- **Real missions:** Phoenix's TEGA oven, CRISM and OMEGA spectra, and petrographic thin sections.

## 1. How every station works

- **Sitting down:** walk up and press E to sit. The camera moves onto the instrument, and its own screen shows the work; there's no HUD panel. Esc stands you up.
- **The read:** each run ends with a read quality from 0 to 1.
  - Good reads are worded plainly: "Ice, 92 % pure."
  - Weak ones hedge, with a range: "Probably ice, somewhere between 70 and 95 %."
  - Quality comes from how well you played, less any damage to the sample.
- **Tries:** as many as you like; a run never uses up the sample. The Lab keeps your best read, and you can stand up and come back any time.
- **Cracked samples:** the read is noisier (dips blur, peaks smear, bands break). You can still get a decent result, just not a sharp one. A sharp read takes a steadier hand, but you can always try again. This is where the care you took cutting by hand pays off.
- **Partial reads:** these stay as they are. One instrument's answer is a lead, and two that agree confirm a discovery.

## 2. The four instruments

### Core reader (on the rock saw's light table)

*For ice blocks and layered rock.*

- **What you do:**
  1. Drag a lamp slowly along the polished block. Dark dust bands show up under it.
  2. Tap each band as it passes the crosshair. Move too fast and the faint bands go by unseen.
- **The read:**
  - how many bands, which gives an age (each band pair is one climate cycle);
  - any thick band, the sign of a big dust storm.
- **Payoff:**
  - the tube ice gets an age, which is a Journal page;
  - a thick storm band is a lead: "the same storm should show in the canyon layers." This points to the canyon outcrop (unit `canyon_layers`).

### Microscope thin section (microscope station)

*For rocks and regolith.*

- **What you do:**
  1. Focus with W/S.
  2. Turn the polariser with the mouse wheel. The grains change colour as it turns:
     - olivine shows bright, shifting colours;
     - plagioclase shows stripes;
     - volcanic glass stays black at every angle;
     - clay shows a fine, dull haze.
  3. Tag three grains, each from a short list, by how they behaved.
- **The read:** the rock's minerals and how it formed (lava flow, ash, or altered by water).
- **Payoff:** water-altered rock or clay is a lead toward old water, and so toward ice and the life thread. Volcanic glass in the pit wall confirms the lava tube.

### Spectrometer

*For everything.*

- **What you do:**
  1. Sweep the wavelength dial and the dips show up.
  2. Drag reference cards (water ice, salty ice, clay, CO₂ frost, basalt) onto the trace.
  3. Set their mix sliders until the sum lines up with what you measured, like the spectral puzzles but with real curves.
- **The read:** what the sample is and how pure. For example, water ice has dips at 1.5 and 2.0 µm and salty ice shifts them.
- **Payoff:** ice purity sets the water you'd get from an intake there, and whether it needs filtering. The pit band (about 45 %) is worth it but slow. The tube ice (about 90 %) is the good source.

### Bake-out oven (its own station)

*For ice and regolith.*

- **What you do:**
  1. Hold to raise the heat, and a gas trace draws as it warms.
  2. Near a peak, ease off. Ramping too fast smears neighbouring peaks into one.
  3. Tap capture at each peak: water near 0 °C, CO₂, then oxygen from perchlorate at 300 °C or more.
- **The read:** what's locked in the sample, including perchlorate salts.
- **Payoff:**
  - perchlorate found means soil from there must go through the washer before it's grown in;
  - ice with no perchlorate can go straight to drinking water.
  - Rarely, a faint organic trace is a life-thread lead.

## 3. Which sample goes where

You choose which instruments to run; nothing forces all four. The Lab screen
shows the questions still open for each sample, for example "How pure? (spectrometer)".

| Sample | Core reader | Microscope | Spectrometer | Oven |
|---|---|---|---|---|
| Pit ice band | age | — | purity | salts |
| Tube ice | age, storm bands | — | purity | salts, rare organics |
| Rock chip | layers (if layered) | minerals, origin | minerals | — |
| Regolith scoop | — | grains | minerals | perchlorate |

## 4. Decided (29 Nov)

- **Repeats:** after your first time with a kind of sample, a station can run it by itself and gives a fuzzy read (quality about .4). Doing it by hand gives the sharp read. This replaces A5's "by hand once, then the same result automatically".
- **View:** the camera moves onto the real station model. The lamp, dials and eyepiece are in the world, the trace shows on the station's own screen, and there's no HUD panel.
- **Build:** all four at once, then one playtest of the set.

## 5. As built (29 Nov)

- **Scripts:**
  - `scripts/lab_instrument.gd` is the base.
  - `lab_core_reader.gd`, `lab_microscope.gd`, `lab_spectrometer.gd` and `lab_oven.gd` are the four games, each drawn at 1000 × 620.
  - `lab_station_view.gd`: the camera moves in to a panel in front of the station, and the game is drawn on it through a SubViewport.
  - `lab_reads.gd` holds each sample's truth, the station-to-game map, the benches' own rough reads (quality .4) and the words a read gives.
- **Controls:**

  | Game | Controls |
  |---|---|
  | Core reader | mouse or D to move the lamp, Space to mark |
  | Microscope | W/S to focus, mouse wheel or Q/E for the polariser, 1–5 to name a grain |
  | Spectrometer | mouse or D/A to sweep, 1–6 and wheel or W/S to set the mix, Enter to keep the fit |
  | Oven | hold Space to heat, C or click to catch a gas |

  Everywhere: R tries again, Enter keeps the read, Esc steps back and keeps what you have.
- **Where you play:**
  - At a station placed in the Lab's room, E plays that station's games.
  - In the Pit prototype the Lab is one workbench with the instruments built in, so E at the bench plays them all, in chain order, then puts the analysis together.
  - The Lab screen offers "by hand" for every sample. "Let the bench run it" gives the rough read.
- **What reads do:**
  - The spectrometer's purity read on ice says how many litres a sol an intake there would give, and puts "Ice, N% pure" on the Map as a find you know.
  - The oven's perchlorate means filtering the meltwater, or washing the soil.
  - A storm band from the core reader makes a lead for the layered sediments in the canyon walls.
- **Added 29 Nov, later:**
  - Analysed samples can be picked on the Lab screen and read again by hand; whichever read is sharper is kept. Tab skips an instrument.
  - Each game has a running sound from a small synth at the station: the lamp's hum, the detector's tone following the wavelength, and the heater's hum with a gas hiss. There are also one-shots for marks, catches, misses, the polariser's clicks and the end of a try.
  - The screen is drawn at 1.6× so its text stays crisp up close.
- **Test:** `tests/lab_minigames_test.gd`. The look tools are `tools/lab_look.gd` (the four screens) and `tools/lab_station_look.gd` (the Pit Lab with its stations, the saw's light table and the display case).

## 6. Four stations, a display case and a samples log (29 Nov)

The user asked whether four stations were needed. They chose separate stations, because one bench with every tool on it would take away the freedom to lay out the Lab. That also matches real sample labs. At NASA JSC (Apollo samples, meteorites, and the planned Mars Sample Return facility), samples are logged and split in gloveboxes, cut and thin-sectioned, then taken to separate instruments: microscopes, spectrometers and evolved-gas ovens. Each instrument has its own bench or room.

**The four stations.** Each is separately placeable and plays one game. The look follows the user's concept picture (`docs/reference/lab-stations-concept.jpg`): a shared cabinet with cream panels, a slate worktop and orange trim and feet.

| Station | Model | Game |
|---|---|---|
| Rock saw (`rock_saw`) | Diamond blade under an orange guard, inside a clear hood, plus a vice, coolant hose and stop button. A small light table sits beside it. | Core reader, on the light table |
| Microscope (`microscope_station`) | Thin-section microscope with an orange polariser ring; slide box; flat drawers | Thin-section microscope |
| Spectrometer (`spectrometer`) | Sample chamber with lit optics, and a screen on an arm | Spectrometer |
| Bake-out oven (`bake_oven`, new) | Small furnace with a glowing port behind an orange clamp ring, a gas line to an analyser, and a screen | Oven |

- **Routes:**
  - ice: saw → spectrometer → oven;
  - rock: saw → microscope → spectrometer;
  - regolith: microscope → spectrometer → oven.

  (`MHSamples.KIND_STEPS`, `lab_reads.instruments`.) Games per sample stay at 2–3, as the user chose.
- **The oven:** it has its own plan from Tupou (`data/plans.json`), which arrives with the spectrometer's.
- **Workbench fallback:** a Pit Lab with no stations placed still falls back to the instruments built into the workbench.
- **Models:** `asset_packs/outpost_lab_stations_v1` (`source/build_lab_stations.py`, HQ kit, baked). `LAB_FAST=1` skips the bake for quick previews.
- **Pit start:** the four stations and the case stand along the Lab's walls in the Pit start (`tools/pit_lab_stations.gd`, which rewrites `data/pit_start.state`).

**The display case** (`sample_display_case`, `scripts/sample_display.gd`):
- A glass-fronted case with three lit shelves of four plinths.
- Every analysed sample stands on a plinth as a small model: an ice core with dust bands, a rock in its own colour, or a vial of soil. Samples that proved a discovery go on the top shelf, which has the orange rail.
- Press E at the case to open a close look (`scripts/sample_display_view.gd`). The camera moves to each sample in turn (A/D) and a card shows:
  - what the sample is, and where and when it was taken;
  - each instrument's best read, with how sure it is;
  - the discovery it proved, if any.

**The samples log:** the slate's Comms app has a **Samples** tab listing every sample brought in, newest first, with the same words as the case. Samples not yet analysed say "Not read yet".

**Not yet:**
- placing a sample's spot on the Map from the log;
- hand-play tuning;
- moving the four station models closer to the concept, once they've been seen in the game.

## 7. Is it what geologists really do? (29 Nov review)

The user asked for each game to follow real practice.

- **Rock saw (cut, then count): real.** Ice and sediment cores are cut lengthwise and the cut face is read on a light table. Visual stratigraphy, counting layers by eye, is how ice-core people date a core. Dust-storm bands work the same way as volcanic ash layers in Earth cores. A possible later addition is ECM, the electrical conductivity method: you drag two electrodes down the cut face and the current spikes at acid layers. It isn't needed now.
- **Microscope (grind, then point count): real, as rebuilt today.** A thin section is ground to 0.03 mm, and geologists judge that by the interference colours (quartz or plagioclase come down to first-order grey-white), not with a gauge. Grinding too far plucks grains out. Point counting is the real method for a rock's make-up: a stepping stage, naming the mineral under the crosshair at each stop. It gives a modal analysis in percentages. Naming by behaviour as the stage turns (extinction, twinning, isotropic glass staying black) is how minerals are told apart.
- **Spectrometer: real, leave it.** It is reflectance spectroscopy with linear unmixing against a reference library, the way CRISM and lab ASD spectra are read. References now depend on the sample.
- **Oven: half real.** Evolved gas analysis (Phoenix TEGA, Curiosity SAM) heats a sample on a set ramp, and a mass spectrometer watches each gas's own trace: mass 18 for water, 32 for oxygen, 44 for CO2. The real work is *reading* those traces afterwards: which gas, at what temperature, and so which mineral it came from. Tapping a key on each hump as it passes isn't something anyone does. TEGA's ovens were also single-use, one bake per oven.
- **Oven, rebuilt 29 Nov: now real practice.** You pick the heating rate, which is a real trade-off: slow gives sharp but faint humps, and fast gives tall, broad humps shifted hotter that merge. The bake runs, and you then read the mass 18, 32 and 44 traces, labelling each hump by its trace and temperature. A little CO2 coming off with the oxygen is an organic burned by perchlorate, as SAM found.

**Rock saw, rebuilt 29 Nov (log, then match).** The count is now done the way geologists log a core. Run a hand lens along the lit face and log each dark layer as a dust band, a storm layer (coarse grains fining upward) or an ash/grit layer (black glassy shards). By eye, storm and ash layers look alike; only the lens tells them apart. The logs build a coded strip log. Then slide that log along the pit wall's log (GAR-Y logged it; it has more layers and one extra storm) until the marker layers tie. That's the same as ice-core synchronisation by volcanic and dust markers, and how Mars's polar layers are dated against orbital cycles. A tie makes the age firm.
