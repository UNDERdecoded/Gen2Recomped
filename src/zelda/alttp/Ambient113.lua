-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 113: THE AMBIENT SOUND (+0xA3E): the rain, the castle's rain heard
-- indoors, the Dark World mountain's wind and the rumbles, traced with the
-- r113 kit.
--
--   The request: the byte +0xA3E (0xFF = none) is a state, not a one-shot.
--   The VBlank (0x080685C8..): when it is not 0xFF (`cmp r1, #0xff`
--   0x080685D0) and differs from the last one (+0xA44), +0xA44 = it and the
--   slot +0xA45 ^= 1 (`eors` 0x080685E8); then every frame 0x0812A4F8(slot,
--   id, 0): the u32 of the table at the literal of 0x0812A512 [id] holds the
--   sound (low half, sfx sub-bank 0); a slot whose owner changed starts it
--   on channel 0x10 + slot (0x0812C73C), the slot is marked as refreshed
--   (+4 = 1, 0x0812A5B2), centre / full volume (position 0). When +0xA3E is
--   0xFF, +0xA44 = 0xFF too. The sweeper 0x0812A194 (from 0x08129E7E) stops
--   a slot not refreshed in a frame (0x0812C764: driver command 2). So the
--   sound loops for as long as +0xA3E holds its id; a new id starts on the
--   other slot and the old one stops.
--   The writers (every site loading the literal 0xA3E):
--     Overworld_LoadOverlays2 (0x08072F1C): the rain id (`movs r1` at
--       0x08073192) when the overlay is the rain (`cmp r4, #0x9f`
--       0x08073188); special rooms 0x182 / 0x183 (the literal at 0x0807301C
--       is -0x182, `cmp r0, #1` 0x08073024) the same id (`movs r0`
--       0x0807302C). It never clears.
--     PreOverworld (module 8 / 0x0A, table 0x0814D6C8): sub 0 (0x08073C74)
--       rain id while the progress (+0x165E) <= 1 else 0xFF; sub 1
--       (0x08074370) 0xFF, then LoadOverlays2. So a full overworld load
--       (out of a house / cave / palace, into or out of a special area,
--       0x080783D8 too) is "0xFF, then the rain if it rains here".
--     The overworld scroll (0x08073ACC) runs LoadOverlays2 alone: the rain
--       starts on a rainy area and nothing else changes; the edge handler
--       0x08071E7C clears it for area 0x2A (`cmp r0, #0x2a` 0x08071FE8),
--       where the flute boy's own tune (id 7, sprite 0x2E subtype 0,
--       0x080D21AC) plays.
--     The mirror / portal (sub-submodule 4 of submodule 0x23 / 0x2C,
--       0x08073644): areas 0x43 / 0x45 / 0x47 (`cmp r1` 0x080736A2..AA) get
--       the wind id (`movs r0, #6` 0x080736B2); then LoadOverlays2.
--     UnderworldLoad (module 6, 0x080700F8): 0xFF (0x08070112); the
--       dungeon's frame (module 7, 0x08070748, after the submodule's
--       handler) and 0x0807094C / 0x08070BDC: while the progress <= 1
--       (`cmp r0, #1` 0x08070520 / 0x0807077E): 0xFF, then the castle's
--       rain id (`movs r0, #3` 0x08070548 / 0x080707A6 / 0x0807097E) when
--       the palace index (+0x9DE) is not negative and the room (+0x9DA) is
--       neither 2 nor 0x12 (`cmp r0` 0x08070540 / 0x08070544).
--     The rumble id (5): the catfish's rumble (0x080F77F0: at timer 0xBF,
--       `movs r0, #5` 0x080F7810; 0xFF when it rises, 0x080F7864), the
--       desert statues (Sprite_57 0x080EE1D0: when they start, `movs r0,
--       #5` 0x080EE238; 0xFF with sound 0x7B at 0x080EE354), the moving
--       walls (the start test 0x0807AA0C: `movs r0, #5` 0x0807AA8E; 0xFF
--       with the stop sound 0x7B, 0x0807AC6C / 0x0807AE1A / 0x0807AFFE).
--     The death (module 0x12 submodule 1, 0x080B0C28): the id saved in the
--       high byte of +0x1AB8, 0xFF; the fairy's revival (0x080B15B0) puts it
--       back (0x080B160C).
--
-- OURS / not ported: the flute boy's tune (id 7: the Light World flute boy
-- is not in the port); the medallion / Link-state rumbles (0x0808DE04,
-- 0x0808E65C, 0x0808EC68: the wind id 6 there), sprite 0xD6's rumble
-- (0x08109034), Ganon's Tower's crystal cutscene (ancilla 0x43, id 2 at
-- 0x08124CD6, 0xFF at 0x081243C2 / 0x08124FAA / 0x081250EA), Agahnim's warp
-- module 0x15 (id 6 at 0x0806B0D6, 0xFF at 0x0806B114), the bat crash /
-- pyramid debris' 0xFF (0x0810B81C / 0x0810BC54), the tagalong's 6 / 0xFF
-- (0x081183E4), the 0xFF of 0x0807ABA4's other paths; the loop plays on a
-- stream of its own (the cartridge mixes it with the other sounds in one
-- driver); the sweeper's one-frame stop is done in the same frame.

