-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 118: THE SEALED ENTRANCES' TILES FROM THE CARTRIDGE'S OWN RUN.
--
-- OwEvents (r26) carried a hand-copied list of the Misery Mire / Turtle Rock /
-- Skull Woods openings: their areas, the map16 positions / ids of each step
-- and the step delays. Here they are read at import:
--
--   the triggers  Ether's end (0x0811FE3A `cmp r0, #area`, 0x0811FE42 `movs
--                 r0, #bit` (save_ow_event_info), 0x0811FE4E `movs r0, #what`
--                 (Ancilla_CheckForEntranceTrigger), 0x0811FE5E `movs r0,
--                 #trigger` (trigger_special_entrance +0xB6E)); Quake's end
--                 the same at 0x0812102E / 0x08121036 / 0x08121042 /
--                 0x08121052; the fire rod's Skull Woods test (0x081178BE `cmp
--                 r0, #area`, 0x081178CA `cmp r0, #attr`) and its trigger
--                 (0x08117A58 `movs r0, #trigger`).
--   the steps     Overworld_AnimateEntrance (0x0808F148, table 0x08153BF0
--                 [trigger - 1]) run frame by frame (FrontRun) until the
--                 trigger is 0 again; every map16 tile it draws is caught at
--                 the persistent tile write 0x0808B624 (r0 = id * 4) with the
--                 position last given to the map conversion 0x08092568 (all
--                 four draw helpers 0x0808B8B8 / 0x0808B948 / 0x0808B9F8 /
--                 0x0808BAC0 end there). Each frame with draws is a step (its
--                 delay = frames since the last; the frames after the last
--                 draw stay the port's: Ambient114 times the Mire's tail).
--   checks        the event byte the routine sets has the bit; the last tile at
--                 each position equals the area's event overlay
--                 (Overworld_LoadEventOverlay's routine 0x153C04[area], run by
--                 Pile106.runThumb: the same map8 words on BG2).
--
-- The map16 words of every id drawn are read from the map16 table (merged into
-- the room index at run time by OwEvents).

local bit = require("bit")
local band, bnot = bit.band, bit.bnot

local M = { NAME = "owev118" }

M.A = {
  base = 0x03002230, trig = 0xB6E, ctr = 0x9E8, screen = 0x9C6,
  dispatch = 0x0808F148, toMap = 0x08092568, write = 0x0808B624, sound = 0x0812A324,
  overlayFns = 0x153C04, events = 0x02002280, bg2 = 0x02018000,
}
-- { site, opcode (high byte with the register) }
M.SITES = {
  mire = { area = { 0x0811FE3A, 0x2800 }, bit = { 0x0811FE42, 0x2000 }, what = { 0x0811FE4E, 0x2000 }, trigger = { 0x0811FE5E, 0x2000 } },
  tr = { area = { 0x0812102E, 0x2800 }, bit = { 0x08121036, 0x2000 }, what = { 0x08121042, 0x2000 }, trigger = { 0x08121052, 0x2000 } },
  skull = { area = { 0x081178BE, 0x2800 }, attr = { 0x081178CA, 0x2800 }, trigger = { 0x08117A58, 0x2000 } },
}
M.MAX_FRAMES = 4000

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end

