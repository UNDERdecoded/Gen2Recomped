-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE MUSYX MUSIC SYNTH (round 15). No love.* here (it runs in a thread).
--
-- A song group (proj type 0) of a music bank, FORMATS.md "Sound":
--   +0x1C normal pages, +0x20 drum pages: 6-byte rows (u16 object id,
--   u8 priority, u8 max voices, u8 program number, pad) until id 0xFFFF;
--   +0x24 MIDI setups: 84-byte rows (u16 song id, pad, 16 x {program,
--   volume, pan, reverb, chorus}).
-- Object ids: 0x8000+ a layer, 0x4000+ a keymap, else a macro.
-- Pool (u32 offsets: macros, tables, keymaps, layers; entries u32 size, u16
-- id, pad, data until size 0xFFFFFFFF):
--   table (ADSR): u16 LITTLE-endian attack ms, decay ms (0x8000 = none),
--     sustain (0x1000 = full), release ms
--   keymap: 128 x 8 bytes (u16 macro id or 0xFFFF, s8 transpose, s8 pan,
--     s8 priority, pad)
--   layer: u32 count, 12-byte rows (u16 object, u8 key low, u8 key high,
--     s8 transpose, u8 volume, s8 priority, u8 span, u8 pan 0..127, pad)
--
-- A voice runs its macro in real time (ms). Read for music (every op the
-- music banks use): 0x00 end, 0x07 wait (key off / sample end / ms),
-- 0x0C ADSR table, 0x16 ADSR from controllers (attack, decay, sustain,
-- release controller numbers; the songs set them with CC 20 / 22 / 23 /
-- 24), 0x10 start sample, 0x11 stop, 0x12 key off (release), 0x18 add
-- note, 0x19 set note, 0x17 random note, 0x1C vibrato (note + cents,
-- scaled by the mod wheel when its flag is set, period ms), 0x0D scale
-- volume, 0x0F envelope / 0x14 fade in (target, ms), 0x59 key group (a
-- new voice cuts the group's others), 0x0E pan, 0x05 loop, 0x06 goto.
-- Not rendered: 0x30 / 0x31 / 0x38 (voice ageing for stealing), chorus.
--
-- Round 16: the laws are the game's (MusyXLaw.lua, read from start.dol at
-- import): the voice volume (velocity x layer x 0x0D scale x 0x0F / 0x14
-- envelopes x the CC 7 / CC 11 volume input) goes through the SQUARED
-- volume table; pan through the game's 3-point pan table (-3 dB centre);
-- the ADSR is a separate stage after it (mode 0 = a pool table, linear;
-- mode 2 = from controllers: the MIDI-to-time table, sustain in half-dB,
-- decay / release linear in dB); waits / envelopes / vibrato in ticks
-- follow the tempo (msSwitch); the pitch sweeps 0x1D / 0x1E (sawtooth
-- steps of 16 ms); PlayMacro 0x08 starts a child voice (effects); CC 91
-- (the MIDI setup's reverb column, then the song's controller) sends the
-- voice through the volume table into a small reverb (Y.REVERB; the game's
-- aux effect is not read - reconstructed, run at half rate for Android).
--
-- Mixing: per block (BLOCK frames) every voice's pitch and gains are set
-- (gains ramp linearly through the block), samples linear-interpolated
-- from Lua number arrays (fast with the JIT off: an FFI int16 array reads
-- ~3x slower in the interpreter, measured), stereo 32 kHz.

local Song = require("src.colosseum.MusyXSong")
local MusyX = require("src.colosseum.MusyX")
local Law = require("src.colosseum.MusyXLaw")

local Y = {}

