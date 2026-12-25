-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 18: THE BATTLE PRESENTATION, PART 2 (run time; Xd17Battle installs, this adds).
--   * PARTICLES: a wzx bank record runs the game's own particles - GSparticle 3.2 banks on src/xd/Xd18Ptcl, and
--     the 'GPT1' banks (half of XD's wzx bank records: XD's loader 0x8012D5B4 takes both) on Colosseum's Ps35 with
--     their texture groups read from the bank at run time (round 17 sent both to the stand-in, which drew nothing
--     for a GPT1 bank: its texture table was never read).
--   * THE CATCH AND THE SNAG (FROM CODE: 0x80206014 loads five battle events from the BALL row, 0x8015E808 ->
--     0x80404F38 by the ball's item number; Xd18Cmd.balls): a trainer battle's Snag = ATTACK (+0x18, on the
--     player's trainer), SNATCHED (+0x2C), LAND (+0x1C), SHAKE (+0x28) x max(1, min(3, n)), then MISS (+0x20) +
--     POKE OUT (+0x24) or the caught event 0x57; a WILD battle's catch (its 0x801F7810 = 0 branch) = the THROW
--     (+0x14), LAND (+0x30), SHAKE (+0x34), then GET (+0x38) or POKE OUT (+0x3C). The steps' order and waits are
--     Colosseum's (front/Snag1, read there from 0x801FBAD4 / 0x802087C0; RECONSTRUCTED for XD); they play as
--     "snagseq" events through battle/fx/SnagFx1.
--   * THE INTRO (0x8020AD90): the foe trainer's intro event = its DTNR +0x12 (0x801FFDE0 -> 0x8028BED0; 0 = event
--     0x5F wzx_intro_zako) and, when 0x801F6F3C holds, one of the five TRAINER ENTER events picked at random from
--     the u16 list at 0x80413750 (144..148, the count at r13 - 0x78C0). RECONSTRUCTED: both on the foe trainer, the
--     entry first, then the intro (0x8020AD90 only loads them; the play order is not traced).
--   * THE SHADOW SEND-OUT (0x80205C9C): event 0xD9 (wzx_dark_pokemon_battle02), or 0x88 (wzx_hyper_pokemon_battle)
--     while the POKeMON is in REVERSE MODE. The battle script's aura command (0x8021D11C) starts event 0x25 and
--     waits on it (0x8020254C state 2 -> 0x802024A4); event 0x3A (wzx_dark_pokemon_battle) is started by the move
--     paths 0x80229578 / 0x80229FE4 and 0x80225598 - RECONSTRUCTED here: 0x3A when a Shadow POKeMON uses a move.
--   * WIN / LOSE: events 89 / 90 (0x80209138 starts 0x59) on the player's trainer at the battle's end
--     (RECONSTRUCTED placement).

local M = {}
M.OFF = false
M.stats = { ps32 = 0, gpt1 = 0, fallback = 0 }

local function SP() return require("src.colosseum.battle.fx.SeqPlayer1") end

local function bytesOf(f, file)
  f._xd18bytes = f._xd18bytes or {}
  local b = f._xd18bytes[file]
  if b == nil then
    local ok, s = pcall(f.cache.read, f.cache, file)
    b = ok and type(s) == "string" and s or false
    f._xd18bytes[file] = b
  end
  return b or nil
end

-- the bank record's system; returns true when started, false when the bank has nothing to run, nil = not handled
function M.bank(app, s, i, r, src, groups)
  local f = app.f
  local bytes = src.bank and bytesOf(f, src.bank)
  if not bytes then return nil end
  local P = SP()
  local W = require("src.colosseum.battle.fx.WzxWalk")
  if bytes:sub(1, 4) == "GPT1" then
    -- Colosseum's format: its texture groups into the shared doc (once), then Ps35 as SeqPlayer1 runs Colosseum's
    local D = P.data(f)
    if D then
      D.groups = D.groups or {}
      local gs = D.groups[src.bank]
      if not gs or (#gs == 0 and not f["_xd18g" .. src.bank]) then
        gs = {}
        for _, g in ipairs(require("src.colosseum.Wzx33Import").textureGroups(bytes, 0) or {}) do gs[#gs + 1] = { w = g.w, h = g.h, fmt = g.fmt, images = g.images } end
        D.groups[src.bank] = gs
        f["_xd18g" .. src.bank] = true
        if f._fx1groups then f._fx1groups[src.bank] = nil end
      end
    end
    local bank = P.bankOf(f, src.bank)
    if not bank then return false end
    local sys = require("src.colosseum.Ps35").new(bank, { maxGens = require("src.colosseum.Ps35").MAX_GENERATORS_XD }) -- xd36c13: XD's GPT1 banks without the 48-generator cap (wzx_relive_main's streams)
    if sys:generator(r.gen or 0, 0, 0, 0) then
      -- groups by SeqPlayer1's own builder (frames keys file#group#image), now that the doc holds them
      local out = {}
      for gi, g in ipairs(D and D.groups[src.bank] or {}) do
        local fr = {}
        for ii = 1, #(g.images or {}) do fr[ii] = src.bank .. "#" .. gi .. "#" .. ii end
        out[gi] = { frames = fr, w = g.w, h = g.h }
      end
      s.systems[#s.systems + 1] = { sys = sys, groups = out, r = r, done = 0, t0 = s.starts[i] }
      M.stats.gpt1 = M.stats.gpt1 + 1
      P.stats.gens = (P.stats.gens or 0) + 1
      return true
    end
    return false
  end
  local X = require("src.xd.Xd18Ptcl")
  f._xd18banks = f._xd18banks or {}
  local b = f._xd18banks[src.bank]
  if b == nil then b = X.parse(bytes) or false; f._xd18banks[src.bank] = b end
  if not b then return nil end
  do local okT, g37 = pcall(require("src.xd.Xd37Tex").fix, f, P.data(f), src.bank, bytes); if okT and g37 then groups = g37 end end -- xd37b: animated / I4 textures
  local sys = X.new(b, groups, r, W.length(r))
  sys.bank40 = src.bank -- xd40b5: the bank's name (Xd18Ptcl's aura look)
  if X.FULL15 then sys.full13 = true end -- xd40b15: billboards at the game's full half-extent (Xd18Ptcl.FULL15; FROM CODE 0x8012EE9C)
  if X.FULL15 and X.FLAT16 and app.xd17 and app.b then sys.flat16 = true; pcall(function() require("src.xd.Xd39Ptcl").flatHook() end) end -- xd40b16: rows without 0x200 drawn as flat quads in battle too (Xd18Ptcl.FLAT16)
  sys.mirror = {}
  for gi, g in ipairs(groups or {}) do
    local k = g.frames and g.frames[1]
    if k then pcall(P.image, f, k); if f._xd18quarter and f._xd18quarter[k] then sys.mirror[gi - 1] = 3 end end
  end
  if X.UVMIR18 and app.xd17 and app.b and not tostring(src.bank or ""):find(X.AURA40.bank, 1, true) then sys.uvMirror18 = true end -- xd40b18: each row's own texture range + wrap bits (FROM CODE, Xd18Ptcl.uvMirror18) instead of the picture guess; the Shadow aura bank x145 kept as it was
  if sys:generator(r.gen or 0) then
    s.systems[#s.systems + 1] = { sys = sys, groups = groups, r = r, done = 0, t0 = s.starts[i] }
    M.stats.ps32 = M.stats.ps32 + 1
    P.stats.gens = (P.stats.gens or 0) + 1
    return true
  end
  return false
end

-- ---- data --------------------------------------------------------------------------------------------------
function M.doc(f)
  if not f then return nil end
  if f._xd18doc == nil then
    local ok, v = pcall(require("src.xd.Xd18Cmd").load, f.cache)
    f._xd18doc = ok and v or false
  end
  return f._xd18doc or nil
end

-- a battle event's archive id (start.dol's event table, imported by Xd17Import)
function M.eventArchive(f, ev)
  if not (f and ev) then return nil end
  if f._xd17evs == nil then
    local doc = require("src.xd.Xd17Import").load(f.cache)
    f._xd17evs = doc and doc.events or false
  end
  return f._xd17evs and f._xd17evs[ev] or nil
end

function M.playEvent(self, ev, a, other)
  local id = M.eventArchive(self.f, ev)
  if not (id and a) then return nil end
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local s = SP.new(self, id, a, other)
  if s then
    self.fx1seqs = self.fx1seqs or {}
    self.fx1seqs[#self.fx1seqs + 1] = s
    M.stats.events = (M.stats.events or 0) + 1
    M.stats["ev" .. ev] = (M.stats["ev" .. ev] or 0) + 1
  end
  return s
end

-- pure: the catch / snag steps (snagseq events with the ball row's ARCHIVE ids) for n = checks passed (4 caught)
M.AFTER_CAUGHT_EVENT = 0x57
function M.steps(row, wild, caught, shakes, arch)
  local out = {}
  if not row then return out end
  local function add(field, who, extra, ev)
    local id = arch(ev or row[field])
    if id then local e = { t = "snagseq", seq = id, who = who, step = field, xd18 = true }; for k, v in pairs(extra or {}) do e[k] = v end; out[#out + 1] = e end
  end
  local n = caught and 4 or math.max(0, math.min(3, shakes or 0))
  if wild then
    add("throw", "trainer")
    add("wLand", "mon", { hideAfter = true })
    for _ = 1, math.max(1, math.min(3, n)) do add("wShake", "mon") end
    if n < 4 then add("wPokeOut", "mon", { showAt = true }) else add("wGet", "mon") end
  else
    add("attack", "trainer")
    add("snatched", "mon")
    add("land", "mon", { hideAfter = true })
    for _ = 1, math.max(1, math.min(3, n)) do add("shake", "mon") end
    if n < 4 then add("miss", "mon"); add("pokeOut", "mon", { showAt = true })
    else add("caught", "trainer", nil, M.AFTER_CAUGHT_EVENT) end
  end
  return out
end

M.WILD_RATE = 45
function M.install()
  if M._installed then return end
  M._installed = true
  local B19 = require("src.colosseum.battle.Battle19")
  local oBall = B19.doBall
  B19.doBall = function(self, ch, ev)
    if not (self.xd17 and not M.OFF) then return oBall(self, ch, ev) end
    local m = ch.target
    local wild = self.xdWild
    local fake = false
    if wild and m and not m.shadowId then
      -- a wild POKeMON: Battle19 snags Shadow POKeMON only - the catch runs through it with the species' rate
      fake = true
      m.shadowId = "xd18wild"
      local f = self.f
      if type(f._battle19) ~= "table" then f._battle19 = { shadow = {} } end
      f._battle19.shadow = f._battle19.shadow or {}
      f._battle19.shadow.xd18wild = { rate = m.catchRate or M.WILD_RATE }
      pcall(function() local d = B19.data(f); if d then d.shadow = d.shadow or {}; d.shadow.xd18wild = { rate = m.catchRate or M.WILD_RATE } end end)
    end
    local n0 = #ev
    local r = oBall(self, ch, ev)
    if fake then m.shadowId = nil end
    if fake then pcall(require("src.xd.Xd19Battle").throwLine, self, ch, ev, n0) end -- xd19: a wild catch's throw line (0x80219668: "threw the <ball>", 20476)
    local dmg, caught, shakes
    for i = n0 + 1, #ev do
      local e = ev[i]
      if e.t == "snagseq" then return r end -- another player already built the steps
      if e.t == "motion" and e.mon == m and e.motion == "damage" and not dmg then dmg = i end
      if e.t == "faint" and e.caught then caught = true end
      if e.t == "msg" then for k, id in ipairs(B19.TEXT.ALMOST or {}) do if e.id == id then shakes = k - 1 end end end
    end
    if not dmg then return r end
    local D = M.doc(self.f)
    local balls = D and D.balls
    local row = balls and (balls[tonumber(ch.item) or 4] or balls[0])
    local steps = M.steps(row, wild, caught, caught and 3 or shakes, function(x) return M.eventArchive(self.f, x) end)
    if #steps == 0 then M.stats.noSteps = (M.stats.noSteps or 0) + 1; return r end
    M.stats.throws = (M.stats.throws or 0) + 1
    table.remove(ev, dmg)
    for k, e in ipairs(steps) do e.mon = m; table.insert(ev, dmg + k - 1, e) end
    return r
  end
  -- the 3.2 banks' pictures: SeqPlayer1.image decodes through Ps35's GPT1 parse, which a 3.2 bank fails (round 17's
  -- stand-in drew nothing for that reason); the texture table (Xd17Bank.textures, in the doc's groups) is decoded here
  local SPm = SP()
  local oImage = SPm.image
  SPm.image = function(f, key)
    f._xd18img = f._xd18img or {}
    local c = f._xd18img[key]
    if c ~= nil then return c or oImage(f, key) end
    c = false
    local file, gi, ii = key:match("^(.-)#(%d+)#(%d+)$")
    local bytes = file and bytesOf(f, file)
    if bytes and require("src.xd.Xd17Bank").isBank(bytes) then
      local D = SPm.data(f)
      local g = D and D.groups and D.groups[file] and D.groups[file][tonumber(gi)]
      local off = g and g.images and g.images[tonumber(ii)]
      if off and love and love.image then
        local ok, rgba = pcall(require("src.colosseum.GxTexture").decode, bytes, off, g.w, g.h, g.fmt)
        if ok and type(rgba) == "string" and #rgba >= g.w * g.h * 4 then
          local okI, data = pcall(love.image.newImageData, g.w, g.h, "rgba8", rgba:sub(1, g.w * g.h * 4))
          if okI then
            c = love.graphics.newImage(data); c:setFilter("linear", "linear"); M.stats.images = (M.stats.images or 0) + 1
            -- a QUARTER picture (its brightest texel in a corner, the opposite corner dark: the 3.2 banks' radial
            -- gradients) is drawn mirrored on both axes (RECONSTRUCTED: the texture row's wrap bits are not read)
            local w, h = g.w, g.h
            local function at(x, y) return rgba:byte((y * w + x) * 4 + 1) or 0 end
            local cs = { at(0, 0), at(w - 1, 0), at(0, h - 1), at(w - 1, h - 1) }
            local hi, lo = math.max(cs[1], cs[2], cs[3], cs[4]), math.min(cs[1], cs[2], cs[3], cs[4])
            f._xd18quarter = f._xd18quarter or {}
            f._xd18quarter[key] = hi > 160 and lo < 24 and (cs[1] == hi and cs[4] == lo or cs[4] == hi and cs[1] == lo or cs[2] == hi and cs[3] == lo or cs[3] == hi and cs[2] == lo)
          end
        end
      end
    end
    f._xd18img[key] = c
    return c or oImage(f, key)
  end
  local BA = require("src.colosseum.battle.BattleApp")
  local oNext = BA.next
  function BA:next(...)
    local r = oNext(self, ...)
    if self.xd17 and self.cur and not M.OFF then
      local ok, err = pcall(M.onEvent, self, self.cur)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
  local oUpd = BA.update
  function BA:update(dt, ...)
    local r = oUpd(self, dt, ...)
    if self.xd18 and not M.OFF then
      local ok, err = pcall(M.update, self, dt)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
  -- the Shadow send-out by Reverse Mode (0x80205C9C)
  local X17 = require("src.xd.Xd17Battle")
  local oStart = X17.startSeq
  X17.startSeq = function(self, name, a, other)
    if name == "wzx_dark_pokemon_battle02" and a and a.mon and a.mon.reverse7 and not M.OFF then
      M.stats.reverseOuts = (M.stats.reverseOuts or 0) + 1
      return M.playEvent(self, 0x88, a, other)
    end
    return oStart(self, name, a, other)
  end
  -- a wild POKeMON is not sent out from a ball
  local oSend = X17.sendOut
  X17.sendOut = function(self, m, side)
    if self.xdWild and side == 2 and not M.OFF then
      local a = self.actors[m]
      if a then a.hidden = false; a.fade = 1 end
      M.stats.wildAppear = (M.stats.wildAppear or 0) + 1
      return
    end
    return oSend(self, m, side)
  end
end

-- the battle's start: the trainer entry + intro (0x8020AD90)
M.ENTER = { 144, 145, 146, 147, 148 }
M.INTRO_DEFAULT = 0x5F
function M.attach(self)
  M.install()
  self.xd18 = { t0 = self.t, introAt = nil }
  if self.xdWild then return self.xd18 end
  local foe = self.trainers and self.trainers[2]
  if foe then
    local pick = M.ENTER[1 + ((self.id or 0) * 7 + os.time()) % #M.ENTER]
    local s = M.playEvent(self, pick, foe)
    self.xd18.enter = s
    self.xd18.intro = (self.foeIntro and self.foeIntro > 0) and self.foeIntro or M.INTRO_DEFAULT
    self.xd18.introAt = self.t + (s and math.min(3, (s.len or 60) / 60) or 0)
  end
  return self.xd18
end

function M.onEvent(self, e)
  local X = self.xd18
  if not X then return end
  if X.introAt and self.t >= X.introAt and not X.introDone then
    X.introDone = true
    M.playEvent(self, X.intro, self.trainers and self.trainers[2])
  end
  if e.t == "motion" and (e.motion == "attack" or e.motion == "special") and e.mon and e.mon.shadowId and not e.mon.purified then
    M.playEvent(self, 0x3A, self.actors[e.mon])
  elseif e.t == "end" and not X.ended then
    X.ended = true
    M.playEvent(self, e.result == "won" and 89 or 90, self.trainers and self.trainers[1])
  end
end

function M.update(self, dt)
  local X = self.xd18
  if X and X.introAt and self.t >= X.introAt and not X.introDone then
    X.introDone = true
    M.playEvent(self, X.intro, self.trainers and self.trainers[2])
  end
end

return M