-- run one entrance routine; { frames, ev = { [frame] = { draws = { { pos, id } } } }, event }
function M.runSequence(romStr, area, trigger, maxFrames)
  local FR = require("src.zelda.alttp.FrontRun")
  local A = M.A
  local S = FR.new(romStr)
  local r, iw = S.r, S.iw
  local function ib(a) return iw[(a - 0x03000000) % 0x8000] end
  local function sb(a, v) iw[(a - 0x03000000) % 0x8000] = v % 256 end
  local seq = { frames = 0, ev = {} }
  local f, cur = 0, nil
  local function ev() local e = seq.ev[f] or { draws = {}, sounds = {} }; seq.ev[f] = e; return e end
  S.hooks[A.sound] = function() local e = ev(); e.sounds[#e.sounds + 1] = r[0] % 256; r[15] = r[14] - r[14] % 2; return true end
  S.hooks[A.toMap] = function() cur = r[0]; return false end
  S.hooks[A.write] = function()
    if not cur then error("owev118: a tile written before any position", 0) end
    local e = ev(); e.draws[#e.draws + 1] = { cur, math.floor(r[0] / 4) }
    return false
  end
  sb(A.base + A.screen, area); sb(A.base + A.screen + 1, 0)
  sb(A.base + A.trig, trigger)
  local ok, why = pcall(function()
    for k = 1, maxFrames or M.MAX_FRAMES do
      f = k
      r[13] = 0x03007E00
      S.call(A.dispatch + 1, S.steps + 2000000, ib(A.base + A.trig))
      if ib(A.base + A.trig) == 0 then seq.frames = k; return end
    end
    error("owev118: the entrance routine did not end", 0)
  end)
  if not ok then return nil, tostring(why) end
  seq.event = S.ew[(A.events + area) % 0x40000]
  return seq
end

-- the steps: the frames with draws, each with its delay since the last (the
-- frames after the last draw are not a step: Ambient114 counts the Mire's tail)
function M.stages(seq)
  local out, prev = {}, 0
  for k = 1, seq.frames do
    local e = seq.ev[k]
    if e and #e.draws > 0 then
      local tiles = {}
      for _, d in ipairs(e.draws) do tiles[#tiles + 1] = { d[1], d[2] } end
      out[#out + 1] = { at = k - prev, tiles = tiles }
      prev = k
    end
  end
  return out
end

-- the last id at each position, in first-drawn order
function M.finals(stages)
  local last, order = {}, {}
  for _, st in ipairs(stages) do
    for _, t in ipairs(st.tiles) do
      if last[t[1]] == nil then order[#order + 1] = t[1] end
      last[t[1]] = t[2]
    end
  end
  local out = {}
  for _, p in ipairs(order) do out[#out + 1] = { p, last[p] } end
  return out
end

-- the area's event overlay draws the same map8 words as the last tiles
local function overlayMatches(rom, R, area, finals, map16)
  local fn = rom:u32(M.A.overlayFns + area * 4)
  if not (R and R.map16) or fn < 0x08000000 then return false end
  local all = require("src.zelda.alttp.Pile106").runThumb(rom, band(fn, bnot(1)) - 0x08000000, 4096)
  if not all then return false end
  -- the BG2 map (the helpers' own base); the Mire's inner tiles are also copied to BG1 (+0x8000)
  local stores = {}
  for _, s in ipairs(all) do
    if s[1] >= M.A.bg2 and s[1] < M.A.bg2 + 0x8000 then stores[#stores + 1] = s end
  end
  if #stores ~= #finals * 4 then return false end
  local want = {}
  for _, p in ipairs(finals) do for _, w in ipairs(map16[p[2]]) do want[w] = (want[w] or 0) + 1 end end
  for _, s in ipairs(stores) do
    if (want[s[2]] or 0) == 0 then return false end
    want[s[2]] = want[s[2]] - 1
  end
  return true
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local t = { map16 = {} }
  local ok = true
  for name, sites in pairs(M.SITES) do
    local e = {}
    for k, s in pairs(sites) do
      e[k] = imm8(rom, s[1], s[2])
      if e[k] == nil then ok = false end
      -- the trigger's store: a `ldr rX, =0xB6E` within the next instructions
      if k == "trigger" and e[k] then
        local found = false
        for d = -8, 8, 2 do
          local h = rom:u16(off(s[1] + d))
          if band(h, 0xF800) == 0x4800 then
            local la = band(s[1] + d + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4
            if rom:u32(off(la)) == M.A.trig then found = true end
          end
        end
        ok = ok and found
      end
    end
    t[name] = e
  end
  if not ok then check(false, "owev118: the entrance trigger sites (areas / bit / trigger checks / triggers)") return {} end
  for name, e in pairs(t) do
    if name ~= "map16" then
      local seq, why = M.runSequence(rom.data, e.area, e.trigger)
      if not seq then check(false, "owev118: the %s entrance routine: %s", name, tostring(why)) return {} end
      local b = e.bit or t.mire.bit
      if band(seq.event or 0, b) == 0 then check(false, "owev118: the %s routine sets the event bit", name) return {} end
      e.bit = b
      e.stages = M.stages(seq)
      e.frames = seq.frames
      local fin = M.finals(e.stages)
      for _, p in ipairs(fin) do
        if R and R.map16 and not t.map16[p[2]] then t.map16[p[2]] = rom:bytesU16(R.map16 + p[2] * 8, 4) end
      end
      for _, st in ipairs(e.stages) do
        for _, d in ipairs(st.tiles) do
          if R and R.map16 and not t.map16[d[2]] then t.map16[d[2]] = rom:bytesU16(R.map16 + d[2] * 8, 4) end
        end
      end
      if not overlayMatches(rom, R, e.area, fin, t.map16) then
        check(false, "owev118: the %s entrance's last tiles match area %02X's event overlay", name, e.area)
        return {}
      end
    end
  end
  check(true, "owev118: the Mire / Turtle Rock / Skull Woods entrances")
  return t
end

function M.install(G)
  if G.owev118Installed then return end
  G.owev118Installed = true
end

return M
