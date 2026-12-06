# Thermal lens (for discussion, 6 Dec, not built)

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