local bit = require("bit")
local band, bxor = bit.band, bit.bxor

local M = { NAME = "ambient113" }

-- (thumb halfword address, opcode bits) -> the 8-bit immediate
M.IMM = {
  vbNone = { 0x080685D0, 0x2900 },   -- cmp r1, #0xff
  vbOne = { 0x080685E6, 0x2200 },    -- movs r2, #1 (the slot toggle)
  spSpan = { 0x08073024, 0x2800 },   -- cmp r0, #1
  spRain = { 0x0807302C, 0x2000 },   -- movs r0, #4
  rainOv = { 0x08073188, 0x2C00 },   -- cmp r4, #0x9f
  rain = { 0x08073192, 0x2100 },     -- movs r1, #4
  pre0Prog = { 0x08073EFA, 0x2800 }, -- cmp r0, #1
  pre0Rain = { 0x08073F02, 0x2000 }, -- movs r0, #4
  grove = { 0x08071FE8, 0x2800 },    -- cmp r0, #0x2a
  ddm1 = { 0x080736A2, 0x2900 }, ddm2 = { 0x080736A6, 0x2900 }, ddm3 = { 0x080736AA, 0x2900 },
  wind = { 0x080736B2, 0x2000 },     -- movs r0, #6
  dProg = { 0x08070520, 0x2800 },    -- cmp r0, #1
  dRoomA = { 0x08070540, 0x2800 }, dRoomB = { 0x08070544, 0x2800 },
  castle = { 0x08070548, 0x2000 },   -- movs r0, #3
  castle7 = { 0x080707A6, 0x2000 }, castleC = { 0x0807097E, 0x2000 }, dProg7 = { 0x0807077E, 0x2800 },
  catRumble = { 0x080F7810, 0x2000 }, statueRumble = { 0x080EE238, 0x2000 }, wallRumble = { 0x0807AA8E, 0x2000 },
}
-- pc-relative ldr sites -> the literal they load
M.LIT = {
  vbReq = 0x080685C8, spRoom = 0x0807301C, table = 0x0812A512, dClear = 0x08070112, deathSave = 0x080B0C30,
  revive = 0x080B160C, catEnd = 0x080F7864,
}
M.IDS = 8   -- ids 0..7 (the table's sound words before its next data)

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  local la = band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4
  return rom:u32(off(la))
end
M.imm8, M.lit = imm8, lit

function M.extract(rom, R, check)
  if not rom then return {} end
  local v, L, ok = {}, {}, true
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]); if v[k] == nil then ok = false end end
  for k, a in pairs(M.LIT) do L[k] = lit(rom, a); if not L[k] then ok = false end end
  if not ok then check(false, "ambient113: the +0xA3E writers / VBlank code") return {} end
  local req = L.vbReq
  ok = L.dClear == req and L.deathSave == req and L.revive == req and L.catEnd == req
       and rom:u16(off(0x080685E8)) == 0x4051 and v.vbNone == 0xFF and v.vbOne == 1
       and v.spRain == v.rain and v.pre0Rain == v.rain and v.castle7 == v.castle and v.castleC == v.castle
       and v.dProg7 == v.dProg and v.pre0Prog == v.dProg and v.statueRumble == v.catRumble and v.wallRumble == v.catRumble
       and v.rain ~= v.castle and v.wind ~= v.rain and v.catRumble ~= v.rain
  local sounds = {}
  local base = L.table
  if ok and base and base >= 0x08000000 and off(base) + M.IDS * 4 <= rom.size then
    for i = 0, M.IDS - 1 do
      local w = rom:u32(off(base) + i * 4)
      sounds[i + 1] = band(w, 0xFFFF)
      if sounds[i + 1] == 0 then ok = false end
    end
  else ok = false end
  check(ok, "ambient113: the ambient ids, rooms and the sound table (immediates / literals)")
  if not ok then return {} end
  return {
    none = v.vbNone, sounds = sounds, rain = v.rain, rainOv = v.rainOv,
    spRoom = band(-L.spRoom, 0xFFFF), spSpan = v.spSpan, grove = v.grove,
    ddm = { v.ddm1, v.ddm2, v.ddm3 }, wind = v.wind, progMax = v.dProg,
    exRooms = { v.dRoomA, v.dRoomB }, castle = v.castle, rumble = v.catRumble,
  }
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.sounds and t
end
M.T = T

