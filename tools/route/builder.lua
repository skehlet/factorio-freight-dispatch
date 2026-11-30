-- Claude's route builder for Freight Dispatch. Sent over RCON by run.ps1, which puts
--   local BP = <tools/route/blueprints.lua>   and   local ARGS = {...}
-- in front of this file. It runs as `/sc __freight-dispatch__ ...`, inside the mod's Lua
-- state, and must stay self-contained: nothing here may be left in globals or put
-- functions into storage (a late-joining client would desync).
--
-- Geometry (see .claude/skills/factorio-coplay/track-layout.md): every roundabout is Steve's ring, centred on odd,odd
-- tiles. A blueprint is stamped at a ring centre with an exit direction 0=N 1=E 2=S 3=W.
-- blueprints.lua stores every piece with its exit pointing east, so the stamp rotates by
-- k = dir - 1 clockwise quarter turns: offset (x, y) -> (-y, x) per turn, direction +4.
--
-- ARGS.action:
--   "plan"  -> checks the route, draws it on the map for a while, prints a report
--   "build" -> places ghosts (landfill first) and queues them for the mod to build and charge
-- ARGS.route = { nodes = { {x=, y=, stamps = { {bp, dir}, ... } }, ... },
--                legs = { {from = i, to = j}, ... } }   (legs are straight N-S or E-W)
--   A node with insert = true is a new roundabout cut into an existing artery: stamp exits for
--   both artery directions too; old rails and signals in its footprint are removed on build.
--   route.clear = { {x0, y0, x1, y1, signals_only = true?}, ... } removes old pieces (stops too)
--   in more boxes; with signals_only just the signals. Both keep anything the plan contains.
-- ARGS.signal_every (default 68) rail-signal spacing along artery straights.

local P = rcon and rcon.print or game.print
local surf = game.surfaces.freight or game.surfaces[1]
local force = game.forces.player
local EIGHT = { ["straight-rail"] = true, ["half-diagonal-rail"] = true }
local SIGNAL_EVERY = ARGS.signal_every or 68
local TRAIN = 34 -- a 4-car train is 28 tiles; keep a little slack

local function rot(x, y, k)
  for _ = 1, k % 4 do x, y = -y, x end
  return x, y
end
local function rdir(name, d, k)
  return (d + 4 * k) % (EIGHT[name] and 8 or 16)
