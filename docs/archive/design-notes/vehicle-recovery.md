# Vehicle recovery: always a way home (24 Nov 2026)

The playtest problem: early on there's no Garage. A crashed buggy with no spares kits had no way home: the old tow only went to a Garage.

The rule now: **every way a vehicle can get stuck has at least one option you can use at the time, and the game says which.** The wreck's prompt lists them. As built in `scripts/crew_rover.gd`, tested by `tests/vehicle_recovery_test.gd`.

## The cases

| What happened | Your options | Notes |
|---|---|---|
| **Crashed** (a hard hit, a fall, a roll), spares kits in store | **E: fix it** on the spot (buggy 1 kit, HabRover 2) | As before |
| **Crashed, no spares kits** | **E: splint it with the field repair kit.** It drives at 40% speed until it's fixed properly | New. Each vehicle carries one kit |
| **Crashed, no spares, kit used** | **G beside it: radio GAR-Y for a tow.** Taken to the Garage, or beside your base or the lander if there's no Garage. About 3 km a sol | New: no Garage needed |
| **Crashed and left there** | Walk away. After about 6 game hours with you more than 150 m off, **GAR-Y fetches it by itself** | New. Only crashes you caused count; wrecks found out in the land stay put for you to find |
| **Over a deep drop** (no driving out) | GAR-Y winches it back up to the last firm ground, on its own | As before |
| **Limping** (splinted) | **G beside it with spares kits: fixed for good.** A Garage fixes it free when it docks | New |
| **Battery flat** | It runs on its reserve, then crawls on solar by day. Recall it from a Garage. Charges slowly parked by the lander or your core | As before |
| **Bogged** (sand, ripples) | G: dig it out (hold), or L: lay a traction mat | As before |
| **Wedged on a rock** | R: recover (it lifts and turns it free) | As before |
| **HabRover hull leak** | G: patch kit. The cab is a shelter while it lasts | As before |
| **Worn wheels** (HabRover) | G: spares kit, or the Garage's wheel bench | As before |
| **Out in the open buggy, air running low** | **G beside the buggy: its emergency oxygen bottle** (about 30 minutes) opens when your suit is under 30% | New. Refilled at home |
| **Inside the HabRover, air running low** | Its cab tops your suit up from its batteries | As before |

## The field repair kit (new item)

- **What it is:** a hard case of clamps, ratchet straps, a splint brace and quick-set sealant. It gets a broken vehicle moving, not fixed.
- **Where it is:** one rides in each vehicle (the buggy's glove box, the HabRover's kit locker). Using it on a crash splints the vehicle, and the case is then strapped by the front wheel, visible.
- **The catch:** it limps at 40% of top speed until it's fixed with spares kits or at a Garage.
- **Getting a new one:** a fresh kit is packed whenever the vehicle charges at home (your core, the lander or a Garage), along with the buggy's air bottle.
- **Balance to revisit:** free restocking is generous. It could later be a Print Shop plan (iron and salvage, like spares kits).

### PLACEHOLDER asset

The kit's model is a **placeholder**: a plain orange box (`FieldRepairKit_PLACEHOLDER`, meta `placeholder = field_repair_kit`), strapped by the vehicle's front-left wheel while it limps.

What to make:
- **`field_repair_kit.glb`:** a rugged hard case about 45 × 28 × 30 cm, with a carry handle, two latches and a ratchet strap around it. House style: MHPalette role materials, no lettering.
- **Strapped on (optional):** the same case, opened, with a splint brace clamped to a suspension arm, and straps hanging.
- **The case closed in the glove box (optional):** small, for the cab view.

## Still open
- Should the kit be printable rather than restocked free?
- When a towed wreck arrives beside the base with no spares, it waits there to be fixed. Should GAR-Y say so on the radio?
- The HabRover's kit locker could show how many kits are aboard.