local function has(list, x) for _, v in ipairs(list or {}) do if v == x then return true end end return false end

-- ------------------------------------------------------------ the rules
local function progressOf(game)
  if game.storyProgress then
    local ok, p = pcall(game.storyProgress, game)
    if ok and p then return p end
  end
  return game.progress and game.progress.escaped and 2 or 0
end
M.progressOf = progressOf

local function specialRoom(game, area)
  local ok, Grove = pcall(require, "src.zelda.alttp.Grove")
  if not ok then return nil end
  local okI, i = pcall(Grove.idxOf, game.data, area)
  return Grove.ROOM + ((okI and i) or (area - Grove.AREA))
end

-- Overworld_LoadOverlays2's write: the rain id or nil (no write)
function M.loadOverlays(game, t, area, world)
  if area == nil then return nil end
  local O = require("src.zelda.alttp.Overlay111")
  local ot = O.T(game)
  if not ot then return nil end
  local room = 0
  if world == "sp" then room = specialRoom(game, area) or 0 end
  if area > ot.spMax then
    local d = band(room - t.spRoom, 0xFFFF)
    if d <= t.spSpan then return t.rain end
    return nil
  end
  local e = game.progress and game.progress.owEvents or {}
  local ev = function(a) return tonumber(e[tostring(a)]) or 0 end
  local ov = O.select(ot, area, room, ev, progressOf(game))
  if ov == t.rainOv then return t.rain end
  return nil
end

-- the dungeon's frame while the progress <= 1
function M.dungeonRule(game, t)
  local inside = game.interior
  local ent = inside and inside.entrance
  local p = ent and ent.palace or 0xFF
  if p >= 0x80 then return nil end
  if has(t.exRooms, inside.room) then return nil end
  return t.castle
end

-- ------------------------------------------------------------ one frame
local function wallState(game)
  local w = game.interior and game.interior.wall
  if not w then return nil end
  return { moving = w.moving and not w.moved, w = w }
end

function M.frame(game)
  local t = T(game)
  if not t or M.disabled then return end
  local st = game.amb113 or { slot = 0 }
  game.amb113 = st
  local p = st.prev or {}
  local id = st.id
  local mode = (game.state == "play" and "ow") or (game.state == "room" and "room") or nil
  local lk = game.link or {}
  local world, area = lk.world, game.area and game.area.parent
  local go = game.gameOver
  -- the death saves the id and clears it; the fairy puts it back
  if go and not p.go then st.saved = id end
  if mode == nil then id = nil
  elseif go then id = nil
  elseif p.go and not go then
    if p.go.revive105 then id = st.saved end
    st.saved = nil
  end
  if mode == "room" and not go then
    local inside = game.interior
    if p.mode ~= "room" or p.inside ~= inside then id = nil end   -- UnderworldLoad's 0xFF
    -- the moving wall's start / stop (the room tag runs before the progress test)
    local w = wallState(game)
    local wm = w and w.moving or false
    if wm and not p.wall then id = t.rumble end
    if p.wall and not wm and p.inside == inside then id = nil end
    st.wall = wm
    if progressOf(game) <= t.progMax then id = M.dungeonRule(game, t) end
  elseif mode == "ow" and not go then
    local full = p.mode ~= "ow" or (world == "sp") ~= (p.world == "sp")
    if full then
      id = M.loadOverlays(game, t, area, world)   -- 0xFF, then LoadOverlays2
    elseif world ~= p.world then
      if world == "dw" and has(t.ddm, area) then id = t.wind end
      id = M.loadOverlays(game, t, area, world) or id
    elseif area ~= p.area then
      if area == t.grove then id = nil end
      id = M.loadOverlays(game, t, area, world) or id
    end
    -- the catfish's rumble (Catfish79) and the desert statues (Desert.lua)
    local cat = game.catShake79 ~= nil
    if cat and not p.cat then id = t.rumble elseif p.cat and not cat then id = nil end
    local stat = (game.statuesMoving or 0) > 0
    if stat and not p.statues then id = t.rumble elseif p.statues and not stat then id = nil end
    st.cat, st.statues = cat, stat
  end
  st.id = id
  st.prev = { mode = mode, inside = game.interior, world = world, area = area, go = go,
              wall = mode == "room" and st.wall or false, cat = st.cat, statues = st.statues }
  M.vblank(game, t, st)
