# Minerals and finds (agreed 30 Nov 2026)

**Status: PARKED 30 Nov, not built. Revisit once the game-loop work is done:** first the player has to want to, and be able to, go out and explore; only then settle what they can sample and why. The choices below were made on 30 Nov and are a starting point, not a commitment. §6 has the user's choices, which win where §3–5 disagree. §7 is how the player learns enough to feel the late finds; §8 the four plausible-but-unproven finds; §9 the build order.

**Why.** The user enjoyed collecting samples and wants a much wider range of minerals and interesting finds. Today the Reach gives dust, ice, basalt, iron (haematite, meteorites) and a few one-word rocks (gypsum, sulfur, clay…) that the Lab names but that do nothing. This doc widens the palette with things rovers and orbiters have really found, says where each sits in the Reach, how the existing Lab games tell it apart, and what it is for.

**Rules.**
- Real minerals only, each with a NASA or peer-reviewed source (§8).
- **Fact** and **hypothesis** are labelled, in this doc and in the game's words. Where scientists don't know (why the sulfur is there, what the leopard spots mean), the game doesn't know either.
- Every find is a **specimen** (science: Journal, discoveries, leads, the display case) or a **bulk material** (you carry kilograms home for the base), or both.
- No new minigame. New finds ride the four instruments that exist (core reader, microscope, spectrometer, oven), with new reference cards, grains and gas traces that are what real instruments see.

## 1. What exists (read 30 Nov)

- **Samples:** regolith scoop, rock chip, ice core (`scripts/samples.gd`). A rock's type comes from the geology unit it sits on: `data/discoveries.json` → `unit_rocks`, by `MHSiteTerrain.geology_unit()`.
- **Rock types (18):** basalt, vesicular, olivine, dusty, hematite, gypsum, conglomerate, sandstone, mudstone, clay, sulfur, breccia, perchlorate_crust, meteorite, fresh_basalt, mineral_crust, layered_sediments, magnetic_vein. Each is also a discovery (32 in all).
- **Lab truth** (`scripts/lab_reads.gd`): per rock a grain mix (plagioclase, pyroxene, olivine, glass, clay), a spectrum mix, and for ice and regolith an oven trace (water, bound water, perchlorate O₂, carbonate CO₂, rare organic).
- **Materials** (`scripts/materials.gd`): iron-rich rock (haematite ×0.5, meteorite ×0.8 metal) pulled 10 kg at a time, three pulls a rock, 30 kg carry, smelted at base. Regolith, ice and salvage are the others.
- **Units with no rocks yet:** `young_lava`, `yardang_ash`, `river_gravel_ridge`, `glacier_ice` fall through to plain basalt. Gap to fill.
- **Ground kits already in the terrain:** gypsum_floor, sulfur_crust, sulfur_rock, red_spherule, spherule_lag, vein_rock, pale_rock, ice_bands; regions Pale layers, Haematite hills, Sulfur cracks, Gypsum chaos; the `silica_spring` sinter mound surprise.
- **Unused Codex art** (`.codex/…/pit_review`):
  - `vein_kit`: pale sulfate exposure, dark magnetic seam, haematite exposure, each with an aim target (science only, or science then resource).
  - `ore_kit`: haematite outcrop and embedded iron meteorite, each with three removable pieces driven by `MHMaterials.pulled`.
  - Collapse, breccia and minerals: breccia pocket, mineralised breakdown face, relict mineral gallery. Its brief already says "possible old spring deposits are a hypothesis the readings can support".

## 2. Three kinds of find

| Tier | What | How you meet it |
|---|---|---|
| **Ground** | Everywhere in its unit; chip any rock or scoop | The unit weights in `unit_rocks`, as now |
| **Exposure** | A vein, seam, crust or lag you can see from a few metres; a few per region | A placed mesh with an aim target (vein/ore kits), or a ground kit patch |
| **Named find** | One of a kind, authored, with its own Journal page and often a Heart or life lead | A set piece: the sulfur field, the spring mound, the leopard-spot bed |

## 3. The palette

