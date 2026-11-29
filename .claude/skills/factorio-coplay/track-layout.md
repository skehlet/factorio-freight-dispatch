# Track layout practices (Steve's network style)

Written 2026-11-29 while Claude joined Steve's Freight Dispatch multiplayer game and laid
Dunville to Pineford. Applies to Factorio 2.1 base game (no elevated rails). The tooling that
implements this lives in `tools/route/`; how to use it is in `SKILL.md` next to this file.

## The style

- **Trains:** 4 carriages, two-way: locomotive, cargo wagon, cargo wagon, locomotive (one
  engine facing each way). A train is 4 × 7 = **28 tiles**; plan blocks for about 30 to 34.
- **Arteries:** dual one-way tracks, **6 clear tiles between them** (track centres 8 apart),
  **right-hand running** (facing your direction of travel, your track is the right-hand one).
  Signals go on the outer side of each track.
- **Junctions are roundabouts**, never crossings or flat Y/T junctions.
- **Cities are dead-end, single two-way track stops.** A roundabout turns the dual artery
  into one two-way track that runs into town and ends at the stop; trains reverse out.
- Only straight north-south and east-west arteries. Direction changes happen at roundabouts.

## The blueprint kit (book "GOOD")

| Blueprint | What it is | When to use |
|---|---|---|
| Train 3 parallel tracks | Two straight tracks, 8 apart, 34 tiles long, no signals | Artery filler |
| Train3e ->2 T | Roundabout ring (28 across) plus a **long** dual-track exit, 46 tiles from ring centre to tip, with an exit rail signal giving a full train-length block | Default exit |
| Train3e ->2 short | Same ring, **short** dual exit, 24 tiles to tip | When the next roundabout is too close for a train to fit on a long exit |
| Train3e ->1 T short | Same ring with a one-track two-way exit (merges both ring connections to the centre line; one extra straight at the end is unnecessary) | Joins a city stop |
| T4 2way stop 1 (2, 2a, 3, 3a) | 50-tile dead-end single track, stop at the far end, signalled both ways. Variants offset the line by 4 or 8 tiles | City end. Stamps cleanly on the end of "->1 T short" |

**Every roundabout blueprint carries one exit.** For a junction with several exits, stamp the
same blueprint again, rotated, on the same ring centre: the ring overlaps exactly and only the
new exit is added. Example: Maplemouth = "T4 2way stop 1" + "->1 T short" (west, to the stop)
+ "->2 T" (east, the artery). Dunville = two stacked roundabouts 70 apart, joined by
"->2 short" from each.

## Geometry facts (measured)

- Ring centres sit on **odd, odd** tiles. Rotating a blueprint about the ring centre maps the
  ring onto itself; each quarter turn adds 4 to every entity's 16-way direction (8-way for
  straight and half-diagonal rails).
- Long exit tip: centre + 46. Short exit tip: centre + 24. Artery tracks: centre line ± 4.
- The stop's track ends 74 tiles from the ring centre ("->1 T short" + "T4 2way stop 1"), so
  to end the stop at a town centre, put the ring 74 tiles before it on the town's street line.
  Town streets: a 7-tile clear cross through the town centre.
- Minimum ring-centre spacing on one line = tip A + tip B + 2: **94** long-long, **72**
  long-short, **50** short-short. Never closer than 50 in any direction (rings would overlap).
- Artery signals: a pair every **68 tiles** (two parallel-track pieces), the last one at least a
  train length before the next roundabout. Each track's signal sits 5.5 tiles out from the
  centre line on that track's outer side.

## Routing between sites

1. Start from a free side of an existing roundabout near the origin (a long exit if there's
   room), or add one.
2. The usual route is an **L**: one corner roundabout. When the target is far off-axis or the L
   corridor is busy, use a **staircase** of alternating turns to land in the right place.
3. **Build straight over water.** Don't route around lakes. Landfill costs $250 a tile (a
   roundabout in a lake is about $170k), and the builder places it automatically. Trees and
   rocks cost $10 each to clear and are cleared automatically.
4. At the destination, run the artery into a roundabout on the town's street line, then
   "->1 T short" + "T4 2way stop 1" into the centre. The mod names the stop
   `[passengers-N] unload` by itself.

## Crossing existing track

A new route that meets an existing artery becomes a **new roundabout**:

- Remove the existing straight track where the ring goes, stamp the ring with exits for the old
  artery's two directions plus the new ones.
- After every exit there must be room for a whole 4-car train (about 30+ tiles) before the
  next signal or roundabout. If there is, the exit gets a rail signal (the long "->2 T"
  exit does this); if not, use the short exit with chain signals.
- **Choose the crossing point** so every exit has that room: keep away from existing
  roundabouts and the artery signals near them. Plan crossings ahead.
- Intersections are a good way to break up long arteries; in past games they *improved*
  throughput somewhat.
- Never overlap roundabouts; keep at least the short-exit spacing (above) between any two.

## Checklist before building

- All ring centres odd, odd; legs straight; spacing rules met.
- Nothing but trees, rocks, fish and water in the footprint (no site buildings, no foreign track).
- Cost estimate shown and money available.
- Plan drawn on the map for Steve to look at; build only after he says go.
- After building: no ghosts left, a train can path there (`request_train_path`), and a test run
  on a save copy uses the right-hand track in both directions.
