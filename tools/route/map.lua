-- ASCII map of an area for route planning, sent by map.ps1, which puts
--   local ARGS = { x0 =, y0 =, x1 =, y1 =, step = }
-- in front. One character per step x step tiles: ~ water (most of the cell), # rail,
-- O roundabout centre, S stop, letters for sites (T town, C coal, I iron, F forest, M mill,
-- G factory, P power plant), . land. Row and column labels are world coordinates.
local surf = game.surfaces.freight
local A = ARGS
local S = A.step or 8
local W, H = math.floor((A.x1 - A.x0) / S), math.floor((A.y1 - A.y0) / S)
local g = {}
for r = 0, H do g[r] = {} for c = 0, W do g[r][c] = "." end end
local function cell(x, y) return math.floor((x - A.x0) / S), math.floor((y - A.y0) / S) end
local function put(x, y, ch) local c, r = cell(x, y) if g[r] and g[r][c] then g[r][c] = ch end end
local WATER = {}
for _, n in pairs({ "water", "deepwater", "water-green", "deepwater-green", "water-shallow", "water-mud", "water-wube" }) do
  if prototypes.tile[n] then WATER[#WATER + 1] = n end
end
local wet = {}
for _, t in pairs(surf.find_tiles_filtered{ area = { { A.x0, A.y0 }, { A.x1, A.y1 } }, name = WATER }) do
  local c, r = cell(t.position.x, t.position.y)
  local k = r * 100000 + c
  wet[k] = (wet[k] or 0) + 1
end
for k, n in pairs(wet) do
  local r, c = math.floor(k / 100000), k % 100000
  if n * 2 >= S * S and g[r] and g[r][c] then g[r][c] = "~" end
end
for _, e in pairs(surf.find_entities_filtered{ area = { { A.x0, A.y0 }, { A.x1, A.y1 } }, type = { "straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail" } }) do
  put(e.position.x, e.position.y, "#")
end
-- roundabout centres: all 8 curved-rail-a pieces vote for the same centre
local votes = {}
for _, e in pairs(surf.find_entities_filtered{ area = { { A.x0 - 20, A.y0 - 20 }, { A.x1 + 20, A.y1 + 20 } }, name = "curved-rail-a" }) do
  for _, o in pairs({ { 3, -14 }, { -3, -14 }, { 14, -3 }, { -14, -3 }, { 14, 3 }, { -14, 3 }, { 3, 14 }, { -3, 14 } }) do
    local k = (e.position.x - o[1]) .. "," .. (e.position.y - o[2])
    votes[k] = (votes[k] or 0) + 1
  end
end
for k, n in pairs(votes) do
  if n >= 8 then local x, y = k:match("([-%d.]+),([-%d.]+)") put(tonumber(x), tonumber(y), "O") end
end
for _, e in pairs(surf.find_entities_filtered{ area = { { A.x0, A.y0 }, { A.x1, A.y1 } }, type = "train-stop" }) do put(e.position.x, e.position.y, "S") end
local L = { town = "T", ["coal-mine"] = "C", ["iron-mine"] = "I", forest = "F", ["steel-mill"] = "M", factory = "G", ["power-plant"] = "P", spaceport = "R" }
for _, s in pairs(storage.sites) do put(s.x, s.y, L[s.kind] or "?") end
local head = {}
for c = 0, W, 10 do head[#head + 1] = ("%-" .. 10 .. "s"):format("|" .. (A.x0 + c * S)) end
rcon.print(("step %d tiles per character; columns from x = %d"):format(S, A.x0))
rcon.print("       " .. table.concat(head))
for r = 0, H do rcon.print(("%6d "):format(A.y0 + r * S) .. table.concat(g[r], "", 0, W)) end
