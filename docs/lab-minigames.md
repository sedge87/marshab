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

### Bake-out oven (on the spectrometer bench)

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
- **Not yet:** placing the separate stations in the Pit base.
- **Test:** `tests/lab_minigames_test.gd`. The look tools are `tools/lab_look.gd` (the four screens) and `tools/lab_station_look.gd` (sitting at the bench in the Pit base).
