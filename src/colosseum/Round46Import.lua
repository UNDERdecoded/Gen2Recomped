-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 46 FOR THE CACHE (cacheVersion 55): THE RELIC STONE'S PURIFICATION SCENE.
--
-- No love.* here. What start.dol does after native 194's party pick (0x8025EF58 state 4):
--   * fade out, then the FLOOR of the relic scene (0x800FF730 (floor): the floor row whose
--     archive is `<room>_rl`, M3_shrine_1F_rl on the USA disc), fade in;
--   * that floor has no script: its row's NATIVE MAIN (+0x40, a module-0 relocation in
--     common_rel) runs the scene: the member's POKeMON model (0x801DE190 species /
--     personality / Shadow), then a list of SEQUENCES played one after another on it
--     (0x8025DE54: start 0x801DA9E8, wait while 0x801DA94C, remove 0x801DA8C4), each a
--     (u16 number, u16 kind) pair; kind 4 = a row of the battle-event table 0x803727C8
--     (WzxFormat.TABLE: +0x00 the wzx archive id). Two lists, picked by the scene block's
--     first word (0x804782BC): the code reads the first list address with
--     `addi r5, r13, d ; li r6, n` (mode 0) and the second with `lis rX ; addi r5, rX, lo ;
--     li r6, n` (mode 1 - the one native 194 sets);
--   * then the purification itself (0x8025E9BC: field/Relic29's lines), fade out, back.
--   * the floor's scene DAT (type 0x02) is a scene_data with the room's model sets and a
--     camera set (EventCamera.decode: eye / interest / fov).
-- Written: colosseum_round46.lua = { version, relic = { floor, archive, main, cam,
--   lists = { [0] = { archive ids }, [1] = { archive ids } }, nums = { [0] = {..}, [1] = {..} } } }

local M = {}
M.PATH = "data/generated/colosseum_round46.lua"
M.VERSION = 1
M.MAIN_AT = 0x40 -- the floor row's native Main
M.ROW = 0x4C

local byte = string.byte
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s16(v) v = v % 65536; return v >= 32768 and v - 65536 or v end

-- the native Main of the floor rows: { [floor id] = address } (common_rel module-0 relocations at row + 0x40)
function M.floorMains(rel)
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local out = {}
  if not m then return out end
  for _, r in ipairs(m.relocs) do
    local sec = m.sections[r.sec]
    local at = sec and sec.off and (sec.off + r.off)
    if at and r.module == 0 and r.type == 1 and at >= M.MAIN_AT then
      local row = at - M.MAIN_AT
      local id = u32(rel, row + 0x0C)
      if id and id > 0 and id < 0x10000 then out[id] = r.addend end
    end
  end
  return out
end

-- the two sequence lists a Main reads (pure on the DOL bytes): { { addr, n }, ... } in code order
function M.lists(dol, main, r13)
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local o0 = UL.offsetOf(secs, main)
  if not o0 then return nil end
  local out = {}
  local his = {}
  for k = 0, 0x400, 4 do
    local w = u32(dol, o0 + k)
    if not w then break end
    if w == 0x4E800020 and k > 8 then break end -- blr: the function's end
    local op, rd, ra, imm = math.floor(w / 0x4000000), math.floor(w / 0x200000) % 32, math.floor(w / 0x10000) % 32, w % 0x10000
    if op == 15 and ra == 0 then his[rd] = imm end -- lis rd, imm
    if op == 14 and rd == 5 then -- addi r5, ra, imm
      local nxt = u32(dol, o0 + k + 4)
      -- the count: li r6, n within the next few words
      local n
      for j = 1, 4 do
        local x = u32(dol, o0 + k + 4 * j)
        if x and math.floor(x / 0x10000) == 0x38C0 then n = x % 0x10000; break end
      end
      local addr
      if ra == 13 and r13 then addr = r13 + s16(imm)
      elseif his[ra] then addr = (his[ra] * 65536 + s16(imm)) % 4294967296 end
      if addr and n and n > 0 and n < 16 then out[#out + 1] = { addr = addr, n = n } end
      local _ = nxt
    end
  end
  return out
end

-- r13 (the small-data base) from the DOL's start code: lis r13, hi ; ori r13, r13, lo
function M.r13(dol)
  local UL = require("src.colosseum.UiLayout")
  for _, sc in ipairs(UL.sections(dol)) do
    if sc.text then
      for o = sc.off, sc.off + sc.size - 8, 4 do
        local w = u32(dol, o)
        if math.floor(w / 0x10000) == 0x3DA0 then
          local w2 = u32(dol, o + 4)
          if math.floor(w2 / 0x10000) == 0x61AD then return (w % 0x10000) * 65536 + w2 % 0x10000 end
        end
      end
    end
  end
end

-- a list's pairs -> archive ids (kind 4 = the event table row's +0x00)
function M.resolve(dol, addr, n)
  local UL = require("src.colosseum.UiLayout")
  local W = require("src.colosseum.WzxFormat")
  local secs = UL.sections(dol)
  local o = UL.offsetOf(secs, addr)
  if not o then return nil end
  local ids, nums = {}, {}
  for i = 0, n - 1 do
    local w = u32(dol, o + 4 * i)
    if not w then break end
    local num, kind = math.floor(w / 65536), w % 65536
    nums[#nums + 1] = { num, kind }
    if kind == 4 then
      local to = UL.offsetOf(secs, W.TABLE + num * 0x0C)
      local a = to and u32(dol, to)
      ids[#ids + 1] = (a and a > 0 and a < 0x10000) and a or false
    else
      ids[#ids + 1] = false
    end
  end
  return ids, nums
end

local function archive(imp, name)
  local disc = imp.disc
  if not (disc and disc.files) then return nil end
  for _, f in ipairs(disc.files) do
    local p = f.path:lower()
    if p == (name .. ".fsys"):lower() or p:match("/" .. name:lower() .. "%.fsys$") then
      local raw = disc:readFile(f)
      if not raw then return nil end
      return require("src.colosseum.Fsys").parse(raw, f.path)
    end
  end
end

function M.build(imp)
  local doc = { version = M.VERSION, counts = { lists = 0, seqs = 0 } }
  local rel = imp.commonRel
  local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
  if not (okD and type(dol) == "string" and type(rel) == "string") then return doc end
  -- the relic floor: the floor row whose archive ends in _rl (Floor21's doc)
  local okF, fl = pcall(function() return require("src.colosseum.Floor21").build(rel, dol, imp.fieldRooms, imp.archiveNames) end)
  local floors = okF and type(fl) == "table" and fl.floors or {}
  local rid, arch
  for id, row in pairs(floors) do
    if type(row) == "table" and type(row.archive) == "string" and row.archive:match("_rl$") then rid, arch = id, row.archive end
  end
  if not rid then return doc end
  local mains = M.floorMains(rel)
  local main = mains[rid]
  local relic = { floor = rid, archive = arch, main = main, lists = {}, nums = {} }
  if main then
    local r13 = M.r13(dol)
    local ls = M.lists(dol, main, r13) or {}
    for i, l in ipairs(ls) do
      local ids, nums = M.resolve(dol, l.addr, l.n)
      if ids then
        relic.lists[i - 1], relic.nums[i - 1] = ids, nums
        doc.counts.lists = doc.counts.lists + 1
        doc.counts.seqs = doc.counts.seqs + #ids
      end
    end
  end
  -- the scene's camera (scene_data +0x04)
  local fs = archive(imp, arch)
  if fs then
    for _, e in ipairs(fs.entries) do
      if e.fileType == 0x02 then
        local okR, raw = pcall(fs.read, fs, e)
        local dat = okR and raw and require("src.colosseum.HalDat").parse(raw)
        local cam = dat and require("src.colosseum.EventCamera").decode(dat)
        if cam then relic.cam = cam; break end
      end
    end
  end
  doc.relic = relic
  return doc
end

function M.write(imp)
  local doc = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.round46 = doc.counts.seqs end
  return doc
end

function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
