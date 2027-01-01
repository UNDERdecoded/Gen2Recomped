-- BATTLE UI INSIDE THE GAMECUBE GAMES (stage C of OPTIONS -> BATTLE UI,
-- docs/battle-style.md): a Pokemon Colosseum / Colosseum+ / XD battle drawn
-- with an imported Game Boy / GBA / DS game's battle screen.  -- battlestyle2
--
-- The HOST is Colosseum's battle (src/colosseum/battle/BattleApp + every
-- round's installs; XD's battles run on the same code): rules, AI, turns, the
-- lines it prints, sounds and music, the input and its menus' choices, the
-- in-battle party / bag / forget-a-move screens (those stay Colosseum's, as
-- every host's pushed screens stay the host's). Only the BATTLE SCREEN swaps:
-- the donor's backdrop and platforms, its POKeMON pictures (front / back,
-- shiny and gender where it has them), its healthboxes and bars, its text box
-- and font, its command menu (cursor on the host's choice) and move menu.
--
-- HOW, without touching the GameCube engine: a PUPPET BattleState (the 2D
-- engine's own screen object, src/battle/BattleState.lua) built on the
-- donor's data and never run -- no queue, no rules -- is fed Colosseum's
-- state every frame (who stands where, HP shown, status, the message being
-- typed, which menu is open and where its cursor is) and asked to DRAW, inside
-- the donor's scope (GameVersion answers the donor, its font and theme are in
-- force, "assets/generated/..." resolves into the donor's folder: the same
-- scope rules as src/battle/BattleStyle.lua). The picture is drawn on the
-- donor's own surface (160x144 / 240x160 / 256x192 + the touch strip) and
-- scaled into the battle's view, whole and centred.
--
-- THE PER-BATTLE CHECK (same rule as every other host): every POKeMON of both
-- parties must be one the donor draws (national number within its dex, a
-- front and a back picture). Colosseum numbers its POKeMON the GBA way (1-251
-- national, Hoenn from 277 in the cartridges' internal order), so past 251 the
-- species is matched by NAME to the donor's own names. A Game Boy donor has no
-- double battles, so a double battle with a Game Boy donor is OWN. Any miss:
-- that battle is drawn as OWN, logged once.
--
-- Where the setting lives: ColoOptionsSettings (Colosseum / Colosseum+ share
-- one document, XD keeps its own copy through Xd22Settings), row BATTLE UI in
-- TEXT & GAMEPLAY, value "own" or a donor version id.

local S2 = {}

S2.FAMILIES = { gb1 = true, gb2 = true, gba = true, ds4 = true, ds5 = true }
S2.HOSTS = { colosseum = true, xd = true }
S2.stats = { decided = 0, styled = 0, fallback = 0, draws = 0, errors = 0, delegated = 0 }
S2.ON = true

local function BS() return require("src.battle.BattleStyle") end
local function GV() return require("src.core.GameVersion") end

local function log(fmt, ...)
  local args = { ... }
  pcall(function() require("src.core.Logger").info("battle style 2D: " .. fmt, unpack(args)) end)
  S2.lastLog = (fmt):format(unpack(args))
end

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end
local function norm(s)
  if type(s) ~= "string" then return nil end
  return clean(s):upper():gsub("\195\169", "E"):gsub("\195\137", "E"):gsub("[%s%-%.'_]", "")
end
S2.norm = norm

-- ---------------------------------------------------------------------------
-- the host and the setting
-- ---------------------------------------------------------------------------

function S2.hostVersion()
  local v = GV().get()
  if v == "xd" then return "xd" end
  local X = package.loaded["src.xd.Xd22Settings"]
  if type(X) == "table" and X.active and X.active() then return "xd" end
  return "colosseum"
end

-- the 2D donors this GameCube game may borrow from (imported ones only)
function S2.choices(host)
  local out = {}
  local ok, list = pcall(BS().choices, host or S2.hostVersion())
  if not ok or type(list) ~= "table" then return out end
  for _, id in ipairs(list) do
    if S2.FAMILIES[BS().familyOf(id) or ""] then out[#out + 1] = id end
  end
  return out
end

-- the stored choice ("own" or a version id); doc = ColoOptionsSettings' document
function S2.setting(doc)
  if doc == nil then
    local ok, OS = pcall(require, "src.colosseum.ColoOptionsSettings")
    if ok then local ok2, d = pcall(OS.doc); doc = ok2 and d or nil end
  end
  local v = doc and doc.battleUi
  return type(v) == "string" and v or "own"
end

-- the donor this battle borrows from now, or nil (= OWN)
function S2.donor(doc)
  if not S2.ON then return nil end
  local d = S2.setting(doc)
  if d == "own" or d == "" then return nil end
  local fam = BS().familyOf(d)
  if not (fam and S2.FAMILIES[fam]) then return nil end
  if not BS().imported(d) then return nil end
  return d
end

-- ---------------------------------------------------------------------------
-- species: the host's number -> the national number -> the donor's key
-- ---------------------------------------------------------------------------

function S2.hostName(ba, sp)
  local d = ba and ba.d
  local row = d and d.party and d.party.species and d.party.species[sp]
  return row and d.common and clean(d.common[row.n]) or nil
end

-- the donor's national number for a host species (1-251 are national already)
function S2.national(ctx, ba, sp)
  sp = tonumber(sp)
  if not sp or sp < 1 then return nil end
  if sp <= 251 then return sp end
  if not ctx.natByName then
    local idx = {}
    for k, def in pairs(ctx.get("pokemon") or {}) do
      if type(def) == "table" then
        local n = tonumber(def.dex) or tonumber(def.nationalDex) or tonumber(def.national)
        if not n and type(k) == "number" then n = k end
        if not n and type(k) == "string" then n = tonumber(k:match("^SPECIES_(%d+)$") or "") end
        local nm = norm(def.name)
        if n and nm and nm ~= "" and (idx[nm] == nil or n < idx[nm]) then idx[nm] = n end
      end
    end
    ctx.natByName = idx
  end
  local nm = norm(S2.hostName(ba, sp))
  return nm and ctx.natByName[nm] or nil
end

function S2.canDraw(ctx, ba, m)
  local nat = S2.national(ctx, ba, m.species)
  if not nat then
    return false, ("species %s (%s) is not in %s"):format(tostring(m.species), tostring(S2.hostName(ba, m.species)), ctx.donor)
  end
  local ok, why = BS().canDraw(ctx, { species = "S", form = 0 }, { pokemon = { S = { dex = nat } } })
  if not ok then return false, why end
  return true, nil, nat
end

local function isDouble(ba)
  local s = ba.b and ba.b.sides
  if not s then return false end
  if ba.b.double then return true end
  return #(s[1].active or {}) > 1 or #(s[2].active or {}) > 1
end

-- the style this battle is drawn in (decided once, at its start)
function S2.decide(ba)
  S2.stats.decided = S2.stats.decided + 1
  local donor = S2.donor()
  if not donor then return nil end
  local ctx = BS().donorCtx(donor)
  local host = S2.hostVersion()
  if isDouble(ba) and (ctx.family == "gb1" or ctx.family == "gb2") then
    local why = "a Game Boy battle screen has no double battles"
    log("%s battle drawn as OWN, not %s: %s", host, donor, why)
    ba.battleStyleFallback = why
    S2.stats.fallback = S2.stats.fallback + 1
    return nil
  end
  for k = 1, 2 do
    for _, m in ipairs(ba.b.sides[k].party or {}) do
      local ok, why = S2.canDraw(ctx, ba, m)
      if not ok then
        log("%s battle drawn as OWN, not %s: %s", host, donor, tostring(why))
        ba.battleStyleFallback = why
        S2.stats.fallback = S2.stats.fallback + 1
        return nil
      end
    end
  end
  log("%s battle %s drawn in %s's style", host, tostring(ba.id), donor)
  S2.stats.styled = S2.stats.styled + 1
  return ctx
end

-- ---------------------------------------------------------------------------
-- the donor's data, as the puppet reads it
-- ---------------------------------------------------------------------------

local STATUS = { psn = "PSN", tox = "PSN", par = "PAR", slp = "SLP", brn = "BRN", frz = "FRZ" }
S2.STATUS = STATUS

-- the host's moves in the donor screen's shape (keyed by Colosseum's move id,
-- which is the GBA games' move number)
local function movesFor(ba)
  local d = ba.d
  local out = {}
  return setmetatable(out, { __index = function(t, id)
    local mv = d and d.battle and d.battle.moves and d.battle.moves[id]
    if type(mv) ~= "table" then return nil end
    local tname = BS().canonType(tonumber(mv.type) or 0) or "NORMAL"
    local name = ""
    pcall(function() name = clean(ba.ctx.moveName(id)) end)
    local row = { id = id, name = name:upper(), type = tname, typeId = BS().TYPE_ID[tname],
      pp = tonumber(mv.pp) or 0, power = tonumber(mv.power) or 0, accuracy = tonumber(mv.acc or mv.accuracy) or 0,
      category = ((tonumber(mv.power) or 0) == 0) and "STATUS" or nil }
    -- the hidden "????" (Battle20): its PP is drawn "--/--" (BattleStyle2DFx.dashPP)  -- battlestyle3
    if id == require("src.battle.BattleStyle2DFx").HIDDEN_MOVE then row.pp = require("src.battle.BattleStyle2DFx").PP_SENTINEL end
    rawset(t, id, row)
    if S2.DEBUG then log("move %s = %q", tostring(id), row.name) end
    return row
  end })
end

local function puppetData(ba, ctx, st)
  local hostShim = setmetatable({ moves = movesFor(ba) }, { __index = function(_, k) return ctx.get(k) end })
  local draw = BS().drawData(hostShim, ctx)
  -- the command menu's fourth entry is the HOST's (Colosseum's CALL / RUN)
  local consts
  return setmetatable({}, { __index = function(_, k)
    if k == "constants" then
      if not consts then
        local base = draw.constants
        consts = setmetatable({}, { __index = function(_, ck)
          local v = base[ck]
          if ck == "gen3BattleMenu" and type(v) == "table" and type(v.rows) == "table" and st.fourth then
            local r = {}
            for kk, vv in pairs(v) do r[kk] = vv end
            r.rows = { { v.rows[1][1], v.rows[1][2] }, { v.rows[2][1], st.fourth } }
            return r
          end
          return v
        end })
      end
      return consts
    end
    return draw[k]
  end, __newindex = function() end })
end

-- ---------------------------------------------------------------------------
-- the puppet
-- ---------------------------------------------------------------------------

local function newPuppet(ba, st)
  local BattleState = require("src.battle.BattleState")
  local p = setmetatable({}, BattleState)
  local save = { options = { battleAnimation = "off" }, party = {}, inventory = {}, pokedex = { seen = {}, caught = {} },
    player = { gender = "male", name = "WES" } }
  p.game = setmetatable({ data = st.data, save = save, battleStyle2D = true,
    stack = { top = function() return p end, push = function() end, pop = function() end } },
    { __index = function() return nil end })
  p.data = st.data
  p.battle = p
  p.sides = {
    { index = 1, battlers = {}, screens = {}, hazards = {}, tokens = {} },
    { index = 2, battlers = {}, screens = {}, hazards = {}, tokens = {} },
  }
  p.field = { weather = nil, tokens = {}, sides = p.sides }
  p.queue = {}
  p.phase = "messages"
  p.menuIndex, p.moveIndex, p.frame = 1, 1, 0
  p.kind = (ba.isWild or ba.xdWild or (ba.plusSpec and ba.plusSpec.kind == "wild") or (ba.opts and ba.opts.wild)) and "wild" or "trainer"
  p.double = isDouble(ba) or nil
  p.battleStyle2DPuppet = true
  -- the HOST's EXP into the level (battle/Battle19.expProgress)
  function p:expFraction(mon)
    local m = st.hostOf[mon or (self.player and self.player.mon)]
    if not m then return 0 end
    local ok, have, need = pcall(function() return require("src.colosseum.battle.Battle19").expProgress(m) end)
    if not ok or not have then return 0 end
    return math.max(0, math.min(1, have / math.max(1, need)))
  end
  function p:fxHidden(b) return b and b.hide2d and true or false end
  function p:choosingBattler() return st.chooser or self.player end
  -- round 3: the donor's move animations, ball, Shadow aura (BattleStyle2DFx)  -- battlestyle3
  local okF, errF = pcall(require("src.battle.BattleStyle2DFx").attach, st, ba, p)
  if not okF then log("fx attach failed: %s", tostring(errF)) end
  return p
end

-- the HP the screen shows: the bar being drained, else the first HP change
-- still queued (the rules apply a whole turn at once, the queue plays it out:
-- a POKeMON knocked out this turn stands until its own hit plays)  -- battlestyle3
function S2.shownHP(ba, m)
  if m.shown then return m.shown end
  for _, e in ipairs(ba.queue or {}) do
    if e.t == "hp" and e.mon == m and tonumber(e.from) then return tonumber(e.from) end
  end
  return m.hp or 0
end

-- the donor's mon for a host battler (kept; rebuilt when the species changes)
local function battlerFor(st, ba, m, isPlayer)
  local per = st.battlers[m]
  local nat = S2.national(st.ctx, ba, m.species)
  local key = tostring(nat) .. ":" .. tostring(m.shiny) .. ":" .. tostring(m.gender)
  if not (per and per.key == key) then
    local dkey = nat and BS().donorKey(st.ctx, nat)
    if dkey == nil then return nil end
    local moves = {}
    for i, s in ipairs(m.moves or {}) do moves[i] = { id = s.id, pp = s.pp, maxPP = s.max } end
    local mon = { species = dkey, level = m.level or 1, hp = m.hp or 1, stats = { hp = m.max or 1 },
      nickname = tostring(m.name or ""):upper(), moves = moves, shiny = (m.shiny or (m.src and m.src.shiny)) and true or false,
      gender = m.gender == 0 and "male" or (m.gender == 1 and "female" or "none"), status = STATUS[m.status or ""] }
    local BattleState = require("src.battle.BattleState")
    local Runtime = package.loaded["src.mods.Runtime"]
    local wants = Runtime and Runtime.wantsHook
    if wants then
      Runtime.wantsHook = function(name, ...) if name == "pokemon.sprite" then return false end; return wants(name, ...) end
    end
    local ok, b = pcall(BattleState.makeBattler, st.data, mon, isPlayer, nil)
    if wants then Runtime.wantsHook = wants end
    if not ok then log("no donor picture for %s: %s", tostring(m.name), tostring(b)); return nil end
    per = { key = key, b = b, mon = mon }
    st.battlers[m] = per
    st.hostOf[mon] = m
  end
  -- what the host shows right now
  local b, mon = per.b, per.mon
  local hp = math.floor(S2.shownHP(ba, m) + 0.5) -- battlestyle3: a queued hit not played yet
  mon.hp, mon.level, mon.stats.hp = math.max(0, hp), m.level or mon.level, m.max or mon.stats.hp
  mon.status = STATUS[m.status or ""]
  mon.nickname = tostring(m.name or mon.nickname):upper()
  b.name = mon.nickname
  b.shownHP, b.shownStatus = mon.hp, mon.status
  for i, s in ipairs(m.moves or {}) do
    mon.moves[i] = mon.moves[i] or {}
    mon.moves[i].id, mon.moves[i].pp, mon.moves[i].maxPP = s.id, s.pp, s.max
  end
  for i = #(m.moves or {}) + 1, #mon.moves do mon.moves[i] = nil end
  b.curMoves = mon.moves
  return b
end

-- wrap the host's line to the donor's box (two lines a page)
local function wrapLines(text, width)
  local Font = require("src.render.Font")
  local function w(s)
    local ok, n = pcall(Font.width, s)
    if ok and type(n) == "number" then return n end
    return #s * 6
  end
  local out = {}
  for para in (text .. "\n"):gmatch("(.-)\n") do
    local line = ""
    for word in para:gmatch("%S+") do
      local try = line == "" and word or (line .. " " .. word)
      if line ~= "" and w(try) > width then out[#out + 1] = line; line = word else line = try end
    end
    out[#out + 1] = line
  end
  while #out > 0 and out[#out] == "" do out[#out] = nil end
  return out
end
S2._wrap = wrapLines

local LINE_W = { gb1 = 144, gb2 = 144, gba = 208, ds4 = 224, ds5 = 224 }

-- ---------------------------------------------------------------------------
-- the scope (the donor's presentation in force) and the frame
-- ---------------------------------------------------------------------------

local function inScope(st, fn, ...)
  local Font = require("src.render.Font")
  local Assets = require("src.render.Assets")
  local Strings = require("src.core.Strings")
  local V = GV()
  local saved = { version = V.current, font = Font.captureState(), resolve = Assets.resolve, lookup = Strings.lookup }
  V.current = st.ctx.donor
  BS().ensureLook(st)
  Font.restoreState(st.ctx.fontSnap)
  local HT = require("src.render.HudTiles") -- battleui1: this donor's own HUD tiles (the last donor's stayed)
  saved.hud = HT.captureState()
  st.hudSnap = st.hudSnap or { font = st.data and st.data.font or st.ctx.get and st.ctx.get("font") or nil }
  HT.restoreState(st.hudSnap)
  local Theme = require("src.ui.Theme")
  local themeSaved = {}
  for k, v in pairs(st.ctx.themeSnap or {}) do themeSaved[k] = Theme[k]; Theme[k] = v end
  local prefix, inner, known = st.prefix, saved.resolve, st.knownPaths
  Assets.resolve = function(path)
    if type(path) == "string" and path:sub(1, 17) == "assets/generated/" then
      local hit = known[path]
      if hit == nil then
        hit = BS().exists(prefix .. path) and (prefix .. path) or false
        known[path] = hit
      end
      if hit then return inner(hit) end
    end
    return inner(path)
  end
  -- the fourth command is the host's (CALL / RUN)
  local four = st.fourth
  if four then
    Strings.lookup = function(source, ...)
      if source == "RUN" then return four end
      return saved.lookup(source, ...)
    end
  end
  -- the donor's backdrop by its own numbers: the plain field
  local G4B = package.loaded["src.battle.Gen4Battle"]
  local savedBg = G4B and G4B.backgroundFor
  if savedBg then G4B.backgroundFor = function() return "plain" end end
  -- the DS screens hide a Pokemon through battlerHidden (the shared pic layer
  -- of the older screens asks fxHidden): a blink / a faint of the host's
  local savedHid = G4B and G4B.battlerHidden
  if savedHid then
    G4B.battlerHidden = function(battle, battler, ...)
      if battler and battler.hide2d then return true end
      return savedHid(battle, battler, ...)
    end
  end
  -- round 3: the hidden "????" moves' PP reads "--/--"; a snag's ball in the Snag Machine's colours  -- battlestyle3
  local Fx = require("src.battle.BattleStyle2DFx")
  local fDraw, fWidth = Font.draw, Font.width
  Font.draw = function(text, ...) return fDraw(Fx.dashPP(text), ...) end
  Font.width = function(text, ...) return fWidth(Fx.dashPP(text), ...) end
  local G3B = package.loaded["src.battle.Gen3Battle"]
  local savedBall3, savedBall4 = G3B and G3B.drawBall, G4B and G4B.drawThrownBall
  local wrapBall = st.fx and st.fx.ball and st.fx.ball.snag and st.fx.wrapBall
  if wrapBall then
    if savedBall3 then G3B.drawBall = wrapBall(savedBall3) end
    if savedBall4 then G4B.drawThrownBall = wrapBall(savedBall4) end
  end
  local res = { pcall(fn, ...) }
  if wrapBall then
    if savedBall3 then G3B.drawBall = savedBall3 end
    if savedBall4 then G4B.drawThrownBall = savedBall4 end
  end
  Font.draw, Font.width = fDraw, fWidth
  if savedHid then G4B.battlerHidden = savedHid end
  if savedBg then G4B.backgroundFor = savedBg end
  Strings.lookup = saved.lookup
  Assets.resolve = saved.resolve
  for k, v in pairs(themeSaved) do Theme[k] = v end
  Font.restoreState(saved.font)
  st.hudSnap = HT.captureState()
  HT.restoreState(saved.hud)
  V.current = saved.version
  if not res[1] then error(res[2], 0) end
  return unpack(res, 2, table.maxn(res))
end
S2._scope = inScope

-- the host's state -> the puppet
function S2.sync(ba, st, dt)
  local p = st.puppet
  p.frame = p.frame + 1
  st.t = (st.t or 0) + (dt or 0)
  local BattleState = require("src.battle.BattleState")
  local POS = BattleState.POS
  local placed = {}
  for k = 1, 2 do
    local side = ba.b.sides[k]
    for i = 1, 2 do
      local m = side.active and side.active[i]
      local a = m and ba.actors and ba.actors[m]
      -- battlestyle3: once a POKeMON has come out it stays on the 2D field while the host hides its
      -- model for a camera shot (XD's move sequences hide the other side's model); it leaves by
      -- the rules (fainted, caught, switched out of `active`) or the donor's ball holds it
      st.seenOut = st.seenOut or setmetatable({}, { __mode = "k" })
      if m and a and not a.hidden then st.seenOut[m] = true end
      local show = m and (a ~= nil or st.seenOut[m]) and (not (a and a.hidden) or require("src.battle.BattleStyle2DFx").holdsMon(st, m, ba)
        or (st.seenOut[m] and not m.caught and not require("src.battle.BattleStyle2DFx").snagHidden(ba, m)))
      if m and st.seenOut[m] and not show and not st.loggedGone then
        st.loggedGone = true
        log("a POKeMON that was out is off the 2D field: actor %s hidden %s caught %s", tostring(a ~= nil), tostring(a and a.hidden), tostring(m.caught))
      end
      local b = show and battlerFor(st, ba, m, k == 1) or nil
      if b then
        b.hide2d = false
        local fading = a and a.fading
        if fading and fading > 0.5 then b.hide2d = true end
        -- FAINTED: off the field once its HP bar has run out (some rounds keep
        -- the 3D model up for its fall; the 2D screens take the picture away)
        local cur = ba.cur
        if S2.shownHP(ba, m) <= 0 and not (cur and cur.t == "hp" and cur.mon == m) then -- battlestyle3: shown HP, not the rules' HP
          b.hide2d = true
          -- ...and its healthbox with it, once its faint has played
          if not (cur and (cur.t == "faint" or cur.t == "motion") and cur.mon == m) then
            b = nil
            if not st.loggedFaint then st.loggedFaint = true; log("off the 2D field at 0 HP (now %s, rules' HP %s)", tostring(cur and cur.t), tostring(m.hp)) end
          end
        end
        if b then placed[b] = m end
      end
      local pos = (k == 1) and (i == 1 and POS.PLAYER_LEFT or POS.PLAYER_RIGHT) or (i == 1 and POS.OPPONENT_LEFT or POS.OPPONENT_RIGHT)
      p:placeBattler(pos, b)
    end
  end
  st.placed = placed
  -- a hit blinks the Pokemon that took it (the 2D games' damage blink)
  local e = ba.cur
  for b, m in pairs(placed) do
    if e and e.t == "motion" and e.mon == m and e.t0 and e.motion == "damage" then
      local age = (ba.t or 0) - e.t0
      if age < 0.6 and math.floor(age * 12) % 2 == 0 then b.hide2d = true end
    end
  end
  -- the message being typed, or the menus
  local c = ba.cmd
  st.chooser = nil
  if ba.phase == "command" and c and (c.stage == "cmd" or c.stage == "move" or c.stage == "target") then
    st.chooser = c.mon and st.battlers[c.mon] and st.battlers[c.mon].b or p.player
    if c.stage == "cmd" then
      p.phase = "menu"
      p.menuIndex = math.max(1, math.min(4, c.sel or 1))
    else
      p.phase = "moveSelect"
      p.moveIndex = (c.stage == "target" and c.move) or c.sel or 1
      if c.stage == "target" then
        local t = c.foes and c.foes[c.sel]
        local tb = t and st.battlers[t] and st.battlers[t].b
        if tb and math.floor((st.t or 0) * 4) % 2 == 0 then tb.hide2d = true end
      end
    end
    -- no line left typed under the menu (the 2D screen draws the message
    -- strip first and the menu over it)
    p.current, p.shown, p.lines, p.codes, p.total, p.charIndex = nil, {}, {}, {}, 0, 0
    st.msgText, st.msgLineKey = nil, nil
  else
    p.phase = "messages"
    local m = ba.msg
    local text = m and m.text or ""
    if text ~= st.msgText then
      st.msgText = text
      st.msgLines = inScope(st, wrapLines, text, LINE_W[st.ctx.family] or 208)
      st.msgLineKey = nil
    end
    local shown = m and (m.full and #text or math.floor((m.t or 0) * (require("src.colosseum.battle.BattleApp").TYPE_SPEED or 50))) or 0
    -- which two lines are up, and how much of the last is typed
    local lines = st.msgLines or {}
    local used, last, typed = 0, 0, 0
    for i, ln in ipairs(lines) do
      local n = #ln + 1
      if shown > used then last = i; typed = math.min(#ln, shown - used) end
      used = used + n
    end
    local first = math.max(1, last - 1)
    local key = table.concat({ first, last, typed }, ":")
    if key ~= st.msgLineKey then
      st.msgLineKey = key
      if last == 0 then
        p.current, p.shown, p.lines = nil, {}, {}
      else
        local visible = {}
        for i = first, last do visible[#visible + 1] = (i == last) and lines[i]:sub(1, typed) or lines[i] end
        inScope(st, function()
          p:startMessage({ text = table.concat(visible, "\n") })
          -- every glyph up: the typing is the host's (its own speed)
          local Font = require("src.render.Font")
          p.shown = {}
          for i, ln in ipairs(visible) do p.shown[i] = Font.encode(ln) end
          p.lineIndex, p.charIndex, p.scrollPx = #visible, p.total, nil
          p.msgWaiting = (m and m.full) and true or nil
        end)
      end
    end
  end
  -- round 3: the donor's move / ball timelines (silent)  -- battlestyle3
  do
    local Fx = require("src.battle.BattleStyle2DFx")
    local okT, errT = pcall(inScope, st, Fx._muted, Fx.tick, st, dt)
    if not okT and not st.tickErr then st.tickErr = true; log("fx tick: %s", tostring(errT)) end
  end
  -- picture animations
  for _, per in pairs(st.battlers) do
    local b = per.b
    if b.picAnim and b.picAnim.update then pcall(b.picAnim.update, b.picAnim, dt or 0) end
    if b.monAnim and b.monAnim.update then pcall(b.monAnim.update, b.monAnim, dt or 0) end
  end
end

function S2.attach(ba, ctx)
  local st = { ctx = ctx, prefix = BS().prefixOf(ctx.donor) or "", knownPaths = {},
    battlers = setmetatable({}, { __mode = "k" }), hostOf = setmetatable({}, { __mode = "k" }) }
  -- the host's fourth command, in the donor's words when it has them
  pcall(function()
    local w = clean(ba.d.common[(ba.TEXT and ba.TEXT.CALL) or 320] or "")
    if w ~= "" then st.fourth = w:upper() end
  end)
  st.data = puppetData(ba, ctx, st)
  st.draw = st.data
  local ok, p = pcall(inScope, st, newPuppet, ba, st)
  if not ok then log("puppet failed: %s", tostring(p)); return nil end
  st.puppet = p
  ba.battleStyle2D = st
  return st
end

-- is Colosseum's own screen needed now? (its party / bag / forget screens)
function S2.delegates(ba)
  local c = ba.cmd
  if ba.ko or ba.forget then return true end
  if c and c.stage and c.stage ~= "cmd" and c.stage ~= "move" and c.stage ~= "target" then return true end
  return false
end

-- the surface the donor draws on
function S2.surface(st)
  local p = st.puppet
  local w, h = inScope(st, p.uiSize, p)
  return math.max(16, w or 240), math.max(16, h or 160)
end

function S2.draw(ba, L, orig)
  local st = ba.battleStyle2D
  if not st or S2.delegates(ba) then
    S2.stats.delegated = S2.stats.delegated + 1
    return orig(ba, L)
  end
  local now = love.timer.getTime()
  local dt = st.lastT and math.min(0.1, now - st.lastT) or 0
  st.lastT = now
  local ok, err = pcall(function()
    S2.sync(ba, st, dt)
    local w, h = S2.surface(st)
    if not st.canvas or st.canvas:getWidth() ~= w or st.canvas:getHeight() ~= h then
      st.canvas = love.graphics.newCanvas(w, h)
      st.canvas:setFilter("nearest", "nearest")
    end
    local g = love.graphics
    g.push("all")
    g.setCanvas(st.canvas)
    g.origin()
    g.clear(0, 0, 0, 1)
    g.setColor(1, 1, 1, 1)
    inScope(st, function()
      local p = st.puppet
      local G4B = require("src.battle.Gen4Battle")
      if p:gen4Layout() then G4B.draw(p) else p:draw() end
      pcall(require("src.battle.BattleStyle2DFx").overlay, st) -- battlestyle3: Hyper / Reverse Mode tags
    end)
    g.pop()
    local v = L and L.view or { x = 0, y = 0, w = g.getWidth(), h = g.getHeight() }
    local s = math.min(v.w / w, v.h / h)
    if s >= 1 then s = math.max(1, math.floor(s * 4) / 4) end
    g.setColor(0, 0, 0, 1)
    g.rectangle("fill", v.x, v.y, v.w, v.h)
    g.setColor(1, 1, 1, 1)
    local ox, oy = math.floor(v.x + (v.w - w * s) / 2), math.floor(v.y + (v.h - h * s) / 2)
    g.draw(st.canvas, ox, oy, 0, s, s)
    st.rect = { x = ox, y = oy, s = s, w = w, h = h }
  end)
  S2.stats.draws = S2.stats.draws + 1
  do -- battlestyle3: the styled frame's own cost (phone measurement)
    local ms = (love.timer.getTime() - now) * 1000
    S2.stats.drawMs = (S2.stats.drawMs or 0) + ms
    S2.stats.drawMax = math.max(S2.stats.drawMax or 0, ms)
  end
  if not ok then
    S2.stats.errors = S2.stats.errors + 1
    st.errors = (st.errors or 0) + 1
    if st.errors == 1 then log("donor draw raised (%s)", tostring(err)) end
    if st.errors >= 3 then
      log("battle back to its OWN style: the donor's draw kept raising")
      ba.battleStyle2D = nil
      ba.battleStyleFallback = "the donor's draw kept raising"
    end
    love.graphics.setCanvas()
    return orig(ba, L)
  end
end

-- the d-pad on the command menu walks the DONOR's layout (the DS's FIGHT row
-- over BAG / RUN / POKeMON); everything else is the host's own input
local DS_MOVE = {
  [1] = { down = 2, left = 1, right = 1, up = 1 },
  [2] = { up = 1, right = 4, left = 2, down = 2 },
  [4] = { up = 1, left = 2, right = 3, down = 4 },
  [3] = { up = 1, left = 4, right = 3, down = 3 },
}
function S2.keypressed(ba, key, orig)
  local st = ba.battleStyle2D
  local c = ba.cmd
  if st and ba.phase == "command" and c and c.stage == "cmd" and (st.ctx.family == "ds4" or st.ctx.family == "ds5") then
    local dir = ({ up = "up", w = "up", down = "down", s = "down", left = "left", a = "left", right = "right", d = "right" })[key]
    if dir then
      local to = (DS_MOVE[c.sel or 1] or {})[dir] or c.sel
      if to ~= c.sel then c.sel = to; c.note = nil; pcall(ba.sound, ba, ba.WIN.CMD, "move") end
      return true
    end
  end
  return orig(ba, key)
end

-- a tap on the DS donor's touch strip picks that button (else: A, as before)
function S2.touchpressed(ba, orig, id, x, y, ...)
  local st = ba.battleStyle2D
  local c = ba.cmd
  if st and st.rect and ba.phase == "command" and c and c.stage == "cmd" and type(x) == "number" then
    local r = st.rect
    local sx, sy = (x - r.x) / r.s, (y - r.y) / r.s
    local w, h = r.w, r.h
    if sx >= 0 and sy >= 0 and sx < w and sy < h and (st.ctx.family == "ds4" or st.ctx.family == "ds5") and sy >= h - 56 then
      local ly = sy - (h - 56)
      local pick
      if ly < 28 then pick = 1 elseif sx < w / 3 then pick = 2 elseif sx < 2 * w / 3 then pick = 4 else pick = 3 end
      c.sel = pick
    end
  end
  return orig(ba, id, x, y, ...)
end

-- decide + attach on a battle's first update (every battle passes here: the
-- story's BattleApp.new, COLOSSEUM+'s PlusBattle, XD's XdBattle.new, which
-- builds its table without BattleApp.new and sets its own draw)
function S2.begin(ba)
  if ba._bs2Decided then return end
  ba._bs2Decided = true
  if type(ba.b) ~= "table" or (ba.f and ba.f.battleStyle3D) then return end
  local okD, ctx = pcall(S2.decide, ba)
  if okD and ctx then
    local okA, err = pcall(S2.attach, ba, ctx)
    if not okA then log("attach failed: %s", tostring(err)) end
  elseif not okD then
    log("decide failed: %s", tostring(ctx))
  end
  if ba.battleStyle2D then
    -- round 3: the ball the host throws (its item id) for the donor's throw  -- battlestyle3
    pcall(function()
      local B19 = require("src.colosseum.battle.Battle19")
      if B19.doBall and not B19._bs2Ball then
        B19._bs2Ball = true
        local oBall = B19.doBall
        B19.doBall = function(self, ch, ...) if type(ch) == "table" then self.bs2BallItem = ch.item end; return oBall(self, ch, ...) end
      end
    end)
    -- the whole screen, ahead of every round's draw wrappers: an instance
    -- field (FieldBattle18's hook calls b:draw(L) on this table); the
    -- originals are whatever this battle had (XD's own draw included)
    local cls = getmetatable(ba) or {}
    local oDraw = rawget(ba, "draw") or cls.draw
    local oKey = rawget(ba, "keypressed") or cls.keypressed
    local oTouch = rawget(ba, "touchpressed") or cls.touchpressed
    ba.draw = function(self, L) return S2.draw(self, L, oDraw) end
    ba.keypressed = function(self, key) return S2.keypressed(self, key, oKey) end
    ba.touchpressed = function(self, ...) return S2.touchpressed(self, oTouch, ...) end
  end
end

-- installed once from the end of src/colosseum/battle/BattleApp.lua
function S2.install(BA)
  if BA._battleStyle2D then return end
  BA._battleStyle2D = true
  local oUpdate = BA.update
  BA.update = function(self, ...)
    if not self._bs2Decided then pcall(S2.begin, self) end
    return oUpdate(self, ...)
  end
  -- round 3: each event the host starts, for the donor's move animations and ball  -- battlestyle3
  local oNext = BA.next
  BA.next = function(self, ...)
    local r = oNext(self, ...)
    if self.battleStyle2D and self.cur then pcall(require("src.battle.BattleStyle2DFx").onEvent, self, self.cur) end
    return r
  end
end

-- ---------------------------------------------------------------------------
-- OPTIONS -> BATTLE UI (ColoOptionsSettings' TEXT & GAMEPLAY page)
-- ---------------------------------------------------------------------------

function S2.label(v)
  if v == nil or v == "own" then return "OWN" end
  local ok, info = pcall(function() return GV().info(v) end)
  info = ok and info or {}
  local name = tostring(info.displayName or info.name or v):gsub("^Pok%S* ", "")
  return name:upper()
end

-- the row's values: "own" + the imported 2D games (refreshed in place)
function S2.refreshValues(e)
  local list = { "own" }
  local labels = { own = "OWN" }
  for _, id in ipairs(S2.choices()) do list[#list + 1] = id; labels[id] = S2.label(id) end
  for i = #e.values, 1, -1 do e.values[i] = nil end
  for i, v in ipairs(list) do e.values[i] = v end
  e.labels = labels
end

function S2.options(S)
  if not S or S.BY_ID.battleUi then return end
  local e = { section = "TEXT & GAMEPLAY", id = "battleUi", label = "BATTLE UI", values = { "own" }, labels = { own = "OWN" },
    works = true, note = "Battles drawn with another imported game's battle screen (Emerald, Platinum, Black, Crystal ...). The battle itself stays this game's. A battle with a POKeMON the other game cannot draw (or a double battle on a Game Boy screen) is drawn as OWN." }
  -- on the TEXT & GAMEPLAY page, before SHINY ODDS (that row stays the page's last)
  local at
  for i, x in ipairs(S.SCHEMA) do if x.section == "TEXT & GAMEPLAY" then at = i end end
  if at and S.SCHEMA[at].id ~= "shinyOdds" then at = at + 1 end
  table.insert(S.SCHEMA, at or (#S.SCHEMA + 1), e)
  for i, x in ipairs(S.SCHEMA) do x.order = i end
  S.BY_ID.battleUi = e
  S.DEFAULTS.battleUi = "own"
  -- the imported games are only known at run time: refresh before the
  -- document is read or the row is stepped, and keep a stored donor that is
  -- simply not imported right now (it reads as OWN at battle time)
  local oNorm, oStep, oLabel = S.normalize, S.step, S.label
  S.normalize = function(doc)
    pcall(S2.refreshValues, e)
    local d = oNorm(doc)
    if type(doc) == "table" and type(doc.battleUi) == "string" and doc.battleUi ~= "" then d.battleUi = doc.battleUi end
    return d
  end
  S.step = function(doc, id, dir)
    if id == "battleUi" then
      pcall(S2.refreshValues, e)
      local cur = S.get(doc, id)
      local found = false
      for _, x in ipairs(e.values) do if x == cur then found = true end end
      if not found then doc.battleUi = "own" end
      -- a donor change is a new look: nothing of the old one is kept
      pcall(function() BS()._ctx = {} end)
    end
    return oStep(doc, id, dir)
  end
  S.label = function(id, v)
    if id == "battleUi" then return S2.label(v) end
    return oLabel(id, v)
  end
end

return S2
