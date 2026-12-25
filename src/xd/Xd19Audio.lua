-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: SOUND EFFECTS AT RUN TIME (round 19).
--
-- play(cache, id) = the game's sound call (0x80185154 -> 0x801860C0) on XD's sound table:
--   * a STREAM row (+0x02 bit 0x40) whose stream-table row is on stm_se_nakigoe_archive -> the cry,
--     a one-shot stream (Xd19Sound's .isf, XdMusic's decoder) on its own source;
--   * any other stream row -> XdMusic (a song: kept when it already plays);
--   * an effect row -> ColosseumAudio (the cache's colosseum_sound = XD's rows, Xd19Sound).
-- The ids, read from start.dol (FORMATS "Round 19"):
--   UI: the window code's decide 0x11 / cancel 0x12 (0x8009A468: the two buttons), cursor 0x13
--     (0x80098EE4 and 15 more callers); the P*DA: opening 0x454 (0x8005CCDC before 0x8003A344),
--     its lists' cursor 0x450 (a row) / 0x453 (a page) (0x80043468 ...);
--   doors (0x80121ED8, the door row's +0x07 kind 1..6): open 0x27 0x27 0x2B 0x463 0x52D 0x561,
--     shut 0x27 0x27 0x2B 0x26 0x52D 0x561; a sliding set (0x80121B14): 0x27, then 0x29 runs and
--     is stopped (0x8018509C) with 0x2A - the lifts' door / ride / stop (RECONSTRUCTED: the lift
--     code 0x801C6A64 plays 0x27 at its door; ride / stop taken from 0x80121B14's pattern);
--   cries: the species row's +0x0C (a stream row).
-- Menus are classified by what a key did (a generic snapshot of the screen's state before / after):
-- a changed state on A = decide, on B = cancel, on a direction = cursor (RECONSTRUCTED rule).

local M = {}

M.UI = { cursor = 0x13, decide = 0x11, cancel = 0x12 }
M.PDA = { open = 0x454, cursor = 0x450, page = 0x453 }
M.DOOR_OPEN = { 0x27, 0x27, 0x2B, 0x463, 0x52D, 0x561 }
M.DOOR_SHUT = { 0x27, 0x27, 0x2B, 0x26, 0x52D, 0x561 }
M.LIFT = { DOOR = 0x27, RIDE = 0x29, STOP = 0x2A }
M.CRY_VOLUME = 0.8
-- xdaud3: sound 8 (row 10 80 00 ..: group 1 = snd_music_atmos, kind low nibble 0 = its song 0, a silent sequence; the
-- effect path 0x80186560 -> 0x801770B8 (1, 0)) and the sound layer stops the playing streams (0x80185F90 / 98 -> 0x8016CC1C).
-- FROM DOLPHIN (kit xd/audio1, hooked savestate log out/sndlog_o6.txt): start.dol 0x8002FA5C plays it right before NEW GAME's
-- floor 0xB6 (and the room change plays it before the lab's song): the title stream stops at once (dump: silence from that
-- frame), the opening's song 0x58B starts 2.5 s later. The port: stop the song.
M.SILENCE = 0x8
-- xdaud3: FROM DOLPHIN (kit xd/audio1 out/sndlog_m1.txt, battle state mv0 + FIGHT / B / A / move picks): the battle's menu cursor
-- is sound 0x10 (MusyX fx 1; start.dol's 0x10 callers 0x80031A5C .. 0x80031B94), decide 0x11 (fx 2), cancel 0x12 (fx 3).
M.BATTLE_CURSOR = 0x10
-- xdaud4: THE HIT SOUND. start.dol 0x802154C4 (the battle's hit step) plays, unless the target's move-result flag 0x40
-- (missed) is set, 0x540 / 0x541 / 0x542 / 0x543 for the flags 0x41 / 0x42 / 0x43 / 0x45, else 0x544, through 0x80185180
-- with volume 0xFF; 0x801861C4 turns 0xFF into 0x64 for a held-voice row (+0x02 bit 0x20 - these rows: MEASURED Dolphin
-- kit xd/audio1 out/sndlog_m1.txt, 0x540 / 0x544 at fx volume 0x64 where the sequences' sounds get 0x7F). The flags read
-- as Gen 3's move results from 0x40 (RECONSTRUCTED: 0x41 super effective, 0x42 not very effective; Dolphin m1: the
-- player's EARTHQUAKE on the sim battle's foe -> 0x540 + "It's super effective!", the plain hits -> 0x544).
M.HIT = { super = 0x540, weak = 0x541, plain = 0x544 }
M.HIT_GAIN = 0x64 / 0x7F
function M.hitSound(eff)
  if type(eff) == "number" and eff > 1 then return M.HIT.super end
  if type(eff) == "number" and eff > 0 and eff < 1 then return M.HIT.weak end
  return M.HIT.plain
end
M.stats = { effects = 0, cries = 0, songs = 0, failed = 0, ui = 0, byId = {} }
M.log = {}

local function Audio() return require("src.colosseum.ColosseumAudio") end
local function doc5(cache) local ok, d = pcall(require("src.xd.Xd5Import").load, cache); return ok and d or nil end
local function doc19(cache) return require("src.xd.Xd19Sound").load(cache) end

local function note(line)
  if #M.log < 400 then M.log[#M.log + 1] = line; print("xd19 sound: " .. line) end
end

-- the kind of sound id `id` names in this cache: "cry", k | "song", k | "effect" | nil
function M.kind(cache, id)
  local d5 = doc5(cache)
  local k = d5 and d5.sounds and d5.sounds[id]
  if k then
    local d = doc19(cache)
    if d and d.cries and d.cries[k] then return "cry", k end -- xd19: the stream table's row on the cries archive
    return "song", k
  end
  if doc19(cache) then
    Audio().attach(cache)
    local idx = Audio().index()
    if idx and idx.ids and idx.ids[id] then return "effect" end
  end
  return nil
end

-- ---- cries (one-shot streams) -----------------------------------------------------------------------
local cries = {}
function M.crySource(cache, k)
  local hit = cries[k]
  if hit ~= nil then return hit or nil end
  local d = doc19(cache)
  local path = d and d.cries and d.cries[k]
  local okR, bytes = pcall(cache.read, cache, path)
  local dec = okR and bytes and require("src.xd.XdMusic").open(bytes)
  if not (dec and love and love.sound and love.audio) then cries[k] = false; return nil end
  local n, nc = dec.h.samples, dec.h.channels
  local arr = dec:decode(n)
  local sd = love.sound.newSoundData(n, dec.h.rate, 16, nc)
  local ffi = require("ffi")
  local p = ffi.cast("int16_t*", sd:getFFIPointer())
  for i = 0, n * nc - 1 do p[i] = arr[i + 1] or 0 end
  local src = love.audio.newSource(sd, "static")
  cries[k] = src
  return src
end

function M.playCry(cache, k, id)
  local src = M.crySource(cache, k)
  if not src then M.stats.failed = M.stats.failed + 1; note(("cry %d (sound %s) not decoded"):format(k, tostring(id))); return false end
  local vol = M.CRY_VOLUME
  pcall(function() local S = require("src.colosseum.ColoOptionsSettings"); vol = (S.base and S.base.sfx or 0.8) * (S.get(S.load(), "cryVol") or 1) end)
  src:stop(); src:setVolume(vol); src:play()
  M.stats.cries = M.stats.cries + 1
  note(("cry stream %d (sound %s)"):format(k, tostring(id)))
  return true
end

-- the species' cry
function M.cry(cache, species)
  local d = doc19(cache)
  local id = d and d.cryOf and d.cryOf[species]
  if not id then return false end
  return M.play(cache, id)
end

-- the game's sound call
function M.play(cache, id, gain) -- xdaud4: + gain (0..1, an effect's call volume over 0x7F)
  if type(id) ~= "number" or id <= 0 or not cache then return false end
  M.stats.byId[id] = (M.stats.byId[id] or 0) + 1
  if id == M.SILENCE then pcall(require("src.xd.XdMusic").stop); note("silence (sound 8): song stopped"); return true end -- xdaud3
  local kind, k = M.kind(cache, id)
  if kind == "cry" then return M.playCry(cache, k, id) end
  if kind == "song" then
    M.stats.songs = M.stats.songs + 1
    local ok, played = pcall(require("src.xd.XdMusic").play, cache, id)
    return ok and played or false
  end
  if kind == "effect" then
    local ok, played = pcall(Audio().play, id, cache, gain) -- xdaud4: + gain
    if ok and played then M.stats.effects = M.stats.effects + 1; note(("effect 0x%x"):format(id)); return true end
  end
  M.stats.failed = M.stats.failed + 1
  return false
end

function M.stop(id) pcall(Audio().stop, id) end

-- ---- menus: a key's effect on the screen's state --------------------------------------------------
local NEST = { "page", "ui", "question", "sub", "ask", "note", "cmd", "diff", "msgBox", "choice" }
local function flat(t, out, pre)
  for k, v in pairs(t) do
    local tv = type(v)
    if (tv == "number" or tv == "string" or tv == "boolean") and type(k) == "string" and k ~= "t" and k:sub(1, 1) ~= "_" then
      out[#out + 1] = pre .. k .. "=" .. tostring(v)
    end
  end
end
function M.sig(o)
  if type(o) ~= "table" then return "" end
  local out = {}
  flat(o, out, "")
  for _, n in ipairs(NEST) do
    local v = rawget(o, n)
    if type(v) == "table" then out[#out + 1] = n .. "@" .. tostring(v); flat(v, out, n .. ".")
      if type(rawget(v, "sub")) == "table" then out[#out + 1] = "sub@" .. tostring(v.sub); flat(v.sub, out, n .. ".sub.") end
    elseif v ~= nil then out[#out + 1] = n .. "=" .. tostring(v) end
  end
  table.sort(out)
  return table.concat(out, ";")
end

local AK = { ["return"] = true, space = true, z = true, kpenter = true, a = "pad" }
local BK = { escape = true, backspace = true, x = true, m = true, tab = true, b = "pad", back = "pad" }
-- what a key does when it changes the state
function M.classify(key, pad)
  if pad then
    if key == "a" or key == "start" then return "decide" end
    if key == "b" or key == "back" or key == "y" then return "cancel" end
    if key and key:sub(1, 2) == "dp" then return "cursor" end
    return nil
  end
  if AK[key] == true then return "decide" end
  if BK[key] == true then return "cancel" end
  if key == "up" or key == "down" or key == "left" or key == "right" or key == "w" or key == "s" or key == "a" or key == "d" then return "cursor" end
  return nil
end

-- wrap obj's input methods (instance or class); ids = { cursor, decide, cancel }; cacheOf(self)
local depth = 0
function M.wrapInput(obj, ids, cacheOf, tag)
  if type(obj) ~= "table" or rawget(obj, "_xd19in") then return false end
  rawset(obj, "_xd19in", tag or true)
  local function wrap(name, pad, touch)
    local o = obj[name]
    if type(o) ~= "function" then return end
    obj[name] = function(self, a1, a2, ...)
      depth = depth + 1
      local before = depth == 1 and M.sig(self) or nil
      local r = { pcall(o, self, a1, a2, ...) }
      depth = depth - 1
      if before then
        local key = (name == "gamepadpressed") and (type(a1) == "string" and a1 or a2) or a1
        local what = touch and "decide" or M.classify(key, pad)
        if what and M.sig(self) ~= before then
          local okC, cache = pcall(cacheOf, self)
          local id = ids[what]
          if M.pick20 then local okP, pid = pcall(M.pick20, self, what, tag); if okP and pid ~= nil then id = pid or nil end end -- xd20: the window's sound set (Xd20Menu.pick)
          if okC and cache and id then M.stats.ui = M.stats.ui + 1; M.play(cache, id) end
        end
      end
      if not r[1] then error(r[2], 0) end
      return unpack(r, 2)
    end
  end
  wrap("keypressed", false)
  wrap("gamepadpressed", true)
  wrap("touchpressed", false, true)
  return true
end

-- the talk's YES / NO and other choice boxes (FieldEvents.menuKey): the window code's sounds; a talk box's
-- advance stays silent
function M.wrapChoice(ev, field)
  if rawget(ev, "_xd19choice") or type(ev.menuKey) ~= "function" then return end
  rawset(ev, "_xd19choice", true)
  local o = ev.menuKey
  ev.menuKey = function(self, key, ...)
    local cb = self.choiceBox or self.map
    local before = tostring(cb) .. M.sig(cb)
    local r = o(self, key, ...)
    local cb2 = self.choiceBox or self.map
    local what = M.classify(key)
    if what and tostring(cb2) .. M.sig(cb2) ~= before and field.cache then M.stats.ui = M.stats.ui + 1; M.play(field.cache, M.UI[what]) end
    return r
  end
end

-- the front end (XdApp.hookMusic): the title and the name entry (their own cache field)
function M.installFront()
  for _, name in ipairs({ "src.xd.XdTitle", "src.xd.XdName" }) do
    local ok, C = pcall(require, name)
    if ok and type(C) == "table" then M.wrapInput(C, M.UI, function(o) return o.cache or (o.opts and o.opts.cache) end, name) end
  end
end

-- ---- install (XdFieldScripts through Xd6Field.install) -----------------------------------------------
function M.install(XS)
  if XS._xd19 then return end
  XS._xd19 = true
  -- the scripts' sound natives 47.16 / 47.18: effects and cries too (songs stay XdMusic's)
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  -- a room's looping effects (47.16 ambiences) stop when the room changes (Colosseum's FieldSound15 rule)
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec, ...)
    if s.rec ~= rec then local okL, n = pcall(Audio().stopLoops); if okL and n and n > 0 then M.stats.loopsStopped = (M.stats.loopsStopped or 0) + n end end
    return oLoad(s, rec, ...)
  end
  -- the START menu / party / bag / summary / SAVE (the field's bag, skinned by Xd7Ui)
  local U = require("src.xd.Xd7Ui")
  local oSkin = U.skinBag
  U.skinBag = function(field)
    oSkin(field)
    if field and field.bag then M.wrapInput(field.bag, M.UI, function(b) return b.f and b.f.cache end, "bag") end
    if field and field.events then M.wrapChoice(field.events, field) end
  end
  -- the P*DA, the title, the name entry, the world map (class methods)
  local okP, P = pcall(require, "src.xd.XdPda")
  if okP then
    M.wrapInput(P, { cursor = M.PDA.cursor, decide = M.UI.decide, cancel = M.UI.cancel }, function(p) return p.f and p.f.cache end, "pda")
    local oNew = P.new
    P.new = function(f, opts, ...)
      local p = oNew(f, opts, ...)
      if p and f and f.cache then M.play(f.cache, M.PDA.open) end
      return p
    end
  end
  local okW, W = pcall(require, "src.xd.XdWorldMap")
  if okW then M.wrapInput(W, M.UI, function(w) return w.f and w.f.cache or w.cache end, "map") end
  -- doors: the door row's kind -> its open sound (0x80121ED8 mode 0)
  local D = require("src.xd.Xd13Door")
  local oBegin = D.begin
  D.begin = function(ev, a, plane, flagId, ...)
    pcall(M.door, ev and ev.f, flagId, "open")
    return oBegin(ev, a, plane, flagId, ...)
  end
  -- lifts: LiftDoors' ids on an XD floor
  local okL, LD = pcall(require, "src.colosseum.models.LiftDoors")
  local D23 = require("src.colosseum.field.Door23")
  local oTable = D23.table
  local COLO = okL and LD.SND and { DOOR = LD.SND.DOOR, RIDE = LD.SND.RIDE, STOP = LD.SND.STOP } or nil
  D23.table = function(f, ...)
    local xd = f and f.scripts and getmetatable(f.scripts) == XS
    if okL and LD.SND and COLO then
      local want = xd and M.LIFT or COLO
      LD.SND.DOOR, LD.SND.RIDE, LD.SND.STOP = want.DOOR, want.RIDE, want.STOP
    end
    return oTable(f, ...)
  end
  -- the battle's windows (BattleApp:sound) and cries
  pcall(M.installBattle)
end

function M.door(f, flagId, mode)
  local cache = f and f.cache
  local d = doc19(cache)
  local row = d and flagId and d.doorByFlag and d.doorByFlag[flagId]
  local kind = row and d.doorType and d.doorType[row]
  local id = kind and (mode == "shut" and M.DOOR_SHUT or M.DOOR_OPEN)[kind]
  if id then return M.play(cache, id) end
  return false
end

function M.natives(s, nat)
  local cls = nat[47]
  if type(cls) ~= "table" then return end
  for _, fn in ipairs({ 16, 18 }) do
    local o = cls[fn]
    if o then
      cls[fn] = function(vm, th, n, ...)
        local okI, sid = pcall(function() local v = n.top(1); return v and v.v end) -- read before the handler (it may pop)
        local r = o(vm, th, n, ...)
        sid = okI and tonumber(sid) or nil
        if sid and s.f and s.f.cache then
          local kind = M.kind(s.f.cache, sid)
          if kind == "cry" or kind == "effect" or sid == M.SILENCE then M.play(s.f.cache, sid) end -- xdaud3: + sound 8
        end
        return r
      end
    end
  end
end

-- ---- battles ------------------------------------------------------------------------------------------
function M.installBattle()
  if M._battle then return end
  M._battle = true
  local BA = require("src.colosseum.battle.BattleApp")
  local oSound = BA.sound
  function BA:sound(id, what, ...)
    if self.xd17 then
      local sid = (what == "move" and M.BATTLE_CURSOR) or M.UI[what] -- xdaud3: the battle's cursor is 0x10 (was 0x13, the field windows')
      if sid and self.f then M.stats.ui = M.stats.ui + 1; return M.play(self.f.cache, sid) end
      return
    end
    return oSound(self, id, what, ...)
  end
  -- the ball's OUT sequence (wzx_<ball>_out) started on a POKeMON: its cry
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local oNew = SP.new
  SP.new = function(app, id, actor, ...)
    local s = oNew(app, id, actor, ...)
    if app and app.xd17 and actor and app.actors then
      local okN, name = pcall(function()
        local D = SP.data(app.f)
        if D and D.names and not D._xd19rev then D._xd19rev = {}; for n, i in pairs(D.names) do D._xd19rev[i] = n end end
        return D and D._xd19rev and D._xd19rev[id]
      end)
      if okN and type(name) == "string" and name:match("^wzx_%a+ball_out$") then
        for m, a in pairs(app.actors) do if a == actor then pcall(M.monCry, app, m); break end end
      end
    end
    return s
  end
  local oNext = BA.next
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.xd17 and self.cur
    if e and e.t == "faint" and e.mon and not (self.xd19f and self.xd19f[e]) then
      self.xd19f = self.xd19f or setmetatable({}, { __mode = "k" })
      self.xd19f[e] = true
      pcall(M.monCry, self, e.mon)
    end
    if e and e.t == "motion" and e.motion == "damage" and e.hit and self.f and not (self.xd19h and self.xd19h[e]) then -- xdaud4: the hit sound
      self.xd19h = self.xd19h or setmetatable({}, { __mode = "k" })
      self.xd19h[e] = true
      M.stats.hits = (M.stats.hits or 0) + 1
      -- at the damage sequence's aligned point (Xd56Timing: e.shift56 ticks after its start; Dolphin m1)
      self.xd19hits = self.xd19hits or {}; self.xd19hits[#self.xd19hits + 1] = { e = e, t0 = self.t } -- (played by the update below: e.shift56 is set when the damage sequence starts, in this frame)
    end
    return r
  end
  local oUpd = BA.update
  function BA:update(dt, ...)
    local r = oUpd(self, dt, ...)
    local q = self.xd19hits
    if q and #q > 0 and self.f then -- xdaud4: the delayed hit sounds
      local keep = {}
      for _, h in ipairs(q) do
        if (self.t or 0) >= h.t0 + (h.e.shift56 or 0) / 60 then M.play(self.f.cache, M.hitSound(h.e.eff), M.HIT_GAIN) else keep[#keep + 1] = h end
      end
      self.xd19hits = keep
    end
    return r
  end
end

function M.speciesOf(m)
  return m and (m.species or (m.src and m.src.species) or (m.info and m.info.species))
end
function M.monCry(app, m)
  local sp = M.speciesOf(m)
  if sp then return M.cry(app.f.cache, sp) end
  return false
end

function M._reset() cries = {}; M.stats = { effects = 0, cries = 0, songs = 0, failed = 0, ui = 0, byId = {} }; M.log = {} end

return M
