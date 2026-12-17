-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 140: A SOUND'S PAN AND VOLUME FROM THE SPRITE'S SCREEN SPOT (the
-- spat fireball's sound first).
--
-- Traced on the GBA:
--   * the sprite pan wrapper 0x080CF140 (Sprite_SpawnFireball's `bl`
--     0x080E89FE): pos = { sprite x (+0xEE2 lo / +0xF02 hi) - BG2HOFS
--     (+0x952), sprite y (+0xED2 / +0xEF2) - BG2VOFS (+0x958) } on the
--     stack, `mov r1, sp`, `bl` the player 0x0812A324;
--   * the player 0x0812A324: the id's flags (the id table's top byte): bit 24
--     (`movs r0, #0x80` / `lsls #0x11` 0x0812A416) -> the pan 0x0812A258:
--     no pos 0x40 (`movs r0, #0x40` 0x0812A25E), x < 0 -> 0, x > 0xF0 (`cmp r1,
--     #0xF0` 0x0812A26E) -> 0x7F (0x0812A2A4), else (int)(x / 240.0 * 127.0)
--     (the doubles at the literals of 0x0812A27C / 0x0812A282), sent as
--     command 0x101 (0x0812C8DC: track 0's +0x4B, the byte the sequence's C3
--     sets); and the x volume 0x0812A2AC: 0x80 on screen (x 0..0xF0), x + 0x80
--     left of it (from -0x80), 0x170 - x right of it (`movs r0, #0xB8` / `lsls
--     #1` 0x0812A2CA), else 0; bit 29 (`lsls #0x16` 0x0812A442) multiplies it
--     by the y volume 0x0812A2E8 (on screen y 0..0xA0 `cmp r1, #0xA0`
--     0x0812A312, to 0x120 below) >> 7 (0x0812A458); sent as command 0x102
--     (0x0812C884: track 0's +0x4E, the port's vol4E).
--   The fireball's id has both flags: a Zora spitting at the screen's edge is
--   heard on that side and fainter.
-- Found (r140, goal 2): the port's sounds had no pan or position (Sfx.start
-- (game, id, ev)); Fire139's sound was centred at full volume.
-- Now: Sfx.start takes a screen spot (4th argument); with the id's flags the
-- pan / volume above go to the backend, which renders that sound with track
-- 0's pan / volume set after the start (the ring runs the start, then the two
-- commands, before the first sequencer step) -- a bounded cache per
-- (sound, pan, volume). The fireball's spot is its spitter's: the spawns of
-- type 0x55 (Palace._h.spawn, OwEnemies.prep) keep their spot (x - 4, y - 4:
-- Sprite_SpawnFireball puts the fireball at the spitter + 4) and Fire139's
-- sound takes it.
-- OURS: the spitter's z is not known at the spawn (y - 4 + z on the GBA);
-- the other wrappers' callers (ancillae 0x080C19F8, Link 0x080C1A8C, sprites
-- 0x080CF018 / 0x080CF0AC / 0x080CF1D4) still start their sounds without a
-- spot (centred, full volume).

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "pan140", CACHE = 96 }

