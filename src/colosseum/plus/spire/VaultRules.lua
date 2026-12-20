-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 3: chapter E7 THE GOLEM VAULTS - LQ11 THE ICE VAULT's puzzles (COLOSSEUM_PLUS.md 3.5 E7, 8 LQ11,
-- 9 #17, 31.10). Pure (no love.*): the tests run every rule; the quest scripts and the room data read it.
--
--   THE VAULT SCRIPT: an original symbol script of six glyphs, named in the text by their shapes - the KITE, the SEEDS, the
--   STRATA, the BOUND, the EYE, the ARCH. The cold caves' three carved TABLETS translate them (two words each); the RIME
--   CREW's chalked crib in their camp has one of them WRONG (a guess, never trusted over the carving).
--   THE GLYPH SEAL: three stone RINGS, each turned through the six glyphs (KITE -> SEEDS -> ... -> ARCH -> KITE). The seal's
--   line, "Name me as I am: the COLD STONE that SLEEPS.", wants KITE (cold), SEEDS (stone), STRATA (sleeper). A wrong
--   setting does nothing worse than a breath of frost; any ring turns again at any time (never a soft-lock).
--
--   THE RIME FLOOR: an ice-slide floor on a 24 u grid (non-rectangular: the cells outside the ice are the cave's rock; the
--   ice is laid as one rectangle per row run - plus/hm/HmGym11's `ice` sheets, which a slide crosses without stopping).
--   Wes steps onto the ice and slides the way he set off until a BOULDER or the rock stops him, or he slides off onto floor
--   (the south ledge S, the rest stone F, the north landing G). Solver below: the shortest way from S is 7 slides
--   (N E N W N E N), every reachable stop can still reach G (no dead end) - the tests run both.

local M = {}

-- ---- the vault script -----------------------------------------------------------------------------------------------------
M.GLYPHS = { "KITE", "SEEDS", "STRATA", "BOUND", "EYE", "ARCH" }
M.MEANS = { KITE = "cold", SEEDS = "stone", STRATA = "sleeper", BOUND = "chain", EYE = "wake", ARCH = "door" }
M.TABLETS = { { "KITE", "BOUND" }, { "SEEDS", "EYE" }, { "STRATA", "ARCH" } }   -- what each carved tablet translates
M.CRIB = { KITE = "wake" }                                                        -- the crew's wrong guess (in their camp)
M.SEAL = { "KITE", "SEEDS", "STRATA" }                                            -- the COLD STONE that SLEEPS
M.START = { 3, 4, 5 }                                                              -- the rings as the diggers left them (BOUND, EYE, ARCH): 9 turns to the answer
M.N = #M.GLYPHS

function M.index(name) for i, g in ipairs(M.GLYPHS) do if g == name then return i end end end
-- a ring's glyph for its turn count (0 = KITE)
function M.ringGlyph(turns) return M.GLYPHS[((tonumber(turns) or 0) % M.N) + 1] end
function M.turn(turns) return ((tonumber(turns) or 0) + 1) % M.N end
-- the three rings (turn counts) -> the seal opens?
function M.sealOpen(r1, r2, r3)
  return M.ringGlyph(r1) == M.SEAL[1] and M.ringGlyph(r2) == M.SEAL[2] and M.ringGlyph(r3) == M.SEAL[3]
end
-- the fewest turns from the rings' state to the answer
function M.turnsNeeded(r1, r2, r3)
  local n = 0
  for i, r in ipairs({ r1, r2, r3 }) do
    local want = M.index(M.SEAL[i]) - 1
    n = n + ((want - ((tonumber(r) or 0) % M.N)) % M.N)
  end
  return n
end

-- ---- rayquaza4: the ROCK VAULT's seal (LQ10) - the same script, its own words ---------------------------------------------
-- "Free me: the STONE that WAKES at the DOOR." -> SEEDS, EYE, ARCH; the rings left on BOUND, BOUND, BOUND (7 turns); the STONE
-- STAIR's own tablets teach the six glyphs in other pairs (a player may come here first); CRAG's diggers chalked EYE = stone.
M.ROCK = { SEAL = { "SEEDS", "EYE", "ARCH" }, START = { 3, 3, 3 }, TABLETS = { { "SEEDS", "KITE" }, { "EYE", "STRATA" }, { "ARCH", "BOUND" } },
  CRIB = { EYE = "stone" } }
function M.sealOpenFor(def, r1, r2, r3)
  return M.ringGlyph(r1) == def.SEAL[1] and M.ringGlyph(r2) == def.SEAL[2] and M.ringGlyph(r3) == def.SEAL[3]
end
function M.turnsNeededFor(def, r1, r2, r3)
  local n = 0
  for i, r in ipairs({ r1, r2, r3 }) do n = n + ((M.index(def.SEAL[i]) - 1 - ((tonumber(r) or 0) % M.N)) % M.N) end
  return n
end

-- ---- the RIME FLOOR (ice slides) --------------------------------------------------------------------------------------------
-- rows north -> south; 'x' rock (the cave), '#' boulder, '.' ice, 'S' the south ledge, 'F' a rest stone, 'G' the north landing
M.FLOOR = {
  "xxxxxxGxxxxx",
  "xx.....#..xx",
  "x..#......#x",
  "x.......#..x",
  "#.....F.....",
  "x.#........x",
  "x......#...x",
  "xx..#.....xx",
  "xxx.....#.xx",
  "xxxxSxxxxxxx",
}
M.CELL = 24
M.X0, M.Z0 = -144, -152      -- the grid's north-west corner in the room (row 1 = the north landing's row; on the room's 8 u rock grid: x0 -232, z0 -280)
M.DIRS = { N = { -1, 0 }, S = { 1, 0 }, E = { 0, 1 }, W = { 0, -1 } }

function M.cell(map, r, c)
  local row = map[r]
  if not row or c < 1 or c > #row then return "x" end
  return row:sub(c, c)
end
function M.find(map, ch)
  for r, row in ipairs(map) do local c = row:find(ch, 1, true); if c then return r, c end end
end
-- one move from a stop (r, c) the way d: the next stop, or nil (blocked at once)
function M.move(map, r, c, d)
  local dv = M.DIRS[d]
  local nr, nc = r + dv[1], c + dv[2]
  local t = M.cell(map, nr, nc)
  if t == "x" or t == "#" then return nil end
  if t ~= "." then return nr, nc end
  while true do
    local r2, c2 = nr + dv[1], nc + dv[2]
    local t2 = M.cell(map, r2, c2)
    if t2 == "x" or t2 == "#" then return nr, nc end
    if t2 ~= "." then return r2, c2 end
    nr, nc = r2, c2
  end
end
-- breadth first from (r, c): the shortest move list to G, and every stop reached
function M.solve(map, r, c)
  map = map or M.FLOOR
  if not r then r, c = M.find(map, "S") end
  local key = function(a, b) return a * 100 + b end
  local prev, q, h = { [key(r, c)] = false }, { { r, c } }, 1
  local stops = { { r, c } }
  while h <= #q do
    local s = q[h]; h = h + 1
    if M.cell(map, s[1], s[2]) == "G" then
      local path, k = {}, key(s[1], s[2])
      while prev[k] do table.insert(path, 1, prev[k][3]); k = prev[k][4] end
      return path, stops
    end
    for _, d in ipairs({ "N", "E", "S", "W" }) do
      local nr, nc = M.move(map, s[1], s[2], d)
      if nr and prev[key(nr, nc)] == nil then
        prev[key(nr, nc)] = { nr, nc, d, key(s[1], s[2]) }
        q[#q + 1] = { nr, nc }
        stops[#stops + 1] = { nr, nc }
      end
    end
  end
  return nil, stops
end
-- every stop reachable from S can still reach G
function M.noDeadEnd(map)
  map = map or M.FLOOR
  local _, stops = M.solve(map)
  for _, s in ipairs(stops) do if not M.solve(map, s[1], s[2]) then return false, s end end
  return true
end
-- the grid -> room records: ice rects (one per row run), boulder rects, the centres of S / F / G
function M.centre(r, c) return M.X0 + (c - 0.5) * M.CELL, M.Z0 + (r - 0.5) * M.CELL end
function M.layout(map)
  map = map or M.FLOOR
  local out = { ice = {}, boulders = {}, floor = {} }
  for r, row in ipairs(map) do
    local c = 1
    while c <= #row do
      local ch = row:sub(c, c)
      if ch == "." then
        local c1 = c
        while row:sub(c1 + 1, c1 + 1) == "." do c1 = c1 + 1 end
        local x0, z0 = M.X0 + (c - 1) * M.CELL, M.Z0 + (r - 1) * M.CELL
        local x1, z1 = M.X0 + c1 * M.CELL, M.Z0 + r * M.CELL
        out.ice[#out.ice + 1] = { x = (x0 + x1) / 2, z = (z0 + z1) / 2, w = x1 - x0, d = z1 - z0 }
        c = c1 + 1
      else
        local x0, z0 = M.X0 + (c - 1) * M.CELL, M.Z0 + (r - 1) * M.CELL
        if ch == "#" then out.boulders[#out.boulders + 1] = { x0, z0, x0 + M.CELL, z0 + M.CELL }
        elseif ch == "S" or ch == "F" or ch == "G" then out.floor[ch] = { M.centre(r, c) } end
        c = c + 1
      end
    end
  end
  -- the open (walkable) rects: every non-rock cell, row runs merged (boulders are blocked on top)
  out.open = {}
  for r, row in ipairs(map) do
    local c = 1
    while c <= #row do
      if row:sub(c, c) ~= "x" then
        local c1 = c
        while c1 + 1 <= #row and row:sub(c1 + 1, c1 + 1) ~= "x" do c1 = c1 + 1 end
        out.open[#out.open + 1] = { M.X0 + (c - 1) * M.CELL, M.Z0 + (r - 1) * M.CELL, M.X0 + c1 * M.CELL, M.Z0 + r * M.CELL }
        c = c1 + 1
      else c = c + 1 end
    end
  end
  return out
end

return M
