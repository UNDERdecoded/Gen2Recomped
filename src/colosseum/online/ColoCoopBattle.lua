-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CO-OP STORY BATTLES (online round 11): two players of one co-op team fight a
-- story / trainer battle side by side, each with their own POKeMON.
--
-- Colosseum's story battles are doubles: the player's side has two POKeMON
-- out. In a co-op battle the left one is the BATTLE HOST's (the player whose
-- game started the battle: its script, its foe, its AI, its result), the
-- right one the PARTNER's; each brings up to BRING POKeMON (their first able
-- ones, party order; under run rules a dead one stays home), so the side's
-- list is host lead, partner lead, host's others, partner's others (six at
-- most, as the game's party page shows).
--
-- HOST AUTHORITATIVE. The host's game runs the story's own battle
-- (battle/BattleApp with every story round's wrapper: the trainer AI, Shadow
-- rules, Snag, EXP, prize money). Each turn the partner's machine sends its
-- choice (co_act); the host's command windows skip the partner's POKeMON and
-- the turn waits for it; the host resolves the turn and sends what it pushed
-- into its event queue and the battle's state after it (co_turn: CoopWire).
-- The partner's game shows the same story scene (its own BattleApp over the
-- same battle row from its own disc) and plays those events; its own
-- per-event code (EXP lines, level-ups, the forget-a-move menu for ITS
-- POKeMON, prize money) runs there as it does on the host.
--
-- RULES (ours; the game has no co-op):
--   * SNAG (the user's rule): every Shadow POKeMON on the foe's side is there ONCE PER PLAYER (the
--     original for the host, a copy for the partner: CB.addShadowCopies; same species / level / moves /
--     heart gauge, its own HP; it follows the original in the foe's list, so a leading Shadow POKeMON
--     comes out with its copy). Each player may throw a ball only at their own one (m.coopFor), from
--     their own bag (the partner's ball leaves the partner's bag), and NUZLOCKE's area rule is judged by the thrower's own
--     run. The catch is rolled on the host; the snag event carries who threw (coopBy) and only that
--     player's game keeps the POKeMON (its save, its story snag flag - Field22 - and its run's area).
--     A copy that faints is missed by its player, as the story's own rules have it.
--   * ITEMS (onlinebusy1, user: "the player who JOINED can't use the bag"): each player uses their own
--     bag - healing / revive / cure / X items on their OWN POKeMON only (the partner's game sends the use
--     as an act: { kind = "item", item, to = party index }; the host's game resolves it in the turn, the
--     line names the partner, nothing leaves the host's bag, and the USED line carries coopItem / coopBy
--     so only the user's game takes the item from its own bag - an item the host refused costs nothing).
--   * EXP: the game's own split over the POKeMON out; each player's game
--     keeps its own POKeMON's EXP / level-ups / moves.
--   * PRIZE: each player's game pays its own prize money (the story's rule).
--   * FAINT: a fainted POKeMON is replaced from its OWNER's ones, picked by the OWNER on their own game
--     (onlinebusy1, ColoCoopOwn: own party page, co_ko to the other game, which waits); a player with
--     none left watches; the side loses when
--     all of them are down. Only the host whites out (its story); the
--     partner keeps its fainted POKeMON fainted (heal at a POKeMON Center).
--   * LINK LOSS: a partner that drops - the host's game goes on, the AI picks
--     for the partner's POKeMON ("<name> left: their POKeMON fight on");
--     nothing of the partner's is in the host's save. A host that drops - the
--     partner's battle ends with the reason shown; it keeps the HP / EXP of
--     the turns already played; no prize, no whiteout.
--   * a single battle (9 rows) stays a one-player battle.
--
-- Wire (team messages, CoopService tm_to):
--   co_call  { bid, battle, name }                 host -> each team mate
--   co_join  { bid, party = {ColoMonCodec}, model } / co_no { bid, why }
--   co_go    { bid, battle, host = {packets}, mate = {packets}, model, name }
--   co_full  { bid } / co_cancel { bid, why }
--   co_act   { bid, turn, acts = { { slot, kind, move, tslot, to, item } }, moves }
--   co_turn  { bid, turn, data = CoopWire({ ev, snap }) }
--   co_bye   { bid, why }
--   co_ko    { bid, seq, slot, to }                 either way: the owner's replacement pick (ColoCoopOwn)
-- No game data in this file.

local Wire = require("src.colosseum.online.CoopWire")

local CB = {}