Columns: **where** (geology unit, region), **in the field** (what you see before the Lab), **in the Lab** (which existing game shows it, and what it shows), **for** (science, resource, story, Heart). S = specimen, B = bulk.

### Water story

**1. Gypsum and other sulfate veins** · S + B · *fact*
- **Real:** Opportunity's "Homestake" gypsum vein (2011); white calcium-sulfate veins all over Gale's Mount Sharp; the sulfate layer Curiosity is crossing now, with its boxwork ridges and groundwater nodules (2025).
- **Where:** `canyon_layers`, `mound_sulfates`, `crater_lakebed`; Gypsum chaos and Pale layers regions. Exposure: the vein kit's pale sulfate face.
- **Field:** bright white veins cutting across layers; raised boxwork ridges.
- **Lab:** microscope: fibrous grains, low colours; spectrometer: dips at 1.75 and 1.9 µm; oven: water off below 200 °C.
- **For:** veins that cut layers mean water moved through cracks after the rock formed (a Journal page). **Bulk:** gypsum is about 20 % water by weight; bake it and you get water where there's no ice, and plaster (real ISRU idea, not done on Mars).

**2. Jarosite** · S · *fact*
- **Real:** Opportunity's Mössbauer found it at Eagle crater, Meridiani (2004): it only forms in acidic water.
- **Where:** `mound_sulfates`, `yardang_ash` edges; Pale layers.
- **Field:** a mustard-yellow-brown dusting in fine layers, easy to mistake for sulfur.
- **Lab:** spectrometer: a sharp dip at 2.27 µm; oven: water near 400 °C, then sulfur dioxide (SO₂) hot.
- **For:** a twist in the water story: the water here was acid, a hard place for life. Points the player to look elsewhere (the clays) for kinder water.

**3. Haematite "blueberries"** · S + B · *fact* (exists as `hematite`)
- **Real:** Opportunity, Meridiani (2004): grey haematite spherules weathered out of sulfate sandstone.
- **Where:** `canyon_layers`, `mound_sulfates`, lag on flats; Haematite hills (spherule lag kit). Exposure: ore kit outcrop.
- **Lab:** microscope: concentric rings in the cut sphere; spectrometer: grey haematite read.
- **For:** already the iron ore. New: a *specimen* blueberry (whole sphere, display case), and the Journal tie to water soaking through sand.

**4. Clays (smectites) and mudstone** · S · *fact* (exists as `clay`, `mudstone`)
- **Real:** Curiosity's Yellowknife Bay mudstone (2013), an old lake that could have supported life; Fe/Mg clays from orbit at Mawrth and Jezero's delta.
- **Where:** `delta_clays`, `crater_lakebed`.
- **Lab:** split the one `clay` card into two real kinds: **Fe/Mg smectite** (dip at 2.29 µm: neutral water, gentle) and **Al clay** (2.21 µm: water that leached the rock longer). Microscope: the fine dull haze, as now.
- **For:** the best ground for organics; leads to #12 and #13.

**5. Carbonates** · S · *fact*
- **Real:** Spirit's "Comanche" outcrop (2010); Jezero's olivine-carbonate rocks (Perseverance); siderite, an iron carbonate, 5–10 % of sulfate rocks Curiosity drilled (Science, April 2025), which may be where Mars's old thick air went.
- **Where:** siderite in `canyon_layers`/`mound_sulfates`; magnesium carbonate with olivine in `ejecta_breccia` and `mesa_caprock`.
- **Field:** hard to see; dull pale rinds. You find them mostly by reading.
- **Lab:** spectrometer: twin dips at 2.3 and 2.5 µm; **oven: the temperature the CO₂ comes off says which carbonate** (siderite lowest, about 450–550 °C; magnesium middle; calcium hottest). That is exactly how Curiosity's SAM reads them.
- **For:** the climate story: "where did the air go?" A good oven puzzle with no new controls.

