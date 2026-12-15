# Thermal lens (6 Dec: talked through and built; see "As built" at the end)

## Why
Caves were cut from the Signal lens: a radio can't hear a cave. The real way cave skylights were found on Mars is thermal. Mars Odyssey's THEMIS camera picked out the "Seven Sisters" pits on Arsia Mons because a hole into a cave barely changes temperature through the sol: it looks warmer than the ground around it at night and cooler by day.

A thermal lens on the slate gives us that discovery, honestly, and does a few other real jobs too.

## What it would show (all real effects)
1. **Cave mouths and skylights.** At night they're warm spots in a cold plain, and by day they're cool spots. From a high place at night, you'd see the tube's skylights as a dotted line. This is the main payoff.
2. **Bare rock vs dust (thermal inertia).** Rock holds the day's heat into the evening while dust drops fast. After sunset, outcrops glow, which helps you find the hammer's rock.
3. **Ice under thin cover.** The ground over shallow ice stays cold in the afternoon (on the ice mantle and by the glacier), so it marks where to core.
4. **Heat leaks from your own base.** A worn seal or a hull patch shows as a warm streak on the outside, which ties into power + hull life support.
5. **Machines and vehicles.** A running robot or the HabRover is warm. A dead wreck is not, so it tells you whether something's alive.

## How it plays
- It's one more lens on the wheel. The feed turns false colour (cold dark blue through to warm amber) with a temperature strip and the reading at the aim mark.
- **Time of sol matters, as it really does.** Contrast is best before dawn and after dusk. Around mid-morning and late afternoon is the "crossover", when rock and dust read the same and the picture goes flat. Nights get a reason to be out: a short night walk to a high place to look for warm dots.
- The same above/below arrow as Signal works for a warm spot you're aimed at.
- It stays a hint, never a marker: you see a warm dot and decide whether it's worth the walk. E could mark its bearing on the compass, as Signal does.

## Pieces to build
- **A lens view:** the slate camera feed with a thermal post-process. We don't simulate real heat. Each thing gets a temperature from rules:
  - the ground's geology unit (inertia) and the hour;
  - cave mouths and skylights as fixed-temperature spots (from MHCaves);
  - outcrops as rock;
  - ice-mantle and glacier cells cold in the afternoon;
  - base hull wear as a warm streak;
  - running machines as warm.
- **A lens strip:** a temperature scale, the reading at the aim, the crossover warning ("FLAT: WAIT FOR DUSK").
- **An unlock:** probably a bench part (a microbolometer core) from a found file, like the demodulator.

## Questions for the user
1. **How you get it:** a bench part from a found file (which stop?), or something you start with?
2. **Which jobs:** all five, or caves and outcrops first, then ice and base leaks later?
3. **The crossover:** is a flat picture at mid-morning and late afternoon a fun limit, or just annoying?
4. **Night:** should the night walk to find warm dots be pushed (a thought, a Castle line), or left for players to discover?

## Answers (6 Dec)
1. **How you get it:** a bench part, the slate thermal core (copper 2, silica 2, magnetite 1, made once). Its file is on s05's drive. s05 is the survey rover that points you at the tube.
2. **Jobs:** caves and skylights, outcrops after dusk, and ice under thin cover. The user also wanted warm spots and the heart, which became **the heart's faint warm cracks**. Base leaks and live machines are left for later.
3. **Crossover:** kept, softened. It isn't a set rule: rock and dust temperatures simply cross, so contrast fades either side of the crossing. The strip says FLAT · CLEARER BY MIDDAY or FLAT · WAIT FOR DUSK. Caves still show.
4. **Night:** no nudge; it's left to players.
5. **Geysers:** none. Real CO2 jets happen only near the south pole in spring.

## As built
**The rules** (`scripts/thermal.gd`, temperatures in °C): the ground warms towards what the sun gives it (sun up 06:00–18:00) and cools back towards a night floor. Each ground class has its own lag, which stands in for thermal inertia. The table for each class is settled once over five sols.

| Class | Night floor | Sun's best | Lag | Units |
|---|---|---|---|---|
| dust | −100 | 0 | 1.6 h | dunes, yardang ash |
| mixed | −92 | −8 | 3 h | plains, gravels, lakebed, sulfates, clays |
| rock | −75 | −20 | 6 h | caprock, young lava, canyon layers, talus, ejecta, outcrops |
| ice | −100 | −40 | 3 h | ice mantle, glacier |

- **The crossover:** rock and dust cross at about 08:30 and 17:00. Within 5° of each other counts as flat.
- **Caves:** cave air is −55 °C, the sol's mean, all sol, plus up to 40° on the warm floor past the tube's choke. On dusty or mixed ground a hole stands out by 30° or more. On the lava plain's rock, the contrast is honestly smaller: about +12° at night and −11° at noon.
- **The heart's cracks:** six cracks 250 m to about 1.2 km out from the deep's heart point. Each is 160 m long, running back towards the heart, and +5° within about 2 m of the line. They're seen within 40 m: plain at night, about 15% by day.

**The lens:**
- **Unlocking:** it's the fifth slot on the C wheel (the wheel now splits into five). It opens under the new rules once the core is made, and is always open off them.
- **The view:** the feed turns cold false colour. Over it are soft patches for the ground ahead (a fan of 10 bearings × 8 distances out to 160 m, refreshed 4 times a second) and outcrops within 200 m.
- **Cave openings:** mouths and skylights within 1.5 km are drawn as ringed spots, but only when no ground is in the way.
- **The strip:**
  - a −110 to 0 °C scale, with your ground and the aim marked;
  - AIM and GROUND readouts;
  - the flat warning;
  - WARM or COOL SPOT with above or below for the opening you face, within 10°.
- **E** marks the heading on the compass as IR.

**Not done:**
- Base leaks and live machines.
- A model for the core (it's a self-upgrade with no model, like the demodulator).
- Any hand-play: the patch sizes and colours need tuning by eye.
