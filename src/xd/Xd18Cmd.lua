-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 18'S IMPORT PIECE (cacheVersion 19): THE TYPE-4 COMMANDS OF KINDS 1..9 AND THE CAMERA SHAKES.
-- No love.* here. FROM CODE (start.dol, USA): a type-4 body is { +0x00 kind, +0x04 f32 seconds, +0x08 - } and its
-- data D = body + 0x0C is parsed per kind by 0x801DCAB8 (jump table 0x80412DE8); the sizes are XdWzxWalk.cmdSize.
-- XD's kinds are Colosseum's effects renumbered (their data re-laid, key times in f32 SECONDS where Colosseum has
-- s32 frames), so they run on Colosseum's command players (battle/fx/Cmd4) in its doc shape (colosseum_fx4):
--   * XD 7 (0x801DFA74 -> 0x80159A14; Quick Attack, Extreme Speed, Mach Punch, Mega Kick / Punch, Agility, Double
--     Team, Dragon Rage, Sunny Day ...) = Colosseum's 9: D+0 key count, D+4 mode 3, D+8 the screen word (0
--     afterimages, 1 motion blur), keys of 16 bytes from D+0x0C { f32 from, f32 to, f32 seconds, u32 2 }.
--   * XD 6 (0x801DFB18 -> 0x80153524, vtable 0x803F4EC8; Metal Claw, Iron Tail, Iron Defense, Harden, Transform,
--     Camouflage, Magic Coat, Mirror Coat, Texture, the frozen loop) = Colosseum's 8 (the battler MIRRORS the
--     scene): D+0 the coordinate kind, D+4 blend, D+8 key count, D+0x0C mode 2, keys from D+0x10.
--   * XD 5 (0x801DEB2C; Petal Dance, Feather Dance, Leaf Blade) = Colosseum's 5 (model flights): D+0..0x24 ten
--     floats, D+0x28 count, D+0x2C fade, D+0x30 the joint slot, D+0x34 the DAT's size, D+0x38 an outside file
--     (0: the DAT follows at D + 0x40, 32-aligned).
--   * XD 9 (0x801DF864; the weather "_all", the battle name banners) = Colosseum's 11 (a view-filling model):
--     D+0 the DAT's size, D+4 an outside file (0: the DAT at D + 0x20, 32-aligned), D+0x10 / D+0x14 / D+0x18 words
--     (0x801DF864: +0x10 -> u16, +0x18 the loop mode 0 / 1, +0x14 -> u16).
--   * XD 1 (0x801DF9AC -> 0x801E00E4; Volt Tackle only): a GSparticle 3.2 bank on the battler - not run.
--   * XD 2 / 3 / 4 / 8: no data and no record on the disc.
-- camera_shake_data.fsys: nine type-0x04 DATs (short / medium / long x weak / medium / strong): their camera
-- animations (EventCamera's decode) are kept for the battle camera (Xd18Battle).
-- Written into the player's cache: colosseum_fx4.lua (Cmd4's doc, xd = true) and xd_r18.lua { shakes }.

local M = {}
M.PATH = "data/generated/xd_r18.lua"
M.VERSION = 1
M.MAP = { [7] = 9, [6] = 8, [5] = 5, [9] = 11 }
M.stats = { cmds = 0, models = 0, kinds = {}, shakes = 0 }

local byte, floor = string.byte, math.floor
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end
local f32 = require("src.xd.XdWzxWalk").f32
local function up(x) return floor((x + 31) / 32) * 32 end
local function q(v) return v and floor(v * 100000 + 0.5) / 100000 or nil end
M.TICKS = 60

