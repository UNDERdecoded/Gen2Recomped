-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SHINY ODDS FOR POKeMON COLOSSEUM (shiny round 1, user request: "a shiny pokemon setting in options
-- that lets users change the shiny rate like in our other ports").
--
-- THE DIAL is the other ports' (src/ui/OptionsMenu.lua SHINY ODDS, src/pokemon/Pokemon.lua
-- SHINY_ODDS): DEFAULT = the game's own rate and nothing added; 1/4096 .. 1/2 and ALWAYS = an EXTRA
-- roll the port takes after the game made the POKeMON. It is a row of Colosseum's OPTIONS
-- (ColoOptionsSettings, TEXT & GAMEPLAY page; colosseum_options.lua key shinyOdds, 0 = DEFAULT).
--
-- WHAT SHINY IS IN THIS GAME (start.dol, USA):
--   * 0x80125390: shiny = (pid >> 16) ^ (pid & 0xFFFF) ^ (OT id >> 16) ^ (OT id & 0xFFFF) < 8
--     (fields 0x6F personality, 0x75 the OT's id word: secret id high, trainer id low);
--   * 0x80124410 (mon, gender, nature, shiny, id word) re-rolls personalities until the gender and
--     nature hold and, shiny >= 0, the shininess equals it: shiny = 1 asks for a SHINY one (the
--     debug editor 0x800096B4 re-rolls with the old shininess to keep it). The game makes its
--     POKeMON with shiny = 0 (the starters, Ho-Oh, every trainer / Shadow POKeMON: 0x801F9F78).
-- So the roll makes a POKeMON shiny THE GAME'S WAY: its personality becomes one 0x80124410 would
-- accept with shiny = 1 for the same gender and nature, against the POKeMON's OT ids. Here that is
-- a direct search (M.shinyPid: the gender byte and pid % 25 kept, 2048 candidates) instead of the
-- 1-in-200000 blind loop. m.shiny is set as well - it is only the display's copy of the test (the
-- face / PC icon / model code reads it); the personality is the truth (a link / trade sends the
-- personality and the OT ids, ColoMonCodec, and the other side tests them: M.truth).
--
-- WHERE THE ROLL HAPPENS (the POKeMON the player can get):
--   * a SHADOW POKeMON in a story battle, when the battle is made (BattleApp.new, after Nature46
--     drew its personality): it is shiny in the battle (face, model, sparkle) and stays so when
--     snagged (Battle19.snagged copies the personality; the OT becomes the player, whose ids it was
--     made against) and after purification (the member is changed in place);
--   * the new game's two POKeMON (FieldParty.starters) and the script gifts (native 217, after the
--     randomizer's re-species): the game's constructor (online/ColoMake.ensure: personality, IVs,
--     ability, gender, OT) then the shiny personality;
--   * COLOSSEUM+: a wild POKeMON (one "-- shiny" line in plus/PlusBattle) and a gift
--     (plus/PlusField givePokemon, one "-- shiny" line);
--   * co-op: each player's own Shadow copy is rolled on that player's machine (ColoCoopBattle
--     addShadowCopies wrapped: the other player's copy shows the game's own personality);
--   * NOT rolled: trainers' ordinary POKeMON (not obtainable), Battle Mode's BATTLE NOW teams (trainer
--     rows), link opponents (their personality is their truth).
-- DEFAULT: nothing here runs - no personality, flag or OT changes; every wrapper returns the
-- original's result untouched.
--
-- No love.graphics here (battle/Shiny1Look draws). Hook lines (each "-- shiny"): field/FieldScripts
-- (install), ColoOptionsSettings (the row), FieldImport (Shiny1Import), plus/PlusBattle, plus/PlusField,
-- front/BattleMode5 (the look in Battle Mode).

local M = {}
M.stats = { rolls = 0, hits = 0, shadow = 0, gifts = 0, starters = 0, wild = 0, coop = 0, snags = 0, made = 0, failed = 0 }
M.OFF = os.getenv and os.getenv("COLOSHINY_OFF") ~= nil

local floor = math.floor
local okBit, bit = pcall(require, "bit")
local function bxor(a, b)
  if okBit then return bit.band(bit.bxor(a, b), 0xFFFF) end
  local r, p = 0, 1
  for _ = 1, 16 do
    local x, y = a % 2, b % 2
    if x ~= y then r = r + p end
    a, b, p = floor(a / 2), floor(b / 2), p * 2
  end
  return r
