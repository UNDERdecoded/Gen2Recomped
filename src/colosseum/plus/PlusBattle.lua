-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ BATTLES (foundation round 2): + trainers and wild encounters as
-- REAL battles through the port's battle code (battle/BattleApp and every
-- round's wrappers: HUD, EXP, AI, Shadow rules, camera, intro, prize ...).
--
-- The port's battle starts from a disc battle id: BattleApp.new reads the
-- battle's row (stage, style) from colosseum_battle18.lua and its opponents
-- from colosseum_tables.lua (battles -> trainers -> trainer POKeMON rows),
-- and later rounds read the same tables (Shadow ids, IVs, the trainer's
-- pre-battle line ...). A + battle therefore puts SYNTHETIC rows into those
-- in-memory tables for the length of one battle, under ids no disc row uses
-- (M.SYN): a battle row, a trainer row and its POKeMON rows, built from the +
-- data. Every reader sees one consistent battle; nothing is written to the
-- cache or the save, and the rows go away when the battle ends.
--   * the party, levels, moves (default: the species' level-up moves from the
--     disc's learnsets), natures, genders: + data;
--   * the stage ("M1_out_bf"), the trainer's battle model ("pkx_rider_m_a1")
--     and an AI profile (a disc trainer row whose profile is borrowed): disc
--     assets BY REFERENCE (names / row numbers), resolved from the cache;
--   * no Shadow ids, no disc IVs, no disc lines: a synthetic trainer row has
--     none, so the later rounds' lookups find nothing for it;
--   * the trainer's name: an original + text line (a string key in the battle's
--     name table for this battle only);
--   * wild battles: no trainer model, an original "appeared" line instead of
--     the trainer's lines, and RUN on B at the first command (original line).
-- Results: "won" (the + flag "<ns>.beat_<id>" for a trainer, the + prize),
-- "lost" (lose = "continue": healed, the script goes on; else the whiteout:
-- money halved, healed, back to the restart place, the script ends) or "fled".
-- Disc flags and the story point are never written.

local M = {}

M.SYN = { battle = 60000, trainer = 60000, mon = 600000 } -- above every disc row (battles ~400, trainers ~820, mons ~5000)
M.MON_STRIDE = 8
M.STEP = 8          -- room units Wes walks per encounter roll
M.RATE = 0.08       -- default chance per roll
M.WILD_COOLDOWN = 3 -- seconds after a wild battle with no new roll
M.stats = { started = 0, won = 0, lost = 0, fled = 0, failed = 0, whiteouts = 0, rolls = 0, wild = 0, trainers = 0 }
M.serial = 0