end

-- ------------------------------------------------------------ the VBlank and the stream
local function sfxVolume(game)
  local o = game.opts and game.opts.options
  local v = o and o.sfxVol
  if v == nil then return 1 end
  if v > 1 then v = v / 7 end
  return math.max(0, math.min(1, v))
end

local function canPlay(game)
  return not (game.opts and game.opts.headless) and love and love.audio and love.audio.newQueueableSource and love.sound
end

M.CHUNK, M.BUFFERS = 4, 6

function M.stopStream(st)
  local s = st and st.stream
  if s and s.qs then pcall(s.qs.stop, s.qs) end
  if st then st.stream = nil end
end

local function startStream(game, st, sound, ch)
  M.stopStream(st)
  if not canPlay(game) then return end
  local Snd = require("src.zelda.alttp.AlttpSound")
  local b = Snd.bankOf and Snd.bankOf(game)
  if not b then return end
  local Synth = require("src.zelda.alttp.AlttpSynth")
  local ok, qs = pcall(love.audio.newQueueableSource, Synth.RATE, 16, 2, M.BUFFERS)
  if not ok or not qs then return end
  local E = Synth.engine(b, { voices = 7 })
  local okP = pcall(E.playSfx, E, 0, sound, ch)
  if not okP then return end
  st.stream = { qs = qs, engine = E, sd = love.sound.newSoundData(M.CHUNK * Synth.SPF, Synth.RATE, 16, 2) }
  pcall(qs.setVolume, qs, sfxVolume(game))
  M.fill(st)
  pcall(qs.play, qs)
end

function M.fill(st)
  local s = st and st.stream
  if not (s and s.qs and s.engine) then return end
  local Synth = require("src.zelda.alttp.AlttpSynth")
  local n = 0
  while s.qs:getFreeBufferCount() > 0 and n < M.BUFFERS do
    local out, at = s.engine:renderFrames(M.CHUNK, s.buf, 0)
    s.buf = out
    Synth.fillSoundData(s.sd, out, at)
    s.qs:queue(s.sd)
    n = n + 1
  end
  if not s.qs:isPlaying() then pcall(s.qs.play, s.qs) end
end

function M.vblank(game, t, st)
  local id = st.id
  if id == nil then
    if st.last ~= nil then
      M.stopStream(st)
      game.amb113Stops = (game.amb113Stops or 0) + 1
    end
    st.last = nil
    return
  end
  if id ~= st.last then
    st.last = id
    st.slot = bxor(st.slot or 0, 1)
    local sound = t.sounds[id + 1]
    game.amb113Starts = (game.amb113Starts or 0) + 1
    game.amb113Log = game.amb113Log or {}
    local log = game.amb113Log
    log[#log + 1] = { frame = game.frame or 0, id = id, sound = sound, slot = st.slot }
    if #log > 32 then table.remove(log, 1) end
    if sound then startStream(game, st, sound, 0x10 + st.slot) end
  end
  pcall(M.fill, st)
end

function M.install(G)
  if G.ambient113Installed then return end
  G.ambient113Installed = true
  local up0 = G.update
  function G:update(dt, ...)
    local r = up0(self, dt, ...)
    pcall(M.frame, self)
    return r
  end
  local quit0 = G.quit
  if quit0 then
    function G:quit(...)
      M.stopStream(self.amb113)
      return quit0(self, ...)
    end
  end
end

return M
