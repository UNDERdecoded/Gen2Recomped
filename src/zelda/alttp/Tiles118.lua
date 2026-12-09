-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 118: THE OVERWORLD'S CHANGING TILES FROM THE CARTRIDGE'S OWN CODE.
--
-- Earlier rounds carried hand-copied map16 lists: Escape's CUT_TILES /
-- SWORD_CUT (bush / sign / rock replacements), Tools' DIGGABLE / PEG / MAP16,
-- BigRock's LIGHT / HEAVY and Extract's list of the map16 ids that change at
-- run time. The GBA tests a tile with 0x0808C148 (r0 = map16 * 4, 1 when the
-- tile under the probe is that one) and draws its replacement with
-- 0x0808C1B4 (r0 = map16 * 4); the big rocks / rock piles hand an index
-- (0..3, the 32 x 32 rock's quarter) to 0x0808CB08. Here those routines run
-- at import (FrontRun) with the test hooked: first with every test failing
-- (the tiles it asks about, in order), then once per tile with only that
-- tile answering -- what is drawn (or the index handed on) is the mapping.
--
--   lift     Overworld_HandleLiftableTiles (entry 0x0808CDA8): the light /
--            heavy rocks (two runs of index 0..3) and bush / sign / rock
--            replacements (Escape.CUT_TILES, BigRock.LIGHT / HEAVY).
--   hammer   Overworld_ToolAndTileInteraction's hammer part (0x0808C340): the
--            first tile is the peg (Tools.PEG); the rest are kept as
--            data.t.tiles118.hammer (not used by the port yet).
--   sword    the same routine's sword / shovel part (0x0808C57C) with
--            +0x180C (the shovel flag) 0: SWORD_CUT, once per sword byte
--            (0x0200233D, the literal at 0x0808C61C) 0..4 -- the Master
--            Sword and better also cut signs.
--   shovel   the same with +0x180C = 1: Tools.DIGGABLE.
--   piles    the rock pile's four tiles (0x0808CC5E, index 0..3).
--   anim     kDoorAnimTiles (the literal at 0x08072A0A, map16 * 4): [16..19]
--            the opened castle gate, [20..23] / [40..43] the smashed pile;
--            kTileBelow (Pile106.CODE.tileBelow) the revealed secrets.
-- Every id met is read from the map16 table (M.map16Ids for Extract's room
-- index, which used to list them by hand).

local bit = require("bit")
local band = bit.band

local M = { NAME = "tiles118" }

M.A = {
  base = 0x03002230, shovelFlag = 0x180C,
  test = 0x0808C148, draw = 0x0808C1B4, rock = 0x0808CB08,
  -- calls passed over (sounds, map conversions, VRAM queue, the probe setup, the drop / ancilla spawns)
  skip = { sound = 0x0812A324, toScreen = 0x080925A4, queue = 0x0813386C, peg = 0x0808D3EC,
           anc = 0x080C34C4, spawn = 0x08116C98, probe = 0x0808CA1C },
  lift = 0x0808CDA8, hammer = 0x0808C340, sword = 0x0808C57C, piles = 0x0808CC5E,
  swordLit = 0x0808C61C, doorAnimLit = 0x08072A0A,
}

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function blTarget(rom, a)
  local h, l = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h, 0xF800) ~= 0xF000 or band(l, 0xF800) ~= 0xF800 then return nil end
  local hi = band(h, 0x7FF)
  if hi >= 0x400 then hi = hi - 0x800 end
  return a + 4 + hi * 4096 + band(l, 0x7FF) * 2
end