end
local DV = { [0] = { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }

local items = {} -- planned entities {name, x, y, d}
local seen = {}
local function add(name, x, y, d)
  local key = name .. "|" .. x .. "|" .. y .. "|" .. d
  if seen[key] then return end
  seen[key] = true
  items[#items + 1] = { name, x, y, d }
end

local function stamp(bpkey, cx, cy, dir)
  local bp = BP[bpkey]
  if not bp then error("unknown blueprint " .. tostring(bpkey)) end
  local k = (dir - 1) % 4
  for _, e in pairs(bp.ents) do
    local x, y = rot(e[2], e[3], k)
    add(e[1], cx + x, cy + y, rdir(e[1], e[4], k))
  end
end

local function tip_of(node, dir)
  for _, s in pairs(node.stamps) do
    if s[2] == dir then
      local t = BP[s[1]].tip
      if not t then error("blueprint " .. s[1] .. " has no double-track exit") end
      return t
    end
  end
  error(("node at %d,%d has no exit facing %d"):format(node.x, node.y, dir))
end

local problems = {}
local function problem(s) problems[#problems + 1] = s end

-- Artery between two ring centres on one line: straights on both tracks, rail signals
local function leg(a, b)
  local dx, dy = b.x - a.x, b.y - a.y
  if dx ~= 0 and dy ~= 0 then error("legs must be straight N-S or E-W") end
  local dir = (dx > 0 and 1) or (dx < 0 and 3) or (dy > 0 and 2) or 0
  local dist = math.abs(dx + dy)
  local ta, tb = tip_of(a, dir), tip_of(b, (dir + 2) % 4)
  if dist < ta + tb + 2 then problem(("roundabouts at %d,%d and %d,%d are %d apart, need %d"):format(a.x, a.y, b.x, b.y, dist, ta + tb + 2)) end
  local k = (dir - 1) % 4
  for x = ta + 2, dist - tb - 2, 2 do
    for _, y in pairs({ -4, 4 }) do
      local wx, wy = rot(x, y, k)
      add("straight-rail", a.x + wx, a.y + wy, rdir("straight-rail", 4, k))
    end
  end
  local n = 0
  for x = ta + 0.5 + SIGNAL_EVERY, dist - tb - TRAIN, SIGNAL_EVERY do
    local wx, wy = rot(x, 5.5, k)
    add("rail-signal", a.x + wx, a.y + wy, rdir("rail-signal", 12, k))
    wx, wy = rot(x, -5.5, k)
    add("rail-signal", a.x + wx, a.y + wy, rdir("rail-signal", 4, k))
    n = n + 1
  end
  return dist, n
end

local route = ARGS.route
for _, node in pairs(route.nodes) do
  if node.x % 2 ~= 1 or node.y % 2 ~= 1 then problem(("ring centre %d,%d must be odd,odd"):format(node.x, node.y)) end
  for _, s in pairs(node.stamps) do stamp(s[1], node.x, node.y, s[2]) end
end
-- no overlapping roundabouts: any two ring centres at least two radii plus a margin apart
for i = 1, #route.nodes do
  for j = i + 1, #route.nodes do
    local a, b = route.nodes[i], route.nodes[j]
    if math.max(math.abs(a.x - b.x), math.abs(a.y - b.y)) < 50 then problem(("roundabouts %d and %d overlap or are too close"):format(i, j)) end
  end
end
local total_len, total_sig = 0, 0
for _, l in pairs(route.legs) do
  local d, n = leg(route.nodes[l.from], route.nodes[l.to])
  total_len, total_sig = total_len + d, total_sig + n
end

-- Prices: the mod's own table when we can reach it
local C = package.loaded["scripts.config"]
local PRICE = (C and C.PRICES) or { rail = 50, ["rail-signal"] = 150, ["rail-chain-signal"] = 200, ["train-stop"] = 1200, landfill = 250 }

local WATER = {}
for _, n in pairs({ "water", "deepwater", "water-green", "deepwater-green", "water-shallow", "water-mud", "water-wube" }) do
  if prototypes.tile[n] then WATER[#WATER + 1] = n end
end

-- Check every item against the map
local existing, new, cost, blocked, water_tiles, trees = 0, {}, 0, {}, {}, 0
local wkeys = {}
local fish = {}
for _, it in pairs(items) do
  local name, x, y, d = it[1], it[2], it[3], it[4]
  local same = surf.find_entities_filtered{ position = { x, y }, radius = 0.1, name = name, force = force }
  local ghost = surf.find_entities_filtered{ position = { x, y }, radius = 0.1, ghost_name = name, force = force }
  local dupe = false
  for _, e in pairs(same) do if rdir(name, e.direction, 0) == d then dupe = true end end
  for _, e in pairs(ghost) do if rdir(name, e.direction, 0) == d then dupe = true end end
  if dupe then
    existing = existing + 1
  else
    new[#new + 1] = it
    local proto = prototypes.entity[name]
    local itp = proto.items_to_place_this[1]
    cost = cost + (PRICE[itp.name] or 0) * (itp.count or 1)
    -- what is under it
    local box = proto.collision_box
    local w = math.max(box.right_bottom.x - box.left_top.x, box.right_bottom.y - box.left_top.y) / 2
    local area = { { x - w, y - w }, { x + w, y + w } }
    for _, t in pairs(surf.find_tiles_filtered{ area = area, name = WATER }) do
      local key = t.position.x .. "," .. t.position.y
      if not wkeys[key] then wkeys[key] = true water_tiles[#water_tiles + 1] = t.position end
    end
    for _, e in pairs(surf.find_entities_filtered{ area = area }) do
      if e.type == "tree" or (e.type == "simple-entity" and e.force.name == "neutral") then
        trees = trees + 1
      elseif e.type == "fish" then
        fish[#fish + 1] = e
      elseif e.type ~= "character" and e.type ~= "radar" and e.name ~= "entity-ghost" and e.name ~= "tile-ghost"
        and not (e.type:find("rail") or e.type == "train-stop") then
        blocked[#blocked + 1] = ("%s at %.1f,%.1f (under %s)"):format(e.name, e.position.x, e.position.y, name)
      end
    end
  end
end
cost = cost + #water_tiles * (PRICE.landfill or 250)

-- Roundabouts inserted into an existing artery (node.insert = true, stamped with exits for both
-- artery directions plus the new ones): every rail or signal within the ring and its exits
-- (47 tiles of the centre) that the plan doesn't contain is removed before building. The
-- artery's own straights out at the exits match planned pieces and stay.
local function key(name, x, y, d)
  local function f(v) v = math.floor(v * 2 + 0.5) / 2 if v == 0 then v = 0 end return ("%.1f"):format(v) end
  return name .. "|" .. f(x) .. "|" .. f(y) .. "|" .. d
end
local planned = {}
for _, it in pairs(items) do planned[key(it[1], it[2], it[3], it[4])] = true end
local RAILS = { "straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail", "rail-signal", "rail-chain-signal" }
-- route.clear = { {x0, y0, x1, y1, signals_only = bool}, ... }: more boxes where old pieces not
-- in the plan are removed (stops too), for moving a station or a roundabout. signals_only
-- removes just signals there (an old exit's signal left out on a trunk that stays).
local remove, remove_n, busy, gone = {}, {}, {}, {}
local function sweep(area, types)
  for _, e in pairs(surf.find_entities_filtered{ area = area, force = force, type = types }) do
    if not gone[e.unit_number] and not planned[key(e.name, e.position.x, e.position.y, rdir(e.name, e.direction, 0))] then
      gone[e.unit_number] = true
      remove[#remove + 1] = e
      remove_n[e.name] = (remove_n[e.name] or 0) + 1
    end
  end
  for _, t in pairs(surf.find_entities_filtered{ area = area, type = { "locomotive", "cargo-wagon" } }) do
    busy[#busy + 1] = ("train %d at %d,%d"):format(t.train.id, t.position.x, t.position.y)
  end
end
local WITH_STOPS = { "train-stop" }
for _, t in pairs(RAILS) do WITH_STOPS[#WITH_STOPS + 1] = t end
-- An inserted ring's sweep reaches 47 tiles out, but a short exit ends at 24: without a leg on
-- that side the old artery between the tip and the neighbouring ring (and that ring's exit
-- signal) would be swept away. Require the leg.
for i, node in pairs(route.nodes) do
  if node.insert then
    for _, st in pairs(node.stamps) do
      if st[1] == "exit2short" then
        local has = false
        for _, l in pairs(route.legs) do
          local o = (l.from == i and route.nodes[l.to]) or (l.to == i and route.nodes[l.from])
          if o then
            local dx, dy = o.x - node.x, o.y - node.y
            local d = (dx > 0 and 1) or (dx < 0 and 3) or (dy > 0 and 2) or 0
            if d == st[2] then has = true end
          end
        end
        if not has then problem(("inserted ring %d,%d has a short exit facing %d with no leg there; add the neighbouring ring and a leg, or the sweep cuts the artery"):format(node.x, node.y, st[2])) end
      end
    end
  end
end
for _, node in pairs(route.nodes) do
  if node.insert then sweep({ { node.x - 47, node.y - 47 }, { node.x + 47, node.y + 47 } }, RAILS) end
end
for _, b in pairs(route.clear or {}) do
  sweep({ { b[1], b[2] }, { b[3], b[4] } }, b.signals_only and { "rail-signal", "rail-chain-signal" } or WITH_STOPS)
end

P(("route: %d roundabout stamps, %d tiles of artery, %d signal pairs"):format(#route.nodes, total_len, total_sig))
P(("pieces: %d planned, %d already there, %d new; water tiles %d; trees/rocks ~%d"):format(#items, existing, #new, #water_tiles, trees))
P(("cost estimate: $%d (rails and signals $%d, landfill $%d, clearing ~$%d); money now $%d"):format(
  cost + trees * 10, cost - #water_tiles * (PRICE.landfill or 250), #water_tiles * (PRICE.landfill or 250), trees * 10, storage.money or 0))
-- Where the landfill goes: each water tile under a new piece is charged to the leg whose
-- corridor (between the two ring centres, 7 tiles either side) holds it, else to the nearest
-- roundabout. Steve wants water avoided where a short detour does it (track-layout.md).
if #water_tiles > 0 then
  local per_leg, per_node = {}, {}
  for _, t in pairs(water_tiles) do
    local x, y, hit = t.x + 0.5, t.y + 0.5, nil
    for i, l in pairs(route.legs) do
      local a, b = route.nodes[l.from], route.nodes[l.to]
      if math.min(a.x, b.x) - 7 <= x and x <= math.max(a.x, b.x) + 7 and math.min(a.y, b.y) - 7 <= y and y <= math.max(a.y, b.y) + 7
          and math.max(math.abs(x - a.x), math.abs(y - a.y)) > 20 and math.max(math.abs(x - b.x), math.abs(y - b.y)) > 20 then
        hit = i break
      end
    end
    if hit then per_leg[hit] = (per_leg[hit] or 0) + 1 else
      local best, bd
      for i, n in pairs(route.nodes) do
        local d = (n.x - x) ^ 2 + (n.y - y) ^ 2
        if not bd or d < bd then best, bd = i, d end
      end
      per_node[best] = (per_node[best] or 0) + 1
    end
  end
  local s = {}
  for i, n in pairs(per_leg) do
    local l = route.legs[i]
    local a, b = route.nodes[l.from], route.nodes[l.to]
    s[#s + 1] = ("leg %d,%d->%d,%d: %d"):format(a.x, a.y, b.x, b.y, n)
  end
  for i, n in pairs(per_node) do s[#s + 1] = ("ring %d,%d: %d"):format(route.nodes[i].x, route.nodes[i].y, n) end
  P("water tiles by part: " .. table.concat(s, "; ") .. (" (landfill $%d)"):format(#water_tiles * (PRICE.landfill or 250)))
end
-- Stations: every "stop1" must leave room for Steve's four extra platforms ("T4 2way stop 2,
-- 2a, 3, 3a", lines 4 and 8 tiles to either side, stops at +6, -2, +10, -6 from the main line
-- where + is the stop side, the right of travel). Their full width runs over the last 30
-- tiles before the track end. All five stops must be in the site's catchment
-- (distance <= radius + 1), the band must be free of site buildings, and in a town it should
-- stay out of the 8x8 building grid (plot boxes offset-1 .. offset+2 for offsets +-5..17).
local LAT = { 2, 6, -2, 10, -6 }
local OFFS = { -17, -13, -9, -5, 5, 9, 13, 17 }
for _, node in pairs(route.nodes) do
  for _, st in pairs(node.stamps) do
    if st[1] == "stop1" then
      local k = (st[2] - 1) % 4
      local ux, uy = rot(1, 0, k)
      local vx, vy = rot(0, 1, k)
      local ex, ey = node.x + 74 * ux, node.y + 74 * uy
      local site, sd
      for _, s in pairs(storage.sites or {}) do
        local d = math.sqrt((s.x - ex) ^ 2 + (s.y - ey) ^ 2)
        if not sd or d < sd then site, sd = s, d end
      end
      if site then
        local r = math.max(site.radius or 0, (C and C.KINDS[site.kind] and C.KINDS[site.kind].radius) or (site.kind == "town" and 22 or 18))
        local inside = 0
        for _, l in pairs(LAT) do
          local sx, sy = ex + l * vx, ey + l * vy
          if math.sqrt((sx - site.x) ^ 2 + (sy - site.y) ^ 2) <= r + 1 then inside = inside + 1 end
        end
        -- the full-width band: along -30 .. +1 from the track end, lateral -10 .. +12
        local xs, ys = {}, {}
        for _, a in pairs({ -30, 1 }) do for _, l in pairs({ -10, 12 }) do
          xs[#xs + 1] = ex + a * ux + l * vx; ys[#ys + 1] = ey + a * uy + l * vy
        end end
        local x0, x1, y0, y1 = math.min(table.unpack(xs)), math.max(table.unpack(xs)), math.min(table.unpack(ys)), math.max(table.unpack(ys))
        local inway = 0
        for _, e in pairs(surf.find_entities_filtered{ area = { { x0, y0 }, { x1, y1 } } }) do
          if e.force.name == "neutral" and e.type ~= "tree" and e.type ~= "fish" and not e.name:find("rock") then inway = inway + 1 end
        end
        local plots = 0
        if site.kind == "town" then
          for _, ox in pairs(OFFS) do for _, oy in pairs(OFFS) do
            local bx0, by0 = site.x + ox - 1, site.y + oy - 1
            if bx0 < x1 and bx0 + 3 > x0 and by0 < y1 and by0 + 3 > y0 then plots = plots + 1 end
          end end
        end
        P(("station %s: track ends %d tiles from its centre; %d of 5 platform stops in its catchment (radius %d); %d site buildings in the platform band%s"):format(
          site.name, math.floor(sd + 0.5), inside, r, inway, site.kind == "town" and (", %d of 64 town plots taken"):format(plots) or ""))
        if inside < 5 then problem(("station %s: only %d of 5 platform stops would be in the catchment; move the ring closer"):format(site.name, inside)) end
        if inway > 0 then problem(("station %s: %d site buildings in the platform band; move the ring further out"):format(site.name, inway)) end
      end
    end
  end
end
for _, s in pairs(problems) do P("PROBLEM: " .. s) end
for i, s in pairs(blocked) do if i <= 15 then P("BLOCKED: " .. s) end end
if #blocked > 15 then P("BLOCKED: ... " .. (#blocked - 15) .. " more") end
if #remove > 0 then
  local s = {} for n, c in pairs(remove_n) do s[#s + 1] = c .. " " .. n end
  P("removing old pieces: " .. table.concat(s, ", "))
end
for _, s in pairs(busy) do P("TRAIN IN THE WAY: " .. s .. " (in an area being rebuilt)") end

if ARGS.action == "plan" then
  local ttl = (ARGS.show_minutes or 10) * 3600
  local col = { r = 1, g = 0.55, b = 0, a = 0.9 }
  for _, mode in pairs({ "game", "chart" }) do
    for _, l in pairs(route.legs) do
      local a, b = route.nodes[l.from], route.nodes[l.to]
      rendering.draw_line{ surface = surf, from = { a.x, a.y }, to = { b.x, b.y }, color = col, width = mode == "chart" and 6 or 4,
        time_to_live = ttl, render_mode = mode, draw_on_ground = true }
    end
    for _, n in pairs(route.nodes) do
      rendering.draw_circle{ surface = surf, target = { n.x, n.y }, radius = 15, color = col, width = mode == "chart" and 6 or 4,
        filled = false, time_to_live = ttl, render_mode = mode, draw_on_ground = true }
    end
  end
  return
end

if ARGS.action ~= "build" then return end
if #problems > 0 or #blocked > 0 then P("not building: fix the problems above first") return end
if #busy > 0 then P("not building: a train is inside an area being rebuilt; try again in a moment") return end
for _, e in pairs(remove) do if e.valid then e.destroy() end end
local q = storage.ghost_queue
local made, failed = 0, 0
for _, e in pairs(fish) do if e.valid then e.destroy() end end
for _, t in pairs(water_tiles) do
  local g = surf.create_entity{ name = "tile-ghost", inner_name = "landfill", position = { t.x + 0.5, t.y + 0.5 }, force = force }
  if g then q[#q + 1] = { ghost = g, tries = 0 } else failed = failed + 1 end
end
-- rails first, then signals and stops (signals need their rail to exist)
table.sort(new, function(a, b)
  local ra, rb = a[1]:find("rail$") and 0 or 1, b[1]:find("rail$") and 0 or 1
  return ra < rb
end)
for _, it in pairs(new) do
  local g = surf.create_entity{ name = "entity-ghost", inner_name = it[1], position = { it[2], it[3] }, direction = it[4], force = force }
  if g then
    q[#q + 1] = { ghost = g, tries = 0 }
    made = made + 1
  else
    failed = failed + 1
    if failed <= 10 then P(("could not place ghost %s at %g,%g dir %d"):format(it[1], it[2], it[3], it[4])) end
  end
end
P(("queued %d ghosts and %d landfill tiles (%d failed)"):format(made, #water_tiles, failed))
if ARGS.announce then game.print("[color=orange]Claude:[/color] " .. ARGS.announce) end
