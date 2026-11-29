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
- The stop's track ends 74 tiles from the ring centre ("->1 T short" + "T4 2way stop 1").
  Where that end goes is the station rule below.

## Where a station goes (room for all five platforms)

Steve grows a station by stamping "T4 2way stop 2", "2a", "3" and "3a" next to "stop 1"
(measured from `tools/blueprints/6..10.lua`). Each is the same 50-tile dead end, branching off
stop 1's line in the first 20 tiles and then running parallel, 4 or 8 tiles to either side:

| Blueprint | Line offset | Stop offset |
|---|---|---|
| stop 1 | 0 | +2 |
| stop 2 / 2a | +4 / -4 | +6 / -2 |
| stop 3 / 3a | +8 / -8 | +10 / -6 |

Offsets are sideways from stop 1's line; **+ is the stop side, the right of travel** into the
stop. So the five platforms need a band from -10 to +12 sideways over the **last 30 tiles**
before the track end (narrower further back), and every stop must be in the site's catchment
(the mod links a stop within `radius + 1` of the site centre). **Never end the track at the
site centre**: the town's houses then sit in that band (Pineford, Kingsworth and Coldham were
built that way on 2026-11-29 and had to be moved out the same day, with Ravenworth, whose stop
ran beside the factory). Steve may also build stations by hand (Highmouth: three platforms of
his own with Site signals and a decider); leave those alone.

- **Towns:** buildings fill an 8×8 grid of 3×3 plots at offsets ±5/9/13/17, covering -18..+19
  from the centre on each axis (a plot at offset o covers o-1 .. o+2). End the track just
  **outside** the grid on the approach side: **21 tiles** out when arriving from the east or
  south, **20 or 21** from the west or north. Put stop 1's line 1 to 3 tiles to the *left* of
  travel from the town's centre line (odd tiles, since the ring centre is odd), so the five
  stops straddle the centre at most 9 tiles off. Then all five are within 23 of the centre
  (a new town's radius is 22, +1 to link). Further out works only once the ring has grown
  (radius 25 allows about 24). The town then keeps all 64 plots and the platforms sit in
  the free band between the houses and the ring.
- **Industries** (radius 18, so stops within 19): end the track 2 tiles past the site
  buildings' bounding box (measure it; drills and furnaces reach about 8 from the centre), and
  no further than **16** from the centre with the line within a tile or two of the centre.
  Usually that's 10 to 16.
- The ring centre is then the track end + 74 back along the approach, which must land on odd,
  odd. Pick the end distance from the ranges above that gives an odd ring coordinate.
- `run.ps1 -Action plan` (or `check`, which draws nothing) prints for every stop 1: the track
  end's distance from the centre, how many of the five stops are in the catchment, site
  buildings in the band, and for towns how many of the 64 plots the band takes. A site building
  in the band or a stop outside the catchment is a PROBLEM and stops the build.
  `routes/stations-check.lua` lists every station of the current game (2026-11-29) for a quick check.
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
3. **Avoid water where a sensible detour does it** (Steve, 2026-11-29, replacing his earlier
   "build straight over water"). It's a judgment call:
   - Before choosing the corners, look at the corridor: `.\tools\route\map.ps1 -X0 -Y0 -X1
     -Y1 [-Step 8]` draws water, track, roundabouts, stops and sites, and `.\tools\fd-rcon.ps1
     -File tools\route\rings.lua` lists every roundabout's free sides.
   - **Fine as it is:** a little water (a creek, the corner of a pond; as a rough guide under
     about 100 tiles, or landfill under about a quarter of the route's cost), or an obvious
     straight line where going round would be much longer.
   - **Go round:** a leg or roundabout that crosses a lake when an L the other way round, a
     corner before the lake, or a staircase of a couple of turns stays dry. Take it when it is
     at most about a third longer and saves most of the water. Never put a roundabout in a lake
     if a dry spot nearby works: one ring is about 600 tiles (about $150k) of landfill.
   - The plan's `water tiles by part` line says which leg or ring the landfill is for. If it's
     big, move that part and plan again.
   - Worked example: Fairgate coal (694,765) was built east from Coldham along y = 609 into a
     lake (1,220 tiles, $305k of a $335k route). Turning south at (607,609) and coming in from
     the west on y = 763 is about as long (408 against 414 tiles) and needs no landfill ($20k).
   Landfill costs $250 a tile and trees and rocks $10 each; the builder handles both
   automatically.
4. At the destination, run the artery into a roundabout on the town's street line, then
   "->1 T short" + "T4 2way stop 1" towards the centre, ending at the edge of the town as in
   "Where a station goes", not at the centre. The mod names the stop `[passengers-N] unload`
   by itself.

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