end
M.bxor = bxor

-- the other ports' list (one list everywhere)
local function oddsList()
  local ok, P = pcall(require, "src.pokemon.Pokemon")
  if ok and type(P) == "table" and type(P.SHINY_ODDS) == "table" then return P.SHINY_ODDS end
  return { 4096, 2048, 1024, 512, 256, 128, 64, 32, 16, 8, 4, 2, 1 }
end
M.oddsList = oddsList

local function str(s, ...)
  local ok, S = pcall(require, "src.core.Strings")
  if ok and S then
    local ok2, r = pcall(S, s, ...)
    if ok2 and type(r) == "string" then return r end
  end
  return select("#", ...) > 0 and s:format(...) or s
end

-- ---- the option row (ColoOptionsSettings, its "-- shiny" line) ---------------------------------
function M.label(v)
  v = tonumber(v) or 0
  if v < 1 then return str("DEFAULT") end
  if v <= 1 then return str("ALWAYS") end
  return str("1/%d", v)
end

function M.options(S)
  if not S or S.BY_ID.shinyOdds then return end
  local values, labels = { 0 }, { [0] = M.label(0) }
  for _, n in ipairs(oddsList()) do values[#values + 1] = n; labels[n] = M.label(n) end
  local e = { section = "TEXT & GAMEPLAY", id = "shinyOdds", label = str("SHINY ODDS"), values = values, labels = labels,
    works = true, note = "DEFAULT: the game's own rate. Others add an extra roll for the POKeMON you get (snags, gifts, + wild). ALWAYS: every one is shiny." }
  -- after the TEXT & GAMEPLAY rows (the hub shows a page's rows in this order)
  local at = #S.SCHEMA + 1
  for i, x in ipairs(S.SCHEMA) do if x.section == "TEXT & GAMEPLAY" then at = i + 1 end end
  table.insert(S.SCHEMA, at, e)
  for i, x in ipairs(S.SCHEMA) do x.order = i end
  S.BY_ID.shinyOdds = e
  S.DEFAULTS.shinyOdds = 0
end

-- nil (DEFAULT) or the denominator
function M.odds(doc)
  if M.OFF then return nil end
  if doc == nil then
    local ok, S = pcall(require, "src.colosseum.ColoOptionsSettings")
    if not ok then return nil end
    local ok2, d = pcall(S.doc)
    doc = ok2 and d or nil
  end
  local n = tonumber(doc and doc.shinyOdds)
  if not n or n < 1 then return nil end
  return floor(n)
end

local function lrand(a, b)
  local r = (love and love.math and love.math.random) or math.random
  return r(a, b)
end
M.rand = lrand

-- one roll at the dial's odds (never the battle's own random: lockstep battles stay in step)
function M.hit(odds, rand)
  if not odds then return false end
  M.stats.rolls = M.stats.rolls + 1
  rand = rand or M.rand
  local ok = odds <= 1 or rand(1, odds) == 1
  if ok then M.stats.hits = M.stats.hits + 1 end
  return ok
end

-- ---- the game's test, the shiny personality --------------------------------------------------
function M.truth(pid, tid, sid)
  if type(pid) ~= "number" or type(tid) ~= "number" then return false end
  local hi, lo = floor(pid / 65536) % 65536, pid % 65536
  return bxor(bxor(hi, lo), bxor(tid % 65536, (sid or 0) % 65536)) < 8
end

-- the member / battle POKeMON is shiny (the flag, else its personality against its OT)
function M.isShiny(m)
  if type(m) ~= "table" then return false end
  if m.shiny == true then return true end
  return false
end

-- a personality 0x80124410 accepts with shiny = 1 for pid0's gender (low byte) and nature (% 25)
-- against tid / sid; keep(pid) = an extra rule (nil = none). rand(a, b) picks among the candidates.
function M.shinyPid(pid0, tid, sid, rand, keep)
  pid0 = floor(tonumber(pid0) or 0) % 4294967296
  local tsv = bxor((tid or 0) % 65536, (sid or 0) % 65536)
  local low, nat = pid0 % 256, pid0 % 25
  local list = {}
  for x = 0, 255 do
    local lo = x * 256 + low
    for k = 0, 7 do
      local hi = bxor(bxor(lo, tsv), k)
      local pid = hi * 65536 + lo
      if pid % 25 == nat and (not keep or keep(pid)) then list[#list + 1] = pid end
    end
  end
  if #list == 0 then
    -- (never on a real id: ~82 candidates keep both) the gender alone
    for x = 0, 255 do
      local lo = x * 256 + low
      list[#list + 1] = bxor(lo, tsv) * 65536 + lo
    end
  end
  rand = rand or M.rand
  return list[rand(1, #list)]
end

-- make m (a member or a battle POKeMON with a personality) shiny against tid / sid
function M.makeShiny(m, tid, sid, rand)
  if type(m) ~= "table" or type(m.pid) ~= "number" then return false end
  local keep
  if m.species == 201 then
    local S17 = package.loaded["src.colosseum.field.FieldSummary17"]
    if S17 and S17.unownLetter then
      local l0 = S17.unownLetter(m.pid)
      keep = function(p) return S17.unownLetter(p) == l0 end
    end
  end
  m.pid = M.shinyPid(m.pid, tid, sid, rand, keep)
  m.shiny = true
  M.stats.made = M.stats.made + 1
  return true
end

-- the player's ids (FieldCard's trainer id, the port's secret id: ColoGen3.myIds)
function M.ids(f)
  local ok, ids = pcall(function() return require("src.colosseum.online.ColoGen3").myIds(f) end)
  if ok and type(ids) == "table" and type(ids.tid) == "number" then return ids end
  return nil
end

-- the game's constructor for a member that has no personality yet (ColoMake: the starters ask for a
-- male, Ho-Oh for its own OT 0x2740), with the cache's tables as ColoMake.ensureField loads them
function M.construct(f, m, ids)
  if m.pid ~= nil then return true end
  local CM = require("src.colosseum.online.ColoMake")
  local summary, starters, genders
  pcall(function()
    local s = f.cache:loadLua("data/generated/colosseum_summary.lua")
    summary = type(s) == "table" and s.species or nil
  end)
  pcall(function() starters = require("src.colosseum.field.FieldParty").data(f).starters end)
  pcall(function()
    local R41 = require("src.colosseum.Round41Import")
    genders = R41.genderMap(f.cache:loadLua(R41.PATH))
    if type(genders) == "table" and next(genders) == nil then genders = nil end
  end)
  local row = summary and summary[m.species]
  return CM.ensure(m, ids, 0, row and row.a, starters, genders and genders[m.species]) and true or false
end

-- a member the player just got (gift / starter / + gift): the roll; true when it became shiny
function M.rollMember(f, m, odds, rand)
  if type(m) ~= "table" or not m.species then return false end
  odds = odds or M.odds()
  if not odds or M.isShiny(m) then return false end
  if not M.hit(odds, rand) then return false end
  local ids = M.ids(f)
  if not ids then M.stats.failed = M.stats.failed + 1; return false end
  if m.pid == nil then
    local ok, made = pcall(M.construct, f, m, ids)
    if not (ok and made and m.pid) then M.stats.failed = M.stats.failed + 1; return false end
  end
  if m.otId == nil then m.otId, m.otSid = ids.tid, ids.sid end
  return M.makeShiny(m, m.otId, m.otSid or 0, rand)
end

-- a POKeMON on the foe's side that the player can take (Shadow / + wild): against the player's ids
function M.rollFoe(f, m, odds, rand, ids)
  if not odds or type(m) ~= "table" or type(m.pid) ~= "number" or M.isShiny(m) then return false end
  m.shiny1Base = m.shiny1Base or m.pid
  if not M.hit(odds, rand) then return false end
  ids = ids or M.ids(f)
  if not ids then M.stats.failed = M.stats.failed + 1; return false end
  M.makeShiny(m, ids.tid, ids.sid or 0, rand)
  m.shinyOt = { ids.tid, ids.sid or 0 }
  return true
end

local function unroll(m)
  if m.shiny1Base then m.pid = m.shiny1Base end
  if m.shinyOt then m.shiny, m.shinyOt = nil, nil end
end

-- ---- the seams ------------------------------------------------------------------------------
-- each module function is wrapped ONCE (a room load installs again; re-wrapping over another round's
-- later wrapper would grow the chain at every room)
local done = setmetatable({}, { __mode = "k" })
local function wrap(tbl, key, make)
  if type(tbl) ~= "table" then return end
  local cur = tbl[key]
  if type(cur) ~= "function" then return end
  done[tbl] = done[tbl] or {}
  if done[tbl][key] then return end
  done[tbl][key] = true
  tbl[key] = make(cur)
end
M._wrapped = done
M.wrap = wrap

-- native 217 (the room's natives table; wrapped once per table, outermost: after ColoRun's)
M._tables = setmetatable({}, { __mode = "k" })
function M.wrapNatives(scripts, t)
  if not t or M._tables[t] or type(t[217]) ~= "function" then return end
  M._tables[t] = true
  local o = t[217]
  t[217] = function(vm, th, a, recv)
    local r = o(vm, th, a, recv)
    local odds = M.odds()
    if odds and type(r) == "number" and r >= 0 then
      local shop = scripts.shop
      local m = shop and shop.st and shop.st.party and shop.st.party[r + 1]
      if m and M.rollMember(scripts.f, m, odds) then
        M.stats.gifts = M.stats.gifts + 1
        pcall(shop.save, shop)
      end
    end
    return r
  end
end

-- the new game's POKeMON: marked at FieldParty.starters (no trainer id yet), made at install
M._rolledLists = setmetatable({}, { __mode = "k" })
function M.ensureWraps()
  local okP, FP = pcall(require, "src.colosseum.field.FieldParty")
  if okP then
    wrap(FP, "starters", function(o) return function(field, ...)
      local list = o(field, ...)
      local odds = M.odds()
      if odds and type(list) == "table" then
        M._rolledLists[list] = true
        for _, m in ipairs(list) do if M.hit(odds) then m.shiny1Want = true end end
      end
      return list
    end end)
  end
  -- the randomizer's re-species keeps a shiny member shiny
  local okR, CR = pcall(require, "src.colosseum.runmodes.ColoRun")
  if okR then
    wrap(CR, "reSpecies", function(o) return function(f, m, sp)
      local n = o(f, m, sp)
      if n ~= m and type(n) == "table" and type(m) == "table" and (m.shiny or m.shiny1Want) then
        for _, k in ipairs({ "shiny", "shiny1Want", "otId", "otSid", "nature", "ivs", "evs", "ability", "metLevel", "made6" }) do
          if n[k] == nil then n[k] = m[k] end
        end
      end
      return n
    end end)
  end
  M.installBattle()
  -- a link / trade POKeMON: its own personality against its own OT decides (whatever the dial)
  local okC, C = pcall(require, "src.colosseum.online.ColoMonCodec")
  if okC then
    wrap(C, "unpack", function(o) return function(p, ...)
      local m, why = o(p, ...)
      if type(m) == "table" and type(m.pid) == "number" and type(m.otId) == "number" and M.truth(m.pid, m.otId, m.otSid) then
        m.shiny = true
      end
      return m, why
    end end)
  end
  -- co-op: each player's own Shadow copy is rolled on that player's machine
  local okB, CB = pcall(require, "src.colosseum.online.ColoCoopBattle")
  if okB then
    wrap(CB, "addShadowCopies", function(o) return function(app, players, ...)
      local n = o(app, players, ...)
      local odds = M.odds()
      if odds and app and app.b and app.b.sides and app.b.sides[2] then
        local me = (app.opts and app.opts.coop and app.opts.coop.me) or 1
        local ids
        for _, m in ipairs(app.b.sides[2].party) do
          if m.coopFor then
            if m.coopFor ~= me then unroll(m)
            elseif m.coopFor ~= 1 then
              unroll(m)
              ids = ids or M.ids(app.f)
              if M.rollFoe(app.f, m, odds, nil, ids) then M.stats.coop = M.stats.coop + 1 end
            end
          end
        end
      end
      return n
    end end)
  end
end

-- the battle: Shadow POKeMON rolled at BattleApp.new; the snag keeps it; the display flags
function M.installBattle()
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if okA then
    wrap(BA, "new", function(o) return function(f, battleId, opts, ...)
      local self, err = o(f, battleId, opts, ...)
      if not (self and self.b and self.b.sides) then return self, err end
      -- the shown shininess of members (the flag the roll / a link set)
      for k = 1, 2 do
        for _, m in ipairs(self.b.sides[k] and self.b.sides[k].party or {}) do
          local mem = m.src and m.src.member
          if mem and mem.shiny == true then m.shiny = true end
        end
      end
      local odds = M.odds()
      if odds then
        local ids
        for _, m in ipairs(self.b.sides[2] and self.b.sides[2].party or {}) do
          if m.shadowId and not (m.src and m.src.member) then
            ids = ids or M.ids(f)
            if M.rollFoe(f, m, odds, nil, ids) then M.stats.shadow = M.stats.shadow + 1 end
          end
        end
      end
      pcall(M.installLook)
      -- the scene's actors were made inside new (loadScene): a shiny one gets its look now
      pcall(function() require("src.colosseum.battle.Shiny1Look").dress(self) end)
      return self, err
    end end)
  end
  if okB then
    wrap(B19, "snagged", function(o) return function(self, m, item, ...)
      local r = o(self, m, item, ...)
      if m and m.shiny and m.shinyOt then
        local list = self.snaggedList
        local mem = list and list[#list]
        if mem then
          mem.pid = m.pid
          if mem.nature == nil then mem.nature = m.pid % 25 end
          if m.gender == 0 or m.gender == 1 then mem.gender = mem.gender or m.gender end
          mem.otId, mem.otSid = m.shinyOt[1], m.shinyOt[2]
          mem.shiny = true
          M.stats.snags = M.stats.snags + 1
          local shop = self.f and self.f.scripts and self.f.scripts.shop
          if shop then pcall(shop.save, shop) end
        end
      end
      return r
    end end)
  end
end

function M.installLook()
  local ok, L = pcall(require, "src.colosseum.battle.Shiny1Look")
  if ok and L then L.install() end
end
M.installDisplay = function() M.installBattle(); M.installLook() end

-- COLOSSEUM+ (plus/PlusBattle's "-- shiny" line): a wild battle's POKeMON
function M.wild(app)
  local odds = M.odds()
  if not (odds and app and app.b and app.b.sides and app.b.sides[2]) then return 0 end
  local n, ids = 0, nil
  for _, m in ipairs(app.b.sides[2].party or {}) do
    if not m.shadowId then
      ids = ids or M.ids(app.f)
      if type(m.pid) ~= "number" then
        -- (Nature46 off) the game's personality loop for the foe: any gender / nature, not shiny
        local ok, N46 = pcall(require, "src.colosseum.battle.Nature46")
        if ok then m.pid = N46.personality(function() return M.rand(0, 65535) end, -1, -1, nil, 0) end
      end
      if M.rollFoe(app.f, m, odds, nil, ids) then n = n + 1; M.stats.wild = M.stats.wild + 1 end
    end
  end
  return n
end

-- COLOSSEUM+ (plus/PlusField's "-- shiny" line): a + gift member before it joins
function M.plusGift(f, m)
  local odds = M.odds()
  if odds and M.rollMember(f, m, odds) then M.stats.gifts = M.stats.gifts + 1; return true end
  return false
end

-- field/FieldScripts' "-- shiny" line (every room's natives)
function M.install(scripts, t)
  if M.OFF then return end
  M.wrapNatives(scripts, t)
  M.ensureWraps()
  M.installLook()
  -- the new game's POKeMON marked at FieldParty.starters: now that the trainer card exists
  local shop, f = scripts and scripts.shop, scripts and scripts.f
  local party = shop and shop.st and shop.st.party
  -- a new game's party from FieldParty.apply (FieldShop.new runs before the first room installs
  -- this, so the starters wrap was not there yet): rolled once, here
  if type(party) == "table" and shop.partyFromDisc and not shop.loaded and not M._rolledLists[party] then
    M._rolledLists[party] = true
    local odds = M.odds()
    if odds then
      for _, m in ipairs(party) do if type(m) == "table" and not m.shiny and M.hit(odds) then m.shiny1Want = true end end
    end
  end
  local changed = false
  for _, m in ipairs(party or {}) do
    if type(m) == "table" and m.shiny1Want then
      m.shiny1Want = nil
      local made = false
      local ids = M.ids(f)
      if ids then
        if m.pid == nil then pcall(M.construct, f, m, ids) end
        if type(m.pid) == "number" then
          if m.otId == nil then m.otId, m.otSid = ids.tid, ids.sid end
          made = M.makeShiny(m, m.otId, m.otSid or 0)
        end
      end
      if made then M.stats.starters = M.stats.starters + 1 else M.stats.failed = M.stats.failed + 1 end
      changed = true
    end
  end
  if changed and shop.save then pcall(shop.save, shop) end
end

return M
