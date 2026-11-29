{
  -- Dunville (city 2) to Pineford (city 3), save "claude-snap" 2026-11-29.
  -- Dunville's upper roundabout already exists (stop to the east, link south); add a long exit north.
  -- Corner roundabout straight north of it on Pineford's row, then east to a Pineford roundabout
  -- whose one-track exit leads east into "T4 2way stop 1", ending at the town centre (647, -511).
  route = {
    nodes = {
      { x = 333, y = 45, stamps = { { "exit2", 0 } } },
      { x = 333, y = -511, stamps = { { "exit2", 2 }, { "exit2", 1 } } },
      { x = 573, y = -511, stamps = { { "exit2", 3 }, { "exit1short", 1 }, { "stop1", 1 } } },
    },
    legs = { { from = 1, to = 2 }, { from = 2, to = 3 } },
  },
  signal_every = 68,
  show_minutes = 15,
  announce = "laying double track from Dunville to Pineford.",
}
