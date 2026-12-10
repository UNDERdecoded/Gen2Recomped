-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 106: AN OPENED ROCK PILE STAYS OPEN (the Bonk Fairies' caves).
--
-- The GBA's SmashRockPile_fromLift (0x0808CB08) calls Overworld_RevealSecret
-- (0x0813386C), which leaves kTileBelow[(secret & 0xF) >> 1] (GBA table
-- 0x0822C824, map16 * 4) in +0x97C; for the secrets 0x84 / 0x85 that entry
-- is 0xFFFF. Then (0x0808CB56..) `cmp r1, #-1` -> save_ow_event_info
-- (`ldr r2, =0x02002280` 0x0808CB68) [area] |= 0x20 (`movs r2, #0x20`
-- 0x0808CB6E), sound 0x7B, the door counter 0x28 (the stairs 0x918..0x91B
-- are drawn). The bit is in the save: whenever the area loads,
-- Overworld_HandleOverlaysAndBombDoors runs the area's event overlay
-- (Overworld_LoadEventOverlay's routine from the pointer table 0x153C04),
-- which writes the opened stairs' map8 words into the BG2 map again.
--
-- The port opened the pile (Dash.rockPile, r105's pileSecret) in the map
-- patch only: after a reload or a new session the pile was shut again and
-- the cave could not be entered. Now the smash of a pile over 0x84 / 0x85
-- sets the area's event bit (progress.owEvents, saved), and the area's
-- overlay -- the routine run at import (M.runThumb: Castle44's with calls), its stores
-- checked to be the map8 words of map16 0x918..0x91B at the secret's cell --
-- is laid whenever the area loads with the bit set.
-- r107: the sound 0x7B is played (Sfx.start) after the event bit.

local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = { NAME = "pile106" }

M.CODE = {
  cmpFFFF = 0x0808CB5E,   -- cmp r1, r0 (r0 = -1: movs r0, #1 / rsbs r0, r0, #0 at 0x0808CB5A / 5C)
  minus1 = 0x0808CB5A,
  evLit = 0x0808CB68,     -- ldr r2, =save_ow_event_info
  evBit = 0x0808CB6E,     -- movs r2, #0x20
  sfx = 0x0808CB74,       -- movs r0, #0x7b
  tileBelow = 0x0822C824, -- kTileBelow (map16 * 4), entry 2 = 0xFFFF
  overlayFns = 0x153C04,  -- Overworld_LoadEventOverlay's per-area routines (file offset)
  bg2 = 0x02018000,       -- the BG2 map they write
  stairs = 0x918,         -- the opened pile (kDoorAnimTiles[40..43])
}
M.EVENTS = 0x02002280

local function off(a) return a - 0x08000000 end
local function litOf(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  local la = band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4
  return rom:u16(off(la)) + rom:u16(off(la) + 2) * 65536
end
local function movs(rom, a, rd)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x2000 or band(rshift(h, 8), 7) ~= rd then return nil end
  return band(h, 0xFF)
end

-- a straight-line Thumb routine (file offset) with calls (bl) followed: its halfword stores as
-- { addr, value } (nil, reason on anything it cannot follow). Castle44.runThumb without calls, ands /
-- orrs / asrs: the pile areas' routines call a shared helper with the position in r0 (0x0808F678).
function M.runThumb(rom, off0, maxOps)
  local r = {}
  for i = 0, 15 do r[i] = 0 end
  local stores, ops, stack = {}, 0, {}
  local M32 = 4294967296
  local function w(v) return v % M32 end
  local function run(pc, depth)
    if depth > 4 then return nil, "too deep" end
    while true do
      ops = ops + 1
      if ops > (maxOps or 2048) then return nil, "too long" end
      local op = rom:u16(pc)
      local top5 = rshift(op, 11)
      local nextPc = pc + 2
      if band(op, 0xFE00) == 0xB400 or band(op, 0xFF00) == 0xBC00 or band(op, 0xFF00) == 0xB000 then
        -- push / pop without pc / add, sub sp: nothing the stores depend on
      elseif band(op, 0xFF00) == 0xBD00 or band(op, 0xFF80) == 0x4700 then
        return true
      elseif band(op, 0xFF00) == 0x4600 then
        local rd = bor(bit.lshift(band(rshift(op, 7), 1), 3), band(op, 7))
        r[rd] = r[band(rshift(op, 3), 0xF)]
      elseif band(op, 0xFF00) == 0x4400 then
        local rd = bor(bit.lshift(band(rshift(op, 7), 1), 3), band(op, 7))
        r[rd] = w(r[rd] + r[band(rshift(op, 3), 0xF)])
      elseif band(op, 0xFC00) == 0x4000 then                  -- ALU rd, rs
        local k, rs, rd = band(rshift(op, 6), 15), r[band(rshift(op, 3), 7)], band(op, 7)
        if k == 0 then r[rd] = band(r[rd], rs) % M32
        elseif k == 1 then r[rd] = bit.bxor(r[rd], rs) % M32
        elseif k == 12 then r[rd] = bor(r[rd], rs) % M32
        elseif k == 14 then r[rd] = band(r[rd], bit.bnot(rs)) % M32
        elseif k == 9 then r[rd] = w(-rs)
        elseif k == 15 then r[rd] = bit.bnot(rs) % M32
        elseif k == 13 then r[rd] = w(r[rd] * rs)
        else return nil, ("alu %04X at %06X"):format(op, pc) end
      elseif top5 == 0x12 then                                -- str rd, [sp, #imm8 * 4] (this frame's slot)
        stack[depth * 1024 + band(op, 0xFF)] = r[band(rshift(op, 8), 7)]
      elseif top5 == 0x13 then                                -- ldr rd, [sp, #imm8 * 4]
        r[band(rshift(op, 8), 7)] = stack[depth * 1024 + band(op, 0xFF)] or 0
      elseif top5 == 0x09 then
        local la = band(pc + 4, bit.bnot(3)) + band(op, 0xFF) * 4
        r[band(rshift(op, 8), 7)] = rom:u32(la)
      elseif band(op, 0xFE00) == 0x1800 then
        r[band(op, 7)] = w(r[band(rshift(op, 3), 7)] + r[band(rshift(op, 6), 7)])
      elseif band(op, 0xFE00) == 0x1A00 then
        r[band(op, 7)] = w(r[band(rshift(op, 3), 7)] - r[band(rshift(op, 6), 7)])
      elseif band(op, 0xFE00) == 0x1C00 then
        r[band(op, 7)] = w(r[band(rshift(op, 3), 7)] + band(rshift(op, 6), 7))
      elseif band(op, 0xFE00) == 0x1E00 then
        r[band(op, 7)] = w(r[band(rshift(op, 3), 7)] - band(rshift(op, 6), 7))
      elseif top5 == 0x04 then
        r[band(rshift(op, 8), 7)] = band(op, 0xFF)
      elseif top5 == 0x06 then
        local d = band(rshift(op, 8), 7); r[d] = w(r[d] + band(op, 0xFF))
      elseif top5 == 0x07 then
        local d = band(rshift(op, 8), 7); r[d] = w(r[d] - band(op, 0xFF))
      elseif top5 == 0x00 then
        r[band(op, 7)] = w(r[band(rshift(op, 3), 7)] * 2 ^ band(rshift(op, 6), 31))
      elseif top5 == 0x01 or top5 == 0x02 then                -- lsrs / asrs (values stay below 2^31 here)
        local n = band(rshift(op, 6), 31); if n == 0 then n = 32 end
        r[band(op, 7)] = math.floor(r[band(rshift(op, 3), 7)] / 2 ^ n)
      elseif top5 == 0x11 then
        local a = r[band(rshift(op, 3), 7)] + band(rshift(op, 6), 31) * 2
        if a < 0x08000000 or a >= 0x08000000 + rom.size then return nil, ("ldrh from %08X"):format(a) end
        r[band(op, 7)] = rom:u16(a - 0x08000000)
      elseif top5 == 0x10 then
        local a = r[band(rshift(op, 3), 7)] + band(rshift(op, 6), 31) * 2
        stores[#stores + 1] = { a, band(r[band(op, 7)], 0xFFFF) }
      elseif band(op, 0xF800) == 0xF000 and band(rom:u16(pc + 2), 0xF800) == 0xF800 then
        local hi = band(op, 0x7FF)
        if hi >= 0x400 then hi = hi - 0x800 end
        local tgt = pc + 4 + hi * 4096 + band(rom:u16(pc + 2), 0x7FF) * 2
        local ok, why = run(tgt, depth + 1)
        if not ok then return nil, why end
        nextPc = pc + 4
      else
        return nil, ("opcode %04X at %06X"):format(op, pc)
      end
      pc = nextPc
    end
  end
  local ok, why = run(off0, 0)
  if not ok then return nil, why end
  return stores
end

-- the secret kinds whose kTileBelow entry is 0xFFFF (no tile below: the event bit)
function M.opensEvent(t, kind)
  if not (t and t.noTile and kind) or kind < 0x80 then return false end
  return band(kind, 0xF) >= t.noTile * 2 and band(kind, 0xF) < t.noTile * 2 + 2
end

-- read at import; {} (the old behaviour) on any mismatch
function M.extract(rom, R, check)
  if not rom or not R then return {} end
  local C = M.CODE
  local ok = movs(rom, C.minus1, 0) == 1 and rom:u16(off(C.minus1) + 2) == 0x4240 and rom:u16(off(C.cmpFFFF)) == 0x4281
  local evAt = litOf(rom, C.evLit)
  local evBit = movs(rom, C.evBit, 2)
  local sfx = movs(rom, C.sfx, 0)
  ok = ok and evAt == M.EVENTS and evBit ~= nil and sfx ~= nil
  -- the kTileBelow entry that is 0xFFFF
  local noTile
  for i = 0, 3 do if rom:u16(off(C.tileBelow) + i * 2) == 0xFFFF then noTile = i end end
  ok = ok and noTile ~= nil
  local t = { bit = evBit, sfx = sfx, noTile = noTile, areas = {} }
  local n = 0
  if ok and R.owSecrets and R.map16 then
    local want = {}
    for k = 0, 3 do want[k] = rom:bytesU16(R.map16 + (C.stairs + k) * 8, 4) end
    for a = 0, math.min(0x7F, (R.owSecretCount or 0) - 1) do
      local p = rom:ptr(R.owSecrets + a * 4)
      for k = 0, 63 do
        local pos = rom:u16(p + k * 4)
        if pos == 0xFFFF then break end
        local kind = rom:u8(p + k * 4 + 2)
        if M.opensEvent(t, kind) then
          local fn = rom:u32(C.overlayFns + a * 4)
          local stores = fn >= 0x08000000 and M.runThumb(rom, band(fn, 0xFFFFFFFE) - 0x08000000, 2048)
          pos = band(pos, 0x7FFF)
          local cx0, cy0 = (pos % 128), math.floor(pos / 128) * 2   -- the secret's 8 px cell (top left)
          local cells, good = {}, stores and #stores == 16
          for _, s in ipairs(stores or {}) do
            local o = s[1] - C.bg2
            if o < 0 or o >= 0x8000 or o % 2 ~= 0 then good = false break end
            local cx, cy = require("src.zelda.alttp.Castle44").cellOf(o / 2)
            -- the word must be the stairs' map8 word for its quarter of the 32 x 32 block
            local qx, qy = cx - cx0, cy - cy0
            if qx < 0 or qx > 3 or qy < 0 or qy > 3 then good = false break end
            local m = want[math.floor(qy / 2) * 2 + math.floor(qx / 2)]
            if m[(qy % 2) * 2 + (qx % 2) + 1] ~= s[2] then good = false break end
            cells[#cells + 1] = { cx, cy, s[2] }
          end
          if good then t.areas[a] = { pos = pos, kind = kind, cells = cells }; n = n + 1 end
        end
      end
    end
  end
  ok = ok and n > 0
  check(ok, "pile106: SmashRockPile_fromLift's event bit, kTileBelow, the piles' event overlays: " .. n)
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.bit and t
end
M.T = T

local function events(game)
  game.progress.owEvents = game.progress.owEvents or {}
  return game.progress.owEvents
end
function M.event(game, area) return events(game)[tostring(area)] or 0 end

-- the pile's top left at world (x, y) of the pile tile Link ran into (Dash.rockPile's lookup), or nil
local function pileTopLeft(game, x, y)
  local m16 = game.data.roomIdx and game.data.roomIdx.map16
  if not m16 or not m16[0x226] then return nil end
  local O = require("src.zelda.alttp.Overworld")
  local D = require("src.zelda.alttp.Dash")
  local tx, ty = math.floor(x / 16) * 16, math.floor(y / 16) * 16
  local screen = O.screenAt(game.link.world, tx, ty)
  if not screen then return nil end
  local n = game.data:mapNumber("bg2", screen)
  local lx, ly = (tx % 512) / 8, (ty % 512) / 8
  local cells = { O.cellIndex(lx, ly), O.cellIndex(lx + 1, ly), O.cellIndex(lx, ly + 1), O.cellIndex(lx + 1, ly + 1) }
  for k = 0, 3 do
    local w = m16[0x226 + k]
    local same = w ~= nil
    for c = 1, 4 do if same and game.data:mapWord(n, cells[c]) ~= w[c] then same = false end end
    if same then return tx + D.PILE_DX[k], ty + D.PILE_DY[k] end
  end
  return nil
end

-- the smash: a pile over a secret without a tile below sets the area's event bit
function M.afterSmash(game, ux, uy)
  local t = T(game)
  if not (t and ux and game.area) then return false end
  local kind = require("src.zelda.alttp.Dash").pileSecret(game, ux, uy)
  if not M.opensEvent(t, kind) then return false end
  local O = require("src.zelda.alttp.Overworld")
  local screen = O.screenAt(game.link.world, ux, uy)
  local area = screen and game.ow:area(screen)
  if not area then return false end
  local e = events(game)
  e[tostring(area.parent)] = bor(e[tostring(area.parent)] or 0, t.bit)
  game.pile106Events = (game.pile106Events or 0) + 1
  -- r107: then the sound (`movs r0, #0x7b` 0x0808CB74 -> 0x0812A324, Sfx.start)
  local okS, Sfx = pcall(require, "src.zelda.alttp.Sfx")
  if okS and Sfx.start and t.sfx then pcall(Sfx.start, game, t.sfx, "pile106") end
  return true
end

local function setCell(game, world, x, y, word)
  local O = require("src.zelda.alttp.Overworld")
  local screen = O.screenAt(world, x, y)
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

-- Overworld_HandleOverlaysAndBombDoors for a pile area (on its load)
function M.applyOverlay(game)
  local t = T(game)
  if not (t and game.area) then return false end
  local parent = game.area.parent
  local a = t.areas[parent] or t.areas[tostring(parent)]
  if not a or band(M.event(game, parent), t.bit) == 0 then return false end
  local world = parent >= 0x40 and "dw" or "lw"
  if game.link.world ~= world then return false end
  for _, c in ipairs(a.cells) do setCell(game, world, game.area.x + c[1] * 8, game.area.y + c[2] * 8, c[3]) end
  game.pile106Overlays = (game.pile106Overlays or 0) + 1
  return true
end

function M.install(G)
  if G.pile106Installed then return end
  G.pile106Installed = true
  local D = require("src.zelda.alttp.Dash")
  local rp0 = D.rockPile
  function D.rockPile(game, x, y)
    local ux, uy
    if T(game) then ux, uy = pileTopLeft(game, x, y) end
    local r = rp0(game, x, y)
    if r and ux then M.afterSmash(game, ux, uy) end
    return r
  end
  local owFrame = G.escapeOwFrame
  if owFrame then
    function G:escapeOwFrame(inp)
      if self.area and T(self) then
        local key = tostring(self.area.parent) .. ":" .. tostring(self.link.world)
        if self.pile106Key ~= key then
          self.pile106Key = key
          M.applyOverlay(self)
        end
      end
      return owFrame(self, inp)
    end
  end
  local enter0 = G.enterRoom
  if enter0 then
    function G:enterRoom(e)
      self.pile106Key = nil
      return enter0(self, e)
    end
  end
end

return M