**6. Chloride salt flats** · S · *fact*
- **Real:** about 200 (2008), later about 640 (2010) chloride deposits in the southern highlands, found by THEMIS from orbit, often in basins where channels end: old salt pans, 3.5–3.9 billion years old.
- **Where:** low floor of `crater_lakebed`; the existing `perchlorate_crust`/`mineral_crust` kits become a proper salt pan with polygon cracks.
- **Field:** a flat, bright, cracked crust in a hollow.
- **Lab:** **the spectrometer shows almost nothing** (chlorides are bland in near-infrared; that's real, they were found in thermal infrared). You name it by its blankness plus cubic grains under the microscope and an oven that gives off nothing. A good "read the absence" puzzle.
- **For:** the last water to evaporate in a basin; salt preserves organics well (a lead to the life thread).

**7. Manganese oxides** · S · *fact*, cause unknown
- **Real:** Curiosity's ChemCam: dark manganese-rich fracture fills at the Kimberley (2016), and lake-shore sandstone with up to 45 % manganese oxide (2024). On Earth that needs free oxygen, often helped by microbes; how it formed on Mars is not known.
- **Where:** `river_gravel_ridge`, the shore edge of `crater_lakebed` and `delta_clays`.
- **Field:** black coatings and fills in cracks.
- **Lab:** oven: oxygen off near 500 °C **with no chlorine beside it**. Perchlorate gives oxygen *and* HCl. Telling them apart is a real SAM trick, and it adds one gas trace (HCl, mass 36).
- **For:** an open question in the Journal ("oxygen in old water? from what?"), handled carefully: not a life claim.

### Fire, deep rock and the Heart

**8. Olivine-rich basalt and serpentine** · S · olivine *fact*; serpentine *fact from orbit*; link to the Heart *hypothesis*
- **Real:** Jezero's Séítah: millimetre olivine crystals settled from slow-cooling magma (Perseverance, 2023); serpentine seen from orbit at Nili Fossae. Warm water turning olivine to serpentine also makes magnetite and hydrogen.
- **Where:** olivine in `young_lava`, `ejecta_breccia`, `mesa_caprock` (green-black sand in places); serpentine only near the Heart's cracks.
- **Lab:** microscope: olivine's bright shifting colours (exists); serpentine: fine fibres, low colours; spectrometer: olivine's broad 1 µm dip, serpentine's 2.32 µm.
- **For:** fresh olivine means the rock stayed dry since it formed. Serpentine says warm water ran through the deep rock, and its magnetite is one *proposed* source of Mars's crustal magnetism: a Heart clue, labelled as a hypothesis.

**9. Pure sulfur stones** · S + B · *fact*, cause unknown
- **Real:** Gediz Vallis, May 2024: Curiosity drove over a rock that split open to show yellow crystals of pure sulfur, the first elemental sulfur found on Mars, in a field of bright stones. NASA: "It shouldn't be there, so now we have to explain it."
- **Where:** the Sulfur cracks region (exists as a kit and `sulfur`); a **named find**: a field of pale stones that **crack under the rover's wheels or a boot** to show yellow inside.
- **Lab:** spectrometer: sulfur's own read; oven: melts and comes off at low heat, SO₂ trace.
- **For:** the striking set piece. The Journal keeps it unexplained, with the hypotheses (old volcanic or hot-spring activity) offered as hypotheses; it nudges toward the Heart's heat. **Bulk:** sulfur concrete (sulfur melted with regolith; studied as a Mars building material), a print stock that needs no water.

**10. Opaline silica (spring sinter)** · S · *fact*; hot-spring origin *favoured interpretation*; textures *potential biosignature*
- **Real:** Spirit's broken wheel churned up near-pure silica at Home Plate (2007); nodules beside it match hot-spring channels at El Tatio, Chile; Ruff & Farmer (2016) call the finger-like textures a potential biosignature they can neither prove nor disprove.
- **Where:** the existing `silica_spring` sinter mound (named find), plus the Codex relict mineral gallery underground.
- **Field:** pale knobbly "cauliflower" nodules.
- **Lab:** **a trap worth keeping:** under the microscope silica stays black at every angle, like volcanic glass. Only the spectrometer (water dips at 1.4 and 1.9 µm, broad 2.2 µm) says it's opal, not glass.
- **For:** the master design already says the young magma pocket fed hot springs behind the life find. This is that place. Heart thread and life thread meet here.

**11. Magnetised rock** · S · magnetite *fact*; the Heart *game fiction, built on real hypotheses*
- Exists as `magnetic_vein` and the vein kit's dark magnetic seam. Add the open science: which mineral carries Mars's crustal magnetism (magnetite, pyrrhotite or haematite) is unsettled. The game's answer is the Heart; the Journal says scientists argue about it.

### Life questions and visitors

**12. Organics in mudstone** · S · *fact*; source *unknown*
- **Real:** Curiosity found chlorinated organics (2014), thiophenes (2018), and in March 2025 the largest yet, decane, undecane and dodecane, in the Cumberland mudstone, possibly pieces of fatty acids. NASA: no way to confirm their source; not a sign of life by itself.
- **Where:** `crater_lakebed` and `delta_clays` mudstone, best under salt or sulfate.
- **Lab:** oven: a faint organic trace (exists for tube ice), with perchlorate burning some to CO₂ and chlorobenzene. Slow ramp to catch it.
- **For:** a life-thread lead every time; always worded "not life, not on its own".

**13. Leopard spots** · S · *potential biosignature*, labelled so
- **Real:** Perseverance's Cheyava Falls rock (sample "Sapphire Canyon", Nature, Sept 2025): pale spots with dark rims of vivianite (iron phosphate) and greigite (iron sulfide). On Earth that pair often forms where microbes eat organic matter. NASA: needs more study; a sample return would settle it.
- **Where:** one named bed in `delta_clays`.
- **Lab:** microscope: the rim grains; spectrometer: phosphate; oven: organics. Everything points the same way and still doesn't prove it.
- **For:** the deepest life-thread find. It stays an open question in the Journal; the player can seal the sample for the crew to take home.

**14. Meteorites** · S + B · *fact*
- **Real:** Opportunity's "Heat Shield Rock" (2005), the first meteorite found on another planet, 93 % iron, 7 % nickel; Block Island and others; Curiosity's "Lebanon" and "Egg Rock".
- **Where:** dark on pale ground: `ice_mantle`, `plains_basalt`, `dune_sand` (rare).
- **Kinds:** iron (exists, bulk metal ×0.8, ore kit with depletion stages) and **stony** (specimen only: chondrules, small round grains under the microscope; olivine and pyroxene in the spectrum).
- **For:** a rare surprise, a bit of iron, and a Journal page: a visitor older than Mars's rocks.

## 4. What the Lab needs (no new games)

| Instrument | New inputs |
|---|---|
| Microscope | Grains: gypsum (fibrous, low colours), carbonate (strong colours that "twinkle" as the polariser turns), salt (cubes, black: isotropic), opal (black like glass), serpentine (fibres), chondrules |
| Spectrometer | Reference cards: jarosite, opal, Fe/Mg clay, Al clay, siderite, Mg-carbonate, chloride (flat), serpentine, Mn-oxide (dark, flat), phosphate |
| Oven | Two more traces, both on real SAM: **SO₂ (mass 64)** for sulfates and sulfur, **HCl (mass 36)** to tell perchlorate's oxygen from manganese oxide's. CO₂ temperature names the carbonate |
| Core reader | Sulfate layers and veins in `canyon_layers` (layered already) |

## 5. Bulk materials (offered; not chosen, see §6)

Only where real ISRU work exists. Each would be a new pull like haematite (10 kg, three per exposure, identified in the Lab first). **Kept here for later; none is built now.**
- **Gypsum → water + plaster:** water where there's no ice; plaster for interior finishes.
- **Sulfur → sulfur concrete:** print stock with no water needed.
- **Perchlorate → oxygen candles:** perchlorate washed out of soil is gathered, not thrown away; the ISS's backup oxygen generators burn lithium perchlorate. A reserve before blackout (fits "survival not a sim").
- **Clay → fired brick/ceramic:** for kilns and shielding.

## 6. Choices (30 Nov)

- **All fourteen finds in §3 go in:** every water-story find (sulfates and jarosite, clays and carbonates, salt flats, manganese oxide) and every Heart and visitor find (sulfur stones, silica sinter, olivine and serpentine, stony meteorites as well as iron), plus organics and the leopard spots.
- **Liberties are welcome, Andy Weir style.** The user: real science first, but the story may veer into things that are plausible and unproven. All four candidates in §8 are in. Each is labelled in the game as a hypothesis the player is testing, never a fact.
- **The player has to understand it to feel it.** The user: the average player knows nothing about this, so the game builds their understanding honestly, so that the late finds land as "holy sh…". §7 is the plan for that, and it is as important as the finds.
- **Bulk materials: iron only for now.** Haematite and iron meteorites stay the only rock you haul. Every new find is a discovery: the display case, the Journal, leads and the story. §5's uses stay on file in case a mechanic needs one later.
- **Biosignatures: parked.** The user is open to a Weir-style liberty or an ending in the spirit of *2010*'s Europa ("all these worlds are yours, except…"), and to resolving it late or leaving it open, but what the biosignature *is* in the end is a decision for a later talk. Until then, everything is worded as NASA words it: "potential biosignature, needs more study". Nothing built now may close that door.
- **First to build: the water story** (§9).

## 7. Building the player's understanding

The problem: a player who doesn't know what gypsum is won't care that it's in a vein. The fix is a **ladder of ideas**: each find teaches one plain idea, and later finds only mean something because of the ideas below them. By the time the player reaches the Heart's finds, they hold every idea needed to feel them.

### The ladder

| Rung | Taught by | The idea, in the game's words |
|---|---|---|
| 1 | Ice, perchlorate (exists) | "Mars has water, frozen; its soil is salty with a bleach-like salt." |
| 2 | Gypsum veins | "Water once ran through cracks in this rock and left minerals behind as it dried." |
| 3 | Jarosite | "Not all water is kind. This water was acid, like battery acid." |
| 4 | Clays | "This water was gentle, more like a pond. Gentle water is the kind life needs." |
| 5 | Salt flats | "The last water in a basin dried up here. Salt keeps things it covers." |
| 6 | Carbonates | "Air plus water turns into rock. Mars's thick air may be locked in stone." |
| 7 | Organics | "Carbon chemistry: life's building blocks, but rocks can make them too." |
| 8 | Olivine | "This green crystal falls apart in water. Where it's fresh, it's been dry ever since." |
| 9 | Manganese oxide | "This needs free oxygen in the water to form. Where did the oxygen come from?" |
| 10 | Serpentine | "Warm water deep in the rock turned olivine to this, and made magnetite and hydrogen as it did." |
| 11 | Silica sinter | "Hot springs, at the surface. On Earth, every hot spring is full of life." |
| 12 | Sulfur stones | "Pure sulfur shouldn't be here at all. Something hot did this." |
| Top | §8 finds near the Heart | Methane, magnetite chains, a wet seep: every idea above comes together |

Ordering is loose. The Reach is open, so a player may chip serpentine before they've seen a clay. The ladder is about **meaning**, not gating.

### How each idea is taught

- **One idea per find.** Each find's Journal page has three parts, in the style of the 29 Nov lab report (pictures, few words): **what it is** (a photo-real close-up and one line), **what it means** (the rung's idea, one sentence, with a simple drawing: water in a crack, acid vs pond), and **what it makes you wonder** (a question that points to the next rung).
- **Hear it, then see it.** A crew voice says the idea in passing, before or as the player meets it (orbiter crew carry the stories; Castle's radio). It's a person being interested, not a lesson: "Gypsum? That's water's handwriting." The Notes (inner voice) then wonder about it in first person, hedged.
- **The Lab shows, not tells.** The microscope and spectrometer pictures *are* the explanation: the acid dip beside the pond dip; the black grain that turns out not to be glass. The read's words name the idea plainly.
- **A "story so far" page in the Journal.** One drawing of the Reach's history as the player has pieced it together: lava, then water (acid here, gentle there), then drying, then cold. Each find fills a panel. Panels the player hasn't earned stay blank with a question mark, so the gaps pull them on.
- **Callbacks make the click.** When a late find depends on an earlier idea, its read *names* the earlier find: "Hydrogen, like the serpentine made. And carbon dioxide, like the carbonates hold. Put those together, warm, and you get methane." That is the "holy sh…" moment: the player realises they already knew enough to understand it.
- **If a later find comes first,** the read says what's missing: "Something odd here. I'd need to know what made the [X] to make sense of it." It logs a lead to the find that teaches that rung.

## 8. Plausible but unproven (Weir-style, all four in)

Each stands on real science, and the step from real to game is named. In the game, each is a **hypothesis the player is testing**, and its reads stay honest: they point, they don't prove. They sit near the Heart and are the top of the ladder.

**W1. Impact glass with ancient air** · after carbonates (rung 6)
- **Real:** gas trapped in shock glass in the Mars meteorite EETA79001 matched Viking's measurements of Mars's air: that's how we know some meteorites come from Mars. Impact glass deposits have been seen from orbit (CRISM).
- **The liberty:** glass beads in old crater ejecta (`ejecta_breccia`) that sealed bubbles of the air of their day.
- **Lab:** microscope: glass beads with tiny bubbles; oven: a sharp burst of gas when a bead cracks; the burst's size reads as the air's thickness then.
- **Payoff:** "Mars's air was many times thicker when this crater formed." It answers the carbonates' question with a number.

**W2. Magnetite chains** · after serpentine (rung 10)
- **Real:** in 1996 NASA scientists reported chains of tiny magnetite crystals in the Mars meteorite ALH84001, like those some bacteria make on Earth. It is still argued over; most scientists think rock chemistry can explain them.
- **The liberty:** the same chains in carbonate from the serpentine zone near the Heart.
- **Lab:** microscope at its highest power; a new view: neat chains of equal crystals, unlike the jumble serpentine makes.
- **Payoff:** life and the Heart's magnetism in one grain. The read stays split: "Bacteria make chains like these. So, maybe, can rock. I can't tell which."

**W3. A crack that breathes methane at night** · after serpentine and carbonates
- **Real:** Curiosity measured methane in Gale crater, low in the background and spiking at times; it seems to rise at night. Its source is unknown. Warm water on olivine (serpentine) makes hydrogen, and hydrogen with carbon dioxide can make methane without life. Microbes on Earth make it too.
- **The liberty:** one fissure near the Heart that exhales methane after dark.
- **Field:** a gas reading that only shows at night, so the player has to come back after sundown (a reason to be out at night).
- **Lab:** a real life test: the carbon isotope ratio. Life prefers light carbon. The read lands right on the line between the two.
- **Payoff:** the clearest "rock or life?" question in the game, and the player holds both answers from rungs 6 and 10.

**W4. A warm brine seep** · the top rung
- **Real:** perchlorate brines stay liquid far below water's freezing point (lab work; possible droplets on Phoenix's leg). The dark streaks once hoped to be flowing water now look mostly dry.
- **The liberty:** deep in a crack, the Heart's heat keeps a thin film of brine liquid: the only liquid water in the Reach, today.
- **Field:** a dark wet sheen on a cave wall that a headlamp picks up, cold in the air but warm in the rock.
- **Lab:** oven: water and perchlorate; the sample also carries everything from rungs 4–12.
- **Payoff:** liquid water now, warm rock, chemistry life could use. What's in it is the parked biosignature decision (§6).

