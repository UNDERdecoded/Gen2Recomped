-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, V37 CANDIDATE IMPORT PIECE (-- xdgift1, XD-GIFTS-1): THE GIFT POKeMON'S NICKNAME. No game data here;
-- no love.*. xdv37: HOOKED into XdImport in cache 37 (the line below, after XdShinyImport) -
--   do local okG, eG = pcall(function() local okD, dol = pcall(self.disc.readDol, self.disc); return require("src.xd.XdGift1Import").finish(self, okD and dol or nil) end); if not okG then self.log[#self.log + 1] = "xdgift1: " .. tostring(eG) end end
-- FROM CODE (start.dol): gift 8's case of 43.37 (0x801C88BC .. 0x801C8914, every language branch of 0x8005C070)
-- copies one ASCII string - `addi r4, r2, imm` at M.NICK_AT - into the record's nickname (0x80106C8C). r2 = the
-- `lis r2 / ori r2` pair of the boot code. Written: xd_gift1.lua = { nick = { [8] = <string> } }. Without the file
-- XdGift1 names the POKeMON by its species.

local M = {}
M.PATH = "data/generated/xd_gift1.lua"
M.NICK_AT = { [8] = 0x801C88C0 } -- addi r4, r2, -0x563C
M.MAX = 10

local function u32(s, o) local a, b, c, d = string.byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end

-- (pure) r2 from the first lis r2 / ori r2, r2 pair in a text section
function M.r2(dol, secs)
  for _, sc in ipairs(secs) do
    if sc.text then
      for o = sc.off, sc.off + sc.size - 8, 4 do
        local w = u32(dol, o)
        if w and math.floor(w / 0x10000) == 0x3C40 then
          local w2 = u32(dol, o + 4)
          if w2 and math.floor(w2 / 0x10000) == 0x6042 then return (w % 0x10000) * 65536 + w2 % 0x10000 end
        end
      end
    end
  end
  return nil
end

-- (pure) start.dol -> { nick = { [id] = string } } (nil + why)
function M.fromDol(dol)
  if type(dol) ~= "string" then return nil, "no start.dol" end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local r2 = M.r2(dol, secs)
  if not r2 then return nil, "no r2" end
  local out = { nick = {} }
  for id, at in pairs(M.NICK_AT) do
    local o = UL.offsetOf(secs, at)
    local w = o and u32(dol, o)
    if w and math.floor(w / 0x10000) == 0x3882 then -- addi r4, r2, imm
      local so = UL.offsetOf(secs, (r2 + s16(w % 0x10000)) % 4294967296)
      if so then
        local t = {}
        for k = 0, M.MAX - 1 do
          local b = dol:byte(so + k + 1)
          if not b or b == 0 then break end
          if b < 0x20 or b > 0x7E then t = nil; break end
          t[#t + 1] = string.char(b)
        end
        if t and #t > 0 then out.nick[id] = table.concat(t) end
      end
    end
  end
  return out
end

function M.finish(imp, dol)
  local t, why = M.fromDol(dol)
  if not t then imp.log[#imp.log + 1] = "xdgift1 import: " .. tostring(why); return nil end
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(t) .. "\n")
  return t
end

-- the run side (nil before the bump unless a kit wrote the file)
function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and type(v.nick) == "table" and v or nil
end

return M