-- XD keys { from, to, seconds } -> Colosseum's { from, to, frames }
local function keys(s, e, n)
  local out = {}
  if not n or n < 0 or n > 64 then return out end
  for i = 0, n - 1 do
    local o = e + i * 0x10
    out[#out + 1] = { q(f32(s, o)), q(f32(s, o + 4)), floor(f32(s, o + 8) * M.TICKS + 0.5) }
  end
  return out
end

-- one XD command body (b = the record body) -> Cmd4's command table (pure), or nil
function M.command(s, b)
  local xk = s32(s, b)
  local kind = M.MAP[xk]
  if not kind then return nil end
  local D = b + 0x0C
  local c = { kind = kind, xdKind = xk, time = floor(f32(s, b + 4) * M.TICKS + 0.5) }
  if xk == 7 then
    local n, mode = s32(s, D) % 256, s32(s, D + 4)
    c.mode, c.screen = mode, s32(s, D + 8)
    c.keys = keys(s, D + 0x0C, n)
  elseif xk == 6 then
    c.coord, c.blend = s32(s, D), (s32(s, D + 4) or 0) ~= 0
    c.mode = s32(s, D + 0x0C)
    c.keys = keys(s, D + 0x10, s32(s, D + 8) % 256)
  elseif xk == 5 then
    c.f = {}
    for k = 0, 9 do c.f[k + 1] = q(f32(s, D + k * 4)) end
    c.count, c.fade, c.w30 = s32(s, D + 0x28), s32(s, D + 0x2C), s32(s, D + 0x30)
    if (u32(s, D + 0x38) or 0) == 0 then c.dataAt, c.dataSize = up(D + 0x40), u32(s, D + 0x34) end
  elseif xk == 9 then
    c.w8, c.w0c, c.w10 = s32(s, D + 0x10), s32(s, D + 0x14), s32(s, D + 0x18)
    -- Cmd4 reads w8 as the clip (0-based) and w10 = 1 as loop; XD's loop mode is +0x18 (0x801DF8A4)
    local clip = s32(s, D + 0x10) or 0
    c.w8, c.w10 = (clip >= 0 and clip < 16) and clip or 0, s32(s, D + 0x18)
    if (u32(s, D + 4) or 0) == 0 then c.dataAt, c.dataSize = up(D + 0x20), u32(s, D) end
  end
  return c
end

local function doc(imp)
  local F4 = require("src.colosseum.battle.fx.Fx4Import")
  imp.fx4 = imp.fx4 or { version = F4.VERSION, seqs = {}, counts = { seqs = 0, cmds = 0, textures = 0, models = 0, errors = 0 }, xd = true }
  return imp.fx4
end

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
    d.textures = d.textures or {}
    for h, t in pairs(imp.textures or {}) do if not before[h] then d.textures[h] = t end end
    d.counts.models = d.counts.models + 1
    M.stats.models = M.stats.models + 1
  end
end

-- one wzx file (its bytes) -> the archive's commands in the fx4 doc
function M.collect(imp, s, archive, archiveId)
  local seq = require("src.xd.XdWzxWalk").walk(s)
  if not seq then return end
  local d = doc(imp)
  local out, n = {}, 0
  for _, r in ipairs(seq.recs) do
    if r.type == 4 and r.cmd and r.cmd.kind and r.cmd.kind ~= 0 then
      local ok, c = pcall(M.command, s, r.body)
      if ok and c then
        if c.kind == 5 or c.kind == 11 then pcall(model, imp, d, s, c, archive, r.id) end
        c.dataAt = nil
        out[r.id] = c
        n = n + 1
        M.stats.kinds[c.xdKind] = (M.stats.kinds[c.xdKind] or 0) + 1
      elseif not ok then d.counts.errors = d.counts.errors + 1 end
    end
  end
  if n == 0 then return end
  d.seqs[archiveId] = out
  d.counts.seqs = d.counts.seqs + 1
  d.counts.cmds = d.counts.cmds + n
  M.stats.cmds = M.stats.cmds + n
end

-- camera_shake_data.fsys -> { [i] = { name, cam } } (EventCamera's decode of each DAT)
function M.shakes(disc)
  local Fsys = require("src.colosseum.Fsys")
  local out = {}
  for _, f in ipairs(disc and disc.files or {}) do
    if f.path:match("camera_shake_data%.fsys$") then
      local fs = Fsys.parse(disc:readFile(f), f.path)
      for i, e in ipairs(fs and fs.entries or {}) do
        local okR, s = pcall(fs.read, fs, e)
        if okR and type(s) == "string" then
          local okD, dat = pcall(require("src.colosseum.HalDat").parse, s)
          local okC, cam = false, nil
          if okD and dat then okC, cam = pcall(require("src.colosseum.EventCamera").decode, dat) end
          out[#out + 1] = { name = e.name or ("shake" .. i), type = e.fileType, cam = okC and cam or nil, size = #s }
          if okC and cam then M.stats.shakes = M.stats.shakes + 1 end
        end
      end
    end
  end
  return out
end

-- the BALL rows (FROM CODE: 0x8015E808 -> 0x40-byte rows at 0x80404F38 by the ball's item number, 0..12, the
-- count at r13 - 0x7A08): u32 event ids +0x04 in, +0x08 open, +0x0C out, +0x10 down-in, +0x14 the throw,
-- +0x18 the Snag ATTACK, +0x1C ball LAND, +0x20 MISS, +0x24 POKE OUT, +0x28 SHAKE, +0x2C SNATCHED (the snag,
-- 0x80206014's trainer branch), +0x30 the wild LAND, +0x34 the wild SHAKE, +0x38 the wild GET, +0x3C the wild
-- POKE OUT (its 0x801F7810 = 0 branch)
M.BALL_TABLE, M.BALL_ROW, M.BALL_COUNT_SDA = 0x80404F38, 0x40, 0x804EFE20 - 0x7A08
M.BALL_FIELDS = { "ballIn", "open", "out", "downin", "throw", "attack", "land", "miss", "pokeOut", "shake", "snatched", "wLand", "wShake", "wGet", "wPokeOut" }
function M.balls(dol)
  if type(dol) ~= "string" then return nil end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local function word(a) local o = UL.offsetOf(secs, a); return o and u32(dol, o) end
  local n = word(M.BALL_COUNT_SDA)
  if not n or n < 1 or n > 64 then return nil end
  local out = {}
  for i = 0, n - 1 do
    local r = {}
    for k, name in ipairs(M.BALL_FIELDS) do
      local v = word(M.BALL_TABLE + i * M.BALL_ROW + k * 4)
      if v and v > 0 and v < 0x400 then r[name] = v end
    end
    out[i] = r
  end
  return out
end

function M.finish(imp, disc)
  local Base = require("src.colosseum.ColosseumImport")
  local d = doc(imp)
  imp:_write(require("src.colosseum.battle.fx.Fx4Import").PATH, "return " .. Base.serialize(d) .. "\n")
  imp.fx4 = nil
  local okS, sh = pcall(M.shakes, disc)
  local okD, dol = pcall(function() return disc and disc:readDol() end)
  local okB, balls = pcall(M.balls, okD and dol or nil)
  local out = { version = M.VERSION, shakes = okS and sh or {}, cmds = M.stats.cmds, kinds = M.stats.kinds, balls = okB and balls or nil }
  imp:_write(M.PATH, "return " .. Base.serialize(out) .. "\n")
  return out
end

function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