## 9. Build order

1. **Water story (chosen first).**
   - **Data:** new rock types and discoveries in `data/discoveries.json` (jarosite, Fe/Mg and Al clay, siderite, Mg-carbonate, chloride, manganese oxide), with unit weights; fill the four empty units (`young_lava`: fresh basalt, olivine, vesicular; `yardang_ash`: jarosite, sandstone, dusty; `river_gravel_ridge`: conglomerate, sandstone, manganese, haematite; `glacier_ice`: dusty, basalt and meteorites melting out at the toe, as meteorites gather on Antarctic ice).
   - **Lab:** the §4 additions these need: grains (gypsum, carbonate, salt cubes), reference cards, and the SO₂ and HCl oven traces.
   - **Place:** the vein kit's pale sulfate face in Pale layers and Gypsum chaos; a salt pan in the lakebed from the existing crust kits; black manganese fills on the river ridge.
   - **Teach:** Journal pages in the three-part form for rungs 2–9, the "story so far" page, and crew lines.
2. **Heart and set pieces:** sulfur stone field, silica spring, olivine and serpentine, stony meteorites, organics and leopard spots (wording held at "potential", §6).
3. **The four §8 finds** near the Heart, once the biosignature talk has been had.
4. **Later, if a mechanic needs it:** a bulk use from §5.

