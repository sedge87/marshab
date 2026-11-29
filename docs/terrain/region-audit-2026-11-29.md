# Region audit, 29 Nov 2026

Eye-level shots (`tools/terrain_views.gd`, `hud=off`, 15:30 light) in `docs/terrain/audit-2026-11-29/`. All 18 were taken; I looked at 10 closely (the six areas' shots marked below plus `glacier`, `chaos`, `fissure`, `boulders`). The other eight are in the folder but I have not scored them.

**Limits of this audit.** The `audit_*` views stand at each area's centre point, not at a chosen scenic spot. Several landed against a wall or on a slope (haematite, sulfur, gypsum, pale layers), so they show how the ground looks up close, not the area's best view. One time of day only, and no props, wrecks or sound were judged. Scores are my reading of the pictures and are meant to be argued with.

Scores 0-3: **S**ilhouette (recognisable from afar), **G**round kit (rocks, surface variety), **L**ight and sky, **R**eason to go (not judgeable from a still), **T**races and scale.

| Area | Shot | S | G | L | T | What I saw |
|---|---|---|---|---|---|---|
| Black sands | `audit_black_sands_a` | 2 | 1 | 1 | 0 | Soft dunes with fine ripples, good sense of scale. But one brown, no rocks at all, and not black. Sky is the same pink-beige as everywhere. |
| Ice country | `audit_ice_country_a`, `glacier` | 2 | 2 | 1 | 0 | Cracked pale ground with white patches reads as ice-rich and is the most distinct area. The crack pattern repeats everywhere and there is nothing to stand out against. |
| Pale layers | `audit_pale_layers_b` | 1 | 1 | 1 | 0 | A large smooth slab with a few cracks; the face is stretched and smeared at the top edge. The area's "pale" does not show: it is orange-brown. |
| Haematite hills | `audit_haematite_a` | 0 | 1 | 1 | 0 | Close ground only, with visible texture stretching on steep faces. No purple-grey. |
| Sulfur cracks | `audit_sulfur_a` | 1 | 1 | 1 | 0 | Tall vertical wall columns look like wood grain (stretched texture). No yellow. |
| Gypsum chaos | `audit_gypsum_b`, `chaos` | 1 | 1 | 1 | 0 | `chaos` is the best shot: layered block walls and rubble spikes. Close-up, the ground is dark cracked brown with no white. |
| (other) | `boulders` | 2 | 2 | 1 | 1 | Red sand, scattered grey rocks, dark patches, layered cliffs and a far pinnacle. The most "Mars"-looking and the most varied. |
| (other) | `fissure` | 2 | 2 | 1 | 0 | Pebble slope plus a far scarp; good depth, but it is the same orange as the rest. |

## Findings

1. **The six areas do not look like six places.** The area tints are too weak: black, pale, purple-grey, yellow and white all read as orange-brown at eye level. This is the biggest gap and the cheapest to test: stronger palette values.
2. **Rocks are rare.** Only `boulders` has loose rocks in view. Most shots are ground texture and nothing standing on it, so there is no scale and no variety.
3. **The ground texture repeats.** The same polygon-crack pattern appears in the ice country, haematite, sulfur and chaos. Each area needs its own surface (ripples, pebbles, flakes, salt crust, frost).
4. **(Looked into 29 Nov: it is the terrain shape, not the texture.** Terrain3D's side projection is already on (`projection_enabled = true`) and in this version it is fixed: it projects faces steeper than 45 degrees from the side, snapped to 45-degree directions, with no setting to change. A lower threshold was tried and made no difference. The streaks are near-vertical, comb-like faces in the heightmap itself (the fissure walls, terrace risers). The real fix is in the generator's cliff and fissure carving, or rock meshes over the worst walls. **Source found:** `carve_fissures` in `tools/generate_region.py` cuts every fissure wall over a run of only 3 m (`wall_run = 3.0`), however deep it is. A fissure 50-90 m deep therefore has walls at about 86-88 degrees, a single grid step, so no texture can sit on them. Not yet changed.) **Texture stretching on steep faces** (pale layers, haematite, sulfur) looks like wood grain or smearing. This is a believability bug, not a style choice. It probably needs triplanar mapping on steep terrain faces, as the rock shader already has.
5. **The sky and light are the same everywhere.** One beige sky at one hour. Per-area haze exists but the colour barely changes.
6. **Long views are the strength.** The `boulders`, `chaos` and `glacier` shots have layered mesas, far pinnacles and good depth. Keep that.
7. **Nothing human or alive-looking** (tracks, wrecks, cairns) in any shot. Not scored as a defect yet, since props were not part of what the generator puts in these views.

## Suggested order for the identity pass

1. Strong, distinct palettes per area, plus per-area ground textures (findings 1 and 3).
2. Fix steep-face texture stretching (finding 4).
3. Per-area rock and pebble sets using the existing rock paths (finding 2).
4. Per-area sky and light (finding 5), then reasons to go and traces.
