-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-7 (-- xdnat7): the next field natives by use - 43.54, 40.60 (install), 40.61 / 40.62,
-- 35.106, 0.153, 0.147. Installed from XdCut1.install after XdNat6. Env XDNAT7=0 = before.
-- FROM CODE (start.dol USA). Arguments: n.top(1) = the value nearest the receiver (class 0: the last pushed).
--   * 43.54 (mode, variant) on the player = case 0x801C22EC -> 0x8014D9B8 then 0x8014BB50: THE PARTNER WHO FOLLOWS.
--     player record +0x939 = mode, +0x958 = 0; mode 0: the follow chain's slots 1..3 (0x804479F0 + i x 0x20, +4
--     bit 0) are cleared (0x80151290) and the chain re-spaced (0x801511D0: slot spacing 12.0, r2-0x61A0); mode 1:
--     0x8014DADC (0, 0x65, file 0x16C70400; variant 1: 0x16C80400 and +0x958 = 1), mode 2: (0, 0x68, 0x195B0400),
--     mode 3: (0, 0x69, 0x19540400): +0x950 = 0, +0x94C = the index (43.47 reads it), +0x954 = the file, the model
--     loaded (0x8029E7C0), the character found (0x802982D8 group 0; none -> an error print) and put in the chain
--     (0x8029E80C). Returns the party members that were snagged (0x8014BB50: party walk, 0x8014B024) - every
--     script pops it. 19 calls: S3_labo_1F / M2_building_2F talk_follower (JOVI 1 / 2), M5_apart_2F request_parts /
--     hand_parts, M5_labo_2F ev_tutorial_*, D1_labo_B1 win_ / lose_lovelina_battle, M6_out ev_mana_look_sea ...
--     PORT: the mode is kept on the story state (st.partner54, saved with it); the follower record (XdPlay2) of the
--     index is shown and its actor walks after the player (a.move toward the point GAP behind him on his path,
--     running past 2 x GAP), at every floor load too (0x80151C90 makes the four and the chain places the partner).
--   * 40.60 (slot) = the world map in mode 1 (Xd23Map.natives). Xd23Map installs it on XdFieldScripts from
--     XdWorldMap's load, which runs while XdFieldScripts itself is still loading (Xd6Field -> ... -> XdWorldMap): the
--     require answers the half-made module and the install is skipped -> 40.60 was "not modelled" in the app (17
--     calls: story scenes showing a place on the map). Installed here again (Xd23Map.natives keeps a present one).
--   * 40.61 () = case 0x801C3AAC -> 0x80066694: r13-0x7E50 = 1, process 0xC1 started (0x8010EEAC; descriptor
--     0x802FC8F0 + 0xC1 x 0x1C: layout file 0x512, handler 0x80066850): at its start it plays sound 0x5B4
--     (0x80185154) and, when one was already open, a 30-frame fade (0x80066C00 -> 0x80103FBC (1, 0, 255, 30, 0)).
--     40.62 () = 0x80066650: when process 0xC1 is alive (0x8010EE28) it is ended (0x8010ED88) and 0x8010ECC8 (0xC1,
--     1). 2 + 14 calls (S1_out / M6_out hero_main: 40.61, a message, 40.62; 40.62 alone in colosiamu_battle_control,
--     esaba_* postprocess / under_taker_*, S1_out afterwin). PORT: 40.61 plays sound 0x5B4 (Xd19Audio) and marks
--     the process open; 40.62 closes the mark. The process' own window (layout 0x512) is NOT drawn (not read).
--   * 35.106 (clip, loop) = case 0x801C5838 -> 0x801C609C: the character's motion is SET at once: the model's clip
--     `clip` (0x800F2350) from frame 0 (0x800F222C), rate 0.5 x the global speed (r2-0x567C, 0x802A1574), the loop
--     flag (0x802A3C50 -> 0x800F3770), record +0x48 = clip, +0x12C = 0, and +0x10 |= 0x4000; it waits for the model
--     to load first; returns 1 (0 with no character / model). 17 calls (D5_out ev_zakusuka_battle_again_1, D6_fort_*,
--     esaba_* usohachi_tukamae, M5_out kidnap_location_*_walk, S3_out mecha_event03, M5_labo_1F).
--     PORT: the room's 35.17 handler with (clip, frame 0, loop) (Xd22Pose's held channels apply); a.hold106 = the
--     0x4000 mark (its reader is not traced).
--   * 0.153 (a, b) = case 0x801BD9F8 -> 0x800B37D0 PSVECDistance: the 3-D distance between two vectors (a
--     non-vector argument goes through 0x80241F90 - PORT: a character's position), a FLOAT. 16 calls: env_sound /
--     init_env_sound (the volume of a room's ambient sound by the player's distance), M6_out rintomovecheck.
--   * 0.147 (id, f) = case 0x801BD6FC -> 0x802A04A0: the character whose +0x17C == id (0x80297510) gets +0x178 = f.
--     +0x17C is set only by the floor load's TREASURE placing (0x8011F9F4: the treasure's global row id), and
--     +0x178 is the talk test's T (XdPlay1: dist <= Rp + T + Rn): the treasure can be taken from further away.
--     12 calls, all in preprocess / anywaysave_restart (D1_labo_B1 (18, 10) = the ID card, D1_labo_B2, D5_factory_*,
--     M1_houseB_1F, M6_crab_2F). PORT: kept by treasure id for the room (the preprocess runs before Xd21Box places
--     them); Xd21Box.pick also takes a box within (Rp + Rn + T) when T exceeds its reach (Xd21Box.REACH stays the floor).
-- RECONSTRUCTED: the follow walk (the chain's own controller 0x8029E80C is not read: the port walks the follower to
-- the point GAP behind the player along his path); 43.54's count when no party: 0.
-- No game data here.

