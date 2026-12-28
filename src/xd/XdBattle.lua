-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: A BATTLE ON THE COLOSSEUM BATTLE ENGINE (round 4, first step).
--
-- Native 42.16 (battle id, ...) starts battle `id` of XD's battle table
-- (XdBattleImport: xd_battle4.lua). This adapter gives the Colosseum battle
-- (battle/BattleApp + BattleRules: turns, damage, the AI, the motions, the
-- windows) XD's data in the shapes it reads:
--   * the sides: the battle row's { deck, trainer } pairs; deck 0 = the
--     player's own party (XdState.party: the new game's POKeMON from start.dol,
--     XdBattleImport.starter); the foe = the first pair naming a deck. A
--     battle-sim battle (row kind 0x0F, RECONSTRUCTED: the sim's rows) gives the
--     player the deck's "_p" trainer (the one before the foe, whose debug name
--     ends "_p": the sim deck pairs each foe with the trainer before it)
--   * species base stats / types, moves, the type chart (XD's common_rel)
--   * the POKeMON models (start.dol's species -> model rows) with XD's .pkx
--     motion rows; the trainers' battle models (the rows before them)
--   * the battle lines: XD's fight table; the engine asks for Colosseum's
--     line ids, FIGHT_IDS maps them to XD's (the same lines, matched by their
--     text on the two discs: the ids are the games' own numbers)
--   * the stage: the battle field row's "_bf" archive when known, else the
--     room's own "<room>_bf" / its area's (RECONSTRUCTED)
-- What is not XD's yet: the battle camera / intro (Colosseum's), Shadow
-- POKeMON, Reverse Mode, the Snag Machine, XD's battle windows (Colosseum's
-- layout over XD's texts), items in battle, EXP.

local XB = {}

XB.PATH = "data/generated/xd_battle4.lua"
XB.SIM_KIND = 0x0F
XB.WON, XB.LOST = 2, 3
-- Colosseum fight line id -> XD fight line id (same text on both discs)
XB.FIGHT_IDS = {
  [30014] = 20015, [30019] = 20020, [30023] = 20024, [30024] = 20025, [30028] = 20026, [30029] = 20027,
  [30034] = 20032, [30036] = 20034, [30039] = 20037, [30040] = 20038, [30042] = 20040, [30044] = 20042,
  [30046] = 20044, [30050] = 20048, [30052] = 20050, [30056] = 20054, [30057] = 20055, [30060] = 20056,
  [30061] = 20057, [30062] = 20058, [30063] = 20059, [30069] = 20065, [30100] = 20095, [30108] = 20103,
  [30109] = 20104, [30246] = 20239, [30247] = 20240, [30248] = 20241, [30249] = 20242, [30251] = 20244,
  [30257] = 20250, [30262] = 20255, [30263] = 20256, [30268] = 20258, [30279] = 20265, [30280] = 20266,
  [30318] = 20302, [30323] = 20307, [30324] = 20308, [30326] = 20310, [30329] = 20313, [30330] = 20314,
  [30349] = 20333, [30402] = 20385, [30465] = 20429,
}
-- xd7: the Snag / call lines (Battle19's ids -> XD's, matched by meaning: the Snag ball's throw,
-- the catch, the four shake results in Gen 3's order, not a Shadow, the CALL and its answer)
for k, v in pairs({ [30467] = 20441, [30495] = 20448, [30496] = 20444, [30489] = 20445, [30490] = 20446, [30488] = 20447,
  [30466] = 20481, [30468] = 20432, [30470] = 20434, [30471] = 20435, [30474] = 20496 }) do XB.FIGHT_IDS[k] = v end -- xd7
XB.FIGHT_IDS[30017] = XB.FIGHT_IDS[30017] or 20018 -- cpfix1: "<0x10> makes GROUND moves miss with <0x1B>!" (LEVITATE; same text on both discs)
-- xdrules1: the lines of the move effects now ruled in XD battles (battle/Turns2, Weather1's rules, battle/Effects3), matched
-- by their text on the two discs (Colosseum fight.lua 30xxx = XD fight_common 20xxx; XD moved "raised SP. DEF!" to 20460)
for k, v in pairs({ [30015] = 20016, [30031] = 20029, [30032] = 20030, [30033] = 20031, [30037] = 20035, [30039] = 20037,
  [30043] = 20041, [30053] = 20051, [30055] = 20053, [30064] = 20060, [30065] = 20061, [30066] = 20062, [30068] = 20064,
  [30070] = 20066, [30071] = 20067, [30072] = 20460, [30074] = 20069, [30076] = 20071, [30077] = 20072, [30078] = 20073,
  [30080] = 20075, [30089] = 20084, [30090] = 20085, [30091] = 20086, [30092] = 20087, [30093] = 20088, [30094] = 20089,
  [30095] = 20090, [30097] = 20092, [30098] = 20093, [30099] = 20094, [30101] = 20096, [30102] = 20097, [30103] = 20098,
  [30104] = 20099, [30105] = 20100, [30106] = 20101, [30107] = 20102, [30111] = 20106, [30112] = 20107, [30113] = 20108,
  [30114] = 20109, [30115] = 20113, [30116] = 20111, [30117] = 20112, [30121] = 20116, [30122] = 20117, [30123] = 20118,
  [30125] = 20120, [30126] = 20121, [30127] = 20122, [30128] = 20123, [30129] = 20124, [30130] = 20125, [30131] = 20126,
  [30132] = 20127, [30133] = 20128, [30134] = 20129, [30135] = 20130, [30136] = 20131, [30137] = 20132, [30138] = 20133,
  [30139] = 20134, [30140] = 20135, [30141] = 20136, [30143] = 20138, [30146] = 20141, [30147] = 20142, [30148] = 20143,
  [30149] = 20144, [30150] = 20145, [30151] = 20146, [30152] = 20147, [30153] = 20148, [30155] = 20150, [30156] = 20151,
  [30161] = 20155, [30162] = 20156, [30163] = 20157, [30169] = 20163, [30170] = 20164, [30171] = 20165, [30177] = 20170,
  [30178] = 20171, [30179] = 20172, [30183] = 20176, [30186] = 20179, [30187] = 20180, [30188] = 20181, [30200] = 20193,
  [30205] = 20198, [30206] = 20199, [30207] = 20200, [30208] = 20201, [30209] = 20202, [30229] = 20222, [30230] = 20223,
  [30231] = 20224, [30278] = 20264, [30282] = 20268, [30284] = 20270, [30286] = 20272, [30287] = 20273, [30288] = 20274,
  [30289] = 20275, [30290] = 20276, [30291] = 20277, [30292] = 20278, [30293] = 20279, [30294] = 20280, [30295] = 20281,
  [30296] = 20282, [30297] = 20283, [30299] = 20284, [30301] = 20286, [30302] = 20287, [30303] = 20288, [30304] = 20289,
  [30315] = 20299, [30378] = 20361, [30379] = 20362 }) do if XB.FIGHT_IDS[k] == nil then XB.FIGHT_IDS[k] = v end end -- xdrules1
if XB.FIGHT_IDS[30459] == nil then XB.FIGHT_IDS[30459] = 20424 end -- xdmoves5: "<mon> can't be switched out!" (MEAN LOOK's switch block, Effects3; text-matched)
XB.stats = { started = 0, won = 0, lost = 0, failed = 0 }

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

local function loadLua(cache, path)
  local ok, v = pcall(cache.loadLua, cache, path)
  return ok and type(v) == "table" and v or nil
end

-- the doc + texts in the shapes BattleApp reads (f._battle18)
function XB.data(f)
  if f._xdBattle ~= nil then return f._xdBattle or nil end
  local doc = loadLua(f.cache, XB.PATH)
  if not (doc and doc.moves and doc.species) then f._xdBattle = false; return nil end
  if doc.deckIds and doc.deckIds[2] == "Colosseum" and doc.deckIds[6] == "Bingo" then doc.deckIds = require("src.xd.XdBattleImport").DECK_IDS end -- xd29s: caches <= 28 hold the old (RECONSTRUCTED) deck numbers; the DECK header's +0x08 gives the real ones
  local common = {}
  for _, nm in ipairs({ "data/generated/colosseum_text/common.lua" }) do
    for k, v in pairs(loadLua(f.cache, nm) or {}) do common[k] = v end
  end
  local xfight = loadLua(f.cache, "data/generated/xd_text/fight_common.fight.lua") or {}
  pcall(function() require("src.xd.Xd49Learn").fixTable(xfight) end) -- xd49m: code 0x09's argument byte (20012 "Stop learning", 20252 "1, 2, and...")
  local fight = setmetatable({}, { __index = function(_, id) return xfight[XB.FIGHT_IDS[id] or id] end })
  local party = { species = {} }
  local summary = { species = {} }
  for sp, r in pairs(doc.species) do
    party.species[sp] = { n = r.n, b = r.b }
    summary.species[sp] = { t = r.t, a = r.a } -- cpfix1: + the two abilities (BattleRules.abilityOf: LEVITATE)
  end
  local trainers, models = {}, {}
  for k, archive in pairs(doc.trainerModels or {}) do models[k + 1] = { archive = archive } end; models[0] = models[1] -- xd9: the game's table starts one row before the import's (0x801D92B0: base 0x8040CE88 + id * 8, an empty row falls back to row 1): EAGUN's 41 = pkx_logan, not the next row
  local fields = {}
  for k, r in pairs(doc.fields or {}) do fields[k] = { archive = r.archive } end
  do -- xd8: each battle field's STAGE archive from the disc (field row +0x02 floor id -> floor table +0x2C archive id -> GSfsys.toc)
    local d8 = require("src.xd.Xd8Import").load(f.cache)
    for k, name in pairs(d8 and d8.stages or {}) do fields[k] = fields[k] or {}; fields[k].archive = name end
  end
  local d = {
    xd = doc,
    b18 = { battles = doc.battles, fields = fields, types = doc.types, trainers = trainers, models = models },
    battle = { moves = doc.moves, gifts = {} },
    party = party, summary = summary, pkx = doc.pkx, common = common, fight = fight, tables = {},
  }
  f._xdBattle = d
  return d
end

local function deckByNumber(doc, n)
  local name = doc.deckIds and doc.deckIds[n]
  return name and doc.decks and doc.decks[name], name
end

-- a deck trainer -> { name, party = { BA.src ... }, model }
function XB.trainer(d, deckNo, idx)
  local BA = require("src.colosseum.battle.BattleApp")
  local deck = deckByNumber(d.xd, deckNo)
  local t = deck and deck.trainers and deck.trainers[idx]
  if not t then return nil end
  local out = { name = clean(d.common[t.name]) or "?", party = {}, model = t.model, dbg = t.dbg, class = t.class, row = t }
  if out.name == "" then out.name = t.dbg or "?" end
  for k6, p in ipairs(t.mons or {}) do
    local m = deck.mons[p]
    local sh6 = XB.isShadowSlot(t, k6 - 1) and XB.shadowOf(d, deckNo, p) or nil -- xd6: a Shadow slot (DTNR +0x04 mask) names its DDPK row
    if sh6 and sh6.row.mon and deck.mons[sh6.row.mon] then m = deck.mons[sh6.row.mon] end -- xd6
    if m then
      local mv = {}
      for _, id in ipairs(m.moves or {}) do if id and id > 0 then mv[#mv + 1] = id end end
      local sh = sh6 -- xd5: a Shadow POKeMON (xd6: the slot's Shadow deck row)
      if sh then
        local smv = {}
        for _, id in ipairs(sh.row.moves or {}) do if id and id > 0 then smv[#smv + 1] = id end end
        for _, id in ipairs(mv) do if #smv < 4 then smv[#smv + 1] = id end end
        out.party[#out.party + 1] = BA.src(d, m.sp, sh.row.lv or m.lv or 5, smv, { shadowId = sh.id, shadow = true, heart = sh.row.gauge })
      else
        out.party[#out.party + 1] = BA.src(d, m.sp, m.lv or 5, mv)
      end
    end
  end
  return out
end

-- xd5: SHADOW POKeMON. The Shadow deck (DeckData_DarkPokemon, DDPK) rows name a Story deck
-- POKeMON row (+0x04); a trainer of the Story deck whose POKeMON row a DDPK row names fields
-- that POKeMON as a Shadow POKeMON: its level, its Shadow moves first (DDPK +0x0C), the heart
-- gauge (+0x08) and the catch rate (DDPK's +0x02 byte as the import reads it) for the Snag
-- (Battle19's ball path: f._battle19.shadow). Only part of the Story trainers' Shadow POKeMON
-- are linked this way on the disc (the rest of the link is not read: they battle as plain).
-- xd6: THE REST OF THE LINK. A Story trainer row's byte +0x04 is a MASK of its Shadow slots
-- (bit k = party slot k; the import keeps it as the high byte of `class`, u16 +0x04): a Shadow
-- slot's value p names Shadow deck row p, whose +0x04 names the Story DPKM row that holds the
-- POKeMON (the trainer's own run of rows has a gap there: rows 273, 274, then slot value 21
-- whose DDPK row names 275), fielded with the DDPK row's level / Shadow moves / heart gauge /
-- catch rate. Read on the USA disc: masks 0x04 / 0x08 / 0x01 / 0x09 match the slots whose
-- DDPK rows continue the trainer's run; the same low values are PLAIN rows for trainers whose
-- mask is clear (CHOBIN's slot 25 is DPKM row 25, a Cipher trainer's slot 25 DDPK row 25).
-- Round 5 matched slot == DDPK.mon (4 slots, wrongly).
function XB.isShadowSlot(t, k)
  local mask = t and t.class and math.floor(t.class / 256) % 256 or 0
  return math.floor(mask / 2 ^ k) % 2 == 1
end
function XB.shadowOf(d, deckNo, monRow)
  local doc = d.xd
  if deckNo ~= 1 then return nil end
  if not d.shadowBySlot then
    d.shadowBySlot = {}
    local dark = doc.decks and doc.decks.DarkPokemon
    for i, r in pairs(dark and dark.shadow or {}) do if r.mon and r.mon > 0 then d.shadowBySlot[i] = { id = i, row = r } end end
  end
  return d.shadowBySlot[monRow]
end

-- the player's party from XdState (members { species, level, moves, hp, max })
function XB.playerParty(d, st)
  local BA = require("src.colosseum.battle.BattleApp")
  local out = {}
  for _, m in ipairs(st and st.party or {}) do
    if m.species then
      out[#out + 1] = BA.src(d, m.species, m.level or 5, m.moves, { hp = m.hp, max = m.max, name = m.name, member = m })
    end
  end
  return out
end

-- the stage archive: the field row's, else the room's "<room>_bf", its shorter prefixes', the area's "<A>_out_bf"
function XB.stage(f, d, row)
  local fr = d.b18.fields[row.field or -1]
  if fr and fr.archive then return fr.archive end
  local have = {}
  for _, rec in ipairs(f.index and f.index.rooms or {}) do have[rec.archive] = true end
  local name = f.rec and f.rec.archive or ""
  while name ~= "" do
    if have[name .. "_bf"] then return name .. "_bf" end
    local cut = name:match("^(.*)_[^_]*$")
    if not cut or cut == name then break end
    name = cut
  end
  local area = (f.rec and f.rec.archive or ""):match("^(%u%d)_")
  if area and have[area .. "_out_bf"] then return area .. "_out_bf" end
  return nil
end

-- battle `id` over field f: a BattleApp object (BattleApp's methods) or nil, why
-- xd31s: SINGLE OR DOUBLE by the game's rule: a side's active POKeMON = the battle row's style byte (+0x02: 1 single,
-- 2 double; the style rows 0x804E8944 x the sides' +0x01 = 1). Dolphin (kit xd31d, d395c): battle 395 (style 2) patched
-- into the opening's battle start -> "CIPHER ADMIN ARDOS sent out SWELLOW and ALAKAZAM!"; battle 224 (style 1) is 1 vs 1.
-- A side with one POKeMON (the opening sim, battle 4) still shows one. opts.double (a caller's choice) wins; a wild
-- POKeMON (POKe SPOT) is single.
-- xd42s: A WILD POKeMON'S MOVES (the POKe SPOT's battle 9 gave none: "GLIGAR used STRUGGLE!").
-- xd43s: FROM CODE (start.dol), replacing xd42s' reconstructed "teachable, last four": the POKe SPOT battle's wild
-- POKeMON is made at 0x801FB040 (level = min + rnd % (max - min + 1), then ability / held item / stats; no move is set
-- after it) by the common create 0x801413A4, whose default fill (0x801414D4..0x80141520) runs lv = 1 .. level and, per
-- lv, every learn row with that exact level in the table's order (0x80140E34: rows 0..19, level == lv), each given by
-- 0x80140EC8 with push = 1: already known -> skipped (-2, 0x80140FB0); a free slot (0..3) -> there; four known -> slots
-- 1..3 move down (0x801410B4) and the move goes in slot 4 (the oldest is pushed out). A move pushed out comes back if a
-- later row teaches it again.
-- xd44s: FROM CODE, the spot POKeMON's ability (0x801FB040): roll = rnd() % 100 (0x801FAE00, the function's first
-- 0x8025CA08); a1 / a2 = the species' two abilities (0x80149910 (sp, 0 / 1)); a1 == a2 -> a1; roll < 45 -> nothing set
-- (the field stays as 0x801413A4 made it - not traced: the port keeps its own default, the PID's slot, Weather1.abilityOf);
-- roll < 95 -> a1; else a2. Stored with 0x8014B5DC (+0x02). Returns the ability or nil.
function XB.wildAbility(a, roll)
  if not a or not a[1] then return nil end
  local a1, a2 = a[1], a[2] or 0
  if a1 == a2 then return a1 ~= 0 and a1 or nil end
  if roll < 45 then return nil end
  local v = roll < 95 and a1 or a2
  return v ~= 0 and v or nil
end

function XB.fillMoves(learn, level) -- xd43s (pure): 0x801413A4's default fill
  local out = {}
  for lv = 1, math.min(level or 0, 100) do
    for _, e in ipairs(learn or {}) do
      if e[1] == lv and e[2] and e[2] > 0 then
        local known = false
        for _, m in ipairs(out) do if m == e[2] then known = true; break end end
        if not known then
          if #out >= 4 then table.remove(out, 1) end
          out[#out + 1] = e[2]
        end
      end
    end
  end
  return out
end

function XB.wildMoves(f, species, level)
  local ok, d = pcall(function() return require("src.xd.Xd10Import").load(f.cache) end)
  local learn = ok and d and d.learn and d.learn[species]
  if not learn then return nil end
  local out = XB.fillMoves(learn, level) -- xd43s: the game's fill (was Xd10Import.teachable's last four)
  return #out > 0 and out or nil
end

function XB.doubleOf(row, opts)
  opts = opts or {}
  if opts.double ~= nil then return opts.double and true or false end
  if opts.wild then return false end
  return (row and row.style) == 2
end

-- xd32s: XD's level-up moves (xd_r10 learn: { level, move } rows) where Battle19.learnable reads them (f._battle19.learn).
-- That table held nothing in XD (Colosseum's battle19 file is not in XD's cache), so a level-up in an XD battle taught no
-- move (r32, Mt. Battle: DEWGONG grew to 17 and ICY WIND (196) never came). With it, the move is learned in battle and a
-- member with four gets Battle20's forget menu, on XD's fight lines (Xd21Story.FIGHT: 20008 .. 20013).
function XB.giveLearn(f)
  local okL, r10 = pcall(f.cache.loadLua, f.cache, require("src.xd.Xd10Import").PATH)
  if not (okL and type(r10) == "table" and r10.learn) then return false end
  if type(f._battle19) ~= "table" then f._battle19 = { shadow = {} } end
  f._battle19.learn = r10.learn
  return true
end

function XB.new(f, id, opts)
  opts = opts or {}
  local BA = require("src.colosseum.battle.BattleApp")
  local R = require("src.colosseum.battle.BattleRules")
  local T = require("src.colosseum.battle.BattleText")
  local d = XB.data(f)
  if not d then return nil, "XD battle data missing (re-import the disc)" end
  local row = d.xd.battles and d.xd.battles[id]
  if not row then return nil, "battle " .. tostring(id) .. " is not in the battle table" end
  local foe, foeSide
  for _, s in ipairs(row.sides or {}) do
    if s.deck and s.deck > 0 then foe = XB.trainer(d, s.deck, s.trainer); foeSide = s; break end
  end
  if opts.wild and foe then -- xd18: a wild battle on this battle's stage: one wild POKeMON, no trainer (RECONSTRUCTED: XD's Poke Spot battles are not ported)
    local BAw = require("src.colosseum.battle.BattleApp")
    local w = opts.wild
    foe = { name = "", party = { BAw.src(d, w.species, w.level or 10, w.moves or XB.wildMoves(f, w.species, w.level or 10)) }, model = nil } -- xd42s: no moves given -> its level-up moves (the port's GLIGAR used STRUGGLE)
    do local srow = d.xd and d.xd.species and d.xd.species[w.species]; local ab = XB.wildAbility(srow and srow.a, w.roll or math.random(0, 99)); if ab then foe.party[1].ability = ab end end -- xd44s: 0x801FB040's ability roll
  end
  if not (foe and #foe.party > 0) then return nil, "battle " .. tostring(id) .. " has no foe POKeMON" end
  if opts.foeMax then while #foe.party > opts.foeMax do table.remove(foe.party) end end -- xd29s: the ORRE COLOSSEUM's four (Xd29Colo)
  local mine
  local St = require("src.xd.XdState")
  local playerName = St.playerName(St.get(), f.cache)
  if row.kind == XB.SIM_KIND then
    local p = XB.trainer(d, foeSide.deck, foeSide.trainer - 1)
    if p and p.dbg and p.dbg:match("_p$") then mine = p.party end
  end
  mine = mine or XB.playerParty(d, opts.members and { party = opts.members } or St.get()) -- xd29s: opts.members = the entered members (Xd29Colo)
  if #mine == 0 then return nil, "no party" end
  local self = setmetatable({ f = f, d = d, id = id, row = { field = row.field }, opts = opts, t = 0, queue = {}, actors = {},
    phase = "intro", log = {}, xd = true, stats = { turns = 0, lines = 0, motions = 0, drawMs = 0, poseMs = 0 } }, BA)
  self.foeName = foe.name
  self.foeTrainer = foe.model
  self.foeIntro = foe.row and foe.row.intro -- xd18: DTNR +0x12, the trainer's intro battle event
  self.xdWild = opts.wild and true or nil -- xd18: a wild battle (opts.wild = { species, level }: no foe trainer)
  do -- xd6: the Colosseum battle code names the player "WES" (code 0x13) in its lines: XD's player's name instead
    local oLine = BA.line
    self.line = function(me, lid, vars)
      if type(vars) == "table" and vars[0x13] == "WES" then
        local v = {}
        for k2, x in pairs(vars) do v[k2] = x end
        v[0x13] = playerName
        vars = v
      end
      return oLine(me, lid, vars)
    end
  end
  XB.giveLearn(f) -- xd32s
  do -- xd5: the Snag's catch rates (Battle19 reads f._battle19.shadow[id].rate)
    local sh = {}
    for _, m in ipairs(foe.party) do
      if m.shadowId then
        for _, v in pairs(d.shadowBySlot or {}) do if v.id == m.shadowId then sh[m.shadowId] = { rate = v.row.catch or 45 } end end
      end
    end
    if next(sh) then
      if type(f._battle19) ~= "table" then f._battle19 = { shadow = {} } end
      f._battle19.shadow = f._battle19.shadow or {}
      for k, v in pairs(sh) do f._battle19.shadow[k] = v end
    end
  end
  self.b = R.new({ moves = d.battle.moves, types = d.b18.types }, {
    { name = playerName, party = mine },
    { name = foe.name, party = foe.party, ai = true, trainer = foe.model },
  }, { seed = opts.seed, double = XB.doubleOf(row, opts) }) -- xd29s: doubles when the caller asks (Xd29Colo); xd31s: else the row's style (XB.doubleOf)
  for _, m in ipairs(self.b.sides[2].party) do if m.src and m.src.shadowId then m.shadowId, m.heartPts = m.src.shadowId, m.src.heart end end -- xd5: the foe's Shadow POKeMON (Battle19's Snag, the purple box)
  pcall(require("src.xd.Xd40Shadow").attach, self) -- xd40b7: Shadow moves x2 / x0.5 on Shadow targets, no chart / same-type (0x80216D84), their own category
  pcall(require("src.xd.Xd7Heart").attach, self) -- xd7: the heart gauge (send-out action 0), Reverse Mode
  self.ctx = { fight = d.fight, common = d.common, moveName = function(mid) return T.moveName(d.battle.moves, d.common, mid) end }
  -- the stage + models: BattleApp's loadScene with XD's archives
  d.b18.fields[-1] = { archive = XB.stage(f, d, row) }
  self.row.field = d.b18.fields[row.field] and d.b18.fields[row.field].archive and row.field or -1
  d.b18.trainers[foe.model or -2] = { model = foe.model }
  d.b18.trainers[1] = d.b18.trainers[1] or { model = 0 }
  -- a motion row whose animation the model lacks leaves clip nil, and FieldActor's
  -- metatable would hand the pose its clip FUNCTION: keep clip false instead
  self.play = function(me, a, name)
    BA.play(me, a, name)
    if rawget(a, "clip") == nil then a.clip = false end
  end
  local okS, errS = pcall(self.loadScene, self)
  if not okS then self.sceneError = tostring(errS) end
  pcall(require("src.xd.Xd17Battle").attach, self) -- xd17: XD's sequences on the Colosseum players, the send-out, the camera
  pcall(require("src.xd.Xd39BLight").attach, self) -- xd39o19: every character / POKeMON lit by the stage's own light set (the game's current LObj list in battle)
  local foeA, meA = self.b.sides[2].active, self.b.sides[1].active
  self:push({ t = "msg", id = BA.TEXT.WANTS, vars = { [0x25] = self.foeName } })
  self:push({ t = "appear", side = 2 })
  self:push({ t = "msg", id = #foeA > 1 and BA.TEXT.SENT2 or BA.TEXT.SENT1, vars = { [0x25] = self.foeName, [0x16] = foeA[1], [0x17] = foeA[2] } })
  self:push({ t = "appear", side = 1 })
  self:push({ t = "msg", id = #meA > 1 and BA.TEXT.GO2 or BA.TEXT.GO1, vars = { [0x15] = meA[1], [0x14] = meA[2], [0x0D] = meA[1] } })
  self:push({ t = "command" })
  pcall(require("src.xd.Xd41Text").apply, self, foe) -- xd41m: the trainer class ("SPY NAPS") + "would like to battle!" (fight 20301)
  pcall(require("src.xd.Xd41Text").simIntro, self, row) -- xd46m: the opening sim battle starts at the command (Dolphin)
  pcall(require("src.xd.Xd50Hud").apply, self) -- xd50m: the EXP chain's HUD (only the gaining box, the level counting up)
  pcall(require("src.xd.Xd50Sim").apply, self) -- xd50m: the sim's hold: the fade from black, behind-SALAMENCE then behind-METAGROSS shots (Dolphin s50c)
  pcall(require("src.xd.Xd43Wild").apply, self) -- xd43s: a wild battle's intro: the POKeMON out first + event 0x9F (0x8020AEFC), the low shot, no foe box / ball rows until the command (Dolphin spb3)
  pcall(require("src.xd.Xd49Idle").apply, self) -- xd49s: the idle camera's per-battle state; a wild intro = Xd40Cam's code-built shot of the 0x9F kime sequence (Dolphin RAM: state 2, held 4.000 s)
  pcall(require("src.xd.Xd54Audit").attach, self, row) -- xdaudit1: XD's status / stat-change pictures on; no EXP in the sim battle (Dolphin mvS1r / auS)
  pcall(require("src.xd.Xd39Krane").attach, self) -- xd39o: battle 224's KRANE held by CIPHER (0x80225F2C: model, snatch sequences, the ball lines)
  pcall(require("src.xd.XdBag1").attach, self) -- xdbag1: the ITEM command opens the field's bag screen (XdBag1; XDBAG1=0 = the old list)
  pcall(require("src.xd.XdParty2").attach, self) -- xdbag2: the POKeMON command / the KO pick open the field's party screen (XdParty2; XDPARTY2=0 = the old page)
  self.xdFoe, self.xdBattle = foe, row
  self.draw = function(me, L)
    local ok, err = pcall(BA.draw, me, L)
    if not ok then love.graphics.setCanvas(); error(err, 0) end
    -- XD has no Colosseum window table: the port's own HUD (XB.hud) shows the HP, the lines, the commands
    local W = require("src.colosseum.field.GameWindows").get(me.f)
    if not W then
      local okH, drawn = pcall(require("src.xd.XdBattleHud").draw, me, L) -- xd5: XD's own windows (fight_common's pictures)
      if not (okH and drawn) then XB.hud(me, L) end
    end
    pcall(require("src.xd.Xd49Learn").draw, me, L) -- xd49m: the level-up move asked in the battle (YES / NO 0x35, the move-replace screen)
  end
  return self
end

-- ---- the HUD (RECONSTRUCTED: XD's battle windows - fight_common's uv_btl_* pictures - are not
-- laid out yet; this draws the same facts plainly: HP boxes, the line, the command / move lists)
local function hudFont(me, size)
  me._fonts = me._fonts or {}
  size = math.max(8, math.floor(size))
  if not me._fonts[size] then me._fonts[size] = love.graphics.newFont(size) end
  return me._fonts[size]
end

local function hpBox(me, m, x, y, w, u, showNumbers)
  local g = love.graphics
  g.setColor(0.05, 0.06, 0.1, 0.85)
  g.rectangle("fill", x, y, w, (showNumbers and 62 or 46) * u, 8 * u)
  g.setColor(1, 1, 1, 1)
  g.setFont(hudFont(me, 17 * u))
  g.print(tostring(m.name), x + 10 * u, y + 5 * u)
  g.printf("Lv" .. tostring(m.level), x, y + 5 * u, w - 10 * u, "right")
  local shown = m.shown or m.hp
  local r = math.max(0, math.min(1, shown / math.max(1, m.max)))
  local bx, by, bw = x + 10 * u, y + 30 * u, w - 20 * u
  g.setColor(0.2, 0.2, 0.22, 1); g.rectangle("fill", bx, by, bw, 8 * u, 3 * u)
  if r > 0.5 then g.setColor(0.2, 0.85, 0.3, 1) elseif r > 0.2 then g.setColor(0.95, 0.8, 0.2, 1) else g.setColor(0.95, 0.25, 0.2, 1) end
  g.rectangle("fill", bx, by, bw * r, 8 * u, 3 * u)
  if showNumbers then
    g.setColor(1, 1, 1, 1); g.setFont(hudFont(me, 15 * u))
    g.printf(("%d / %d"):format(math.floor(shown + 0.5), m.max), x, y + 40 * u, w - 10 * u, "right")
  end
end

function XB.hud(me, L)
  local g = love.graphics
  local u = L.u or 1
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  for i, m in ipairs(me.b.sides[2].active) do
    local a = me.actors[m]
    if a and not a.hidden then hpBox(me, m, vx + 20 * u, vy + (20 + (i - 1) * 56) * u, 250 * u, u, false) end
  end
  for i, m in ipairs(me.b.sides[1].active) do
    local a = me.actors[m]
    if a and not a.hidden then hpBox(me, m, vx + vw - 270 * u, vy + vh - (200 + (i - 1) * 70) * u, 250 * u, u, true) end
  end
  -- the line
  local msg = me.msg
  local bx, bw, bh = vx + 20 * u, vw - 40 * u, 74 * u
  local by = vy + vh - bh - 16 * u
  g.setColor(0.04, 0.05, 0.09, 0.88); g.rectangle("fill", bx, by, bw, bh, 10 * u)
  g.setColor(0.55, 0.6, 0.7, 1); g.rectangle("line", bx, by, bw, bh, 10 * u)
  if msg and msg.text then
    local n = math.floor((msg.t or 0) * (require("src.colosseum.battle.BattleApp").TYPE_SPEED or 50))
    local text = msg.full and msg.text or msg.text:sub(1, n)
    do -- xd6: never cut a UTF-8 character in two (POKeMON's e: "UTF-8 decoding error" ended the port's battle)
      local okU, U8 = pcall(require, "utf8")
      if not msg.full and okU and U8 then local cut = U8.offset(msg.text, n + 1); text = cut and msg.text:sub(1, cut - 1) or msg.text end
    end
    g.setColor(1, 1, 1, 1); g.setFont(hudFont(me, 19 * u))
    g.printf(text, bx + 16 * u, by + 12 * u, bw - 32 * u, "left")
  end
  -- the commands
  local c = me.phase == "command" and me.cmd
  if c then
    local items
    if c.stage == "move" or c.stage == "target" then
      items = {}
      for i, slot in ipairs(c.mon.moves) do
        items[i] = ("%s  %d/%d"):format(me.ctx.moveName(slot.id) or "?", slot.pp, slot.max or slot.pp)
      end
    else
      items = { "FIGHT", "POKeMON", "BAG", "RUN" }
    end
    local cw, ch = 210 * u, 34 * u
    local cx0, cy0 = vx + vw - 2 * cw - 30 * u, by - 2 * ch - 22 * u
    g.setColor(0.04, 0.05, 0.09, 0.9); g.rectangle("fill", cx0 - 8 * u, cy0 - 8 * u, 2 * cw + 16 * u, 2 * ch + 16 * u, 10 * u)
    g.setFont(hudFont(me, 17 * u))
    for i, it in ipairs(items) do
      local x = cx0 + ((i - 1) % 2) * cw
      local y = cy0 + math.floor((i - 1) / 2) * ch
      local sel = (c.stage == "target" and c.move or c.sel) == i
      if sel then g.setColor(0.7, 0.12, 0.12, 0.95); g.rectangle("fill", x, y, cw - 6 * u, ch - 4 * u, 6 * u) end
      local grey = c.stage == "cmd" and i > 1
      g.setColor(grey and 0.55 or 1, grey and 0.55 or 1, grey and 0.55 or 1, 1)
      g.print(it, x + 10 * u, y + (ch - 4 * u - g.getFont():getHeight()) / 2)
    end
    if c.note then g.setColor(1, 0.85, 0.3, 1); g.printf(c.note, bx + 16 * u, by + 44 * u, bw - 32 * u, "left") end
  end
  g.setColor(1, 1, 1, 1)
end

-- start battle id over the XD field; done(result 2 / 3) when it ends. Returns true when it started.
function XB.start(scripts, id, done)
  local f = scripts.f
  if not f then return false end
  local okb, b, err = pcall(XB.new, f, id, {
    onDone = function(result, battle)
      f.battle = nil
      pcall(battle.release, battle)
      XB.last = { id = id, result = result, turns = battle.stats and battle.stats.turns, log = battle.log }
      if result == "won" then XB.stats.won = XB.stats.won + 1 else XB.stats.lost = XB.stats.lost + 1 end
      -- the player's party keeps its HP (deck 0 battles); a sim battle's party is the deck's
      if battle.row and battle.xdBattle and battle.xdBattle.kind ~= XB.SIM_KIND then
        for _, m in ipairs(battle.b.sides[1].party) do
          local mem = m.src and m.src.member
          if mem then mem.hp = math.max(result == "won" and 1 or 0, m.hp); mem.max = m.max end
        end
      end
      done(result == "won" and XB.WON or XB.LOST)
    end,
    wild = XB.nextWild, -- xd18: a wild battle (set by the caller for one start: { species, level })
    double = XB.nextOpts and XB.nextOpts.double, members = XB.nextOpts and XB.nextOpts.members, foeMax = XB.nextOpts and XB.nextOpts.foeMax, -- xd29s: Xd29Colo's ORRE COLOSSEUM battle (one start)
  })
  XB.nextWild = nil -- xd18
  if not okb or not b then
    XB.stats.failed = XB.stats.failed + 1
    XB.lastError = tostring(okb and err or b)
    return false, XB.lastError
  end
  require("src.colosseum.field.FieldBattle18").hookField(f)
  f.battle = b
  XB.stats.started = XB.stats.started + 1
  return true
end

pcall(function() require("src.colosseum.battle.fx.Trans7").installXd(XB) end) -- xd44s: the field -> battle transition (XD's table 0x804137C0; the POKe SPOT wild battles' swirl), innermost so Xd35Spot's nextWild is seen

return XB
