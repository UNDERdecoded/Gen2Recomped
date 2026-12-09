-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 121: THE DARK WORLD'S PEG FIELD (HandlePegPuzzles' second branch).
--
-- GBA 0x0808D3EC (called by the hammer's tile interaction for every peg
-- driven in; Link's block 0x03002230). Its first branch is the Light World's
-- three-peg puzzle (Peg81). The second: when the area (+0x9C6) is
-- `cmp r0, #area` (0x0808D494) the counter +0xB70 goes up by one per peg
-- (0x0808D49E..0x0808D4A2, no event test, no order) and at exactly
-- `cmp r0, #n` (0x0808D4A8):
--   * the area's event byte (the literal of 0x0808D4AC, 0x02002280 + area)
--     gets `movs r1, #bit` (0x0808D4B0),
--   * the sound `movs r0, #id` (0x0808D4B6) is played (0x0808D4BA -> the
--     player 0x0812A324),
--   * +0xC04 = `movs r0, #i` (0x0808D4C2: the index into kDoorAnimTiles)
--     and +0xC0A = `movs r0, #p; lsls r0, #s` (0x0808D4CA / 0x0808D4CC: the
--     map16 position y / 16 * 0x80 + x / 16 * 2 from the area's corner),
--     then 0x08074354 (0x0808D4D0) runs Overworld_DoMapUpdate32x32
--     (0x080729E4: the 2 x 2 map16 kDoorAnimTiles[i .. i + 3], the table at
--     the literal of 0x08072A0A, drawn at the position, persistent through
--     0x0808B624) and clears +0xC04.
-- The counter is zeroed when an area loads (as Peg81's: Regrow81.reload ->
-- Peg81.reset). The event bit is in the save: whenever the area loads, the
-- area's event overlay (0x153C04[area], run at import with Pile106.runThumb)
-- draws the same block again.
--
-- Here the immediates / literals are read at import and checked (the calls'
-- targets, the event byte = 0x02002280 + area, the table's block of four
-- consecutive ids), the area's event overlay is run and its stores checked
-- to be the map8 words of that 2 x 2 block at that position; the cells are
-- kept (data.t.pegs121). At run time every peg driven in on that area counts
-- (after the peg's own sound, Tiles119 / Peg81); the n-th sets the bit,
-- plays the sound and lays the cells (the frame of the hit, as the GBA's
-- DoMapUpdate32x32); the area's load with the bit lays them again.

local bit = require("bit")
local band, bor, bnot, rshift = bit.band, bit.bor, bit.bnot, bit.rshift

local M = { NAME = "pegs121" }

M.SITES = {
  area = 0x0808D494,     -- cmp r0, #area
  count = 0x0808D4A8,    -- cmp r0, #n
  evLit = 0x0808D4AC,    -- ldr r2, =event byte
  bit = 0x0808D4B0,      -- movs r1, #bit
  sound = 0x0808D4B6,    -- movs r0, #id
  call = 0x0808D4BA,     -- bl the player
  idxOff = 0x0808D4BE,   -- ldr r0, =0xC04
  idx = 0x0808D4C2,      -- movs r0, #i
  posOff = 0x0808D4C6,   -- ldr r0, =0xC0A
  pos = 0x0808D4CA,      -- movs r0, #p
  posShift = 0x0808D4CC, -- lsls r0, r0, #s
  update = 0x0808D4D0,   -- bl 0x08074354
  update32 = 0x08074356, -- bl Overworld_DoMapUpdate32x32
  tableLit = 0x08072A0A, -- ldr r0, =kDoorAnimTiles
  player = 0x0812A324,
}
M.EVENTS = 0x02002280
M.OVERLAYS = 0x153C04    -- Overworld_LoadEventOverlay's per-area routines (file offset)
M.BG2 = 0x02018000

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, op, mask)
  local h = rom:u16(off(a))
  if band(h, mask or 0xF800) ~= op then return nil end
  return band(h, 0xFF)
end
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
M.imm8, M.lit, M.blTarget = imm8, lit, blTarget

-- the 8 px cells of the 2 x 2 map16 block `ids` (map8 words m8[k]) at map16 position pos:
-- { cx, cy, word } in the area's 8 px grid
function M.blockCells(pos, m8)
  local cx0, cy0 = pos % 128, math.floor(pos / 128) * 2
  local out = {}
  for k = 0, 3 do
    local w = m8[k]
    for q = 0, 3 do
      out[#out + 1] = { cx0 + (k % 2) * 2 + q % 2, cy0 + math.floor(k / 2) * 2 + math.floor(q / 2), w[q + 1] }
    end
  end
  return out
end

function M.extract(rom, R, check)
  if not (rom and rom.data and R and R.map16) then return {} end
  local S = M.SITES
  local t = {
    area = imm8(rom, S.area, 0x2800), count = imm8(rom, S.count, 0x2800),
    bit = imm8(rom, S.bit, 0x2100, 0xFF00), sound = imm8(rom, S.sound, 0x2000, 0xFF00),
    idx = imm8(rom, S.idx, 0x2000, 0xFF00),
  }
  local ev = lit(rom, S.evLit)
  local p, sh = imm8(rom, S.pos, 0x2000, 0xFF00), rom:u16(off(S.posShift))
  local ok = t.area and t.count and t.bit and t.sound and t.idx and p and ev == M.EVENTS + (t.area or 0)
    and lit(rom, S.idxOff) == 0xC04 and lit(rom, S.posOff) == 0xC0A
    and band(sh, 0xF83F) == 0x0000          -- lsls r0, r0, #s
    and blTarget(rom, S.call) == S.player and blTarget(rom, S.update) == 0x08074354
    and blTarget(rom, S.update32) == 0x080729E4
  if ok then t.pos = p * 2 ^ band(rshift(sh, 6), 31) end
  local tab = ok and lit(rom, S.tableLit)
  ok = ok and tab and tab >= 0x08000000 and t.pos < 0x2000 and t.pos % 2 == 0
  if ok then
    t.ids = {}
    for k = 0, 3 do t.ids[k] = math.floor(rom:u16(off(tab) + (t.idx + k) * 2) / 4) end
    for k = 1, 3 do ok = ok and t.ids[k] == t.ids[0] + k end
  end
  if not ok then check(false, "pegs121: HandlePegPuzzles' second branch (area / count / event / sound / block)") return {} end
  -- the 2 x 2 block's map8 words, and the area's event overlay checked against them
  local m8 = {}
  for k = 0, 3 do m8[k] = rom:bytesU16(R.map16 + t.ids[k] * 8, 4) end
  t.cells = M.blockCells(t.pos, m8)
  local want = {}
  for _, c in ipairs(t.cells) do want[c[1] .. ":" .. c[2]] = c[3] end
  local fn = rom:u32(M.OVERLAYS + t.area * 4)
  local stores = fn >= 0x08000000 and require("src.zelda.alttp.Pile106").runThumb(rom, band(fn, 0xFFFFFFFE) - 0x08000000, 2048)
  local good = stores and #stores == #t.cells
  local C44 = require("src.zelda.alttp.Castle44")
  for _, s in ipairs(stores or {}) do
    local o = s[1] - M.BG2
    if o < 0 or o >= 0x8000 or o % 2 ~= 0 then good = false break end
    local cx, cy = C44.cellOf(o / 2)
    if want[cx .. ":" .. cy] ~= s[2] then good = false break end
  end
  if not good then check(false, "pegs121: the peg field's event overlay (0x153C04[area]) against the 2 x 2 block") return {} end
  check(true, "pegs121: HandlePegPuzzles' second branch and the area's event overlay")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.area and t.cells and t
end
M.T = T

local function events(game)
  game.progress.owEvents = game.progress.owEvents or {}
  return game.progress.owEvents
end
function M.event(game, area) return events(game)[tostring(area)] or 0 end

local function world(t) return t.area >= 0x40 and "dw" or "lw" end
local function here(game, t)
  return game.area and game.link and game.area.parent == t.area and game.link.world == world(t)
end

local function setCell(game, w, x, y, word)
  local O = require("src.zelda.alttp.Overworld")
  local screen = O.screenAt(w, x, y)
  if not screen then return end
  local n = game.data:mapNumber("bg2", screen)
  if not n then return end
  game.data.mapPatch = game.data.mapPatch or {}
  local p = game.data.mapPatch[n] or {}
  game.data.mapPatch[n] = p
  p[O.cellIndex((x % 512) / 8, (y % 512) / 8)] = word
  if game.ow and game.ow.attrCache then game.ow.attrCache[screen] = nil end
  if game.view and game.view.screens then game.view.screens[screen] = nil end
end

-- the block's cells on the loaded area
function M.lay(game)
  local t = T(game)
  if not (t and here(game, t)) then return false end
  for _, c in ipairs(t.cells) do setCell(game, world(t), game.area.x + c[1] * 8, game.area.y + c[2] * 8, c[3]) end
  game.pegs121Laid = (game.pegs121Laid or 0) + 1
  return true
end

-- the area's load: with the bit, the overlay
function M.applyOverlay(game)
  local t = T(game)
  if not (t and here(game, t)) or band(M.event(game, t.area), t.bit) == 0 then return false end
  return M.lay(game)
end

-- a peg was driven in (after its own sound)
function M.hammered(game)
  local t = T(game)
  if M.disabled or not (t and here(game, t)) then return false end
  local c = band((game.pegCount121 or 0) + 1, 0xFFFF)
  game.pegCount121 = c
  if c ~= t.count then return false end
  local e = events(game)
  e[tostring(t.area)] = bor(e[tostring(t.area)] or 0, t.bit)
  pcall(require("src.zelda.alttp.Sfx").start, game, t.sound, "pegs121")
  M.lay(game)
  game.pegs121Solved = (game.pegs121Solved or 0) + 1
  return true
end

function M.reset(game) game.pegCount121 = 0 end

function M.install(G)
  if G.pegs121Installed then return end
  G.pegs121Installed = true
  local P = require("src.zelda.alttp.Peg81")
  if not P.pegs121Wrapped then
    P.pegs121Wrapped = true
    local reset0 = P.reset
    function P.reset(game)
      M.reset(game)
      return reset0(game)
    end
  end
  local change0 = G.owTileChange
  if change0 then
    function G:owTileChange(x, y, fromTo, ...)
      local r = change0(self, x, y, fromTo, ...)
      if r and T(self) and fromTo == require("src.zelda.alttp.Tools").PEG then M.hammered(self) end
      return r
    end
  end
  local owFrame = G.escapeOwFrame
  if owFrame then
    function G:escapeOwFrame(inp)
      if self.area and self.link and T(self) then
        local key = tostring(self.area.parent) .. ":" .. tostring(self.link.world)
        if self.pegs121Key ~= key then
          self.pegs121Key = key
          M.applyOverlay(self)
        end
      end
      return owFrame(self, inp)
    end
  end
  local enter0 = G.enterRoom
  if enter0 then
    function G:enterRoom(e)
      self.pegs121Key = nil
      return enter0(self, e)
    end
  end
end

return M
