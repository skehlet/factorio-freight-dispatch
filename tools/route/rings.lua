-- Lists every roundabout (Steve's 28-tile ring) with its exits, sent with:
--   .\tools\fd-rcon.ps1 -File tools\route\rings.lua
-- A ring is found where all 8 of its curved-rail-a pieces vote for the same centre; each exit
-- direction is reported as dual (artery), single (to a stop) or free, with how far its track runs.
local surf = game.surfaces.freight
local A = { { 3, -14 }, { -3, -14 }, { 14, -3 }, { -14, -3 }, { 14, 3 }, { -14, 3 }, { 3, 14 }, { -3, 14 } }
local votes = {}
for _, e in pairs(surf.find_entities_filtered{ name = "curved-rail-a" }) do
  for _, o in pairs(A) do
    local k = (e.position.x - o[1]) .. "," .. (e.position.y - o[2])
    votes[k] = (votes[k] or 0) + 1
  end
end
local DV = { [0] = { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }
local NAMES = { [0] = "N", "E", "S", "W" }
local rings = {}
for k, n in pairs(votes) do
  if n >= 8 then
    local x, y = k:match("([-%d.]+),([-%d.]+)")
    rings[#rings + 1] = { x = tonumber(x), y = tonumber(y) }
  end
end
table.sort(rings, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.x < b.x end)
local function str(x, y) return surf.count_entities_filtered{ type = "straight-rail", position = { x, y }, radius = 1.5 } > 0 end
for _, r in pairs(rings) do
  local ex = {}
  for d = 0, 3 do
    local v = DV[d]
    local px, py = -v[2], v[1]
    local function at(t, o) return str(r.x + v[1] * t + px * o, r.y + v[2] * t + py * o) end
    local kind = (at(30, 4) and at(30, -4) and "dual") or (at(30, 0) and "single") or nil
    if kind then
      local far = 0
      for t = 20, 900, 2 do
        if (kind == "dual" and at(t, 4)) or (kind == "single" and at(t, 0)) then far = t elseif t > 60 then break end
      end
      ex[#ex + 1] = NAMES[d] .. "=" .. kind .. "(" .. far .. ")"
    else
      ex[#ex + 1] = NAMES[d] .. "=free"
    end
  end
  rcon.print(("ring %5d,%5d  %s"):format(r.x, r.y, table.concat(ex, " ")))
end