-- ---- pure helpers (tests) -----------------------------------------------------------------
-- a weighted pick from an encounter table; rand() in [0,1)
function M.pick(tbl, rand)
  local total = 0
  for _, m in ipairs(tbl.mons or {}) do total = total + (m.weight or 1) end
  if total <= 0 then return nil end
  local r = rand() * total
  for _, m in ipairs(tbl.mons) do
    r = r - (m.weight or 1)
    if r < 0 then
      local lv = m.min + math.floor(rand() * (m.max - m.min + 1))
      return { species = m.species, level = math.min(m.max, lv), moves = m.moves, nature = m.nature }
    end
  end
  local m = tbl.mons[#tbl.mons]
  return { species = m.species, level = m.max, moves = m.moves }
end

-- the encounter roll for `dist` units walked inside a zone; returns true when a battle starts
function M.roll(state, dist, rate, rand)
  state.walked = (state.walked or 0) + dist
  local hit = false
  while state.walked >= M.STEP do
    state.walked = state.walked - M.STEP
    M.stats.rolls = M.stats.rolls + 1
    if rand() < (rate or M.RATE) then hit = true end
  end
  return hit
end

-- a battle spec from a + trainer row (content.trainers["ns.id"])
function M.trainerSpec(ref, t, nameText)
  local ns, id = tostring(ref):match("^([^%.]+)%.(.+)$")
  local mons = {}
  for _, m in ipairs(t.mons or {}) do mons[#mons + 1] = { species = m.species, level = m.level, moves = m.moves, nature = m.nature, gender = m.gender, item = m.item, shadow = m.shadow } end -- r11: + Shadow (PlusShadow)
  for i, m in ipairs(t.mons or {}) do if m.reissued and mons[i] then mons[i].reissued = m.reissued end end -- kyogre3: a row's own re-issue (VASK's knocked-out MILOTIC: PlusShadow keeps it, then marks it spent)
  local prize = t.prize
  if (prize or 0) == 0 and ns ~= "light" and #mons > 0 then -- prizeline1: every trainer pays (the night guards of the start, the rig guards ... paid nothing); the LIGHT ritual is no trainer
    local top = 0
    for _, m in ipairs(mons) do top = math.max(top, tonumber(m.level) or 0) end
    prize = math.floor(top * require("src.colosseum.plus.StoryPrize1").rate(top) / 10 + 0.5) * 10
  end
  return { kind = "trainer", ref = ref, ns = ns, id = id, name = nameText or id, mons = mons, model = t.model, ai = t.ai,
    stage = t.stage, double = t.double, prize = prize, lose = t.lose, music = t.music, transition = t.transition, -- r15: own song / transition row
    reissue = t.reissue } -- legends r7: a 3.7 re-issue holder (PlusShadow.reissueExpand)
end

-- legends29: the day's slot for a rematch's `days` teams (1 = MON / THU, 2 = TUE / FRI, 3 = WED / SAT / SUN); wd = os.date("%w")
function M.daySlot(wd)
  wd = tonumber(wd) or tonumber(os.date("%w")) or 0
  if wd == 1 or wd == 4 then return 1 elseif wd == 2 or wd == 5 then return 2 end
  return 3
end

-- round 3: a rematch's spec: the rematch's own party, else the first party + `levels`
-- per rematch already fought (at most 100); its prize / lines
function M.rematchSpec(spec, t, done)
  local r = t.rematch
  if type(r) ~= "table" then return spec end
  local out = {}
  for k, v in pairs(spec) do out[k] = v end
  local add = (r.levels or 0) * ((done or 0) + 1)
  local mons = {}
  local own = (type(r.days) == "table" and r.days[M.daySlot()]) or r.mons -- legends29: a gym leader's team of the day (r.days, by the day of the week)
  for _, m in ipairs(own or t.mons or {}) do
    mons[#mons + 1] = { species = m.species, level = math.min(100, (m.level or 5) + (own and 0 or add)), moves = m.moves, nature = m.nature, gender = m.gender, item = m.item, shadow = m.shadow }
  end
  out.mons, out.rematch = mons, (done or 0) + 1
  out.prize = r.prize or spec.prize
  return out
end

-- round 3: the variables a trainer's lines may use
function M.lineVars(t, name, wins, rematches)
  local lv = 0
  for _, m in ipairs(t.mons or {}) do lv = math.max(lv, m.level or 0) end
  return { trainer = name or t.id, wins = wins or 0, rematches = rematches or 0, prize = t.prize or 0, level = lv }
end

function M.wildSpec(ref, tbl, mon, speciesName)
  local ns, id = tostring(ref):match("^([^%.]+)%.(.+)$")
  -- round 3: an encounter entry's own `catch` (used only when the cache has no species rates)
  local catch = {}
  for _, m in ipairs(tbl.mons or {}) do if type(m.catch) == "number" then catch[m.species] = m.catch end end
  return { kind = "wild", ref = ref, ns = ns, id = id, name = speciesName or ("#" .. tostring(mon.species)), mons = { mon },
    stage = tbl.stage, double = tbl.double == true, lose = tbl.lose, flee = tbl.flee ~= false, catch = catch,
    catchable = tbl.catchable ~= false, music = tbl.music, transition = tbl.transition } -- r15: own song / transition row
end

-- the index of a stage archive in battle18's field table / of a trainer model in its model table
function M.fieldIndex(b18, name)
  if not (b18 and b18.fields and name) then return nil end
  for i, fr in pairs(b18.fields) do if fr.archive == name then return i end end
  return nil
end
function M.modelIndex(b18, name)
  if not (b18 and b18.models and name) then return nil end
  for i, m in pairs(b18.models) do if m.archive == name then return i end end
  return nil
end

-- the room's own battle stage ("<room>_bf") when the + data names none
function M.defaultStage(b18, roomArchive)
  local ix = roomArchive and M.fieldIndex(b18, roomArchive .. "_bf")
  if ix then return ix end
  for i, fr in pairs(b18 and b18.fields or {}) do if fr.archive and fr.archive:find("_bf$") then return i end end
  return 0
end

-- ---- the synthetic rows ----------------------------------------------------------------------
-- put a spec's rows into the battle data d (BattleApp.data(f)); returns the battle id + an undo
function M.inject(d, spec, opts)
  opts = opts or {}
  M.serial = M.serial + 1
  local n = M.serial
  local pid, tid, base = M.SYN.battle + n, M.SYN.trainer + n, M.SYN.mon + n * M.MON_STRIDE
  local T = d.tables
  local nameKey = "plus:" .. tostring(spec.ref) .. "#" .. n
  local undo = {}
  local function put(t, k, v) undo[#undo + 1] = { t, k, t[k] }; t[k] = v end
  T.battles = T.battles or {}
  T.trainers = T.trainers or {}
  T.mons = T.mons or {}
  d.common = d.common or {}
  local field = M.fieldIndex(d.b18, spec.stage) or M.defaultStage(d.b18, opts.room)
  local plusStage; do local okS, PS = pcall(require, "src.colosseum.plus.stage.PlusStage"); if okS then local ps, fi = PS.take(d.b18, spec, M.fieldIndex); if fi then field, plusStage = fi, ps end end end -- snow1: the road's own battle stage (plus/stage/PlusStage: the ice road's snowfield, R1's Sable Flats; a disc base field stays on the row)
  local double = spec.double
  if double == nil then double = spec.kind ~= "wild" end
  -- r15: the battle row's song (+0x0C; Colo48 / Round49Import.songFor read it first) - 0 left a + battle silent
  local song = opts.song
  if song == nil then local okS, sg = pcall(require("src.colosseum.plus.PlusBattleFx15").songFor, spec, opts.content); song = okS and sg or 0 end
  put(d.b18.battles, pid, { field = field, style = double and 1 or 0, kind = 2, sides = { 1, tid, 0, 0 }, ctl = { 1, 0, 0, 0 }, raw0c = song or 0, plus = spec.ref })
  if plusStage then d.b18.battles[pid].plusStage = plusStage end -- snow1: BattleApp draws the + stage (PlusStage.attach)
  put(T.battles, pid, { sides = { 1, tid, 0, 0 }, plus = spec.ref })
  put(T.trainers, tid, { n = nameKey, first = base, t = {}, plus = spec.ref })
  put(d.common, nameKey, spec.name)
  for j, m in ipairs(spec.mons) do
    local moves = m.moves
    if (not moves or #moves == 0) and opts.movesAt then moves = opts.movesAt(m.species, m.level) end
    put(T.mons, base + j - 1, { sp = m.species, lv = m.level, moves = moves or {}, nature = m.nature or 0, gender = m.gender, plus = true })
  end
  if opts.d19 then pcall(function() require("src.colosseum.plus.ShadowKeep").install() end) end -- smallbugs: a + Shadow never takes itself out
  if opts.d19 then pcall(require("src.colosseum.plus.PlusShadow").injectRows, opts.d19, base, spec, put, opts.store) end -- r11: + Shadow POKeMON
  local mi = spec.kind == "trainer" and M.modelIndex(d.b18, spec.model or "pkx_traner_m_a1")
  if mi then d.b18.trainers = d.b18.trainers or {}; put(d.b18.trainers, tid, { model = mi, plus = spec.ref }) end
  local function restore()
    for i = #undo, 1, -1 do local u = undo[i]; u[1][u[2]] = u[3] end
    undo = {}
  end
  return pid, tid, restore, nameKey
end

-- ---- in the app ---------------------------------------------------------------------------
local function text(c, key, ns)
  local Content = require("src.colosseum.plus.PlusContent")
  local s = Content.text(c, ns or "plus", key, "en")
  if type(s) == "table" then s = table.concat(s, " ") end
  return s
end

-- round 10 (user): THE WILD INTRO as in the GBA games - the wild POKeMON is already standing on the
-- field when the battle opens (no ball, no trainer), its cry with "A wild X appeared!", then only the
-- player's side throws ("Go! X!"). The disc queue { wants, appear 1, go, appear 2, sent, command }
-- (Intro38 order) becomes { plus_wild, appear 1, go, command }: the foe's "appear" (the event every
-- send-out hook - SnagFx1 ball sequences, Cam36/37 send-out shots, KoOrder1's roster - keys on) is
-- dropped and its actors are shown from the first frame (fade nil: the appear fade loop leaves them alone).
M.wildStats = { intros = 0, cries = 0 }
function M.wildIntro(b)
  local BA = require("src.colosseum.battle.BattleApp")
  local out = {}
  for _, e in ipairs(b.queue) do
    if e.t == "msg" and e.id == BA.TEXT.WANTS then
      -- r15: first the wild POKeMON alone in the shot (its cry, ~1 s while the transition's reveal ends), then the line
      local m1 = b.b and b.b.sides[2] and b.b.sides[2].active[1]
      if m1 and not M.WILD_NO_PRE then out[#out + 1] = { t = "motion", mon = m1, motion = "idle", plusWildPre = true } end
      out[#out + 1] = { t = "msg", id = "plus_wild", plusWild = true }
    elseif e.t == "msg" and (e.id == BA.TEXT.SENT1 or e.id == BA.TEXT.SENT2) then -- (a trainer's "sent out": none)
    elseif e.t == "appear" and e.side == 2 then -- (the foe is already out)
    else out[#out + 1] = e end
  end
  b.queue = out
  local foe = b.b and b.b.sides[2] and b.b.sides[2].active or {}
  for _, m in ipairs(foe) do
    local a = b.actors and b.actors[m]
    if a then a.hidden = false; a.fade = nil; a.fading = nil end
  end
  b.plusWildIntro = true
  M.wildStats.intros = M.wildStats.intros + 1
  -- the cry when "appeared!" opens (field/Evo31.cry: the species row's cry id, the game's sound call)
  local oNext = b.next
  b.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if e and (e.plusWildPre or e.plusWild) and not self.plusCried then
      self.plusCried = true
      -- the camera on the wild POKeMON (round 10: the send-out's OUT shot without the ball - r15: that shot is
      -- placed for the ball's landing spot and looked at the floor beside the POKeMON; now the game's battler shot,
      -- PlusBattleFx15.wildCam), started after this update has put the actors on their places (b.update below)
      if not M.WILD_NO_CAM then self.plusWildCam = foe[1] and self.actors[foe[1]] or nil end
      for _, m in ipairs(foe) do
        local ok, n = pcall(function() return require("src.colosseum.field.Evo31").cry(self.f, m.species) end)
        if ok and (n or 0) > 0 then M.wildStats.cries = M.wildStats.cries + 1 end
      end
    end
    return r
  end
  local oUpd = b.update
  b.update = function(self, ...)
    local r = oUpd(self, ...)
    local a = self.plusWildCam
    if a then
      self.plusWildCam = nil
      local ok, took = pcall(require("src.colosseum.plus.PlusBattleFx15").wildCam, self, a)
      if ok and took then M.wildStats.cams = (M.wildStats.cams or 0) + 1 end
    end
    return r
  end
  return out
end

-- the original lines of a wild battle / RUN, and B = RUN at the first command
function M.dressWild(b, spec, c)
  local BA = require("src.colosseum.battle.BattleApp")
  local foe = b.b.sides[2].active
  local names = {}
  for _, m in ipairs(foe) do names[#names + 1] = m.name end
  local appear = (text(c, "wild_appeared") or "A wild {mon} appeared!"):gsub("{mon}", table.concat(names, " and "))
  local fled = text(c, "fled") or "Got away safely!"
  local fight = b.ctx.fight
  rawset(fight, "plus_wild", appear)
  rawset(fight, "plus_fled", fled)
  rawset(fight, "plus_norun", text(c, "no_run") or "Can't escape!") -- round 3: a failed RUN (PlusCatch odds)
  -- round 3: balls catch non-Shadow + wild POKeMON (PlusCatch)
  if spec.catchable ~= false then pcall(function() require("src.colosseum.plus.PlusCatch").install() end) end
  M.wildIntro(b)
  b.plusHint = text(c, "run_hint") or "B  RUN"
  if spec.flee == false then return end
  local oKey = b.keypressed
  b.keypressed = function(self, key)
    local cm = self.cmd
    if self.phase == "command" and cm and cm.stage == "cmd" and (cm.k or 1) == 1 and (key == "escape" or key == "backspace" or key == "x") then
      -- round 3: the run odds (PlusCatch.run: Gen 3 rule); escaped -> "fled", else the turn is spent
      local okR, taken = pcall(require("src.colosseum.plus.PlusCatch").run, self)
      if okR and taken then
        if self.result == "fled" then M.stats.fled = M.stats.fled + 1 end
        return true
      end
      self.cmd, self.msg, self.phase = nil, nil, "play"
      self.result = "fled"
      self.queue = { { t = "msg", id = "plus_fled" }, { t = "finish" } }
      self.cur = nil
      M.stats.fled = M.stats.fled + 1
      return true
    end
    return oKey(self, key)
  end
  -- round 3: RUN on the pad's own buttons: B (the battle maps it to Esc) and BACK / SELECT
  local oPad = b.gamepadpressed
  b.gamepadpressed = function(self, btn, ...)
    if btn == "back" then return self:keypressed("escape") end
    return oPad(self, btn, ...)
  end
  local oDraw = b.draw
  b.draw = function(self, L)
    oDraw(self, L)
    if self.phase == "command" and self.cmd and self.cmd.stage == "cmd" and (self.cmd.k or 1) == 1 and L then
      local g = love.graphics
      local fnt = self.f.font and self.f:font(14 * (L.u or 1)) or g.getFont()
      g.setFont(fnt)
      local hint = self.plusHint
      local w = fnt:getWidth(hint) + 20
      local x, y = L.view.x + L.view.w - w - 16, L.view.y + L.view.h - fnt:getHeight() - 28 -- (bottom right, clear of the HUD boxes and the command window)
      g.setColor(0, 0, 0, 0.6); g.rectangle("fill", x, y, w, fnt:getHeight() + 8, 6, 6)
      g.setColor(1, 0.86, 0.35, 1); g.print(hint, x + 10, y + 4)
      g.setColor(1, 1, 1, 1)
    end
  end
end

-- start a + battle over field f; done(result) with "won" | "lost" | "fled" | "whiteout"
-- deps (tests / the host): { content, store, toast, movesAt }
function M.start(f, spec, done, deps)
  deps = deps or {}
  local BA = require("src.colosseum.battle.BattleApp")
  if f.battle then return false, "a battle is already running" end -- r15: never a second battle over a running one
  pcall(function() require("src.colosseum.plus.fixplus.BattleKit1").ensure(f) end) -- fix-plus 1: the presentation pieces even before any disc room (the prologue)
  local d = BA.data(f)
  if not d then return false, "battle data missing (re-import the disc)" end
  local shop = f.scripts and f.scripts.shop
  local party = shop and shop.st and shop.st.party
  if not party or #party == 0 then return false, "no party" end
  local alive = false
  for _, m in ipairs(party) do if (m.hp or 0) > 0 and not m.egg then alive = true end end -- eg1: (an EGG can't fight)
  if not alive then return false, "no POKeMON can fight" end
  local movesAt = deps.movesAt or function(sp, lv)
    local ok2, mv = pcall(function()
      local d19 = require("src.colosseum.battle.Battle19").data(f)
      return d19 and require("src.colosseum.field.Gift26").defaultMoves(d19, sp, lv) -- the last four learnt up to lv
    end)
    return ok2 and mv or {}
  end
  -- round 11: + Shadow POKeMON (PlusShadow): the + rows in the battle tables, the trainer's Shadow ids
  local d19
  do local PS = require("src.colosseum.plus.PlusShadow"); if PS.install(f) then d19 = require("src.colosseum.battle.Battle19").data(f) end end
  pcall(require("src.colosseum.plus.PlusShadow").reissueExpand, spec, deps.store) -- legends r7: 3.7 knocked-out + Shadows return once
  pcall(function() require("src.colosseum.plus.stage.PlusStage").begin(f, spec, deps.content) end) -- snow1: the road's + battle stage by where Wes stands (inject takes it)
  local pid, _, restore = M.inject(d, spec, { room = f.rec and (f.rec.plusBase or f.rec.archive), movesAt = movesAt, d19 = d19, store = deps.store, content = deps.content })
  local B18 = require("src.colosseum.field.FieldBattle18")
  local ok, b, err = pcall(BA.new, f, pid, { party = party, onDone = function(result, battle)
    f.battle = nil
    pcall(battle.release, battle)
    restore()
    M.finish(f, spec, result, battle, done, deps)
  end })
  if not ok or not b then
    restore()
    M.stats.failed = M.stats.failed + 1
    M.lastError = tostring(ok and err or b)
    return false, M.lastError
  end
  b.plusSpec = spec
  -- round 9 (user: gym leaders DIFFICULT): a + trainer POKeMON's held item (`item` = a disc item id) on the foe's party
  -- (Battle20 sets `item` only from the disc's own trainer rows); as far as the native battle reads held items
  if spec.kind ~= "wild" and b.b and b.b.sides[2] then
    for i, m in ipairs(b.b.sides[2].party or {}) do local sm = spec.mons[i]; if sm and sm.item and (m.item or 0) == 0 then m.item = sm.item end end
  end
  if spec.ai and b.b and b.b.sides[2] then b.b.sides[2].trainer = spec.ai end -- a disc AI profile by reference
  if spec.kind == "wild" then pcall(M.dressWild, b, spec, deps.content or {}); M.stats.wild = M.stats.wild + 1
    pcall(function() require("src.colosseum.runmodes.Shiny1").wild(b) end) -- shiny: SHINY ODDS roll for the wild POKeMON
  else M.stats.trainers = M.stats.trainers + 1 end
  pcall(function() require("src.colosseum.plus.legends.LegendPhase").attach(b, spec, deps.content) end) -- legends: boss phase rules (hail / rain / sun)
  pcall(function() require("src.colosseum.plus.umbral.UmbralPhase").attach(b, spec, deps.content) end) -- umbral3: E17's director - vents / boosts / phase lines (plus/umbral)
  pcall(function() require("src.colosseum.plus.space.DeoxysPhase").attach(b, spec, deps.content) end) -- deoxys2: SHADOW DEOXYS's form phases (plus/space)
  if spec.summon then pcall(function() require("src.colosseum.plus.summon.SummonBattle").attach(b, spec, deps) end) end -- summon1: a summoned boss - HP bulk, phase rules, balls / snag knocked away (plus/summon)
  B18.hookField(f)
  pcall(function() local X = require("src.colosseum.plus.PlusBattleFx15"); if X.transition(f, b, pid, X.transFor(spec, deps.content)) then X.outFade(b) end end) -- r15: the field -> battle transition (fx/Trans7) and the end's fade to black
  f.battle = b
  M.stats.started = M.stats.started + 1
  M.last = { ref = spec.ref, kind = spec.kind, battle = pid }
  return true
end

-- after the battle: + flags, prize, whiteout
function M.finish(f, spec, result, battle, done, deps)
  local shop = f.scripts and f.scripts.shop
  local store = deps.store
  if result == "won" then
    M.stats.won = M.stats.won + 1
    if spec.kind == "trainer" and store and spec.ns and spec.id then
      store:setFlag(spec.ns .. ".beat_" .. spec.id, true)
      -- round 3: wins / rematches counted (line variables, rematch levels)
      local wk = spec.ns .. ".wins_" .. spec.id
      store:setVar(wk, (store:var(wk) or 0) + 1)
      if spec.rematch then store:setVar(spec.ns .. ".rematches_" .. spec.id, spec.rematch) end
    end
    if spec.prize and spec.prize > 0 and shop and shop.st then shop.st.money = (shop.st.money or 0) + spec.prize end
  elseif result == "fled" then
    -- (counted by the RUN key)
  else
    M.stats.lost = M.stats.lost + 1
    result = "lost"
    if spec.lose == "continue" then
      for _, m in ipairs(shop and shop.st and shop.st.party or {}) do if m.max then m.hp = m.max; m.status = nil end end
    elseif M.whiteout(f) then
      result = "whiteout"
    end
  end
  if battle and store then pcall(require("src.colosseum.plus.PlusShadow").afterBattle, battle, store, spec, result) end -- r11: + Shadows snagged -- legends r7: + spec / result (3.7 re-issue)
  -- round 3: a + wild POKeMON caught (PlusCatch): the + record
  if spec.kind == "wild" and battle and battle.plusCaught and store then
    local m = battle.plusCaught
    store.doc.caught = store.doc.caught or {}
    local c = store.doc.caught
    c[#c + 1] = { species = m.species, level = m.level, room = f.rec and f.rec.name, table = spec.ref }
    store:setVar("plus.caughtCount", (store:var("plus.caughtCount") or 0) + 1)
    store.dirty = true
    result = "caught"
  end
  M.last = { ref = spec.ref, kind = spec.kind, result = result, turns = battle and battle.stats and battle.stats.turns, rematch = spec.rematch }
  pcall(function() require("src.colosseum.plus.outpost.OutpostProgress").onBattle(store, spec, result, battle, f) end) -- build2: builder XP for wild wins / catches (repeats more) / snags, missions (plus/outpost)
  pcall(function() require("src.colosseum.plus.research.Research").onBattle(store, spec, result, battle, f) end) -- legends30: FIELD RESEARCH events (catches / night / Hall / Elite / rematches)
  pcall(require("src.colosseum.plus.PlusBattleFx15").fadeBack, f, result) -- r15: the field back from black after fled / caught too
  if done then done(result) end
end

-- the whiteout (as field/Field22 does for a lost disc battle, without its disc flag):
-- money halved, party healed, the warp to the restart place
function M.whiteout(f)
  local sc = f.scripts
  local okF, F22 = pcall(require, "src.colosseum.field.Field22")
  local target = okF and sc and F22.restart(sc)
  local rec
  for _, r in ipairs(f.rooms or {}) do
    if target and r.field and r.field.rid == target.floor and r.name == r.archive then rec = r; break end
  end
  local shop = sc and sc.shop
  if shop and shop.st then shop.st.money = math.floor((shop.st.money or 0) / 2) end
  pcall(function() require("src.colosseum.field.Field21").heal(sc) end)
  if not (rec and f.events) then return false end
  f.events:startWarp({ k = "warp", to = rec.archive, e = (target.entry or 0) + 1, t = -1 })
  M.stats.whiteouts = M.stats.whiteouts + 1
  return true
end

-- ---- the generic trainer flow (an NPC entity with trainer = "ns.id") --------------------------
-- a script function (PlusScript api) for a + trainer: intro, battle, after
-- round 3: rematches - once beaten, a trainer with `rematch` fights again when its
-- `when` holds (flag / story) and, with `daily`, once a day (+ var rematch_day_<id>),
-- up to `max` times; otherwise the beaten line. Lines get p.trainerVars.
function M.rematchReady(p, t)
  local r = t.rematch
  if type(r) ~= "table" then return false end
  if r.when then
    if r.when.flag and (p.flag(r.when.flag) ~= (r.when.is ~= false)) then return false end
    if r.when.story and not p.story(r.when.story) then return false end
  end
  local n = p.var("rematches_" .. t.id) or 0
  if r.max and n >= r.max then return false end
  if r.daily and p.var("rematch_day_" .. t.id) == p.today() then return false end
  return true
end

function M.trainerScript(ref, t)
  return function(p)
    local v = p.trainerVars(ref)
    if p.flag("beat_" .. t.id) then
      local r = t.rematch
      if M.rematchReady(p, t) then
        local intro = r.intro or t.intro
        if intro then p.say(intro, p.trainerVars(ref, { rematch = true })) end
        local res = p.trainer(ref, { rematch = true })
        if res == "won" then
          if r.daily then p.setVar("rematch_day_" .. t.id, p.today()) end
          v = p.trainerVars(ref)
          local after = r.after or t.after
          if after then p.say(after, v) end
        end
        return
      end
      if t.beaten then p.say(t.beaten, v) end
      return
    end
    if t.intro then p.say(t.intro, v) end
    local r = p.trainer(ref)
    if r == "won" and t.after then p.say(t.after, p.trainerVars(ref)) end
  end
end

return M
