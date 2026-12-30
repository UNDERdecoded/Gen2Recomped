-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- CPLUS-TRAINERCULL-1 (tag cptc1): THE TRAINER YOU MEET IS THE TRAINER YOU FIGHT.
-- User: "some trainers in heart of Orre don't match their outside battle models in battle".
-- The field person was chosen in the room files (npc.char = a row of the disc's character table) and the battle model in
-- data/trainers (model = "pkx_*"), by hand and apart: 379 of 592 trainers were two different people.
--
-- THE RULE: the field person decides. The disc keeps every trainer as a pair - the field model "<name>_b<n>" and the battle
-- model "pkx_<name>_a<n>" of the same person in the same clothes (checked by eye, all 71 pairs). M.PAIR is that list; apply(c)
-- (the last step of PlusContent.load) finds who stands in the field for each trainer and gives the battle that person's pair,
-- whatever `model` the data file says (`model` counts only for a trainer nobody sees in the field: M.MODEL / the file).
-- M.CHAR changes the FIELD person where the old one has no battle model on the disc (overalls, children, the constable ...) or was
-- plainly someone else than the name and the lines say (a grandmother as CAMPER TOMO, a man as CREWWOMAN BRISA): then both change.
--
-- WHO STANDS FOR A TRAINER: npc.trainer = the trainer; the quest's speaker of the same id (its `npc`); every npc with the trainer's
-- own name key (all the places that person is seen) unless several trainers share the name (CIPHER PEON); M.WHO for the rest.
-- NEW TRAINERS need nothing here: pick a char of M.PAIR in the room. tests/colosseum_tc1_test.lua fails on any char without a pair.

local M = { ON = true, stats = { trainers = 0, matched = 0, model = 0, char = 0 } }

-- char row -> battle model ("pkx_" .. ): the disc's own pairs
M.PAIR = {
  [1] = "ken_a1", [2] = "hizuki_a1", [5] = "sport_m_a1", [6] = "sport_f_a1", [7] = "traner_m_a1", [8] = "traner_f_a1", [9] = "obo_a1", [10] = "ojo_a1",
  [11] = "ojisan_a1", [14] = "jiji_a_a1", [16] = "baba_a_a1", [18] = "hunter_m_a1", [19] = "hunter_f_a1", [20] = "mania_a1", [21] = "rider_m_a2",
  [22] = "rider_f_a1", [23] = "warugaki_a1", [24] = "ippan_m_a1", [25] = "ippan_f_a1", [27] = "sensei_a1", [29] = "kenkyuin_a1", [30] = "agent_m_a1",
  [31] = "agent_f_a1", [32] = "boss555_a1", [33] = "battleyama_a1", [34] = "boss777_a1", [35] = "boss999_a1", [37] = "niku_m_a1", [38] = "niku_f_a1",
  [40] = "gym_a_a1", [41] = "thief_m_a1", [42] = "thief_f_a1", [43] = "worker_m_a1", [45] = "geinin_a1", [52] = "grandpa_a1", [56] = "syotyou_a1",
  [58] = "boss_s_a1", [75] = "caster_a_a1", [77] = "hunter_m_a2", [78] = "hunter_m_a3", [80] = "agent_m_a2", [81] = "agent_m_a3", [82] = "agent_m_a4",
  [88] = "rider_m_a1", [89] = "gym_a_a2", [92] = "thief_m_a2", [93] = "hunter_f_a2", [94] = "hunter_f_a3", [95] = "agent_m_a5", [97] = "agb_f_a1",
  [98] = "agb_m_a1", [99] = "obo_a4", [101] = "gym_a_a3", [102] = "gym_a_a4", [103] = "gym_b_a1", [104] = "gym_b_a2", [105] = "gym_b_a3",
  [106] = "gym_c_a1", [107] = "gym_c_a2", [108] = "snach_zako_a1", [110] = "niku_m_a2", [111] = "ojo_a4", [113] = "agent_m_a6", [114] = "grandpa_a2",
  [115] = "grandpa_a3", [118] = "akami_f_a1", [119] = "akami_m_a1", [137] = "sityo_a1", [143] = "snach_zako_a2", [144] = "snach_zako_a3",
  [149] = "thief_f_a2",
}

-- trainer -> the person who now stands in the field (and so fights)
M.CHAR = {
  ["camp1.fern_lookout"] = 42, ["camp1.fern_patrol"] = 77, ["camp1.salt_patrol"] = 77,
  ["choir.harl"] = 80, ["choir.mirren"] = 31, ["choir.tolly"] = 81,
  ["cinder_cave.hiker_ore"] = 11, ["cinder_cave.maniac_vell"] = 20,
  ["cpaerie2.pike"] = 18, ["cpaerie2.vask"] = 18, ["cpaerie2l.brom"] = 29, ["cpaerie2l.ileana"] = 40, ["cpaerie2l.kael"] = 29, ["cpaerie2l.marl"] = 19,
  ["cpwreck.dray"] = 29, ["cpwreck.hale"] = 29, ["cpwreck.imra"] = 40, ["cpwreck.juno"] = 8, ["cpwreck.odell"] = 43, ["cpwreck.pira"] = 8,
  ["cpwreck.sefa"] = 8, ["cpwreck.voss"] = 29,
  ["desert.rider"] = 21, ["dn.lantern_hiker"] = 11, ["dn.moth_chaser"] = 9, ["dn.night_owl"] = 118,
  ["e10.gage"] = 43, ["e10.hank"] = 43, ["e10.lupe"] = 19, ["e10.miri"] = 8, ["e10.tolan"] = 11,
  ["e13.odile"] = 31, ["e13.rook"] = 43, ["e14.doren"] = 18, ["e14.ivo"] = 43, ["e17.petra"] = 31, ["e17.thane"] = 102, -- (THANE: the black suit has no battle model)
  ["e2.fern"] = 31, ["e2.holle"] = 31, ["e2.lida"] = 31, ["e3.nock"] = 143, ["e3.slate"] = 144, ["e4.pyra"] = 93, ["e4.soren"] = 80, ["e4.carran"] = 43,
  ["e5.brisa"] = 118, ["e5.gully"] = 41, ["e5.kellan"] = 18, ["e5.skate"] = 92, ["e6.haldis"] = 16, ["e6.nell"] = 42, ["e6.pip"] = 41,
  ["i1.hiker"] = 11, ["i5.hiker"] = 11, ["i5.climber"] = 6, ["i6.vance"] = 43, ["i7.colt"] = 43,
  ["i9.aurien"] = 29, ["i9.cairn"] = 29, ["i9.corin"] = 29, ["i9.nax"] = 29, ["i9.nim"] = 29, ["i9.vell"] = 29, ["i9.varga"] = 29, ["i9.ilse"] = 40,
  ["i9.oriel"] = 40, ["i9.sall"] = 31,
  ["ice.climber_maud"] = 19, ["jump1.e_rhea"] = 19,
  ["league.e2_grier"] = 115, ["league.e4_kaela"] = 94, ["league.vr_ace_imara"] = 8, ["league.vr_ace_lucienne"] = 8, ["league.vr_ace_sabine"] = 8,
  ["league.vr_hiker_brann"] = 11, ["league.vr_psy_ilse"] = 10, ["league.vr_swim_cora"] = 6, ["league.vr_swim_maddox"] = 5, ["league.vr_vet_hollis"] = 33,
  ["lq01.halvard"] = 113, ["lq01.tech"] = 29, ["lq01k.courier"] = 29, -- ("White coat, can't miss him")
  ["lq02.eng"] = 29, ["lq02.liesel"] = 31, ["lq04.ashe"] = 93, ["lq04.mera"] = 31, ["lq04.varga"] = 18, ["lq04k.cindra"] = 31,
  ["lq05.corvo"] = 5, ["lq05.dune"] = 43, ["lq05.nerise"] = 6, ["lq05.orrin"] = 29, ["lq05.varn"] = 41, ["lq05.ondra"] = 19, ["lq05k.vask"] = 18,
  ["lq06.cole"] = 43, ["lq06.hask"] = 18, ["lq06.prue"] = 118, ["lq06k.grisk"] = 77, ["lq07.brine"] = 43, ["lq07k.tapp"] = 41, ["lq08.gaff"] = 18, ["lq08k.craddock"] = 18, -- ("a man in a sailor's coat")

  ["lq08.vane"] = 43, ["lq09.brandt"] = 81, ["lq09.brisa"] = 31, ["lq09.dask"] = 81, ["lq09.hesta"] = 31, ["lq09.lira"] = 31, ["lq09.skell"] = 18,
  ["lq10.crag"] = 143, ["lq10.talus"] = 144, ["lq10k.brack"] = 18, ["lq11.shale"] = 143, ["lq12.guard2"] = 31, ["lq12.korr"] = 80,
  ["lq14.corven"] = 81, ["lq14.nell"] = 40, ["lq14.tove"] = 31, ["lq14k.brisa"] = 31, ["lq15.sapla"] = 31, ["lq16.cinder"] = 94,
  ["mqh.dorne"] = 29, ["mqh.iska"] = 40, ["p1.guard_n"] = 144, ["p1.guard_w"] = 143, ["p1.hand2"] = 143, ["p1.hand3"] = 144,
  ["r10.hess"] = 29, ["r10.kemp"] = 88, ["r11.ilsa"] = 6, ["r12.grum"] = 11, ["r12.sky"] = 21, ["r12.tova"] = 8, ["r13.brice"] = 18, ["r13.nell"] = 40,
  ["r13.tess"] = 19, -- (RANGER TESS of road_r4: rs1_tess)
 ["r14.lyra"] = 8, ["r14.vale"] = 29, ["r7.hiker"] = 11,
  ["ranger_rs1.blaster"] = 41, ["ranger_rs2.trapper"] = 41, ["ranger_rs3.peon"] = 41, ["ranger_rs4.netter"] = 41, ["ranger_rs5.firebug"] = 42,
  ["ranger_rs6.smoker"] = 41, ["ranger_rs7.diver"] = 41, ["roadhm1.r3_holt"] = 20, ["roadhm1.r8_roan"] = 11,
  ["roads2.r1_rt1"] = 11, ["roads2.r1_rt2"] = 22, ["roads2.r2_rt1"] = 118, ["roads2.r2_rt2"] = 88, ["roads2.r4_rt2"] = 9, ["roads2.r5_rt1"] = 5,
  ["roads2.r5_rt2"] = 8, ["roads2.r6_rt2"] = 88, ["roads2.r8_rt2"] = 7, ["roads2.r9_rt1"] = 11, ["roads2.ranch_cal"] = 18, ["roads2.res_orr"] = 29,
  ["roads2.river_oda"] = 10, ["roads2.sea_fisher2"] = 9, ["roads2.sea_swim1"] = 5, ["roads2.sea_swim2"] = 6, ["roads3.bed_diver1"] = 5,
  ["roads3.bed_diver2"] = 6, ["roads3.bed_diver3"] = 5, ["roads4.r3_grunt"] = 30, ["roads4.r3_rt1"] = 11, ["roads4.r3_rt2"] = 22,
  ["salv.doyle"] = 29, ["salv.marlo"] = 29, ["salv.tempe"] = 40, ["sea15.marlow"] = 14,
  ["sq15.liora"] = 10, ["sq15.perrin"] = 5, ["sq15.solla"] = 8, ["sq22.lugg"] = 37, ["sq22.vix"] = 42, ["sq31.cass"] = 6, ["sq49.moss"] = 43,
  ["sq56.lorne"] = 18, ["sq68.cole"] = 43, ["sq68.hollis"] = 11, ["sq68.tam"] = 9, ["sq69.brin"] = 11, ["sq69.ora"] = 8, ["sq69.thessaly"] = 31,
  ["sq70.ilse"] = 8, ["sq70.varo"] = 7, ["tw.gant"] = 18, ["tw.rook"] = 77,
}

-- trainers nobody meets in the field (the Battle Hall's and cups' challengers): the model that fits the title and the name
M.MODEL = {
  ["bt.s1"] = "traner_m_a1", ["bt.s2"] = "traner_f_a1", ["bt.s3"] = "niku_f_a1", ["bt.s4"] = "gym_b_a3", ["bt.s5"] = "hunter_f_a1",
  ["bt.s6"] = "obo_a1", ["bt.s7"] = "kenkyuin_a1", ["bt.s8"] = "ojisan_a1", ["bt.s9"] = "traner_f_a1", ["bt.s10"] = "sport_f_a1",
  ["bt.d1"] = "rider_m_a2", ["bt.d2"] = "thief_f_a2", ["bt.d3"] = "traner_m_a1", ["bt.d4"] = "hunter_f_a3", ["bt.d5"] = "niku_m_a1",
  ["bt.d6"] = "hunter_m_a2", ["bt.d7"] = "sport_m_a1", ["bt.d8"] = "obo_a4", ["bt.d9"] = "gym_a_a1", ["bt.d10"] = "ojisan_a1",
  ["bt.r1"] = "rider_m_a1", ["bt.r2"] = "traner_f_a1", ["bt.r3"] = "traner_m_a1", ["bt.r4"] = "niku_f_a1", ["bt.r5"] = "akami_f_a1",
  ["e12.ambrose"] = "grandpa_a1", ["e12.kestrel"] = "rider_m_a1", ["sq45.rung3"] = "rider_m_a1", -- (KESTREL twice: one person)
}

-- trainer -> its npc ids, where neither the name nor the speaker says it; npcs that are the same person under another name key
M.WHO = {
  ["p1.hand1"] = { "p1_hand1" }, ["p1.hand2"] = { "p1_hand2" }, ["p1.hand3"] = { "p1_hand3" },
  ["lq17.collector"] = { "e13_collector" }, ["lq17.collector2"] = { "e13_collector" }, ["road_r2.cipher_grunt"] = { "block_grunt" },
  ["sq10.dace2"] = { "sq10_dace" },
  ["roads2.depot_admin"] = { "wash_depot_boss" }, ["roads2.scrap_boss"] = { "scrapyard_boss" },
}
-- the same person standing somewhere else under another quest's name (npc id -> the trainer): only the look is taken over
M.SAME = { e13_thane = "e17.thane", r11_fisher = "roads2.river_oda" }

local function base(ref) return (ref:gsub("%d$", "")) end
function M.charFor(ref) return M.CHAR[ref] or M.CHAR[base(ref)] end
function M.modelFor(char) local p = M.PAIR[char]; return p and ("pkx_" .. p) or nil end

-- every npc list of the content: fn(npc, room name)
local function each(c, fn)
  for id, r in pairs(c.rooms or {}) do for _, n in ipairs(r.npcs or {}) do fn(n, "plus:" .. tostring(id)) end end
  for id, r in pairs(c.overlays or {}) do for _, n in ipairs(r.npcs or {}) do fn(n, id) end end
end

-- trainer ref -> the list of { n = npc, room } that are this person in the field
function M.people(c)
  local byTrainer, byName, byId, shared = {}, {}, {}, {}
  local function put(t, k, v) if k ~= nil then t[k] = t[k] or {}; table.insert(t[k], v) end end
  each(c, function(n, room)
    local e = { n = n, room = room }
    put(byTrainer, n.trainer, e); put(byName, n.name, e); put(byId, n.id, e)
    if n.trainer and n.name then shared[n.name] = shared[n.name] or {}; shared[n.name][base(n.trainer)] = true end
  end)
  local out = {}
  for ref, t in pairs(c.trainers or {}) do
    local ns, id = ref:match("^([^%.]+)%.(.+)$")
    local list, seen = {}, {}
    local own = byTrainer[ref] ~= nil -- (PEON 1 and PEON 2 each with a guard of their own are two people; HALVARD / HALVARD 2 are one)
    local function add(l) for _, e in ipairs(l or {}) do
      local tr = e.n.trainer
      if not seen[e.n] and (tr == nil or tr == ref or (not own and base(tr) == base(ref))) then seen[e.n] = true; list[#list + 1] = e end
    end end
    add(byTrainer[ref])
    if M.WHO[ref] then for _, w in ipairs(M.WHO[ref]) do add(byId[w]) end
    elseif ns then
      local q = c.quests and c.quests[ns]
      local sp = q and q.speakers and (q.speakers[id] or q.speakers[base(id)])
      if sp and sp.npc then add(byId[sp.npc]) end
      local key = t.name and (tostring(t.name):find("%.") and t.name or ns .. "." .. tostring(t.name))
      local k = 0; for _ in pairs(key and shared[key] or {}) do k = k + 1 end
      if key and k <= 1 then add(byName[key]) end
    end
    out[ref] = list
  end
  return out
end

function M.apply(c)
  local S = { trainers = 0, matched = 0, model = 0, char = 0, unpaired = {}, mixed = {} }
  M.stats = S
  if not M.ON then return S end
  for ref, list in pairs(M.people(c)) do
    local t = c.trainers[ref]
    S.trainers = S.trainers + 1
    local want = M.charFor(ref)
    if #list > 0 then
      local char = want or list[1].n.char
      for _, e in ipairs(list) do
        if want and e.n.char and e.n.char ~= want then e.n._tc1was = e.n.char; e.n.char = want; S.char = S.char + 1
        elseif e.n.char ~= char then S.mixed[#S.mixed + 1] = ref .. " " .. e.room .. "/" .. tostring(e.n.id) end
      end
      local m = M.modelFor(char)
      if m then
        if t.model ~= m then t._tc1was = t.model; t.model = m; S.model = S.model + 1 end
        S.matched = S.matched + 1
      else S.unpaired[#S.unpaired + 1] = ref .. " char " .. tostring(char) end
    elseif M.MODEL[ref] then t.model = "pkx_" .. M.MODEL[ref] end
  end
  each(c, function(n) local ch = M.SAME[n.id] and M.charFor(M.SAME[n.id]); if ch and n.char then n.char = ch end end)
  table.sort(S.unpaired); table.sort(S.mixed)
  return S
end

return M
