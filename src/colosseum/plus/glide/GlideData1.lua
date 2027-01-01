-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- GLIDER-1 (tag "-- glide1"; user 2026-12-30: "add in a glider for Wes to use unlocked at one of the levels make animations for it
-- an make a few variants that have more stamina before dropping and glide at less of an angle etc"): THE NUMBERS, and the four
-- KEY ITEMS the WORKBENCH makes (OutpostGoods1 adds M.KEYS to its own list). Pure: no love.*, no session.
local M = {}

--  secs   how long it holds (s) before the wing folds; it fills again on the ground
--  sink   how fast it comes down (u/s); speed (u/s) forward: speed / sink = how far it goes for each unit of height
--  turn   how fast it turns (deg/s); pitch = how far he lies forward under it (rad); hinge = the wings' joint over the bar (the model's)
M.V = {
  { key = "glider_canvas", v = "canvas", name = "CANVAS GLIDER", lvl = 8,  secs = 3.5, sink = 26,  speed = 90,  turn = 95,  pitch = 0.30, hinge = 10.5, half = 23 },
  { key = "glider_reed",   v = "reed",   name = "REED WING",     lvl = 16, secs = 6,   sink = 19,  speed = 100, turn = 110, pitch = 0.40, hinge = 10.5, half = 28 },
  { key = "glider_storm",  v = "storm",  name = "STORM KITE",    lvl = 26, secs = 10,  sink = 14,  speed = 113, turn = 130, pitch = 0.52, hinge = 11.0, half = 31 },
  { key = "glider_sky",    v = "sky",    name = "SKY SAIL",      lvl = 36, secs = 16,  sink = 9.5, speed = 126, turn = 135, pitch = 0.62, hinge = 11.5, half = 41 },
}
M.BY = {}
for i, r in ipairs(M.V) do r.ix = i; M.BY[r.key] = r end
function M.ratio(r) return r.speed / r.sink end

-- made once at a WORKBENCH, kept for ever (the TRAIL BOOTS first: without them he cannot jump)
M.KEYS = {
  { key = "glider_canvas", row = 0x7E1C, lvl = 8, need = { fibre = 40, wood = 20, rope = 6 }, icon = { "satchel", "#d9c49a" },
    desc = "Press JUMP again in the air to open it. Steep and short: tent cloth on four poles." },
  { key = "glider_reed", row = 0x7E1D, lvl = 16, need = { fibre = 70, wood = 30, plank = 20, rope = 14 }, icon = { "rope", "#b9be6a" },
    desc = "Split reeds on bent cane. Holds longer and comes down slower than canvas." },
  { key = "glider_storm", row = 0x7E1E, lvl = 26, need = { fibre = 90, steel = 10, rope = 16, glass = 6, emerald = 2 }, icon = { "charm", "#46567c" },
    desc = "A dark kite on steel spars. Fast, turns well, goes a long way." },
  { key = "glider_sky", row = 0x7E1F, lvl = 36, need = { fibre = 120, steel = 16, rope = 24, glass = 20, diamond = 3, emerald = 3, starshard = 4 }, icon = { "gem", "#bfe0e2" },
    desc = "A long, slim sail with brass ribs. It hardly comes down at all." },
}
for _, k in ipairs(M.KEYS) do k.name = M.BY[k.key].name; k.gate, k.gateName = "jump1.boots", "THE TRAIL BOOTS" end

-- ---- which one he carries: the picked one (KEY ITEMS: use it), else the best he owns -------------------------------------------
M.PICK, M.SEEN = "glide1.pick", "glide1.best"
function M.has(st, r) local ok, v = pcall(st.flag, st, "items.has_" .. r.key); return ok and v and true or false end
function M.best(st) local b; for _, r in ipairs(M.V) do if M.has(st, r) then b = r end end; return b end
function M.current(st)
  if not st then return nil end
  local best = M.best(st)
  if not best then return nil end
  if (tonumber(st:var(M.SEEN)) or 0) < best.ix then st:setVar(M.SEEN, best.ix); st:setVar(M.PICK, best.key) end -- (a better one was just made: it goes on his back)
  local r = M.BY[st:var(M.PICK) or ""]
  return r and M.has(st, r) and r or best
end
-- used from KEY ITEMS -> the text
function M.use(st, key)
  local r = M.BY[key]
  if not (r and st and M.has(st, r)) then return nil end
  M.current(st) -- (SEEN first: the pick below stands)
  st:setVar(M.PICK, r.key)
  return ("%s on. Press JUMP in the air."):format(r.name) -- play1: the bag's text window holds three short lines; the longer text was cut off
end
return M
