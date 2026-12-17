-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FRONT ROUND 10's IMPORT PIECE (Front1Import v11: doc.vs10): the tables the
-- Battle Mode VS card (window 0xBA, scene 0x397 toolbattle_menu) reads. Read
-- from the player's disc at import time; the addresses are where the USA
-- start.dol keeps them (format constants), never the data:
--   * the slot order by member count (0x8005FFE4): 0x80267AF8 (style 0) and
--     0x80267B88 (style 1), six rows (count 1..6) of six u32 - the data slot
--     each of the six boxes shows;
--   * the box's opening pictures (0x8006106C: the u16 sprite row by the slot's
--     countdown 3 -> 0, sdata r13 - 0x7F10);
--   * the card's music (0x80061F6C: mode 0 by the round, 0x802ED958; mode 1
--     Mt. Battle by the round mod 10, 0x802ED978; u32 sound-table rows);
--   * the timings / slide numbers in .sdata2 (r2 - 0x7740 .. - 0x76DC, floats):
--     the hold, the slide speed and its cap, the snap, the delays, the start
--     offsets, the results card's (mode 1) hold / scale;
--   * the trainer pictures (toolbattle_menu's REL, 0x14-byte rows keyed by
--     the trainer's battle model, read by 0x8025D364 through r13 - 0x7A1C):
--     +0x04 the left picture, +0x08 the right one, +0x0C / +0x10 the small
--     ones (chara_big / chara_small file ids << 16 | 0x1200); found by shape
--     (a run of rows whose first u32 is its row number << 16).

local M = {}

M.VERSION = 1
local R2, R13 = 0x804836A0, 0x80480820
M.DOL = {
  order = { [0] = 0x80267AF8, [1] = 0x80267B88 }, orderRows = 6,
  boxSprites = R13 - 0x7F10, boxSpritesN = 4,
  songColo = 0x802ED958, songColoN = 8, songMt = 0x802ED978, songMtN = 10,
  -- name = r2 offset (floats)
  floats = { hold = 0x773C, speed = 0x770C, cap = 0x7708, snap = 0x7710, boxStep = 0x76FC,
    d1 = 0x76FC, d2 = 0x76F8, d3 = 0x76F0, d4 = 0x76EC, d5 = 0x7738, d6 = 0x76E8,
    right = 0x76E4, left = 0x76E0, panelDelay = 0x76DC,
    resHold = 0x7734, resWait = 0x7724, resScaleFrom = 0x7730, resScaleStep = 0x7730, resSnap = 0x7728, resHpRate = 0x7738 },
}

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function f32(s, o)
  local v = u32(s, o)
  if not v then return nil end
  local sign = v >= 0x80000000 and -1 or 1
  local e = math.floor(v / 0x800000) % 256
  local m = v % 0x800000
  if e == 0 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
M.f32 = f32

local function offset(dol, addr)
  for i = 0, 17 do
    local fo, ad, sz = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if fo and ad and sz and sz > 0 and addr >= ad and addr < ad + sz then return fo + addr - ad end
  end
  return nil
end

-- the picture rows in toolbattle_menu's REL (pure): { [model] = { l, r, sl, sr } } (file ids, 0 = none)
function M.charaRows(rel)
  if type(rel) ~= "string" or #rel < 0x40 then return nil end
  local best, bestN
  for o = 0, #rel - 0x14 * 3, 4 do
    if u32(rel, o) == 0x10000 and u32(rel, o + 0x14) == 0x20000 and u32(rel, o + 0x28) == 0x30000 then
      local n = 0
      while o + 0x14 * n + 4 <= #rel and u32(rel, o + 0x14 * n) == (n + 1) * 0x10000 do n = n + 1 end
      if not bestN or n > bestN then best, bestN = o, n end
    end
  end
  if not best then return nil end
  local out = {}
  for k = 0, bestN - 1 do
    local p = best + 0x14 * k
    out[k + 1] = { u32(rel, p + 4) or 0, u32(rel, p + 8) or 0, u32(rel, p + 12) or 0, u32(rel, p + 16) or 0 }
  end
  return out, bestN
end

function M.read(dol, rel)
  local out = { version = M.VERSION }
  if type(dol) == "string" and #dol > 0x100 then
    local D = M.DOL
    out.order = {}
    for style, at in pairs(D.order) do
      local o = offset(dol, at)
      if o then
        local t = {}
        for r = 0, D.orderRows - 1 do
          local row = {}
          for k = 0, 5 do row[k] = u32(dol, o + r * 24 + k * 4) end
          t[r + 1] = row
        end
        out.order[style] = t
      end
    end
    local bo = offset(dol, D.boxSprites)
    if bo then out.boxSprites = {}; for k = 0, D.boxSpritesN - 1 do out.boxSprites[k] = u16(dol, bo + 2 * k) end end
    local co, mo = offset(dol, D.songColo), offset(dol, D.songMt)
    out.songColo, out.songMt = {}, {}
    if co then for k = 0, D.songColoN - 1 do out.songColo[k] = u32(dol, co + 4 * k) end end
    if mo then for k = 0, D.songMtN - 1 do out.songMt[k] = u32(dol, mo + 4 * k) end end
    out.f = {}
    for name, off in pairs(D.floats) do
      local o = offset(dol, R2 - off)
      if o then out.f[name] = f32(dol, o) end
    end
  end
  local okC, rows = pcall(M.charaRows, rel)
  out.chara = okC and rows or nil
  return out
end

return M