Y.RATE = 32000
Y.BLOCK = 128            -- frames per control block (4 ms)
Y.MAX_VOICES = 64           -- the GameCube DSP's voices
Y.MAX_STEPS = 64          -- macro commands per voice per block (iteration cap)
Y.GAIN = 0.6              -- the master (the game's studio / master volumes are not read)
Y.BEND_RANGE = 2          -- semitones (read: 0x80160ED4 resets every channel to 2)
Y.KILL_MS = 6             -- a cut voice's fade
Y.SFX_TPS = 768           -- ticks per second outside a song (120 BPM x 384; reconstructed)
Y.REVERB = true           -- CC 91 -> the reverb (false = dry, saves ~0.3 % of a core)
Y.REVERB_WET = 1.4        -- reconstructed (~ -14 dB under the dry mix at the songs' CC 91 of 25-45)
Y.SWEEP_STEP_MS = 16      -- read (the sweep counter, 0x8014B198)
Y.SWEEP_CENTS_DIV = 10    -- reconstructed: amount / 10 = cents per step
Y.MAX_CHILDREN = 8        -- PlayMacro voices per voice (iteration cap)

local byte, floor, sin, cos, pi = string.byte, math.floor, math.sin, math.cos, math.pi
local u16, u32 = MusyX.u16, MusyX.u32
local function s8v(v) if v >= 0x80 then return v - 0x100 end return v end
local function le16(s, o) local a, b = byte(s, o + 1, o + 2); return (a or 0) + (b or 0) * 256 end

-- ---- the bank's song side ----------------------------------------------------------
local function poolSection(s, o)
  local out = {}
  for _ = 1, 20000 do
    if not o or o == 0 or o + 8 > #s then break end
    local size = u32(s, o)
    if size == 0xFFFFFFFF or size < 8 then break end
    out[u16(s, o + 4)] = { at = o + 8, n = size - 8 }
    o = o + size
  end
  return out
end

-- bank = { samples (MusyX.sdir), pool (MusyX.pool), proj bytes } -> music info
function Y.music(projBytes, pool)
  local info = { groups = {}, tables = {}, curves = {}, keymaps = {}, layers = {} }
  local s = pool.raw
  if s and #s >= 16 then
    for id, e in pairs(poolSection(s, u32(s, 4))) do
      if e.n >= 8 then
        info.tables[id] = { a = le16(s, e.at), d = le16(s, e.at + 2), s = le16(s, e.at + 4), r = le16(s, e.at + 6) }
      end
      -- any pool table can be named as a volume curve (0x0D / 0x0F / 0x14): the game reads its
      -- bytes as one (an ADSR table too - effect 0x38C's fade in does), so keep them all
      info.curves[id] = { at = e.at, n = e.n }
    end
    for id, e in pairs(poolSection(s, u32(s, 8))) do info.keymaps[id] = e.at end
    for id, e in pairs(poolSection(s, u32(s, 12))) do
      local n = u32(s, e.at) or 0
      local rows = {}
      for i = 0, math.min(n, 128) - 1 do
        local o = e.at + 4 + 12 * i
        rows[#rows + 1] = { id = u16(s, o), lo = byte(s, o + 3), hi = byte(s, o + 4), tr = s8v(byte(s, o + 5)),
          vol = byte(s, o + 6), pan = byte(s, o + 9) }
      end
      info.layers[id] = rows
    end
  end
  for _, g in ipairs(MusyX.proj(projBytes)) do
    if g.type == 0 then
      local p = projBytes
      local grp = { id = g.id, pages = {}, drums = {}, setups = {} }
      local function pages(off, into)
        local o = g.at + off
        for _ = 1, 256 do
          local id = u16(p, o)
          if not id or id == 0xFFFF then break end
          into[byte(p, o + 5)] = id
          o = o + 6
        end
      end
      pages(g.offs[6], grp.pages)
      pages(g.offs[7], grp.drums)
      local stop = u32(p, g.at) or #p
      local o = g.at + g.offs[8]
      for _ = 1, 512 do
        if o + 84 > stop then break end
        local chans = {}
        for c = 0, 15 do
          local q = o + 4 + 5 * c
          chans[c] = { prog = byte(p, q + 1), vol = byte(p, q + 2), pan = byte(p, q + 3), rev = byte(p, q + 4), cho = byte(p, q + 5) }
        end
        grp.setups[u16(p, o)] = chans
        o = o + 84
      end
      info.groups[#info.groups + 1] = grp
    end
  end
  return info
end

-- ---- voices ---------------------------------------------------------------------------
local Synth = {}
Synth.__index = Synth
Y.Synth = Synth

-- bank = { samples, pool, pcmOf(sid) -> pcm, n }, info = Y.music(...), law = MusyXLaw.read(...) | nil
function Y.newSynth(bank, info, grp, songId, law)
  local sy = setmetatable({ bank = bank, info = info, grp = grp, voices = {}, nv = 0, t = 0, chans = {}, law = law,
    tps = Y.SFX_TPS, L = {}, R = {}, rvUsed = false, rvRatio = 0,
    stats = { notes = 0, voices = 0, peakVoices = 0, stolen = 0, noObject = 0, noSample = 0, children = 0 } }, Synth)
  local setup = grp and grp.setups and grp.setups[songId]
  for c = 0, 15 do
    local cs = setup and setup[c]
    sy.chans[c] = { prog = cs and cs.prog or 0, vol = cs and cs.vol or 127, pan = cs and cs.pan or 64, expr = 127,
      rev = cs and cs.rev or 0, bend = 0, mod = 0, sustain = false, held = {}, ctrl = { [22] = 127, [23] = 127 } }
    sy.chans[c].ctrl[91] = sy.chans[c].rev
  end
  for i = 1, Y.BLOCK do sy.L[i], sy.R[i] = 0, 0 end
  return sy
end

function Synth:program(c, p) self.chans[c].prog = p end

function Synth:control(c, ctl, v)
  local ch = self.chans[c]
  ch.ctrl[ctl] = v
  if ctl == 7 then ch.vol = v
  elseif ctl == 10 then ch.pan = v
  elseif ctl == 11 then ch.expr = v
  elseif ctl == 91 then ch.rev = v
  elseif ctl == 64 then
    local on = v >= 64
    if ch.sustain and not on then
      for _, vo in ipairs(ch.held) do vo.keyOff = true end
      ch.held = {}
    end
    ch.sustain = on
  end
end

function Synth:pitch(c, v) self.chans[c].bend = v end
function Synth:mod(c, v) self.chans[c].mod = v end

-- the macros (with key / pan / volume changes) an object plays for a key
local function resolve(self, id, key, out, depth, tr, vol, pan)
  depth = depth or 0
  if not id or id == 0xFFFF or depth > 3 then return out end
  local info = self.info
  if id >= 0x8000 then
    local rows = info.layers[id]
    if not rows then return out end
    for _, r in ipairs(rows) do
      if key >= r.lo and key <= r.hi then
        resolve(self, r.id, key + r.tr, out, depth + 1, (tr or 0) + r.tr, (vol or 1) * r.vol / 127, (pan or 0) + (r.pan - 64))
      end
    end
  elseif id >= 0x4000 then
    local at = info.keymaps[id]
    if not at then return out end
    local s = self.bank.pool.raw
    local o = at + 8 * key
    local mid = u16(s, o)
    if mid and mid ~= 0xFFFF then
      local t = s8v(byte(s, o + 3))
      resolve(self, mid, key + t, out, depth + 1, (tr or 0) + t, vol, (pan or 0) + s8v(byte(s, o + 4)))
    end
  else
    out[#out + 1] = { id = id, key = key, vol = vol or 1, pan = pan or 0 }
  end
  return out
end

local function newVoice(mac, mid, c, ch, key, vel, lvol, lpan, lenMs)
  return { mac = mac, mid = mid, k = 0, chan = c, ch = ch, key = key, note = key, det = 0, vel = vel,
    lvol = lvol or 1, lpan = lpan or 0, t = 0, offAt = lenMs, vol = (vel / 127) * (lvol or 1), env = 1, envState = nil,
    gl = 0, gr = 0, vib = nil, pan = 0, sweep1 = nil, sweep2 = nil, volSel = 1, revSel = nil }
end

function Synth:noteOn(c, key, vel, lenSec)
  local ch = self.chans[c]
  local grp = self.grp
  local id = grp and (c == 9 and grp.drums[ch.prog] or grp.pages[ch.prog])
  self.stats.notes = self.stats.notes + 1
  if not id then self.stats.noObject = self.stats.noObject + 1; return end
  local list = resolve(self, id, key, {})
  for _, m in ipairs(list) do
    local mac = self.bank.pool.macros[m.id]
    if mac then
      self:_add(newVoice(mac, m.id, c, ch, m.key, vel, m.vol, m.pan, lenSec and lenSec * 1000))
    end
  end
end

-- an effect: macro id, key, velocity, pan (0..127) on channel 0 (no song)
function Synth:macroOn(macroId, key, vel, pan)
  local mac = self.bank.pool.macros[macroId]
  if not mac then self.stats.noObject = self.stats.noObject + 1; return nil end
  local ch = self.chans[0]
  local v = newVoice(mac, macroId, 0, ch, key or 60, vel or 127, 1, (pan or 64) - 64, nil)
  self:_add(v)
  return v
end

function Synth:_add(v)
  if self.nv >= Y.MAX_VOICES then
    -- steal: the oldest releasing voice, else the oldest
    local pick, best = nil, -1
    for i, o in ipairs(self.voices) do
      local score = o.t + (o.envState == "r" and 1e6 or 0)
      if score > best then best, pick = score, i end
    end
    if pick then table.remove(self.voices, pick); self.nv = self.nv - 1; self.stats.stolen = self.stats.stolen + 1 end
  end
  self.nv = self.nv + 1
  self.voices[self.nv] = v
  self.stats.voices = self.stats.voices + 1
  if self.nv > self.stats.peakVoices then self.stats.peakVoices = self.nv end
end

function Synth:allOff()
  for _, v in ipairs(self.voices) do v.dead = true end
  self.voices, self.nv = {}, 0
end

local function startSample(self, v, sid)
  local r = self.bank.samples[sid]
  local pcm, n = self.bank.pcmOf(sid)
  if not r or not pcm or not n or n < 2 or not r.rate or r.rate == 0 then
    self.stats.noSample = self.stats.noSample + 1
    v.pcm = nil
    return
  end
  v.pcm, v.n, v.pos, v.playing = pcm, n, 0, true
  v.root, v.srate = r.root or 60, r.rate
  if (r.ll or 0) > 1 and r.ls + r.ll <= n then
    v.lend, v.lspan = r.ls + r.ll, r.ll
    if v.lend >= n or (type(pcm) == "table" and pcm[v.lend + 1] == nil) then pcm[v.lend + 1] = pcm[r.ls + 1] or 0 end
  else
    v.lend, v.lspan = n - 1, nil
  end
end

-- mode 0: a pool table (linear); mode 2: from controllers (dB decay / release)
local function setAdsr(v, mode, a, d, s, r)
  v.adsr = { mode = mode, a = a, d = d, s = s, r = r }
  v.envState, v.envT, v.env = "a", 0, 0
  if a <= 0 then v.env = 1; v.envState = "d" end
end

local function release(v)
  if v.adsr then
    if v.envState ~= "r" and v.envState ~= "off" then
      v.envState, v.envT, v.relFrom = "r", 0, v.env
      if v.adsr.r <= 0 then v.envState, v.env = "off", 0 end
    end
  else
    v.envState, v.env = "off", 0
  end
end

-- a time field: (value, msSwitch) -> ms (ticks follow the voice's tempo)
local function timeMs(self, value, msSwitch)
  if msSwitch then return value end
  return value * 1000 / math.max(1, self.tps or Y.SFX_TPS)
end

local volTarget

local function setSweep(self, v, which, times, amount, b5, b6, b7)
  if times == 0 then v[which] = nil; return end
  -- read: the rate follows the amount alone, the cycle is `times` steps of 16 ms, then back to 0;
  -- RECONSTRUCTED: the amount's scale (1/10 cent per step: the effects' sweeps land at 2-25 semitones)
  v[which] = { dur = times * Y.SWEEP_STEP_MS, rate = amount / Y.SWEEP_CENTS_DIV / Y.SWEEP_STEP_MS, t0 = v.t }
end

-- a volume command's target: base x scale / 128 + add / 127, then the curve (0xFFFF = none)
volTarget = function(self, base, scale, add, curve)
  local x = base * scale / 128 + add / 127
  if x > 1 then x = 1 elseif x < 0 then x = 0 end
  local c = curve ~= 0xFFFF and self.info.curves and self.info.curves[curve]
  if c and c.n >= 1 then
    local s, at = self.bank.pool.raw, c.at
    local f = x * 127
    local i = f - f % 1
    if i > c.n - 1 then i, f = c.n - 1, c.n - 1 end
    local a = byte(s, at + i + 1) or 0
    if i < 127 and i + 1 < c.n then a = a + ((byte(s, at + i + 2) or a) - a) * (f - i) end
    x = a / 127   -- may pass 1: the voice's volume is clamped where it is used (as in salCalcVolume)
  end
  return x
end

-- run the macro until it waits; returns false when the voice is over
local function runMacro(self, v)
  local pool = self.bank.pool
  local mac = v.mac
  for _ = 1, Y.MAX_STEPS do
    -- the current wait
    if v.waiting then
      local done = false
      if v.wUntil and v.t >= v.wUntil then done = true end
      if v.wKey and v.keyOff then done = true end
      if v.wSample and not v.playing then done = true end
      if not done then return true end
      v.waiting, v.wUntil, v.wKey, v.wSample = nil, nil, nil, nil
    end
    if v.k >= mac.n then return false end
    local op, b1, b2, b3, b4, b5, b6, b7 = MusyX.cmd(pool, mac, v.k)
    v.k = v.k + 1
    if op == 0x00 or op == 0x01 then
      if op == 0x01 then v.stopped = true end
      return false
    elseif op == 0x07 or op == 0x04 then
      -- keyOff b1, random b2, sampleEnd b3, absolute b4, msSwitch b5 (0x07: ms), u16 time
      local tv = b6 + b7 * 256
      v.waiting = true
      if tv ~= 0xFFFF then
        local ms = op == 0x07 and tv or timeMs(self, tv, b5 ~= 0)
        if b2 ~= 0 then ms = ms * math.random() end
        if b4 ~= 0 then v.wUntil = ms else v.wUntil = v.t + ms end
      end
      v.wKey = b1 ~= 0
      v.wSample = b3 ~= 0
      if tv == 0xFFFF and not v.wKey and not v.wSample then v.wUntil = math.huge end
    elseif op == 0x10 then
      startSample(self, v, b1 + b2 * 256)
    elseif op == 0x11 then
      v.playing = false
    elseif op == 0x0C then
      local tb = self.info.tables[b1 + b2 * 256]
      if tb then
        setAdsr(v, 0, tb.a, tb.d == 0x8000 and 0 or tb.d, math.min(1, tb.s / 0x1000), tb.r)
      end
    elseif op == 0x16 then
      -- attack b1, decay b2, sustain b3, release b4 controller numbers
      local c, law = v.ch.ctrl, self.law
      setAdsr(v, 2, Law.ctrlMs(law, c[b1]), Law.ctrlMs(law, c[b2]), Law.ctrlSustain(law, c[b3] or 127), Law.ctrlMs(law, c[b4]))
    elseif op == 0x12 then
      release(v)
    elseif op == 0x19 then
      v.note, v.det = b1, s8v(b2)
    elseif op == 0x18 then
      v.note = (b3 ~= 0 and v.key or v.note) + s8v(b1)
      v.det = s8v(b2)
    elseif op == 0x17 then
      local lo, hi = b1, b3
      if hi < lo then lo, hi = hi, lo end
      v.note = lo + floor(math.random() * (hi - lo + 1))
      v.det = s8v(b2)
    elseif op == 0x1C then
      -- note b1, cents b2, mod-wheel scale b3, msSwitch b5, u16 period
      local per = timeMs(self, b6 + b7 * 256, b5 ~= 0)
      v.vib = { cents = s8v(b1) * 100 + s8v(b2), mod = b3 ~= 0, period = math.max(1, per) }
    elseif op == 0x1D or op == 0x1E then
      -- times b1, s16 amount (b2 low, b3 high), then a wait of the command's time
      local amount = b2 + b3 * 256
      if amount >= 0x8000 then amount = amount - 0x10000 end
      setSweep(self, v, op == 0x1D and "sweep1" or "sweep2", b1, amount)
      local tv = b6 + b7 * 256
      if tv > 0 and tv ~= 0xFFFF then
        v.waiting = true
        v.wUntil = v.t + timeMs(self, tv, b5 ~= 0)
      end
    elseif op == 0x0D then
      -- scale b1, add b2, u16 curve (b3 low), b5 = from the original velocity (read: 0x80153C10's shape)
      local base = b5 ~= 0 and (v.vel / 127) * v.lvol or v.vol
      v.vol = volTarget(self, base, b1, b2, b3 + b4 * 256)
      v.rampMs = nil
    elseif op == 0x0F or op == 0x14 then
      -- envelope / fade in: from the current volume (0x14: from 0) to current x scale / 128 + add,
      -- through the curve; linear over the time (read: 0x80153AE0 / 0x80153C10)
      local ms = timeMs(self, b6 + b7 * 256, b5 ~= 0)
      local target = volTarget(self, v.vol, b1, b2, b3 + b4 * 256)
      local from = op == 0x14 and 0 or v.vol
      v.rampFrom, v.rampTo, v.rampT0, v.rampMs = from, target, v.t, math.max(1, ms)
      v.vol = from
    elseif op == 0x0E then
      v.pan = b1 - 64
    elseif op == 0x08 then
      -- play macro: s8 add note, u16 macro, u16 step (a child voice)
      local child = self.bank.pool.macros[b2 + b3 * 256]
      v.children = (v.children or 0) + 1
      if child and v.children <= Y.MAX_CHILDREN then
        local c = newVoice(child, b2 + b3 * 256, v.chan, v.ch, v.note + s8v(b1), v.vel, v.lvol, v.lpan, v.offAt and (v.offAt - v.t))
        c.k = b4 + b5 * 256
        c.volSel, c.revSel = v.volSel, v.revSel
        self:_add(c)
        self.stats.children = self.stats.children + 1
      end
    elseif op == 0x40 then
      -- volume select: controller b1, s16 scale % (effects: CC 7 x scale)
      local sc = b2 + b3 * 256
      if sc >= 0x8000 then sc = sc - 0x10000 end
      if b1 == 7 then v.volSel = math.max(0, sc) / 100 end
    elseif op == 0x46 then
      -- reverb select: s16 scale % of the send (effects; RECONSTRUCTED: the controller is not followed)
      local sc = b2 + b3 * 256
      if sc >= 0x8000 then sc = sc - 0x10000 end
      v.revSel = math.max(0, math.min(127, sc * 127 / 100))
    elseif op == 0x59 then
      local g = b1
      v.group = g ~= 0 and g or nil
      if v.group then
        for _, o in ipairs(self.voices) do
          if o ~= v and o.group == g and not o.cut then o.cut = true end
        end
      end
    elseif op == 0x05 then
      local times = b6 + b7 * 256
      v.loops = v.loops or {}
      local key = v.k
      if times == 0xFFFF then v.k = b4 + b5 * 256
      else
        v.loops[key] = (v.loops[key] or times) - 1
        if v.loops[key] >= 0 then v.k = b4 + b5 * 256 else v.loops[key] = nil end
      end
    elseif op == 0x06 then
      if b2 + b3 * 256 == v.mid then v.k = b4 + b5 * 256 else return false end
    end
    -- 0x30 / 0x31 / 0x38 (ageing), 0x15 / 0x28 / 0x2A and the rest: no sound change
  end
  return true
end

local DB = Law.DB_RANGE
local function envStep(v, ms)
  local a = v.adsr
  if a then
    local st = v.envState
    if st == "a" then
      v.envT = v.envT + ms
      if v.envT >= a.a then v.envState, v.envT, v.env = "d", 0, 1 else v.env = v.envT / a.a end
    elseif st == "d" then
      if a.d <= 0 then v.env = a.s; v.envState = "s"
      elseif a.mode == 2 then
        -- linear in dB: the full range in d ms, down to the sustain
        v.envT = v.envT + ms
        local e = 10 ^ (-(DB * v.envT / a.d) / 20)
        if e <= a.s then v.env, v.envState = a.s, "s" else v.env = e end
      else
        v.envT = v.envT + ms
        local f = math.min(1, v.envT / a.d)
        v.env = 1 + (a.s - 1) * f
        if f >= 1 then v.envState = "s" end
      end
    elseif st == "r" then
      v.envT = v.envT + ms
      if a.mode == 2 then
        local from = v.relFrom > 0 and -20 * math.log10(v.relFrom) or DB
        local db = from + DB * v.envT / math.max(1, a.r)
        if db >= DB then v.envState, v.env = "off", 0 else v.env = 10 ^ (-db / 20) end
      else
        local f = math.min(1, v.envT / math.max(1, a.r))
        v.env = v.relFrom * (1 - f)
        if f >= 1 then v.envState, v.env = "off", 0 end
      end
    end
  end
  if v.rampMs then
    local f = math.min(1, (v.t - v.rampT0) / v.rampMs)
    v.vol = v.rampFrom + (v.rampTo - v.rampFrom) * f
    if f >= 1 then v.rampMs = nil end
  end
end

local function sweepCents(s, t)
  local e = (t - s.t0) % s.dur
  return s.rate * e
end

-- mix one block of n frames into self.L / self.R (cleared first); the reverb send ratio into self.rvRatio
function Synth:block(n)
  local L, R = self.L, self.R
  for i = 1, n do L[i], R[i] = 0, 0 end
  local ms = n * 1000 / Y.RATE
  local outRate = Y.RATE
  local law = self.law
  local volume, panOf = Law.volume, Law.pan
  local GAIN = self.gain or Y.GAIN
  local keep, kn = {}, 0
  local rvUsed = false
  local sendW, dryW = 0, 0
  local nv0 = self.nv
  for vi = 1, nv0 do
    local v = self.voices[vi]
    local alive = not v.dead
    if alive and v.offAt and v.t >= v.offAt and not v.keyOff then
      if v.ch.sustain then v.ch.held[#v.ch.held + 1] = v; v.offAt = nil else v.keyOff = true end
    end
    if alive and not v.macroDone then
      if not runMacro(self, v) then v.macroDone = true end
    end
    -- a macro that ended (0x00) keeps a releasing voice or a one-shot sample to its end; 0x01 stops it
    if alive and v.macroDone and (v.stopped or not v.playing or not (v.envState == "r" or not v.lspan)) then alive = false end
    if v.envState == "off" then alive = false end
    if alive then envStep(v, ms) end
    if alive and v.pcm and v.playing then
      local ch = v.ch
      -- volume: voice x input (CC 7 / CC 11) -> the squared table; the ADSR after it
      local vin = self.effects and v.volSel or Law.inputVolume(ch.vol, ch.expr)
      local vv = v.vol * vin
      if vv > 1 then vv = 1 end
      local g = volume(law, vv) * v.env * GAIN
      if v.cut then
        g = 0
        alive = false
      end
      local p = ch.pan + v.lpan + v.pan
      local pl, pr = panOf(law, p)
      local tl, tr = g * pl, g * pr
      -- the reverb send (CC 91 through the same table), mono
      local rv = v.revSel or ch.rev
      local trv = 0
      if Y.REVERB and rv and rv > 0 then
        trv = volume(law, vv * rv / 127) * v.env * GAIN
        if v.cut then trv = 0 end
        rvUsed = true
      end
      -- pitch
      local cents = (v.note - v.root) * 100 + v.det + ch.bend * Y.BEND_RANGE * 100
      local vib = v.vib
      if vib then
        local depth = vib.cents
        if vib.mod then depth = depth * ch.mod end
        if depth ~= 0 then cents = cents + depth * sin(2 * pi * v.t / vib.period) end
      end
      if v.sweep1 then cents = cents + sweepCents(v.sweep1, v.t) end
      if v.sweep2 then cents = cents + sweepCents(v.sweep2, v.t) end
      local step = 2 ^ (cents / 1200) * v.srate / outRate
      local gl, gr = v.gl, v.gr
      local dgl, dgr = (tl - gl) / n, (tr - gr) / n
      local pcm, pos, lend, lspan = v.pcm, v.pos, v.lend, v.lspan
      for i = 1, n do
        local ip = pos - pos % 1
        if ip >= lend then
          if lspan then pos = pos - lspan; ip = ip - lspan
          else v.playing = false; break end
        end
        local a = pcm[ip + 1]
        local x = a + (pcm[ip + 2] - a) * (pos - ip)
        gl = gl + dgl; gr = gr + dgr
        L[i] = L[i] + x * gl
        R[i] = R[i] + x * gr
        pos = pos + step
      end
      -- the reverb send: this block's share (send / dry level), applied to the mix below
      if trv > 0 then sendW = sendW + trv; dryW = dryW + tl + tr elseif tl + tr > 0 then dryW = dryW + tl + tr end
      v.pos, v.gl, v.gr = pos, tl, tr
    end
    v.t = v.t + ms
    if alive then kn = kn + 1; keep[kn] = v else v.dead = true end
  end
  -- voices added while the block ran (PlayMacro children): keep them for the next block
  for vi = nv0 + 1, self.nv do kn = kn + 1; keep[kn] = self.voices[vi] end
  self.voices, self.nv = keep, kn
  self.rvUsed = rvUsed
  -- the send = the dry mix x (sum of the voices' send gains / their dry gains): one
  -- multiply per frame instead of a third gain per voice and frame
  local ratio = dryW > 0 and sendW / dryW * 2 or 0
  self.rvRatio = ratio
  self.t = self.t + ms
end

-- ---- the reverb (RECONSTRUCTED: the game's aux effect is not read) --------------------
-- a Schroeder reverb at quarter rate (8 kHz): 4 lowpassed combs + 2 all-passes,
-- mono in (the dry mix x the block's send ratio), the two all-pass outputs
-- split L / R, linear between the 8 kHz outputs. ~14 table ops per 4 frames.
local Rev = {}
Rev.__index = Rev
Y.Reverb = Rev
Y.REVERB_DIV = 4

function Y.newReverb()
  local function line(n) local t = {}; for i = 1, n do t[i] = 0 end; return { buf = t, n = n, i = 1 } end
  local r = setmetatable({}, Rev)
  r.c = { line(281), line(297), line(321), line(339) }   -- 35-42 ms at 8 kHz
  r.fb = 0.82
  r.damp = 0.3
  r.lp = { 0, 0, 0, 0 }
  r.a1, r.a2 = line(57), line(87)
  r.held, r.k = 0, 0
  r.pL, r.pR, r.nL, r.nR = 0, 0, 0, 0
  r.tail = 0
  return r
end

-- add the reverb of the mix (L + R) x ratio into L / R (n frames)
function Rev:process(L, R, n, ratio, wet)
  local c1, c2, c3, c4 = self.c[1], self.c[2], self.c[3], self.c[4]
  local fb, damp = self.fb, self.damp
  local lp = self.lp
  local a1, a2 = self.a1, self.a2
  local held, k = self.held, self.k
  local pL, pR, nL, nR = self.pL, self.pR, self.nL, self.nR
  local D = Y.REVERB_DIV
  local inScale = ratio * 0.5 / D * 0.25
  for i = 1, n do
    held = held + L[i] + R[i]
    k = k + 1
    local f = k / D
    L[i] = L[i] + pL + (nL - pL) * f
    R[i] = R[i] + pR + (nR - pR) * f
    if k >= D then
      local x = held * inScale
      held, k = 0, 0
      local s
      local b, j = c1.buf, c1.i; local y = b[j]; lp[1] = y + (lp[1] - y) * damp; b[j] = x + lp[1] * fb; c1.i = j == c1.n and 1 or j + 1; s = y
      b, j = c2.buf, c2.i; y = b[j]; lp[2] = y + (lp[2] - y) * damp; b[j] = x + lp[2] * fb; c2.i = j == c2.n and 1 or j + 1; s = s + y
      b, j = c3.buf, c3.i; y = b[j]; lp[3] = y + (lp[3] - y) * damp; b[j] = x + lp[3] * fb; c3.i = j == c3.n and 1 or j + 1; s = s + y
      b, j = c4.buf, c4.i; y = b[j]; lp[4] = y + (lp[4] - y) * damp; b[j] = x + lp[4] * fb; c4.i = j == c4.n and 1 or j + 1; s = s + y
      b, j = a1.buf, a1.i; y = b[j]; local o1 = y - s * 0.5; b[j] = s + y * 0.5; a1.i = j == a1.n and 1 or j + 1
      b, j = a2.buf, a2.i; y = b[j]; local o2 = y - o1 * 0.5; b[j] = o1 + y * 0.5; a2.i = j == a2.n and 1 or j + 1
      pL, pR = nL, nR
      nL, nR = o1 * wet, o2 * wet
    end
  end
  self.held, self.k = held, k
  self.pL, self.pR, self.nL, self.nR = pL, pR, nL, nR
end

-- ---- a song player: sequencer + synth -----------------------------------------------------
local Player = {}
Player.__index = Player
Y.Player = Player

-- bank = { samples, pool, pcmOf }, info = Y.music(...), song = MusyXSong.parse(...), law = MusyXLaw.read(...) | nil
function Y.newPlayer(bank, info, song, songId, groupIndex, law)
  local grp = info.groups[groupIndex or 1]
  local sy = Y.newSynth(bank, info, grp, songId, law)
  local pl = setmetatable({ synth = sy, song = song, frames = 0, songId = songId }, Player)
  if Y.REVERB then pl.reverb = Y.newReverb() end
  local sink = {}
  local seqRef
  function sink.noteOn(c, key, vel, len)
    local tps = seqRef.bpm * Song.PPQ / 60
    sy:noteOn(c, key, vel, len / tps)
  end
  function sink.control(c, ctl, v) sy:control(c, ctl, v) end
  function sink.program(c, p) sy:program(c, p) end
  function sink.pitch(c, v) sy:pitch(c, v) end
  function sink.mod(c, v) sy:mod(c, v) end
  pl.seq = Song.new(song, sink)
  seqRef = pl.seq
  return pl
end

-- render `frames` frames; emit(L, R, n) per block (L / R reused between calls)
function Player:render(frames, emit)
  local B = Y.BLOCK
  local done = 0
  local guard = 0
  local sy, rv = self.synth, self.reverb
  while done < frames do
    guard = guard + 1
    if guard > frames then break end
    local n = math.min(B, frames - done)
    self.seq:advance(n / Y.RATE)
    sy.tps = (self.seq.bpm or 120) * Song.PPQ / 60
    sy:block(n)
    if rv and Y.REVERB then
      -- run while sends arrive and for the tail after them (~1.5 s)
      if sy.rvUsed then rv.tail = Y.RATE * 1.5 end
      if rv.tail > 0 then rv:process(sy.L, sy.R, n, sy.rvRatio or 0, Y.REVERB_WET); rv.tail = rv.tail - n end
    end
    emit(sy.L, sy.R, n, done)
    done = done + n
  end
  self.frames = self.frames + done
  return done
end

function Player:ended()
  return self.seq.ended and self.synth.nv == 0
end

-- the samples a song can reach (to decode before it plays): set of sample ids
function Y.samplesFor(bank, info, grp, song, songId)
  local sy = Y.newSynth(bank, info, grp, songId)
  local progs = { [0] = {}, [1] = {} }
  local setup = grp.setups[songId]
  for c = 0, 15 do
    local p = setup and setup[c] and setup[c].prog or 0
    progs[c == 9 and 1 or 0][p] = true
  end
  for _, tr in ipairs(song.tracks) do
    for _, row in ipairs(tr.rows) do
      local reg = row.region >= 0 and song.regions[row.region]
      if reg then
        for i = 1, reg.n do
          if reg.k[i] == 3 then progs[tr.chan == 9 and 1 or 0][reg.a[i]] = true end
        end
      end
    end
  end
  local sids = {}
  local pool = bank.pool
  for kind, set in pairs(progs) do
    for p in pairs(set) do
      local id = kind == 1 and grp.drums[p] or grp.pages[p]
      for key = 0, 127 do
        for _, m in ipairs(resolve(sy, id, key, {})) do
          local mac = pool.macros[m.id]
          if mac then
            for k = 0, mac.n - 1 do
              local op, b1, b2 = MusyX.cmd(pool, mac, k)
              if op == 0x10 then sids[b1 + b2 * 256] = true end
            end
          end
        end
      end
    end
  end
  return sids
end

return Y