M.SITES = {
  panFlag = { 0x0812A416, 0x2080, 0x0812A418, 0x0440 },     -- movs r0, #0x80 ; lsls r0, r0, #0x11
  yFlag = { 0x0812A440, 0x2080, 0x0812A442, 0x0580 },       -- movs r0, #0x80 ; lsls r0, r0, #0x16
  noPos = 0x0812A25E, panHi = 0x0812A26E, panMax = 0x0812A2A4, litW = 0x0812A27C, litK = 0x0812A282,
  xLo = 0x0812A2B8, xHi = 0x0812A2CA, xIn = 0x0812A2D6, yLo = 0x0812A2F4, yHi = 0x0812A306, yIn = 0x0812A312,
  shr7 = { 0x0812A458, 0x09C9 },                            -- lsrs r1, r1, #7
  panCmd = 0x0812C8DC, volCmd = 0x0812C884, panCall = 0x0812A430, volCall = 0x0812A466,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

-- an IEEE double's value from its high word (the low word 0)
local function dbl(hi)
  if not hi or hi == 0 then return nil end
  local e = band(rshift(hi, 20), 0x7FF) - 1023
  local m = 1 + band(hi, 0xFFFFF) / 0x100000
  return m * 2 ^ e
end
M.dbl = dbl

function M.extract(rom, R, check)
  if not (rom and rom.data and rom.u16 and rom.u32) then return {} end
  local S = M.SITES
  local function h(a) return rom:u16(a - 0x08000000) end
  local function pair(e) return h(e[1]) == e[2] and h(e[3]) == e[4] end
  local t = {}
  t.center = imm8(rom, S.noPos, 0xFF00, 0x2000)
  t.right = imm8(rom, S.panHi, 0xFF00, 0x2900)
  t.max = imm8(rom, S.panMax, 0xFF00, 0x2000)
  t.w, t.k = dbl(lit(rom, S.litW)), dbl(lit(rom, S.litK))
  t.full = imm8(rom, S.xLo, 0xFF00, 0x2000)                   -- movs r0, #0x80 (and -0x80 by rsbs)
  local xh = imm8(rom, S.xHi, 0xFF00, 0x2000)
  t.xEnd = xh and xh * 2                                        -- lsls #1
  t.xIn = imm8(rom, S.xIn, 0xFF00, 0x2900)
  local yh = imm8(rom, S.yHi, 0xFF00, 0x2000)
  t.yEnd = yh and yh * 2
  t.yIn = imm8(rom, S.yIn, 0xFF00, 0x2900)
  local ok = t.center and t.right and t.max and t.w and t.k and t.full and t.xEnd and t.xIn and t.yEnd and t.yIn
    and pair(S.panFlag) and pair(S.yFlag) and h(S.shr7[1]) == S.shr7[2]
    and imm8(rom, S.yLo, 0xFF00, 0x2000) == t.full and t.xIn < t.xEnd and t.yIn < t.yEnd
    and blTarget(rom, S.panCall) == S.panCmd and blTarget(rom, S.volCall) == S.volCmd
  if check then check(ok == true, "pan140: the player's pan / volume from a screen spot (flags, bounds, doubles, commands checked)") end
  if not ok then return {} end
  t.panBit, t.yBit = 0x01, 0x20     -- bits 24 / 29 of the id word: the flags byte's bits 0 / 5 (the shifts above)
  t.ok = true
  return t
end

local function tab(game) return game and game.data and game.data.t and game.data.t[M.NAME] end
M.tab = tab
function M.on(game) local t = tab(game) return not M.disabled and t ~= nil and t.ok == true end

-- 0x0812A258
function M.pan(t, x)
  if not x then return t.center end
  if x < 0 then return 0 end
  if x > t.right then return t.max end
  return math.floor(x / t.w * t.k)
end
-- 0x0812A2AC / 0x0812A2E8
local function vol(t, v, inEnd, outEnd)
  if not v then return t.full end
  if v < -t.full then return 0 end
  if v < 0 then return v + t.full end
  if v > outEnd then return 0 end
  if v <= inEnd then return t.full end
  return outEnd - v
end
function M.volX(t, x) return vol(t, x, t.xIn, t.xEnd) end
function M.volY(t, y) return vol(t, y, t.yIn, t.yEnd) end

-- the mix for an id's flags byte and a screen spot: nil when the id has no pan flag
function M.mix(t, flags, pos)
  if not (t and t.ok and pos and band(flags or 0, t.panBit) ~= 0) then return nil end
  local v = M.volX(t, pos.x)
  if band(flags, t.yBit) ~= 0 then v = rshift(v * M.volY(t, pos.y), 7) end
  return { pan = M.pan(t, pos.x), vol = v }
end

-- a sound rendered with track 0's pan / volume set after the start
function M.render(game, sound, mix)
  local AS = require("src.zelda.alttp.AlttpSound")
  local Synth = require("src.zelda.alttp.AlttpSynth")
  local b = AS.bankOf(game)
  if not b then return nil end
  local d = game.data
  d.sndPan140 = d.sndPan140 or { n = 0, order = {} }
  local C = d.sndPan140
  local key = sound .. ":" .. mix.pan .. ":" .. mix.vol
  if C[key] ~= nil then return C[key] or nil end
  local ok, out, frames = pcall(function()
    local E = Synth.engine(b, { voices = 7 })
    local P = E:playSfx(0, sound, 0)
    local T = P and P.tracks[0]
    if T then T.pan, T.vol4E = mix.pan, mix.vol end
    local o, at, n = {}, 0, 0
    repeat
      o, at = E:renderFrames(1, o, at)
      n = n + 1
    until not E:busy() or n >= 60 * 6
    return o, n
  end)
  local c = ok and { out = out, frames = frames } or false
  C[key] = c
  C.order[#C.order + 1] = key
  if #C.order > M.CACHE then C[table.remove(C.order, 1)] = nil end
  return c or nil
end

-- the backend with a mix: as AlttpSound.backend, from M.render's samples
function M.backend(game, sound, channel, mix)
  local c = M.render(game, sound, mix)
  if not c then return false end
  game.sndPlayed = (game.sndPlayed or 0) + 1
  game.pan140Last = { sound = sound, pan = mix.pan, vol = mix.vol }
  game.pan140Plays = (game.pan140Plays or 0) + 1
  if (game.opts and game.opts.headless) or not (love and love.audio and love.sound) then return true end
  local Synth = require("src.zelda.alttp.AlttpSynth")
  local sd = Synth.toSoundData(c.out, #c.out)
  if not sd then return true end
  game.sndSources = game.sndSources or {}
  local old = game.sndSources[channel]
  if old then pcall(old.stop, old) end
  local ok, src = pcall(love.audio.newSource, sd, "static")
  if not ok or not src then return true end
  local o = game.opts and game.opts.options
  local v = o and o.sfxVol
  if v == nil then v = 1 elseif v > 1 then v = v / 7 end
  pcall(src.setVolume, src, math.max(0, math.min(1, v)))
  pcall(src.play, src)
  game.sndSources[channel] = src
  return true
end

-- the screen's top-left in the coordinates the actors use (the GBA's BG2HOFS / BG2VOFS)
function M.view(game)
  if game.state == "room" and game.interior and game.interior.camera then
    local G = getmetatable(game) and getmetatable(game).__index
    local W, Hh = (G and G.W) or 240, (G and G.H) or 160
    local ok, x, y = pcall(game.interior.camera, game.interior, game.link.x, game.link.y, W, Hh)
    if ok and x then return x, y end
  end
  if game.cam then return game.cam.x, game.cam.y end
  return nil
end

function M.install(G)
  if G.pan140Installed then return end
  G.pan140Installed = true
  local Sfx = require("src.zelda.alttp.Sfx")
  -- Sfx.start with a screen spot: the mix goes with the start (the id's flags)
  local start0 = Sfx.start
  Sfx.start = function(game, id, ev, pos)
    if not (pos and M.on(game)) then return start0(game, id, ev) end
    local st = game.data and game.data.t and game.data.t.sfx
    local row = st and st.ids and st.ids[(id or -1) + 1]
    local mix = row and M.mix(tab(game), row[3], pos)
    if not mix then return start0(game, id, ev) end
    local b0 = Sfx.backend
    local song
    Sfx.backend = function(g, s, ch, i)
      if not M.backend(g, s, ch, mix) and b0 then return b0(g, s, ch, i) end
    end
    local ok, r = pcall(start0, game, id, ev)
    Sfx.backend = b0
    if ok then song = r end
    local log = game.sfxLog and game.sfxLog[#game.sfxLog]
    if log and log.id == id then log.pan, log.vol = mix.pan, mix.vol end
    return song
  end
  -- the fireball spawns keep their spitter's spot
  local Palace = require("src.zelda.alttp.Palace")
  local hh = Palace._h
  if hh and hh.spawn then
    local sp0 = hh.spawn
    hh.spawn = function(self, t, x, y, lower)
      local f = sp0(self, t, x, y, lower)
      if t == 0x55 and type(f) == "table" and self and self.game then
        local g = self.game
        g.spits140 = g.spits140 or {}
        g.spits140[#g.spits140 + 1] = { x = x - 4, y = y - 4 }
      end
      return f
    end
  end
  local OE = require("src.zelda.alttp.OwEnemies")
  local prep0 = OE.prep
  OE.prep = function(game, a)
    local r = prep0(game, a)
    if type(a) == "table" and a.type == 0x55 and a.fire and game and a.spawned then
      game.spits140 = game.spits140 or {}
      game.spits140[#game.spits140 + 1] = { x = a.x - 4, y = a.y - 4 }
    end
    return r
  end
  -- Fire139's sounds take the spots (one per new fireball, in spawn order)
  local F139 = require("src.zelda.alttp.Fire139")
  local after0 = F139.after
  F139.after = function(game, before)
    local spits = game.spits140
    game.spits140 = nil
    if not (M.on(game) and spits and #spits > 0) then return after0(game, before) end
    local t = F139.tab(game)
    if F139.disabled or not (t and t.ok and t.sfx) then return 0 end
    local d = F139.count(game) - before
    if d <= 0 then return 0 end
    local vx, vy = M.view(game)
    for i = 1, d do
      local s = spits[i]
      local pos = (s and vx) and { x = s.x - vx, y = s.y - vy } or nil
      pcall(Sfx.start, game, t.sfx, "fire139", pos)
    end
    game.fire139Sounds = (game.fire139Sounds or 0) + d
    return d
  end
  -- spots of a frame without a count change are dropped at the frame's start
  local up0 = G.update
  G.update = function(self, ...)
    self.spits140 = nil
    return up0(self, ...)
  end
end

return M