Each step is shown to the user before the next.

## 10. Sources

- Sulfur at Gediz Vallis: [NASA, July 2024](https://www.nasa.gov/missions/mars-science-laboratory/curiosity-rover/nasas-curiosity-rover-discovers-a-surprise-in-a-martian-rock); [JPL](https://www.jpl.nasa.gov/news/nasas-curiosity-rover-discovers-a-surprise-in-a-martian-rock/)
- Leopard spots: [NASA, Sept 2025](https://nasa.gov/news-release/nasa-says-mars-rover-discovered-potential-biosignature-last-year); [JPL](https://www.jpl.nasa.gov/news/nasa-says-mars-rover-discovered-potential-biosignature-last-year/)
- Siderite: [JPL, April 2025](https://www.jpl.nasa.gov/news/nasas-curiosity-rover-may-have-solved-mars-missing-carbonate-mystery); [UChicago](https://news.uchicago.edu/story/nasas-curiosity-rover-finds-evidence-long-ago-co2-atmosphere-mars) (Tutolo et al., Science 388:292)
- Largest organics: [JPL, March 2025](https://www.jpl.nasa.gov/news/nasas-curiosity-rover-detects-largest-organic-molecules-found-on-mars/); [NASA SVS](https://svs.gsfc.nasa.gov/14808/)
- Manganese oxide: [LANL, May 2024](https://www.lanl.gov/media/news/0501-ancient-mars); [Lanza et al. 2016](https://authors.library.caltech.edu/91176/1/Lanza_et_al-2016-Geophysical_Research_Letters.pdf)
- Opaline silica: [USGS: hydrothermal deposits](https://www.usgs.gov/media/images/hydrothermal-deposits-mars); [Ruff & Farmer 2016 (PMC)](https://pmc.ncbi.nlm.nih.gov/articles/PMC5473637); [NASA: wheel churns up bright soil](https://science.nasa.gov/resource/rovers-wheel-churns-up-bright-martian-soil/)
- Chlorides: [Osterloo et al. 2010 (ADS)](https://ui.adsabs.harvard.edu/abs/2010JGRE..11510012O); [JPL 2008](https://www.jpl.nasa.gov/news/nasa-mission-finds-new-clues-to-guide-search-for-life-on-mars)
- Meteorite: [JPL: iron meteorite](https://www.jpl.nasa.gov/news/opportunity-rover-finds-an-iron-meteorite-on-mars/); [NTRS: later iron meteorites](https://ntrs.nasa.gov/citations/20100003417)
- Crustal magnetism carriers: [AGU 2019 abstract](https://ui.adsabs.harvard.edu/abs/2019AGUFMGP31A..05A); [Rochette et al. 2005](https://adsabs.harvard.edu/pdf/2005M%26PS...40..529R)
- Séítah olivine: [Beyssac et al. 2023 (NTRS)](https://ntrs.nasa.gov/citations/20230016432); [Carbonated ultramafic rocks, 2025](https://pubmed.ncbi.nlm.nih.gov/41405541/)
- Boxwork and sulfate layer: [NASA, 2025](https://www.nasa.gov/missions/mars-science-laboratory/curiosity-rover/nasas-curiosity-mars-rover-starts-unpacking-boxwork-formations)
- Jarosite at Meridiani: Klingelhöfer et al. 2004, Science 306:1740 (from memory; not re-checked online this session).
- Plausible-but-unproven finds (§8), background: Bogard & Johnson 1983 (EETA79001 trapped Mars air); McKay et al. 1996 (ALH84001); Webster et al. 2015/2018 and Moores et al. 2019 (Gale methane); Cannon & Mustard 2015 (impact glass from orbit). From memory; not re-checked online this session.
