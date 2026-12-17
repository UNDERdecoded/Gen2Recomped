-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FX ROUND 4'S IMPORT PIECE (needs a cacheVersion bump): the battle sequences' TYPE-4 effect commands of
-- kinds 1..12 (round 1 kept kind 0, the colour lists, only). Each body is read the way start.dol's parser
-- 0x801364A8 does (jump table 0x80363C70; the record's data starts at body + 0x0C = D):
--   * kind 9 (0x80137114; object 0x8013DC18): D+0 key count, D+4 mode (3: D+8 the SCREEN word, keys from
--     D+0x0C; 2: screen 1, keys from D+8), keys of 0x10 bytes { f32 from, f32 to, s32 frames, - }.
--     screen 0 = the battler's AFTERIMAGES (0x8013DE6C), 1 = the SCREEN MOTION BLUR (0x8013E258).
--   * kind 12 (0x80136FAC; object 0x8013F000): D+0 short (copy also draws the particles), D+4 short (follow
--     the joint every frame), D+8 size, D+0x0C strength, D+0x10 data size, D+0x14 mode (2: D+0x18 the grow
--     share, 1: 1.0 with no word), the WARP picture (a texture header + I8 image) at (D + 0x3B (- 4 for
--     mode 1)) & ~31: the screen distortion (indirect texture, 0x8013F410).
--   * kind 8 (0x80136C10; object 0x8013D6B8): D+0 the coordinate kind (0 reflection), D+4 blend (else
--     modulate), D+8 key count, D+0x0C mode (2: keys from D+0x10): the battler MIRRORS the scene
--     (0x8013D984 -> 0x800E61BC: a screen-copy TObj on every DObj, 0x800DFABC).
--   * kind 5 (0x8013694C; object 0x80138B00): ten floats D+0..0x24, D+0x28 count, D+0x2C rate, D+0x30
--     fade frame, a model DAT of D+0x34 bytes at (D + 0x5B) & ~31: up to 32 copies of the model flying
--     along random quadratic paths (0x80139378 / 0x80139074) - leaves, petals, feathers.
--   * kind 11 (0x80136EB4; object 0x8013FBE0): D+0 the DAT size, D+8 / D+0x0C / D+0x10 words, the DAT at
--     (D + 0x37) & ~31 (the colosseum names / intro titles, Sandstorm, Sunny Day).
--   * kind 1 (0x8013657C; object 0x80139820): four vectors D+0..0x2C, floats D+0x30..0x38, integers D+0x3C
--     (bolts) / D+0x40 (branch depth) / D+0x44 (colour) / D+0x48 (joint) and an RGBA8 picture of D+0x4C
--     bytes at (D + 0x73) & ~31 (Thunder's bolts; drawn by battle/fx/Bolt5).
-- No love.* here. Written into the player's cache (nothing in the repo):
--   data/generated/colosseum_fx4.lua = { version, seqs = { [archiveId] = { [record id] = command } }, counts,
--     classes = { [move] = the effect class's first function (v2) } }
--   data/generated/colosseum_fx4/t<n>.gxt  a command's picture (texture header + image, as on the disc)

local W = require("src.colosseum.battle.fx.WzxWalk")

local M = {}
M.PATH = "data/generated/colosseum_fx4.lua"
M.DIR = "data/generated/colosseum_fx4/"
M.VERSION = 2 -- fx r5: kind 1 integers (bolts, depth, colour, joint)
M.WZX_FILE = 0x20

local floor = math.floor
local u32, s32 = W.u32, W.s32
local function f32(s, o)
  local v = u32(s, o)
  if not v then return nil end
  local sign = v >= 0x80000000 and -1 or 1
  local e = floor(v / 0x800000) % 256
  local m = v % 0x800000
  if e == 0 then return m == 0 and 0 or sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
M.f32 = f32
local function q(v) return v and floor(v * 100000 + 0.5) / 100000 or nil end
local function down(x) return floor(x / 32) * 32 end
local function up(x) return floor((x + 31) / 32) * 32 end

-- the game's texture header (0x800EFD3C): u16 w, u16 h, +5 image count, +8 the format CODE, +0x28.. image
-- offsets from the header; the code -> GX format (0x800EFE08 switch)
M.FORMAT_CODE = { [0x00] = 8, [0x01] = 9, [0x30] = 10, [0x41] = 2, [0x42] = 1, [0x43] = 3, [0x44] = 4, [0x45] = 6,
  [0x90] = 5, [0xA0] = 1, [0xB0] = 14 }
function M.texHeader(s, o)
  local w, h = u32(s, o) and floor(u32(s, o) / 65536), u32(s, o) and u32(s, o) % 65536
  local code = u32(s, o + 8)
  local img = u32(s, o + 0x28)
  if not (w and h and code and img) or w < 1 or h < 1 or w > 1024 or h > 1024 then return nil end
  return { w = w, h = h, code = code, fmt = M.FORMAT_CODE[code], image = img }
end

-- the keys of a value list: n rows of { from, to, frames } (0x10 bytes each)
local function keys(s, e, n)
  local out = {}
  if not n or n < 0 or n > 64 then return out end
  for i = 0, n - 1 do
    local o = e + i * 0x10
    out[#out + 1] = { q(f32(s, o)), q(f32(s, o + 4)), s32(s, o + 8) or 0 }
  end
  return out
end

-- one command body at b (the record body) -> a plain table, or nil
function M.command(s, b)
  local kind, time = s32(s, b), s32(s, b + 4)
  local D = b + 0x0C
  local c = { kind = kind, time = time }
  if kind == 9 then
    local n, mode = s32(s, D), s32(s, D + 4)
    c.mode = mode
    if mode == 3 then c.screen = s32(s, D + 8); c.keys = keys(s, D + 0x0C, n)
    elseif mode == 2 then c.screen = 1; c.keys = keys(s, D + 8, n)
    elseif mode == 1 then c.screen = 1; c.value = q(f32(s, D)) end
  elseif kind == 12 then
    c.particles = (s32(s, D) or 0) % 65536 ~= 0
    c.follow = (s32(s, D + 4) or 0) % 65536 ~= 0
    c.size, c.strength = q(f32(s, D + 8)), q(f32(s, D + 0x0C))
    local mode = s32(s, D + 0x14)
    local adj = 0
    if mode == 2 then c.grow = q(f32(s, D + 0x18)) elseif mode == 1 then c.grow = 1; adj = -4 else c.grow = 0 end
    c.dataAt, c.dataSize = down(D + adj + 0x3B), u32(s, D + 0x10)
  elseif kind == 8 then
    c.coord, c.blend = s32(s, D), (s32(s, D + 4) or 0) ~= 0
    local n, mode = s32(s, D + 8), s32(s, D + 0x0C)
    c.mode = mode
    if mode == 2 then c.keys = keys(s, D + 0x10, n) elseif mode == 1 then c.value = q(f32(s, D + 8)) end
  elseif kind == 5 then
    c.f = {}
    for k = 0, 9 do c.f[k + 1] = q(f32(s, D + k * 4)) end
    c.count, c.fade = s32(s, D + 0x28), s32(s, D + 0x2C)
    c.w30 = s32(s, D + 0x30)
    c.dataAt, c.dataSize = down(D + 0x5B), u32(s, D + 0x34)
  elseif kind == 11 then
    c.w8, c.w0c, c.w10 = s32(s, D + 8), s32(s, D + 0x0C), s32(s, D + 0x10)
    c.dataAt, c.dataSize = down(D + 0x37), u32(s, D)
  elseif kind == 1 then
    c.f = {}
    for k = 0, 0x0E do c.f[k + 1] = q(f32(s, D + k * 4)) end
    -- fx r5: the words after the floats are integers (0x8013657C): D+0x3C bolt count, D+0x40 branch depth,
    -- D+0x44 the colour (r = low byte .. a = high byte), D+0x48 the joint (the record start overwrites it)
    c.bolts, c.depth, c.joint = s32(s, D + 0x3C), s32(s, D + 0x40), s32(s, D + 0x48)
    local cw = u32(s, D + 0x44)
    if cw then c.colour = W.rgba(cw) end
    c.dataAt, c.dataSize = down(D + 0x73), u32(s, D + 0x4C)
  else
    return nil
  end
  return c
end

local function doc(imp)
  imp.fx4 = imp.fx4 or { version = M.VERSION, seqs = {}, counts = { seqs = 0, cmds = 0, textures = 0, models = 0, errors = 0 } }
  return imp.fx4
end

-- a command's picture: the texture header block written whole (deduplicated by content)
local function picture(imp, d, s, c)
  if not (c.dataAt and c.dataSize and c.dataSize > 0x30 and c.dataAt + c.dataSize <= #s) then return end
  local h = M.texHeader(s, c.dataAt)
  if not (h and h.fmt) then return end
  local Gx = require("src.colosseum.GxTexture")
  local need = Gx.size and Gx.size(h.w, h.h, h.fmt) or (h.w * h.h)
  if h.image + need > c.dataSize then return end
  local bytes = s:sub(c.dataAt + h.image + 1, c.dataAt + h.image + need)
  local key = require("src.colosseum.battle.fx.Fx1Import").bankKey(bytes)
  d.texFiles = d.texFiles or {}
  local file = d.texFiles[key]
  if not file then
    d.counts.textures = d.counts.textures + 1
    file = ("%st%d.gxt"):format(M.DIR, d.counts.textures)
    imp:_write(file, bytes)
    d.texFiles[key] = file
  end
  c.tex = { file = file, w = h.w, h = h.h, fmt = h.fmt }
end

-- a command's model DAT (kinds 5 / 11) through the importer's own model path
local function model(imp, d, s, c, archive, id)
  if not (imp._model and c.dataAt and c.dataSize and c.dataSize > 0x20 and c.dataAt + c.dataSize <= #s) then return end
  local dat = s:sub(c.dataAt + 1, c.dataAt + c.dataSize)
  local fake = { read = function() return dat end }
  local before = {}
  for h in pairs(imp.textures or {}) do before[h] = true end
  local ok, rec = pcall(imp._model, imp, fake, { name = archive .. "#c" .. id, fileType = 0x04 }, archive)
  if ok and rec and rec.file then
    c.model = { file = rec.file, anim = rec.anim, clips = rec.clips, bmin = rec.bmin, bmax = rec.bmax, skin = rec.skin,
      joints = rec.joints, lights = rec.lights, name = rec.name, archive = archive }
    -- the textures it added (kept here too, as Fx1Import does, so the run time finds them)
    d.textures = d.textures or {}
    for h, t in pairs(imp.textures or {}) do if not before[h] then d.textures[h] = t end end
    d.counts.models = d.counts.models + 1
  end
end

function M.sequence(imp, s, archive, d)
  local seq = W.walk(s)
  if not seq then return nil end
  local out, n = {}, 0
  for _, r in ipairs(seq.recs) do
    if r.type == 4 and r.cmd and r.cmd.kind and r.cmd.kind ~= 0 then
      local ok, c = pcall(M.command, s, r.body)
      if ok and c then
        if c.kind == 12 or c.kind == 1 then pcall(picture, imp, d, s, c) end
        if c.kind == 5 or c.kind == 11 then pcall(model, imp, d, s, c, archive, r.id) end
        c.dataAt = nil
        out[r.id] = c
        n = n + 1
      else
        d.counts.errors = d.counts.errors + 1
      end
    end
  end
  if n == 0 then return nil end
  d.counts.cmds = d.counts.cmds + n
  return out
end

function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not archive:match("^wzx_") then return end
  local d = doc(imp)
  for _, e in ipairs(fs.entries) do
    if e.fileType == M.WZX_FILE then
      local ok, s = pcall(fs.read, fs, e)
      if ok and type(s) == "string" then
        local okq, cmds = pcall(M.sequence, imp, s, archive, d)
        if okq and cmds then
          d.seqs[fs.archiveId] = cmds
          d.counts.seqs = d.counts.seqs + 1
        elseif not okq then
          d.counts.errors = d.counts.errors + 1
        end
      end
      break
    end
  end
end

-- fx r5: a move's EFFECT CLASS (0x8020955C: move field 0x20 / 0x21 via the getter 0x8011BEB4 -> the 0x14-byte rows
-- at 0x8035C430 by MOVE NUMBER, +0x0C / +0x10 the class's two functions). Kept per move as the first function's
-- address (battle/fx/Class5 names the ones it plays); rows end at the first word that is not code.
M.CLASS_TABLE, M.CLASS_ROW, M.CLASS_LAST = 0x8035C430, 0x14, 357 -- moves 0..357 (355-357 the Shadow rows)
function M.classTable(dol)
  if type(dol) ~= "string" or #dol < 0x100 then return nil end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local out, n = {}, 0
  for mv = 0, M.CLASS_LAST do
    local o = UL.offsetOf(secs, M.CLASS_TABLE + mv * M.CLASS_ROW + 0x0C)
    local f = o and u32(dol, o)
    if not f or f < 0x80003100 or f >= 0x80400000 or f % 4 ~= 0 then break end
    out[mv] = f
    n = n + 1
  end
  return n > 0 and out or nil
end

function M.write(imp)
  local d = doc(imp)
  do
    local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
    if okD and type(dol) == "string" then
      local okC, cls = pcall(M.classTable, dol)
      if okC and cls then d.classes = cls end
    end
  end
  d.texFiles = nil
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  if imp.stats then imp.stats.fx4Cmds = d.counts.cmds end
  imp.fx4 = nil
  return d
end

return M