local M = { ON = os.getenv("XDNAT7") ~= "0" }
M.GAP = 12                                  -- CODE: r2-0x61A0, the follow chain's slot spacing
M.INDEX = { [1] = 0x65, [2] = 0x68, [3] = 0x69 }
M.FILE = { [1] = 0x16C7, [2] = 0x195B, [3] = 0x1954 }
M.FILE_V1 = 0x16C8                          -- CODE: 0x8014DA70 (mode 1, variant 1)
M.SOUND_C1 = 0x5B4                          -- CODE: 0x80066884
M.CATCH = 5 * M.GAP                         -- RECONSTRUCTED: a follower this far behind is put on the trail
M.stats = { p54 = 0, follow = 0, place = 0, catch = 0, map60 = 0, open61 = 0, close62 = 0, set106 = 0, dist153 = 0, reach147 = 0, pick147 = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argV(n, k) return n and n.top and n.top(k) or nil end
local function argN(n, k)
  local v = argV(n, k)
  return v and type(v.v) == "number" and v.v or 0
end

-- ---- pure ---------------------------------------------------------------------------------------------
-- 43.54: the partner record kept on the story state (nil = none) -> the follower index (or nil)
function M.setPartner(st, mode, variant)
  mode = math.floor(num(mode)) % 256
  if not st then return nil end
  if mode == 0 or not M.INDEX[mode] then st.partner54 = nil; st.dirty = true; return nil end
  st.partner54 = { mode = mode, variant = math.floor(num(variant)) % 256 }
  st.dirty = true
  return M.INDEX[mode]
end
function M.partnerIndex(st)
  local p = st and st.partner54
  return p and M.INDEX[p.mode] or nil
end
function M.partnerFile(p)
  if not p then return nil end
  if p.mode == 1 and p.variant == 1 then return M.FILE_V1 end
  return M.FILE[p.mode]
end

-- 0.153: PSVECDistance
function M.distance(a, b)
  if not (a and b) then return 0 end
  local dx, dy, dz = num(a[1]) - num(b[1]), num(a[2]) - num(b[2]), num(a[3]) - num(b[3])
  return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- THE TRAIL: the player's places, OLDEST FIRST (a crumb every 0.5+ units); the follower walks it crumb by crumb
local function dist2(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end
function M.trailPush(trail, x, z)
  local h = trail[#trail]
  if h and (x - h.x) ^ 2 + (z - h.z) ^ 2 < 0.25 then return trail end
  trail[#trail + 1] = { x = x, z = z }
  return trail
end
-- the path length from crumb i to the newest
function M.trailLen(trail, i)
  local len = 0
  for k = i or 1, #trail - 1 do len = len + dist2(trail[k], trail[k + 1]) end
  return len
end
-- the follow point (compat): GAP behind the newest crumb along the trail; nil when the trail is shorter
function M.trailPoint(trail, gap)
  local left = gap or M.GAP
  for i = #trail, 2, -1 do
    local p, q = trail[i], trail[i - 1]
    local d = dist2(p, q)
    if d >= left and d > 0 then
      local t = left / d
      return { x = p.x + (q.x - p.x) * t, z = p.z + (q.z - p.z) * t }
    end
    left = left - d
  end
  return nil
end
-- the follower's next crumb: crumbs it has reached are dropped; nil while it is within GAP (along the path) of the
-- player; also the path left (for the run test)
function M.nextCrumb(trail, a, gap)
  gap = gap or M.GAP
  -- a crumb is passed when reached, or when the follower is already as near the next one as it is
  while #trail > 1 and (dist2(a, trail[1]) < 1.5 or dist2(a, trail[2]) <= dist2(trail[1], trail[2])) do table.remove(trail, 1) end
  local c = trail[1]
  if not c then return nil, 0 end
  local left = dist2(a, c) + M.trailLen(trail, 1)
  if left <= gap then return nil, left end
  return c, left
end

-- the follower's next move toward point pt (nil = stay): walk, or run when more than 2 x GAP away
function M.followMove(a, pt)
  if not (a and pt) then return nil end
  local dx, dz = pt.x - a.x, pt.z - a.z
  local d = math.sqrt(dx * dx + dz * dz)
  if d < 0.5 then return nil end
  return { x = pt.x, y = a.y, z = pt.z, f54 = true }, (d > 2 * M.GAP) and 2 or 1
end

-- 0.147: reach of a treasure with talk extra T
function M.reachOf(p, a, t) return (p and p.radius or 4) + (a and a.radius or 3) + num(t) end

-- ---- state --------------------------------------------------------------------------------------------
local function roomState(s)
  local r = s._nat7
  if not r or r.rec ~= s.rec then r = { rec = s.rec, reach = {}, s = s }; s._nat7 = r end
  M.cur = r -- one field at a time: Xd21Box.pick has no script host
  return r
end

local function P2() return package.loaded["src.xd.XdPlay2"] end

-- the partner's follower record + actor, shown (nil without XdPlay2 / the model)
local function partnerActor(s)
  local ix = M.partnerIndex(s.state)
  local X = P2()
  if not (ix and X and X.ON and s.f) then return nil end
  local r = X.rec(s, ix)
  if not r.actor then pcall(X.actorFor, s.f, r) end
  return r, r.actor
end

-- 43.54's effect now (in a room): show the partner and start the trail at the player
function M.showPartner(s, place)
  local r, a = partnerActor(s)
  if not r then return false end
  local p = s.f and s.f.player
  if not r.model54 then
    local fid = M.partnerFile(s.state.partner54)
    local X = P2()
    if fid and X and X.swap and fid ~= X.FILES[r.index] then pcall(X.swap, s.f, r, fid) end
    r.model54 = true
  end
  if place and a and p then
    local fr = math.rad(num(p.facing))
    a.x, a.z, a.y = p.x - math.sin(fr) * M.GAP, p.z - math.cos(fr) * M.GAP, p.y
    a.facing = p.facing
    a.move = nil
    r.x, r.y, r.z = a.x, a.y, a.z
    M.stats.place = M.stats.place + 1
  end
  if not r.shown then r.shown = true; s.visChanged = true end
  s._trail54 = s._trail54 or {}
  return true
end

-- every frame: the partner walks after the player (only when no script moves it)
function M.follow(s)
  local r, a = partnerActor(s)
  local p = s.f and s.f.player
  if not (r and a and p and r.shown) then return end
  local tr = s._trail54 or {}
  s._trail54 = tr
  if #tr == 0 then M.trailPush(tr, a.x, a.z) end -- the trail starts where the follower stands
  M.trailPush(tr, p.x, p.z)
  if a.move and not a.move.f54 then return end -- a script walk wins
  if s.cut and s.cut.locked then return end
  local c, left = M.nextCrumb(tr, a, M.GAP)
  if left > M.CATCH then -- RECONSTRUCTED: left far behind (blocked) -> at the trail point GAP behind the player
    local pt = M.trailPoint(tr, M.GAP)
    if pt then
      a.x, a.z, a.y, a.move = pt.x, pt.z, p.y, nil
      while #tr > 1 and M.trailLen(tr, 1) > M.GAP + 0.5 do table.remove(tr, 1) end
      M.stats.catch = M.stats.catch + 1
      return
    end
  end
  local mv = c and M.followMove(a, c)
  if mv then a.move, a.speedK, a.stallT = mv, (left > 2 * M.GAP) and 2 or 1, 0; M.stats.follow = M.stats.follow + 1
  elseif a.move and a.move.f54 then a.move = nil end
end

-- ---- natives ------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  local VM = require("src.xd.XdScriptVM")
  local T = require("src.xd.XdScriptCode").T
  nat[0] = nat[0] or {}; nat[35] = nat[35] or {}; nat[40] = nat[40] or {}; nat[43] = nat[43] or {}
  local c0, ch, ui, pl = nat[0], nat[35], nat[40], nat[43]
  pl[54] = function(_, _, n)
    local ix = M.setPartner(s.state, argN(n, 1), argN(n, 2))
    M.stats.p54 = M.stats.p54 + 1
    if ix then pcall(M.showPartner, s, false) else s._trail54 = nil end
    if s.log then s:log(("xdnat7: 43.54 partner mode %d variant %d -> %s"):format(argN(n, 1), argN(n, 2), ix and ("0x%X"):format(ix) or "none")) end
    local c = 0
    local okP, X22 = pcall(require, "src.xd.Xd22Story")
    if okP and X22 and X22.snaggedParty then local okC, v = pcall(X22.snaggedParty, s.state); if okC and type(v) == "number" then c = v end end
    return c
  end
  if not ui[60] then
    local okM, X23 = pcall(require, "src.xd.Xd23Map")
    if okM and X23 and X23.natives then pcall(X23.natives, s, nat); if ui[60] then M.stats.map60 = M.stats.map60 + 1 end end
  end
  ui[61] = function()
    local cache = s.f and s.f.cache
    if cache then pcall(require("src.xd.Xd19Audio").play, cache, M.SOUND_C1) end
    s.proc61 = true
    M.stats.open61 = M.stats.open61 + 1
    return 0
  end
  ui[62] = function()
    if s.proc61 then s.proc61 = nil end
    M.stats.close62 = M.stats.close62 + 1
    return 0
  end
  local o17 = ch[17]
  ch[106] = function(vm, th, n)
    local a = s.actorOf and s:actorOf(n.recv)
    if not a then return 0 end
    M.stats.set106 = M.stats.set106 + 1
    a.hold106 = true
    if type(o17) ~= "function" then return 1 end
    local vals = { argV(n, 1) or VM.V(T.INT, 0), VM.V(T.INT, 0), VM.V(T.INT, argN(n, 2) ~= 0 and 1 or 0) }
    local px = { recv = n.recv }
    function px.top(k) return vals[k] end
    function px.arg(i, count) return vals[count - i + 1] end
    function px.num(i, count) local v = vals[count - i + 1]; return v and type(v.v) == "number" and v.v or 0 end
    pcall(o17, vm, th, px)
    return 1
  end
  c0[153] = function(_, _, n)
    local function vec(v)
      if type(v) ~= "table" then return nil end
      if v.t == T.VECTOR and type(v.v) == "table" then return v.v end
      local a = s.actorOf and s:actorOf(v)
      if a then return { a.x, a.y, a.z } end
      return nil
    end
    M.stats.dist153 = M.stats.dist153 + 1
    return VM.V(T.FLOAT, M.distance(vec(argV(n, 1)), vec(argV(n, 2))))
  end
  c0[147] = function(_, _, n)
    roomState(s).reach[math.floor(argN(n, 1)) % 65536] = argN(n, 2)
    M.stats.reach147 = M.stats.reach147 + 1
    return 0
  end
end

function M.install(XS)
  if XS._xdnat7 then return end
  XS._xdnat7 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oAL = XS.afterLoad
  XS.afterLoad = function(s, ...)
    local r = oAL(s, ...)
    s._trail54 = nil
    if M.ON and M.partnerIndex(s.state) then pcall(M.showPartner, s, true) end
    return r
  end
  local oU = XS.update
  XS.update = function(s, dt)
    local r = oU(s, dt)
    if M.ON and s.state and s.state.partner54 then pcall(M.follow, s) end
    return r
  end
  pcall(M.installQuotes, XS) -- item 2: the foe trainer's lines in battle
  local okB, B = pcall(require, "src.xd.Xd21Box")
  if okB and type(B) == "table" and B.pick and not B._xdnat7 then
    B._xdnat7 = true
    local oP = B.pick
    B.pick = function(p, list, ...)
      local best = oP(p, list, ...)
      if best or not M.ON then return best end
      local rs = M.cur
      if not (rs and rs.s and rs.rec == rs.s.rec and next(rs.reach)) then return best end
      local bd
      for _, b in ipairs(list or {}) do
        local a, t = b.a, rs.reach[b.id]
        if a and b.shown and t and t > B.REACH then
          local dx, dz = a.x - p.x, a.z - p.z
          local d = math.sqrt(dx * dx + dz * dz)
          local diff = ((math.deg(math.atan2(dx, dz)) - (p.facing or 0) + 180) % 360) - 180
          if d <= M.reachOf(p, a, t) and math.abs((a.y or 0) - (p.y or 0)) < 12 and math.abs(diff) <= B.ANGLE and (not bd or d < bd) then best, bd = b, d end
        end
      end
      if best then M.stats.pick147 = M.stats.pick147 + 1 end
      return best
    end
  end
end

-- ---- item 2: THE FOE TRAINER'S LINES IN BATTLE (xdnat7) -----------------------------------------------
-- FROM CODE: the trainer row's four text ids (DTNR +0x14..+0x1A = XdBattleImport texts[1..4] = slots 0..3) are the
-- trainer's lines; a script's 42.26 (slot, text) before the battle replaces a slot (0x801FFCE0 -> 0x8028BE68). The
-- battle reads them through 0x801FFD30 (slot): the INTRO (0x8020AE2C / 0x8020A478) slot 0, shown for len x 5 + 10
-- frames over the foe's intro event; the END (0x80209138 .. 0x8020923C) slot 1 and slot 2 (slot 3 instead, falling
-- back to 2, when 0x801FE220 holds - not read). The texts are fight_common lines: slot 0 = the challenge ("This time,
-- I'm not going to forgive you!"), slot 1 = the foe WON ("My dancing was perfection today"), slot 2 = the foe LOST
-- ("I'll never get my promotion like this!"). PORT: slot 0 before the battle's first message, slot 2 after "<player>
-- defeated <foe>!", slot 1 before "out of usable POKeMON" - RECONSTRUCTED order (the end's box order not traced).
-- XDQUOTE7=0 = before. Not in wild (POKe SPOT) battles.
M.QUOTES = os.getenv("XDQUOTE7") ~= "0"
M.stats.q0, M.stats.q1, M.stats.q2 = 0, 0, 0
function M.quoteTexts(row, over)
  local t = {}
  local base = row and row.texts or {}
  for k = 0, 3 do
    local v = math.floor(num(base[k + 1]))
    local o = over and over[k] and math.floor(num(over[k])) or 0
    if o > 0 then v = o end
    t[k] = v
  end
  return t
end
function M.endSlot(result) return result == "won" and 2 or 1 end

function M.installQuotes(XS)
  local okB, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not (okB and type(BA) == "table" and BA.next) or BA._xdquote7 then return end
  BA._xdquote7 = true
  local oNext = BA.next
  BA.next = function(self, ...)
    local qt = M.ON and M.QUOTES and self._q7texts
    if qt and not self._q7intro then
      local e = self.queue[1]
      if e and e.t == "msg" then
        self._q7intro = true
        if (qt[0] or 0) > 0 then table.insert(self.queue, 1, { t = "msg", id = qt[0], vars = { [0x25] = self.foeName, [0x59] = self.foeName }, q7 = 0 }); M.stats.q0 = M.stats.q0 + 1 end
      end
    end
    local r = oNext(self, ...)
    local e = self.cur
    if qt and e and e.t == "end" and not self._q7end then
      self._q7end = true
      local k = M.endSlot(e.result)
      local id = qt[k] or 0
      if id > 0 then
        local ev = { t = "msg", id = id, vars = { [0x25] = self.foeName, [0x59] = self.foeName }, q7 = k } -- RECONSTRUCTED: code 0x59 ("\1Y: ...") = the speaker's name
        if k == 2 then
          local at = #self.queue + 1 -- right after "<player> defeated <foe>!" (before the prize line)
          for i, q in ipairs(self.queue) do if q.t == "finish" then at = i break end end
          if self.queue[1] and self.queue[1].t == "msg" then at = math.min(at, 2) end
          table.insert(self.queue, at, ev); M.stats.q2 = M.stats.q2 + 1
        else table.insert(self.queue, 1, ev); M.stats.q1 = M.stats.q1 + 1 end
      end
    end
    return r
  end
  local oB = XS.battle
  if type(oB) == "function" then
    XS.battle = function(s, th, id, fallback)
      local pend = s.battleText42
      if pend and not pend.used then s._q7pend = pend end -- a record already handed to a battle is not handed again
      local r = oB(s, th, id, fallback)
      local b = s.f and s.f.battle
      if M.ON and M.QUOTES and b and b.xdFoe and not b.xdWild and b._q7texts == nil then
        b._q7texts = M.quoteTexts(b.xdFoe.row, s._q7pend) -- (a transition may make the battle a few frames later)
        s._q7pend = nil
      end
      return r
    end
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdnat7: quotes " .. t.q0 .. "/" .. t.q1 .. "/" .. t.q2 .. " | 43.54 %d follow %d place %d catch " .. t.catch .. " | 40.60 %d | 40.61 %d 40.62 %d | 35.106 %d | 0.153 %d | 0.147 %d pick %d"):format(
    t.p54, t.follow, t.place, t.map60, t.open61, t.close62, t.set106, t.dist153, t.reach147, t.pick147)
end

return M