-- one run from entry: the tiles asked about (map16 ids), what was drawn / the rock index
function M.run(romStr, entry, preset, tile)
  local FR = require("src.zelda.alttp.FrontRun")
  local A = M.A
  local S = FR.new(romStr)
  local r = S.r
  for a, v in pairs(preset or {}) do
    if a >= 0x03000000 then S.iw[(a - 0x03000000) % 0x8000] = v else S.ew[(a - 0x02000000) % 0x40000] = v end
  end
  local asked, out = {}, {}
  local function ret() r[15] = r[14] - r[14] % 2; return true end
  S.hooks[A.test] = function()
    asked[#asked + 1] = math.floor(r[0] / 4)
    r[0] = (tile and r[0] == tile * 4) and 1 or 0
    return ret()
  end
  S.hooks[A.draw] = function() out.draw = math.floor(r[0] / 4); error("owtiles118 done", 0) end
  S.hooks[A.rock] = function() out.rock = r[0]; error("owtiles118 done", 0) end
  for _, a in pairs(A.skip) do S.hooks[a] = ret end
  r[13] = 0x03007E00
  pcall(S.call, entry + 1, 200000)   -- ends at a hook, a return or a bad jump past the routine (no draw)
  return asked, out
end

-- { [tile] = drawn } (draws), { tiles in order } and { [tile] = index } (rocks)
function M.mapping(romStr, entry, preset)
  local asked = M.run(romStr, entry, preset, nil)
  local draws, rocks, order = {}, {}, {}
  for _, id in ipairs(asked) do
    if draws[id] == nil and rocks[id] == nil then
      local _, o = M.run(romStr, entry, preset, id)
      order[#order + 1] = id
      if o.draw then draws[id] = o.draw end
      if o.rock then rocks[id] = o.rock end
    end
  end
  return draws, order, rocks
end

local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

-- the routines' sites look as expected (the entry's next call is the tile test)
local function sitesOk(rom)
  local A = M.A
  local function firstTest(a, n)
    for k = 0, n do if blTarget(rom, a + k * 2) == A.test then return true end end
    return false
  end
  return firstTest(A.hammer, 4) and firstTest(A.sword, 4) and firstTest(A.piles, 6)
     and band(rom:u16(off(A.lift)), 0xFF00) == 0xB500
     and lit(rom, A.swordLit) ~= nil and lit(rom, A.doorAnimLit) ~= nil
end

function M.extract(rom, R, check)
  if not (rom and rom.data and R) then return {} end
  -- one run per import (Extract's room index, Tools and the EXTRA list all ask)
  if M.memo and M.memo.rom == rom then check(M.memo.t.lift ~= nil, "tiles118: the overworld's changing tiles") return M.memo.t end
  local t = M.extract0(rom, R, check)
  M.memo = { rom = rom, t = t }
  return t
end

function M.extract0(rom, R, check)
  local A = M.A
  if not sitesOk(rom) then check(false, "tiles118: the tile routines' sites") return {} end
  local s = rom.data
  local t = { sword = {} }
  local liftDraws, liftOrder, liftRocks = M.mapping(s, A.lift, {})
  t.lift = liftDraws
  -- the rocks: two runs of index 0..3 (light, then heavy)
  t.light, t.heavy = {}, {}
  local into = t.light
  local last = -1
  for _, id in ipairs(liftOrder) do
    local i = liftRocks[id]
    if i then
      if i <= last then into = t.heavy end
      into[id] = i
      last = i
    end
  end
  local hammer, hOrder = M.mapping(s, A.hammer, {})
  t.hammer = hammer
  t.peg = {}
  if hOrder[1] and hammer[hOrder[1]] then t.peg[hOrder[1]] = hammer[hOrder[1]] end
  local swordByte = lit(rom, A.swordLit)
  t.swordByte = swordByte - 0x02002300   -- the inventory index (Menu.inventory)
  for lv = 0, 4 do
    t.sword[lv] = M.mapping(s, A.sword, { [A.base + A.shovelFlag] = 0, [swordByte] = lv })
  end
  t.shovel = M.mapping(s, A.sword, { [A.base + A.shovelFlag] = 1 })
  local _, _, pileRocks = M.mapping(s, A.piles, {})
  t.pile = pileRocks
  -- kDoorAnimTiles (map16 * 4)
  local da = lit(rom, A.doorAnimLit)
  t.doorAnim = {}
  for i = 0, 47 do t.doorAnim[i] = math.floor(rom:u16(off(da) + i * 2) / 4) end
  -- kTileBelow (map16 * 4; 0xFFFF: no tile, the event bit)
  local tb = require("src.zelda.alttp.Pile106").CODE.tileBelow
  t.below = {}
  for i = 0, 3 do
    local v = rom:u16(off(tb) + i * 2)
    t.below[i] = v ~= 0xFFFF and math.floor(v / 4) or false
  end
  local ok = count(t.lift) >= 3 and count(t.light) == 4 and count(t.heavy) == 4 and count(t.peg) == 1
     and count(t.sword[0]) >= 2 and count(t.shovel) >= 2 and count(t.pile) == 4
     and t.swordByte >= 0 and t.swordByte < 0x100
  for k = 16, 40, 4 do
    if k == 16 or k == 20 or k == 40 then
      for j = 1, 3 do ok = ok and t.doorAnim[k + j] == t.doorAnim[k] + j end
    end
  end
  -- the shovel's tiles all become the same hole; the sword cuts no dig tile
  local hole
  for _, to in pairs(t.shovel) do hole = hole or to; ok = ok and to == hole end
  for from in pairs(t.shovel) do ok = ok and t.sword[0][from] == nil end
  if not ok then check(false, "tiles118: the lift / hammer / sword / shovel / pile mappings") return {} end
  t.map16 = {}
  for _, id in ipairs(M.ids(t)) do t.map16[id] = rom:bytesU16(R.map16 + id * 8, 4) end
  check(true, "tiles118: the overworld's changing tiles")
  return t
end

-- every map16 id the mappings name (from and to)
function M.ids(t)
  local set, out = {}, {}
  local function add(id) if id and not set[id] then set[id] = true; out[#out + 1] = id end end
  local function addMap(m) for a, b in pairs(m or {}) do add(a); if type(b) == "number" and m ~= t.light and m ~= t.heavy and m ~= t.pile then add(b) end end end
  addMap(t.lift); addMap(t.hammer); addMap(t.shovel)
  for lv = 0, 4 do addMap(t.sword and t.sword[lv]) end
  for id in pairs(t.light or {}) do add(id) end
  for id in pairs(t.heavy or {}) do add(id) end
  for id in pairs(t.pile or {}) do add(id) end
  for k = 16, 23 do add(t.doorAnim and t.doorAnim[k]) end
  for k = 40, 43 do add(t.doorAnim and t.doorAnim[k]) end
  for i = 0, 3 do add(t.below and t.below[i] or nil) end
  table.sort(out)
  return out
end

-- Extract's room index: the ids that change at run time
function M.map16Ids(rom, R, check)
  local t = M.extract(rom, R, check)
  if not t.lift then return nil end
  return M.ids(t), t
end

-- ------------------------------------------------------------ run time
local function T(game) return game.data and game.data.t and game.data.t.tiles118 end

local function fill(dst, src)
  for k in pairs(dst) do dst[k] = nil end
  for k, v in pairs(src or {}) do dst[k] = v end
end

-- the imported maps into the port's tables (in place: callers keep them by identity)
function M.bind(game)
  local t = T(game)
  if not (t and t.lift) or M.bound == t then return t and t.lift and t end
  M.bound = t
  local G = M.G or {}
  if G.CUT_TILES then fill(G.CUT_TILES, t.lift) end
  if G.SWORD_CUT then fill(G.SWORD_CUT, t.sword[0]) end
  local TL = require("src.zelda.alttp.Tools")
  fill(TL.DIGGABLE, t.shovel)
  fill(TL.PEG, t.peg)
  local B = require("src.zelda.alttp.BigRock")
  fill(B.LIGHT, t.light)
  fill(B.HEAVY, t.heavy)
  local idx = game.data.roomIdx
  if idx and idx.map16 then
    for k, v in pairs(t.map16 or {}) do if not idx.map16[k] then idx.map16[k] = v end end
  end
  return t
end

-- Overworld_RevealSecret: the tile left by a secret of kind 0x80.. (kTileBelow[(kind & 0xF) / 2]), or nil
function M.below(game, kind)
  local t = M.bind(game)
  if not (t and t.below and kind and kind >= 0x80) then return nil end
  return t.below[math.floor(band(kind, 0xF) / 2)] or nil
end

-- the sword's map for Link's sword byte (the Master Sword and better cut signs)
function M.swordMap(game, t)
  local inv = require("src.zelda.alttp.Menu").inventory(game)
  local lv = inv and inv[t.swordByte] or 0
  return t.sword[lv] or t.sword[0]
end

function M.install(G)
  if G.tiles118Installed then return end
  G.tiles118Installed = true
  M.G = G
  local change0 = G.owTileChange
  if not change0 then return end
  function G:owTileChange(x, y, fromTo)
    local t = M.bind(self)
    if t and not M.disabled and fromTo == G.SWORD_CUT then
      local m = M.swordMap(self, t)
      if m ~= t.sword[0] then return change0(self, x, y, m) end
    end
    return change0(self, x, y, fromTo)
  end
end

return M