CB.BRING = 3            -- POKeMON each player brings
CB.JOIN_WAIT = 20       -- seconds the host's gate waits for a JOIN
CB.ACT_WAIT = 90        -- seconds the host waits for the partner's choice before the AI takes over
CB.TURN_WAIT = 120      -- seconds the partner waits for the host's turn before giving up
CB.COTEXT1 = true       -- cotext1: a mate who cancels / never opens the battle is dropped at once (hostMsg co_no, ColoCoop11 co_go)
CB.TRAINER_X = 26
CB.HOST, CB.PARTNER = 1, 2 -- owner indices on the side (m.coopOwner / m.coopFor), never pids
CB.stats = { calls = 0, joins = 0, solo = 0, turns = 0, acts = 0, adopted = 0, dropped = 0, snagSkipped = 0, errors = 0 }
CB.send = function(pid, m) return false end   -- set by ColoCoop11 (the team's sendTo)
CB.alive = function(pid) return true end        -- set by ColoCoop11 (a mate still in the team / world)
CB.log = function() end

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end
local function BA() return require("src.colosseum.battle.BattleApp") end
local function R() return require("src.colosseum.battle.BattleRules") end
local function Codec() return require("src.colosseum.online.ColoMonCodec") end

local Ak = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

-- ---- pure helpers -------------------------------------------------------------------------------

-- the able members a player brings (party order; dead under run rules / fainted stay home)
function CB.bring(party, n)
  n = n or CB.BRING
  local out = {}
  local okR, RM = pcall(require, "src.runmodes.RunModes")
  local okC, CR = pcall(require, "src.colosseum.runmodes.ColoRun") -- the NUZLOCKE agent's Colosseum rules (nuzDead / released)
  for _, m in ipairs(party or {}) do
    local usable = type(m) == "table" and m.species and (m.hp == nil or m.hp > 0)
    if usable and okR and RM.usable then usable = RM.usable(m) end
    if usable and okC and CR.usable then usable = CR.usable(m) end
    if usable and m.egg then usable = false end
    if usable then out[#out + 1] = m end
    if #out >= n then break end
  end
  return out
end

-- the side's list: host lead, partner lead, host's others, partner's others; owners = 1 host / 2 partner
function CB.order(hostList, mateList)
  local list, owner = {}, {}
  local function add(m, o) if m then list[#list + 1] = m; owner[#owner + 1] = o end end
  add(hostList[1], 1)
  add(mateList[1], 2)
  for i = 2, #hostList do add(hostList[i], 1) end
  for i = 2, #mateList do add(mateList[i], 2) end
  return list, owner
end

-- the POKeMON -> (side, index) map of a battle
function CB.refs(b)
  local map = {}
  for k = 1, 2 do
    for i, m in ipairs(b.sides[k] and b.sides[k].party or {}) do map[m] = { k, i } end
  end
  return function(t) local r = map[t]; if r then return r[1], r[2] end end
end

function CB.monAt(b)
  return function(k, i) local s = b.sides[k]; return s and s.party[i] or nil end
end

-- what a snapshot copies of a POKeMON (display-only fields stay the receiver's)
CB.SKIP = { disp = true, dispStatus = true, dispSet = true, shown = true, coopOwner = true }
function CB.monState(m)
  local o = {}
  for k, v in pairs(m) do
    local t = type(v)
    if not CB.SKIP[k] and type(k) == "string" and (t == "number" or t == "string" or t == "boolean") then o[k] = v end
  end
  if type(m.stages) == "table" then local s = {}; for k, v in pairs(m.stages) do s[k] = v end; o.stages = s end
  if type(m.stats) == "table" then local s = {}; for k, v in pairs(m.stats) do s[k] = v end; o.stats = s end
  if type(m.types) == "table" then o.types = { m.types[1], m.types[2] } end
  if type(m.moves) == "table" then
    local mv = {}
    for i, x in ipairs(m.moves) do mv[i] = { id = x.id, pp = x.pp, max = x.max } end
    o.moves = mv
  end
  if type(m.realMoves) == "table" then local r = {}; for i, x in ipairs(m.realMoves) do r[i] = x end; o.realMoves = r end
  return o
end

function CB.snapshot(b)
  local snap = { turn = b.turn, over = b.over, sides = {} }
  local ref = CB.refs(b)
  for k = 1, 2 do
    local side = b.sides[k]
    local s = { active = {}, party = {} }
    for i, m in ipairs(side.active) do local _, idx = ref(m); s.active[i] = idx or 0 end
    for i, m in ipairs(side.party) do s.party[i] = CB.monState(m) end
    snap.sides[k] = s
  end
  return snap
end

-- the host's state into this machine's battle (same party order on both)
function CB.adopt(b, snap)
  if type(snap) ~= "table" or type(snap.sides) ~= "table" then return false end
  b.turn = tonumber(snap.turn) or b.turn
  b.over = snap.over
  local changed = 0
  for k = 1, 2 do
    local side, s = b.sides[k], snap.sides[k]
    if side and type(s) == "table" then
      for i, ms in pairs(type(s.party) == "table" and s.party or {}) do
        local m = side.party[i]
        if m and type(ms) == "table" then
          for key, v in pairs(ms) do
            if key == "moves" and type(v) == "table" then
              local mv = {}
              for j, x in ipairs(v) do mv[j] = { id = x.id, pp = x.pp, max = x.max } end
              m.moves = mv
            elseif key == "stages" or key == "stats" or key == "types" or key == "realMoves" then
              if type(v) == "table" then m[key] = v end
            elseif not CB.SKIP[key] then
              if m[key] ~= v then changed = changed + 1 end
              m[key] = v
            end
          end
          -- a field the host sent last time and no longer has (a status cured, a flag cleared);
          -- fields only this machine set (its own display state) are never touched
          local keys = {}
          for key in pairs(ms) do keys[key] = true end
          for key in pairs(rawget(m, "_coopKeys") or {}) do
            if not keys[key] and not CB.KEEP[key] and type(m[key]) ~= "table" then m[key] = nil end
          end
          m._coopKeys = keys
        end
      end
      if type(s.active) == "table" then
        local act = {}
        for i, idx in ipairs(s.active) do act[i] = side.party[idx] or side.active[i] end
        side.active = act
      end
    end
  end
  return true, changed
end

-- keys a POKeMON must keep on this machine whatever the host says (cleared by adopt otherwise)
CB.KEEP = { name = true, species = true }

-- the partner's command-window choices -> the wire's acts (active slots, party indices)
function CB.actsFrom(b, choices, mine)
  local side = b.sides[1]
  local out = {}
  for _, ch in ipairs(choices or {}) do
    if not ch.coopRemote and ch.mon and mine(ch.mon) then
      local slot
      for i, m in ipairs(side.active) do if m == ch.mon then slot = i end end
      if slot then
        local a = { slot = slot, kind = ch.kind or "fight", move = tonumber(ch.move) or 0, item = tonumber(ch.item) }
        if ch.target then for i, m in ipairs(b.sides[2].active) do if m == ch.target then a.tslot = i end end end
        if ch.to then for i, m in ipairs(side.party) do if m == ch.to then a.to = i end end end
        -- onlinebusy1: an item's target (one of this player's own POKeMON)
        if a.kind == "item" and ch.target then for i, m in ipairs(side.party) do if m == ch.target then a.to = i end end end
        out[#out + 1] = a
      end
    end
  end
  return out
end

-- a wire act -> a choice on the host's battle (checked: the partner's own POKeMON only)
function CB.choiceFrom(b, a, ownerOf, mateOwner)
  if type(a) ~= "table" then return nil end
  local side = b.sides[1]
  local m = side.active[tonumber(a.slot) or 0]
  if not (m and ownerOf(m) == mateOwner and R().alive(m)) then return nil end
  local kind = a.kind
  if kind == "switch" then
    local to = side.party[tonumber(a.to) or 0]
    if not (to and ownerOf(to) == mateOwner and R().alive(to)) then return nil end
    for _, x in ipairs(side.active) do if x == to then return nil end end
    return { kind = "switch", mon = m, to = to }
  elseif kind == "call" then
    return { kind = "call", mon = m }
  elseif kind == "item" then
    -- onlinebusy1: the partner's own item (from its own bag) on one of its own POKeMON
    local item = math.floor(tonumber(a.item) or 0)
    local t = side.party[tonumber(a.to) or 0]
    if not (t and ownerOf(t) == mateOwner and item >= 1 and item <= 1023) then return nil end
    return { kind = "item", mon = m, item = item, target = t, coopBy = mateOwner }
  elseif kind == "ball" then
    -- the partner's own ball (from its own bag) at the copy that is its to snag
    local t = b.sides[2].active[tonumber(a.tslot) or 0]
    local item = math.floor(tonumber(a.item) or 0)
    if not (t and R().alive(t) and item >= 1 and item <= 1023) then return nil end
    if t.shadowId and t.coopFor and t.coopFor ~= mateOwner then return nil end
    return { kind = "ball", mon = m, item = item, target = t, coopBy = mateOwner }
  end
  local mv = math.floor(tonumber(a.move) or 0)
  local slotRow = m.moves[mv]
  if mv ~= 0 and not (slotRow and (slotRow.pp or 0) > 0) then mv = 0 end
  local foes = {}
  for _, x in ipairs(b.sides[2].active) do if R().alive(x) then foes[#foes + 1] = x end end
  local t = b.sides[2].active[tonumber(a.tslot) or 0]
  if not (t and R().alive(t)) then t = foes[1] end
  if mv == 0 then
    local any = false
    for _, x in ipairs(m.moves) do if (x.pp or 0) > 0 then any = true end end
    if any then mv = 1 end
    for i, x in ipairs(m.moves) do if (x.pp or 0) > 0 then mv = i; break end end
    if not any then mv = 0 end
  end
  return { kind = "fight", mon = m, move = mv, target = t }
end

-- the AI's pick for a POKeMON whose player left (the foe's own reconstructed chooser)
function CB.aiChoice(b, m)
  local ok, c = pcall(R().choose, b, m)
  if ok and c then return { kind = "fight", mon = m, move = c.move or 0, target = c.target } end
  return { kind = "fight", mon = m, move = 0 }
end

-- ---- the KO pick: the owner's own POKeMON (BattleRules.checkEnd wrapped while a co-op battle runs) --
function CB.checkEnd(orig, b, ev)
  if not b.coopOwner then return orig(b, ev) end
  local Rm = R()
  local side = b.sides[1]
  for i, m in ipairs(side.active) do
    if not Rm.alive(m) then
      local nxt
      for _, x in ipairs(side.party) do
        local inUse = false
        for _, y in ipairs(side.active) do if y == x then inUse = true end end
        if Rm.alive(x) and not inUse and x.coopOwner == m.coopOwner then nxt = x; break end
      end
      if nxt then
        side.active[i] = nxt
        nxt.slot, nxt.side = i, 1
        ev[#ev + 1] = { t = "switch", side = 1, slot = i, mon = nxt, out = m }
        ev[#ev + 1] = { t = "msg", id = 30330, vars = { [0x0D] = nxt } }
      end
    end
  end
  -- the rest (the foe's side, the end) as the rules do it, with nobody else's POKeMON to pick
  local full = side.party
  local only = {}
  for _, m in ipairs(side.active) do only[#only + 1] = m end
  side.party = only
  local ok, r = pcall(orig, b, ev)
  side.party = full
  if not ok then error(r, 0) end
  return r
end

function CB.installRules()
  local Rm = R()
  if Rm._coop11 then return end
  Rm._coop11 = true
  local orig = Rm.checkEnd
  Rm.checkEnd = function(b, ev) return CB.checkEnd(orig, b, ev) end
  -- the forget-a-move menu only on the POKeMON's own player's machine
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if okB and B19 and B19.levelUp and not B19._coop11 then
    B19._coop11 = true
    local oLevel = B19.levelUp
    B19.levelUp = function(self, m, lv)
      local out = oLevel(self, m, lv)
      local ctx = self and self.coop
      if ctx and m and m.coopOwner and m.coopOwner ~= ctx.me then
        for i, e in ipairs(out) do
          if e.t == "forget20" then out[i] = { t = "msg", id = B19.TEXT.NOT_LEARN, vars = { [0x0D] = m, [0x0E] = { move = e.move } } } end
        end
      end
      return out
    end
  end
end

-- ---- one Shadow POKeMON per co-op player (the user's rule) -------------------------------------------
-- Every Shadow POKeMON on the foe's side gets a copy per extra co-op player, right after it in the foe's
-- list (same species / level / moves / heart gauge from the host's battle row; its own HP): in a double
-- battle the original and its copy come out together when it leads, else the copy is the trainer's next
-- POKeMON. m.coopFor = the player whose to snag it is (1 = the host: the original; 2 = the partner: the
-- copy). Both machines run this on the same list, so the indices match.
local function copyMon(m)
  local c = {}
  for k, v in pairs(m) do c[k] = v end
  if type(m.moves) == "table" then c.moves = {}; for i, x in ipairs(m.moves) do c.moves[i] = { id = x.id, pp = x.pp, max = x.max } end end
  for _, k in ipairs({ "stages", "stats", "types", "realMoves" }) do
    if type(m[k]) == "table" then local t = {}; for kk, vv in pairs(m[k]) do t[kk] = vv end; c[k] = t end
  end
  c._coopKeys = nil
  return c
end
CB.copyMon = copyMon

function CB.addShadowCopies(app, players)
  players = players or 2
  local b = app.b
  local side = b.sides[2]
  local out, n = {}, 0
  for _, m in ipairs(side.party) do
    out[#out + 1] = m
    if m.shadowId and not m.coopFor then
      m.coopFor = 1
      for p = 2, players do
        local c = copyMon(m)
        c.coopFor = p
        c.slot = nil
        out[#out + 1] = c
        n = n + 1
      end
    end
  end
  if n == 0 then return 0 end
  side.party = out
  -- who is out: the first able ones in the new order (as BattleRules.new picks)
  local old = {}
  for _, m in ipairs(side.active) do old[m] = true end
  local want = b.double and 2 or 1
  local act = {}
  for _, m in ipairs(out) do
    if #act < want and (m.hp or 0) > 0 then act[#act + 1] = m; m.slot = #act; m.side = 2 end
  end
  side.active = act
  -- the scene: actors for the POKeMON now out (hidden until they appear), the old ones hidden
  if app.actors then
    for m in pairs(old) do local a = app.actors[m]; if a then a.hidden = true end end
    for i, m in ipairs(act) do
      if not app.actors[m] and app.monActor then pcall(app.monActor, app, m, 2, i) end
      local a = app.actors[m]
      if a then a.hidden = true end
    end
  end
  -- the opening "sent out" line names the POKeMON now out
  for _, e in ipairs(app.queue or {}) do
    if e.t == "msg" and e.vars and (e.vars[0x16] or e.vars[0x17]) then
      e.vars[0x16], e.vars[0x17] = act[1], act[2]
      if #act > 1 and app.TEXT and e.id == app.TEXT.SENT1 then e.id = app.TEXT.SENT2 end
    end
  end
  CB.stats.copies = (CB.stats.copies or 0) + n
  return n
end

-- ---- making the two sides' battles --------------------------------------------------------------

local function packAll(list, data)
  local out = {}
  for _, m in ipairs(list) do
    local ok, p = pcall(Codec().pack, m, { data = data })
    if ok and p then out[#out + 1] = p end
  end
  return out
end
CB.packAll = packAll

local function unpackAll(packets, data)
  local out = {}
  for _, p in ipairs(type(packets) == "table" and packets or {}) do
    if type(p) == "table" and Codec().check(p) then
      local okV = true
      if data then okV = Codec().validate(p, data) ~= false end
      local ok, m = pcall(Codec().unpack, p, data)
      if okV and ok and m and m.species then m.coopCopy = true; out[#out + 1] = m end
    end
    if #out >= CB.BRING then break end
  end
  return out
end
CB.unpackAll = unpackAll

-- the battle's per-instance overrides (both machines); ctx = { role, me, mate, mateName, bid, owner }
local function attach(b, ctx)
  local Bc = BA()
  b.coop = ctx
  b.b.coopOwner = true
  for i, m in ipairs(b.b.sides[1].party) do m.coopOwner = ctx.owner[i] end
  local function mine(m) return m and m.coopOwner == ctx.me end
  ctx.mine = mine
  ctx.turn = 0
  ctx.acts = {}
  ctx.t0 = now()
  -- the mate's trainer beside this player's (left = the host's, as the POKeMON)
  pcall(function()
    local hostX, mateX = -CB.TRAINER_X, CB.TRAINER_X
    local mineX = ctx.me == 1 and hostX or mateX
    local otherX = ctx.me == 1 and mateX or hostX
    if b.trainers and b.trainers[1] then b.trainers[1].x = mineX end
    local a = ctx.mateModel and b:actorFor(ctx.mateModel, otherX, Bc.TRAINER_Z, 180)
    if not a and b.trainerArchive then a = b:actorFor(b.trainerArchive[1], otherX, Bc.TRAINER_Z, 180) end
    if a then b.trainers[3] = a end
  end)


  -- a snag goes to the snagger's own save: the other machine plays the lines, keeps nothing
  function b.next(self)
    local h = self.queue[1]
    if h and h.t == "snag19" and (h.coopBy or 1) ~= ctx.me then
      h.t = "coop_snag"
      CB.stats.snagSkipped = CB.stats.snagSkipped + 1
    elseif h and h.t == "snag19" then
      CB.stats.snagKept = (CB.stats.snagKept or 0) + 1
    end
    return Bc.next(self)
  end

  local function refuse(c, text)
    c.note = text
    pcall(b.sound, b, Bc.WIN.CMD, "cancel")
    return true
  end
  -- a ball at a Shadow POKeMON: only the one that is this player's to snag; NUZLOCKE: this save's own area rule
  local function ballRefusal(self, target)
    if target and target.shadowId and target.coopFor and target.coopFor ~= ctx.me then
      return ("That one is %s's to snag."):format(tostring(ctx.mateName))
    end
    if ctx.role == "partner" and target and target.shadowId then
      local why
      pcall(function()
        local CR = require("src.colosseum.runmodes.ColoRun")
        local Rules = require("src.colosseum.runmodes.ColoNuzRules")
        local rm = CR.rm(self.f.scripts and self.f.scripts.shop)
        if Rules.live(rm) then local ok, w = Rules.maySnag(rm, CR.areaOf(self.f)); if not ok then why = w end end
      end)
      if why then return (why:gsub("[%z\1-\31]", " ")) end
    end
    return nil
  end
  local function isBall(self, id)
    local okI, it = pcall(function() return self.f.scripts.shop:items().items[id] end)
    return okI and it and it.b == 1
  end

  -- every choice ends in nextChooser (the command window, the field bag's USE, a party page): a choice
  -- the co-op rules don't allow is taken back here and the same POKeMON is asked again, with the reason
  function b.nextChooser(self)
    local last = self.choices and self.choices[#self.choices]
    if last and not last.coopRemote and not last.coopChecked and self.cmd then
      last.coopChecked = true
      local why
      if last.kind == "item" and last.target and not mine(last.target) then
        -- onlinebusy1: each player's items go on their own POKeMON
        why = ("That's %s's POKeMON."):format(tostring(ctx.mateName))
      elseif last.kind == "item" and ctx.role == "partner" then
        -- (the host's game skips its own run rules for it: this save's NUZLOCKE "no items" judges here)
        pcall(function()
          local CR = require("src.colosseum.runmodes.ColoRun")
          local Rules = require("src.colosseum.runmodes.ColoNuzRules")
          local rm = CR.rm(self.f.scripts and self.f.scripts.shop)
          if Rules.opt(rm, "noItems") then why = "NUZLOCKE: no items in battle." end
        end)
      elseif last.kind == "ball" then
        why = ballRefusal(self, last.target)
      end
      if why then
        table.remove(self.choices)
        CB.stats.refusedChoices = (CB.stats.refusedChoices or 0) + 1
        local c = self.cmd
        c.k = math.max(0, (c.k or 1) - 1)
        Bc.nextChooser(self)
        if self.cmd then self.cmd.note = why end
        pcall(self.sound, self, Bc.WIN.CMD, "cancel")
        return
      end
    end
    Bc.nextChooser(self)
    local guard = 0
    while self.phase == "command" and self.cmd and self.cmd.mon and not mine(self.cmd.mon) and guard < 4 do
      guard = guard + 1
      self.choices[#self.choices + 1] = { coopRemote = true, mon = self.cmd.mon }
      Bc.nextChooser(self)
    end
  end

  function b.keypressed(self, key)
    local c = self.cmd
    if self.phase == "command" and c and Ak[key] then
      if c.stage == "bag" and c.items then
        local id = c.items[c.sel or 0]
        if id and isBall(self, id) then
          local foes = {}
          for _, m in ipairs(self.b.sides[2].active) do if R().alive(m) then foes[#foes + 1] = m end end
          if #foes == 1 then local why = ballRefusal(self, foes[1]); if why then return refuse(c, why) end end
        end
      elseif c.stage == "btarget" and c.foes then
        local why = ballRefusal(self, c.foes[c.sel or 0])
        if why then return refuse(c, why) end
      end
      if c.stage == "party" and (c.purpose == nil or c.purpose == "switch" or c.purpose == "item") then
        local m = self.b.sides[1].party[c.sel or 0]
        if m and not mine(m) then
          c.note = ("That's %s's POKeMON."):format(tostring(ctx.mateName))
          self:sound(Bc.WIN.CMD, "cancel")
          return true
        end
      end
    end
    return Bc.keypressed(self, key)
  end

  function b.draw(self, L)
    Bc.draw(self, L)
    local text
    if self.phase == "coopwait" then text = ("Waiting for %s..."):format(tostring(ctx.mateName)) end
    if ctx.banner and now() - ctx.banner.at < 5 then text = ctx.banner.text end
    if text and love and love.graphics then
      local g = love.graphics
      local v = L and L.view or { x = 0, y = 0, w = g.getWidth(), h = g.getHeight() }
      local fh = math.max(14, math.floor(v.h / 28))
      local font = CB.font and CB.font[fh] or g.newFont(fh)
      CB.font = CB.font or {}
      CB.font[fh] = font
      local w = math.min(v.w - 24, font:getWidth(text) + 32)
      local x, y = v.x + (v.w - w) / 2, v.y + v.h * 0.06
      g.setColor(0, 0, 0, 0.7); g.rectangle("fill", x, y, w, fh + 14, 8, 8)
      g.setColor(1, 0.86, 0.35, 1); g.setFont(font); g.printf(text, x, y + 7, w, "center")
      g.setColor(1, 1, 1, 1)
    end
  end

  function b.hudLine(self)
    local ok, s = pcall(Bc.hudLine, self)
    return (ok and s or "battle") .. ("  CO-OP %s turn %d%s"):format(ctx.role, ctx.turn, ctx.gone and " (mate gone)" or "")
  end
  -- onlinebusy1: each player's party page lists only their own POKeMON; a fainted one is replaced by its
  -- owner (src/colosseum/online/ColoCoopOwn)
  require("src.colosseum.online.ColoCoopOwn").install(b, ctx)
  return b
end
CB.attach = attach

-- ---- HOST ------------------------------------------------------------------------------------------

local function hostRunTurn(self)
  local ctx = self.coop
  local want = ctx.turn + 1
  if not ctx.gone and not ctx.acts[want] then
    -- the partner still chooses: the turn waits (a cap: the AI picks for them after ACT_WAIT)
    if self.phase ~= "coopwait" then ctx.waitFrom = now() end
    self.phase = "coopwait"
    self.cmd = nil
    self.msg = nil
    ctx.waiting = true
    return
  end
  ctx.waiting = false
  local acts = ctx.acts[want] or {}
  ctx.acts[want] = nil
  local b = self.b
  local ownerOf = function(m) return m.coopOwner end
  -- the partner's forget-a-move picks (its own POKeMON's moves)
  for idx, ids in pairs(type(acts.moves) == "table" and acts.moves or {}) do
    local m = b.sides[1].party[tonumber(idx) or 0]
    if m and m.coopOwner == CB.PARTNER and type(ids) == "table" and #ids >= 1 and #ids <= 4 then
      local old, mv, ok = {}, {}, true
      for _, x in ipairs(m.moves) do old[x.id] = x end
      for i, id in ipairs(ids) do
        local row = b.data and b.data.moves and b.data.moves[tonumber(id) or -1]
        if not row then ok = false break end
        mv[i] = old[id] and { id = id, pp = old[id].pp, max = old[id].max } or { id = id, pp = row.pp, max = row.pp }
      end
      if ok then m.moves = mv end
    end
  end
  local out = {}
  for _, ch in ipairs(self.choices or {}) do
    if ch.coopRemote then
      local got
      for _, a in ipairs(acts.list or acts) do
        local c = CB.choiceFrom(b, a, ownerOf, CB.PARTNER) -- (owner index, not the pid)
        if c and c.mon == ch.mon then got = c end
      end
      -- (the partner left, or sent nothing usable for it: the AI's pick)
      if not got and R().alive(ch.mon) then got = CB.aiChoice(b, ch.mon) end
      if got then out[#out + 1] = got end
    else
      out[#out + 1] = ch
    end
  end
  self.choices = out
  ctx.turn = want
  local before = #self.queue
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  local oBall = okB and B19 and B19.doBall
  if oBall then
    -- (for this turn only, outermost) a partner's ball: from the PARTNER's bag (its own game took it), and
    -- the host's run rules don't judge it (the partner's game did, when it was chosen); every snag event
    -- says whose it is
    B19.doBall = function(app, ch, evl)
      local n0 = #evl
      local caughtBefore = app.plusCaught
      if ch and ch.coopBy and ch.coopBy ~= ctx.me then
        local shop = app.f and app.f.scripts and app.f.scripts.shop
        local oAdd = shop and shop.add
        local okC, CR = pcall(require, "src.colosseum.runmodes.ColoRun")
        local oRm = okC and CR and CR.rm
        if shop then shop.add = function() return true end end
        if oRm then CR.rm = function() return nil end end
        local ok, err = pcall(oBall, app, ch, evl)
        if shop then shop.add = oAdd end
        if oRm then CR.rm = oRm end
        if not ok then error(err, 0) end
      else
        oBall(app, ch, evl)
      end
      pcall(function() require("src.colosseum.online.ColoCoopWild").afterHostBall(app, ch, caughtBefore) end) -- onlinebusy1: a partner's + catch is the partner's
      for i = n0 + 1, #evl do
        local e = evl[i]
        if e.t == "snag19" then e.coopBy = ch and ch.coopBy or ctx.me end
        -- "<player> threw a SNAG BALL!": the thrower's name, not the host's
        if ch and ch.coopBy and ch.coopBy ~= ctx.me and e.t == "msg" and e.id == B19.TEXT.SNAG then
          e.vars = e.vars or {}
          e.vars[0x13] = tostring(ctx.mateName)
        end
      end
    end
  end
  -- onlinebusy1: a partner's item: from the PARTNER's bag (its game takes it when the line comes back),
  -- under its name; the host's run rules don't judge it (the partner's game did when it was chosen)
  local oItem = okB and B19 and B19.doItem
  if oItem then
    B19.doItem = function(app, ch, evl)
      if not (ch and ch.coopBy and ch.coopBy ~= ctx.me) then return oItem(app, ch, evl) end
      local n0 = #evl
      local shop = app.f and app.f.scripts and app.f.scripts.shop
      local oAdd = shop and shop.add
      local used = false
      local okC, CR = pcall(require, "src.colosseum.runmodes.ColoRun")
      local oRm = okC and CR and CR.rm
      if shop then shop.add = function(_, id, n) if (tonumber(n) or 0) < 0 then used = true end return true end end
      if oRm then CR.rm = function() return nil end end
      local ok, err = pcall(oItem, app, ch, evl)
      if shop then shop.add = oAdd end
      if oRm then CR.rm = oRm end
      if not ok then error(err, 0) end
      for i = n0 + 1, #evl do
        local e = evl[i]
        if e.t == "msg" and e.id == B19.TEXT.USED then
          e.vars = e.vars or {}
          e.vars[0x13] = tostring(ctx.mateName)
          if used then e.coopItem, e.coopBy = ch.item, ch.coopBy end
        end
      end
      CB.stats.partnerItems = (CB.stats.partnerItems or 0) + (used and 1 or 0)
    end
  end
  local okT, errT = pcall(BA().runTurn, self)
  if oBall then B19.doBall = oBall end
  if oItem then B19.doItem = oItem end
  if not okT then error(errT, 0) end
  local ev = {}
  for i = before + 1, #self.queue do ev[#ev + 1] = self.queue[i] end
  CB.stats.turns = CB.stats.turns + 1
  -- (sent after the partner "left" too: a one-way drop leaves it watching to the end; a gone one gets nothing)
  local okE, data = pcall(Wire.encode, { ev = ev, snap = CB.snapshot(b) }, CB.refs(b))
  if okE then
    CB.send(ctx.mate, { type = "co_turn", bid = ctx.bid, turn = want, data = data })
    ctx.lastBytes = #data
  else
    CB.stats.errors = CB.stats.errors + 1
    CB.log("co-op turn encode failed: %s", tostring(data))
  end
end

local function hostUpdate(self, dt)
  local ctx = self.coop
  require("src.colosseum.online.ColoCoopOwn").tick(self) -- onlinebusy1: a waited-for replacement pick
  if not ctx.gone and not CB.alive(ctx.mate) then CB.mateGone(self, "left the world") end
  if ctx.waiting then
    if ctx.acts[ctx.turn + 1] or ctx.gone then
      self:runTurn()
    elseif ctx.waitFrom and now() - ctx.waitFrom > CB.ACT_WAIT then
      CB.mateGone(self, "didn't choose in time")
      self:runTurn()
    end
  end
  return BA().update(self, dt)
end

function CB.mateGone(self, why)
  local ctx = self.coop
  if ctx.gone then return end
  ctx.gone = why or "left"
  CB.stats.dropped = CB.stats.dropped + 1
  ctx.banner = { text = ("%s %s: their POKeMON fight on."):format(tostring(ctx.mateName), tostring(why or "left")), at = now() }
  CB.log("co-op: partner %s (%s)", tostring(ctx.mateName), tostring(why))
end

-- the host's battle from the gate: opts = FieldBattle18's, mate = { pid, name, packets, model }
function CB.hostBattle(f, battleId, opts, origNew, mate, myParty, data)
  local hostList = CB.bring(myParty)
  local mateList = unpackAll(mate.packets, data)
  if #hostList == 0 or #mateList == 0 then return nil, "nobody to bring" end
  local list, owner = CB.order(hostList, mateList)
  local o2 = {}
  for k, v in pairs(opts) do o2[k] = v end
  o2.party = list
  o2.autoKo = true
  local ctx = { role = "host", me = 1, mate = mate.pid, mateName = mate.name, bid = mate.bid, owner = owner, mateModel = mate.model }
  local userDone = opts.onDone
  o2.onDone = function(result, battle)
    CB.current = nil
    if not ctx.gone then CB.send(ctx.mate, { type = "co_bye", bid = ctx.bid, why = "over" }) end
    if userDone then return userDone(result, battle) end
  end
  local b, err = origNew(f, battleId, o2)
  if not b then return nil, err end
  ctx.copies = CB.addShadowCopies(b, 2)
  attach(b, ctx)
  pcall(function() local X1 = require("src.colosseum.plus.XpRate1"); ctx.xpRate1 = X1.mine(); X1.stamp(b, ctx.xpRate1, mate.xp) end) -- cpxp1: each player's EXP RATE on their own POKeMON
  b.runTurn = hostRunTurn
  b.update = hostUpdate
  ctx.hostPackets = packAll(hostList, data)
  CB.current = b
  return b, ctx
end

-- a partner's message on the host's battle
function CB.hostMsg(b, from, m)
  local ctx = b and b.coop
  if not (ctx and ctx.role == "host" and from == ctx.mate and m.bid == ctx.bid) then return false end
  if m.type == "co_act" then
    local turn = tonumber(m.turn)
    if turn and turn > ctx.turn and turn <= ctx.turn + 2 then
      ctx.acts[turn] = { list = type(m.acts) == "table" and m.acts or {}, moves = m.moves }
      CB.stats.acts = CB.stats.acts + 1
    end
  elseif m.type == "co_bye" then
    CB.mateGone(b, "left the battle")
  elseif m.type == "co_no" and CB.COTEXT1 then -- cotext1: the mate cancelled the join (its "Joining..." CANCEL) after the gate took the JOIN: they never open the battle - fight on now, not after ACT_WAIT (90 s of a battle that looks frozen)
    CB.mateGone(b, "didn't join")
  elseif m.type == "co_ko" then
    require("src.colosseum.online.ColoCoopOwn").msg(b, m) -- onlinebusy1: the partner's replacement pick
  end
  return true
end

-- ---- PARTNER ---------------------------------------------------------------------------------------

local function partnerRunTurn(self)
  local ctx = self.coop
  local acts = CB.actsFrom(self.b, self.choices, ctx.mine)
  local moves
  -- a forget-a-move pick since the host's last state: the own POKeMON's move list goes along
  for i, m in ipairs(self.b.sides[1].party) do
    if ctx.mine(m) then
      local ids = {}
      for _, x in ipairs(m.moves or {}) do ids[#ids + 1] = x.id end
      local sig = table.concat(ids, ",")
      ctx.moveSig = ctx.moveSig or {}
      if ctx.moveSig[i] and ctx.moveSig[i] ~= sig then moves = moves or {}; moves[tostring(i)] = ids end
      ctx.moveSig[i] = sig
    end
  end
  -- a ball leaves this player's own bag as it is thrown
  for _, a in ipairs(acts) do
    if a.kind == "ball" and a.item then
      pcall(function() local shop = self.f.scripts.shop; shop:add(a.item, -1) end)
      CB.stats.partnerBalls = (CB.stats.partnerBalls or 0) + 1
    end
  end
  ctx.turn = ctx.turn + 1
  CB.send(ctx.host, { type = "co_act", bid = ctx.bid, turn = ctx.turn, acts = acts, moves = moves })
  CB.stats.acts = CB.stats.acts + 1
  self.phase = "coopwait"
  self.cmd = nil
  self.msg = nil
  ctx.waitFrom = now()
end

local function partnerTake(self, m)
  local ctx = self.coop
  local data, why = Wire.decode(m.data, CB.monAt(self.b))
  if type(data) ~= "table" then
    CB.stats.errors = CB.stats.errors + 1
    return CB.hostGone(self, "The co-op battle's data didn't read (" .. tostring(why) .. ").")
  end
  CB.adopt(self.b, data.snap)
  CB.stats.adopted = CB.stats.adopted + 1
  -- (a snag event plays here; only the snagger's own game keeps the POKeMON: attach's next)
  for _, e in ipairs(type(data.ev) == "table" and data.ev or {}) do
    if type(e) == "table" then
      -- onlinebusy1: this player's own item was used: it leaves this player's bag now
      if e.coopItem and e.coopBy == ctx.me then
        pcall(function() self.f.scripts.shop:add(math.floor(tonumber(e.coopItem) or 0), -1) end)
        CB.stats.partnerItemsTaken = (CB.stats.partnerItemsTaken or 0) + 1
      end
      self:push(e)
    end
  end
  -- the moves the host now has for this player's POKeMON (the signature the next act compares to)
  ctx.moveSig = ctx.moveSig or {}
  for i, mon in ipairs(self.b.sides[1].party) do
    if ctx.mine(mon) then
      local ids = {}
      for _, x in ipairs(mon.moves or {}) do ids[#ids + 1] = x.id end
      ctx.moveSig[i] = table.concat(ids, ",")
    end
  end
  ctx.hostTurn = tonumber(m.turn)
  if self.phase == "coopwait" then self.phase = "play" end
  ctx.waitFrom = nil
end

local function partnerUpdate(self, dt)
  local ctx = self.coop
  require("src.colosseum.online.ColoCoopOwn").tick(self) -- onlinebusy1: a waited-for replacement pick
  if not ctx.over then
    if not CB.alive(ctx.host) then CB.hostGone(self, ("The link to %s was lost."):format(tostring(ctx.mateName)))
    elseif ctx.waitFrom and self.phase == "coopwait" and now() - ctx.waitFrom > CB.TURN_WAIT then
      CB.hostGone(self, ("%s's game stopped answering."):format(tostring(ctx.mateName)))
    end
  end
  return BA().update(self, dt)
end

-- the host left: the partner's battle ends here (what was played is kept), the reason on screen
function CB.hostGone(self, text)
  local ctx = self.coop
  if ctx.over then return end
  ctx.over = text or "The co-op battle ended."
  CB.stats.dropped = CB.stats.dropped + 1
  self.queue = {}
  self.cmd = nil
  self.result = "ended"
  ctx.banner = { text = ctx.over, at = now() }
  self.phase = "play"
  self.cur = nil
  self:push({ t = "coop_end" })
  self:push({ t = "finish" })
  CB.log("co-op: %s", tostring(ctx.over))
end

-- the partner's battle from co_go: myList = the members this player brings (its own save's)
function CB.partnerBattle(f, msg, hostPid, hostName, myList, data, onDone)
  local hostList = unpackAll(msg.host, data)
  if #hostList == 0 or #myList == 0 then return nil, "nobody to bring" end
  local list, owner = CB.order(hostList, myList)
  local ctx = { role = "partner", me = 2, host = hostPid, mate = hostPid, mateName = hostName, bid = msg.bid, owner = owner,
                mateModel = msg.model }
  local o = { party = list, autoKo = true, coop = ctx, seed = tonumber(msg.seed) }
  o.onDone = function(result, battle)
    CB.current = nil
    if not ctx.over then CB.send(ctx.host, { type = "co_bye", bid = ctx.bid, why = "over" }) end
    if onDone then onDone(result, battle, ctx) end
  end
  -- onlinebusy1: a + wild battle: the host's + row injected here too (ColoCoopWild), undone when it ends
  local battleId, plusRestore, plusSpec = tonumber(msg.battle), nil, nil
  if type(msg.plus) == "table" then
    local W = require("src.colosseum.online.ColoCoopWild")
    local pid, restore, specOrWhy = W.partnerInject(f, msg.plus)
    if not pid then return nil, specOrWhy end
    battleId, plusRestore, plusSpec = pid, restore, specOrWhy
    local userDone = o.onDone
    o.onDone = function(...)
      pcall(plusRestore)
      return userDone(...)
    end
  end
  local okN, b, err = pcall(BA().new, f, battleId, o)
  if not okN then if plusRestore then pcall(plusRestore) end error(b, 0) end
  if not b then if plusRestore then pcall(plusRestore) end return nil, err end
  ctx.copies = CB.addShadowCopies(b, 2)
  attach(b, ctx)
  pcall(function() local X1 = require("src.colosseum.plus.XpRate1"); X1.stamp(b, msg.xp, msg.xpMate) end) -- cpxp1: the rates the host uses (none = the original numbers)
  b.runTurn = partnerRunTurn
  b.update = partnerUpdate
  if plusSpec then require("src.colosseum.online.ColoCoopWild").dress(b, plusSpec, nil, "partner") end
  CB.current = b
  return b, ctx
end

function CB.partnerMsg(b, from, m)
  local ctx = b and b.coop
  if not (ctx and ctx.role == "partner" and from == ctx.host and m.bid == ctx.bid) then return false end
  if m.type == "co_turn" then
    if not ctx.over then partnerTake(b, m) end
  elseif m.type == "co_bye" and m.why ~= "over" then
    CB.hostGone(b, ("%s left the battle."):format(tostring(ctx.mateName)))
  elseif m.type == "co_ko" then
    require("src.colosseum.online.ColoCoopOwn").msg(b, m) -- onlinebusy1: the host's replacement pick
  end
  return true
end

-- ---- the HOST's gate: the story's battle waits while the team is asked -----------------------------
-- FieldBattle18.start builds its battle with BA.new: while ColoCoop11 offers a co-op battle that call
-- returns this gate instead; it stands in f.battle (update / draw / keys) until a mate JOINS (the co-op
-- battle replaces it) or nobody does (the story's own battle, made with the same opts, replaces it).
-- ask = { mates = { [pid] = name }, party = the host's members, data = ColoMonCodec data, model, name }
function CB.gate(f, battleId, opts, origNew, ask)
  CB.seq = (CB.seq or 0) + 1
  local g = { f = f, id = battleId, opts = opts, origNew = origNew, ask = ask, gate = true, t0 = now(), phase = "ask",
              stats = { turns = 0, lines = 0, motions = 0, drawMs = 0, poseMs = 0 }, log = {}, answers = {}, queue = {},
              bid = ("%d-%d-%d"):format(battleId or 0, math.floor(now() * 1000) % 1000000, CB.seq) }
  local n = 0
  for pid in pairs(ask.mates) do
    n = n + 1
    CB.send(pid, { type = "co_call", bid = g.bid, battle = battleId, name = ask.name, rm = ask.rm })
  end
  g.asked = n
  CB.stats.calls = CB.stats.calls + 1
  CB.gateNow = g
  CB.log("co-op: battle %s, asked %d team mate(s)", tostring(battleId), n)

  local function swap(b)
    if f.battle == g then f.battle = b end
    g.finished = true
    if CB.gateNow == g then CB.gateNow = nil end
  end
  function g.solo(why)
    if g.finished then return end
    for pid in pairs(ask.mates) do
      if g.answers[pid] ~= false then CB.send(pid, { type = "co_cancel", bid = g.bid, why = why or "solo" }) end
    end
    CB.stats.solo = CB.stats.solo + 1
    g.soloWhy = why
    local ok, b, err = pcall(origNew, f, battleId, opts)
    if ok and b and ask.after then pcall(ask.after, b, "solo") end -- onlinebusy1: a + wild battle's dressing (ColoCoopWild)
    if ok and b then swap(b); CB.log("co-op: battle %s alone (%s)", tostring(battleId), tostring(why))
    else
      g.finished = true
      if CB.gateNow == g then CB.gateNow = nil end
      pcall(function() require("src.colosseum.field.FieldBattle18").fail(f, ok and err or b) end)
    end
  end
  function g.join(pid, msg)
    if g.finished then return end
    local mate = { pid = pid, name = ask.mates[pid], packets = msg.party, model = msg.model, bid = g.bid, xp = msg.xp } -- cpxp1: xp
    local ok, b, ctx = pcall(CB.hostBattle, f, battleId, opts, origNew, mate, ask.party, ask.data)
    if not (ok and b) then
      CB.send(pid, { type = "co_cancel", bid = g.bid, why = "failed" })
      g.answers[pid] = false
      CB.log("co-op: the battle with %s failed: %s", tostring(mate.name), tostring(ok and ctx or b))
      return g.solo("failed")
    end
    CB.stats.joins = CB.stats.joins + 1
    if ask.after then pcall(ask.after, b, "coop") end -- onlinebusy1: a + wild battle's dressing (ColoCoopWild)
    CB.send(pid, { type = "co_go", bid = g.bid, battle = battleId, host = ctx.hostPackets, model = ask.model,
                   name = ask.name, seed = opts.seed, plus = ask.plusSpec,
                   xp = ctx.xpRate1, xpMate = msg.xp }) -- cpxp1: both players' EXP RATE (nil outside Heart of Orre)
    for other in pairs(ask.mates) do
      if other ~= pid and g.answers[other] ~= false then CB.send(other, { type = "co_full", bid = g.bid }) end
    end
    g.with = mate.name
    swap(b)
    CB.log("co-op: battle %s with %s", tostring(battleId), tostring(mate.name))
  end
  function g.update(_, dt)
    if g.finished then return end
    local left = 0
    for pid in pairs(ask.mates) do
      if g.answers[pid] == nil and CB.alive(pid) then left = left + 1 end
    end
    if left == 0 then return g.solo("nobody joined") end
    if now() - g.t0 > CB.JOIN_WAIT then return g.solo("no answer") end
  end
  function g.draw(_, L)
    local gr = love.graphics
    local v = L and L.view or { x = 0, y = 0, w = gr.getWidth(), h = gr.getHeight() }
    gr.setColor(0.03, 0.04, 0.07, 1); gr.rectangle("fill", v.x, v.y, v.w, v.h)
    local fh = math.max(14, math.floor(v.h / 24))
    CB.font = CB.font or {}
    CB.font[fh] = CB.font[fh] or gr.newFont(fh)
    gr.setFont(CB.font[fh])
    local secs = math.max(0, math.ceil(CB.JOIN_WAIT - (now() - g.t0)))
    local dots = ("."):rep(1 + math.floor((now() - g.t0) * 2) % 3)
    local lines = { "CO-OP BATTLE", ("Asking your team to join%s"):format(dots), ("%d s left"):format(secs), "", "B: battle alone" }
    local w = math.min(v.w - 32, fh * 22)
    local h = (#lines + 1) * (fh + 6)
    local x, y = v.x + (v.w - w) / 2, v.y + (v.h - h) / 2
    gr.setColor(0.05, 0.08, 0.1, 0.92); gr.rectangle("fill", x, y, w, h, 10, 10)
    gr.setColor(0.55, 0.7, 0.8, 0.9); gr.setLineWidth(2); gr.rectangle("line", x + 1, y + 1, w - 2, h - 2, 10, 10)
    for i, s in ipairs(lines) do
      gr.setColor(i == 1 and 1 or 1, i == 1 and 0.86 or 1, i == 1 and 0.35 or 1, 1)
      gr.printf(s, x, y + fh * 0.5 + (i - 1) * (fh + 6), w, "center")
    end
    gr.setColor(1, 1, 1, 1)
  end
  function g.keypressed(_, k) if Bk[k] then g.solo("battle alone") end return true end
  function g.gamepadpressed(_, b) if b == "b" then g.solo("battle alone") end return true end
  function g.touchpressed() return true end
  function g.hudLine() return ("co-op: asking the team (%d)"):format(g.asked) end
  function g.release() end
  return g
end

function CB.gateMsg(g, from, m)
  if not (g and not g.finished and m.bid == g.bid and g.ask.mates[from]) then return false end
  if m.type == "co_join" and g.answers[from] == nil then
    g.answers[from] = true
    g.join(from, m)
  elseif m.type == "co_no" then
    g.answers[from] = false
  end
  return true
end

return CB
