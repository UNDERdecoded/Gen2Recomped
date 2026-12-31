-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A CHARACTER'S COLLISION BITS FOR SCRIPTED WALKS (round 53, start.dol USA).
--
-- FROM CODE:
--   * every character has a flag word (+0x24); a new character's word is 0x700 (0x8018E1C4). Natives 63 / 64
--     (0x8018C7C8 / 0x8018C69C) OR / AND-NOT bits into it (round 52).
--   * the character step 0x8018E9B4 (every move: the player's, a scripted walk's - callers 0x8018524C, 0x80185AAC,
--     0x80188214, 0x801885C4) tests the word with 0x8018FB94 (word & bits ~= 0):
--       0x700 none set -> the step is taken as asked (no collision at all);
--       0x400 -> the other characters' circles (0x8010FDF8 over the field object list; a hit gives a new point);
--       0x100 -> the walls (0x8010F320, the character's radius);
--       0x200 -> the floor (the step's floor test 0x8010E138 / the height).
--     The order is characters, then walls, then floor.
--   * native 151 (0x8018CA20 -> 0x8018FB2C) is NOT "walls off": it stores its flag in +0x23 and sets / clears the
--     character's entry in the field object list (0x8010FFC4: bit 1 = off) - whether OTHER characters collide with
--     this one. Round 8 read it as the character's own walls; the scripts pair it with 64 / 63 (.., 0x700) around
--     a walk (M2_out fns 33 / 34, M4_out, M4_bottom_1F fns 9 / 10, M4_subway_B2_1), so both were off together.
-- * hold76 (user report: Phenac, the mayor's house: "the red green and blue characters were walking out of the house for
--     almost a full month before the scene moved forward"): natives 76 / 77 (0x80183350 / 0x80183018) are not only the
--     behaviour's pause. 76 CLEARS 0x100 and 0x400 in the character's word (0x8018FBAC) and sets 0x80000000; 77 puts them
--     back (0x8018FBBC). A scene (29 rooms) gives 76 to its actors first and 77 at its end, so they walk through each
--     other and through walls. In the mayor's house four people take one door to points 5 u apart (radii 4 + 4): with the
--     circles on, the three behind SILVA could never arrive and each 62 waited its whole cap (20 s).
-- PORT: the word is kept per character of the room (Wes, Rui, a row by number; a new room starts every word at
-- 0x700); FieldCutscene's scripted walk asks this module before each step (C.bits53) and skips what the word has
-- cleared; with 0x400 set the walker is pushed out of the other characters' circles (radius sum), leaving out
-- characters 151 took out of the list. The player's own keyed walk keeps Field:tryMove (scripts run with the pad
-- locked); it skips characters 151 took out.
-- RECONSTRUCTED: the push is one push-out per character (0x8010FAF4 does up to 10), the circles' height test is the
-- port's (17 high, as round 52's object list).
-- No game data here.

local M = {}
M.ON = true
M.NEW = 0x700
M.WALLS, M.FLOOR, M.CHARS = 0x100, 0x200, 0x400
M.HOLD76 = true -- hold76: natives 76 / 77 switch walls + characters off / on (false: the old reading)
M.HEIGHT = 17
M.stats = { set = 0, clear = 0, list = 0, pushes = 0, ghostSteps = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function band(a, b)
  local r, m = 0, 1
  a, b = math.floor(a), math.floor(b)
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then r = r + m end
    a, b, m = math.floor(a / 2), math.floor(b / 2), m * 2
  end
  return r
end
local function bor(a, b) return a + b - band(a, b) end
M.band, M.bor = band, bor

-- the room's words (a new table with every room: scripts.rowBits is made anew by FieldScripts:loadRoom)
local function words(scripts)
  if not scripts then return nil end
  if scripts.word53For ~= scripts.rowBits or not scripts.word53 then
    scripts.word53, scripts.word53For = {}, scripts.rowBits
    scripts.list53 = {}
  end
  return scripts.word53
end
M.words = words

local function keyOf(kind, row) return kind == "player" and "p" or kind == "partner" and "r" or row end

-- an actor's key: Wes "p", Rui "r", a row by number
function M.keyOfActor(f, a)
  if not (f and a) then return nil end
  if a == f.player then return "p" end
  if a == f.partner then return "r" end
  return a.row
end

function M.word(scripts, key)
  local w = words(scripts)
  if not (w and key) then return M.NEW end
  return w[key] or M.NEW
end

-- 63 / 64: set = true ORs the bits in, false clears them
function M.apply(scripts, key, bits, set)
  local w = words(scripts)
  if not (w and key) then return nil end
  local old = w[key] or M.NEW
  local new = set and bor(old, bits) or (old - band(old, bits))
  w[key] = new
  if set then M.stats.set = M.stats.set + 1 else M.stats.clear = M.stats.clear + 1 end
  return new
end

-- the walker's flags from its word (FieldCutscene.moveActor calls this before each step)
function M.refresh(cut, a)
  if not M.ON then a.noWalls53, a.noFloor53, a.noChars53 = nil, nil, nil; return end
  local scripts = cut and cut.s
  local key = M.keyOfActor(cut and cut.f, a)
  local wd = M.word(scripts, key)
  a.noWalls53 = band(wd, M.WALLS) == 0 or nil
  a.noFloor53 = band(wd, M.FLOOR) == 0 or nil
  a.noChars53 = band(wd, M.CHARS) == 0 or nil
  if band(wd, 0x700) == 0 then M.stats.ghostSteps = M.stats.ghostSteps + 1 end
end

-- is this character in the object list (151)?
function M.listed(scripts, a, f)
  local l = scripts and scripts.list53
  local key = M.keyOfActor(f, a)
  if not (l and key) then return true end
  return l[key] ~= false
end

-- the other characters' circles push the walker out (0x8010FDF8, radius sum)
function M.pushChars(cut, a, nx, nz)
  local f = cut and cut.f
  if not f then return nx, nz end
  local scripts = cut.s
  local r = a.radius or 4
  local others = {}
  for _, n in ipairs(f.npcs or {}) do others[#others + 1] = n end
  if f.player then others[#others + 1] = f.player end
  if f.partner and not f.partner.hidden and (not cut.partnerShown or cut:partnerShown()) then others[#others + 1] = f.partner end
  for _, n in ipairs(others) do
    if n ~= a and not n.hidden and M.listed(scripts, n, f) then
      local dx, dz = nx - (n.x or 0), nz - (n.z or 0)
      local rr = r + (n.radius or 4)
      local d2 = dx * dx + dz * dz
      if d2 < rr * rr and math.abs((n.y or 0) - (a.y or 0)) < M.HEIGHT then
        local d = math.sqrt(d2)
        if d < 1e-4 then dx, dz, d = 1, 0, 1 end
        nx, nz = n.x + dx / d * rr, n.z + dz / d * rr
        M.stats.pushes = M.stats.pushes + 1
      end
    end
  end
  return nx, nz
end

function M.install(scripts, t)
  if not (M.ON and t and scripts and scripts.cut) then return end
  local cut = scripts.cut
  local C = getmetatable(cut) and getmetatable(cut).__index or require("src.colosseum.field.FieldCutscene")
  C.bits53 = M.refresh
  C.chars53 = M.pushChars
  pcall(function() require("src.colosseum.field.Turn53").install() end) -- r53: a walking partner's step re-aims a 165 turn
  pcall(function() require("src.colosseum.field.Stall63").install(C) end) -- story63: a held native-61 walk is placed after 61 frames (0x801858C4)
  pcall(function() require("src.colosseum.field.Heading64").install(C) end) -- story64: a native-61 walk keeps its start yaw + the overshoot test (0x8018AACC / 0x80185AAC)
  local o63, o64, o151 = t[63], t[64], t[151]
  local function wrap(orig, set)
    return function(vm, th, a, recv)
      local r = orig and orig(vm, th, a, recv) or 0
      local _, kind, row = cut:who(a[2], a[3])
      M.apply(scripts, keyOf(kind, row), num(a[4]), set)
      return r
    end
  end
  t[63] = wrap(o63, true)  -- 0x8018C7C8 sets
  t[64] = wrap(o64, false) -- 0x8018C69C clears
  local function hold(orig, set) -- hold76
    return function(vm, th, a, recv)
      local r = orig and orig(vm, th, a, recv) or 0
      local _, kind, row = cut:who(a[2], a[3])
      if M.HOLD76 then M.apply(scripts, keyOf(kind, row), M.WALLS + M.CHARS, set); M.stats.hold76 = (M.stats.hold76 or 0) + 1 end
      return r
    end
  end
  t[76], t[77] = hold(t[76], false), hold(t[77], true)
  t[151] = function(vm, th, a, recv)
    -- the counter round 8's handler kept, without its walls reading
    if scripts.s8 and scripts.s8.calls then scripts.s8.calls[151] = (scripts.s8.calls[151] or 0) + 1 end
    if M.OLD151 and o151 then return o151(vm, th, a, recv) end
    local _, kind, row = cut:who(a[2], a[3])
    words(scripts)
    local key = keyOf(kind, row)
    if key then scripts.list53[key] = num(a[4]) ~= 0; M.stats.list = M.stats.list + 1 end
    return 0
  end
end

return M
