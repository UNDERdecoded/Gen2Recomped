-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A POKeMON'S PERSONALITY, IVs, EVs AND ABILITY THE WAY THE GAME MAKES THEM
-- (online round 6). The port's own members (the starters, gifts, snagged
-- POKeMON: field/FieldParty.member, Gift26 / Gift27's path) carry none, so a
-- trade or a Gen 3 link had to invent them (round 5: IVs 15, a hashed
-- personality). start.dol's rules, read from its code:
--
--   0x801240C4 (the constructor; Gift27 follows its move loop):
--     personality = rand() << 16 | rand()              (field 0x6F)
--     r = rand(): HP = r & 31, Atk = r >> 5 & 31, Def = r >> 10 & 31
--     r = rand(): Spe = r & 31, SpA = r >> 5 & 31, SpD = r >> 10 & 31
--                                                     (fields 0x93..0x98)
--     rand() & 1 -> the second ability when the species has one (0xB7)
--     EVs 0 (the record is cleared first), the nature = personality % 25
--   0x80124410 (the gifts' and battle POKeMON's re-roll): personality =
--     rand() << 16 | rand() again until the asked gender, nature and
--     shininess hold; shiny = (hi ^ lo ^ TID ^ SID) < 8 (also 0x80125390)
--   0x801ADCD8: rand = (s = s * 0x343FD + 0x269EC3) >> 16
--   callers: the two starters (0x80130A88 / 0x80130BB0) ask for a male, not
--   shiny against the player's id word (0x8012A5B0 field 2); the battle's
--   POKeMON (0x801F9F78) for the deck's gender / nature, not shiny; the
--   Ho-Oh gift (0x80130890) for not shiny against its own OT id 0x2740.
--
-- What the port can't do: run the game's RNG from its real state. Each member
-- gets the game's sequence from a SEED made from the member and the player's
-- ids (FNV-1a), so the same save makes the same values on every machine; the
-- k-th identical member gets seed + k. RECONSTRUCTED: the seed; a snagged
-- POKeMON's id word (the player's, the game uses its trainer's); the secret
-- id (ColoGen3.myIds).
-- Round 7: the GENDER ask from the species' gender ratio (species row +0x13,
-- the story's Round41Import, cacheVersion 41): the re-roll holds the asked
-- gender (Gen 3's rule: personality & 0xFF < ratio = female; 0 all male, 254
-- all female, 255 none) - the starters a male, a member whose gender is known
-- (m.gender 0 / 1, the game's numbers) that one; the member's gender is then the
-- personality's. Members made before (made6) keep theirs.
-- The port's own stat numbers (IV 15, ColosseumParty.stats) are left alone:
-- the values ride on the member for links (ColoMonCodec iv / ev / pid).
-- No game data in this file (the 0x2740 OT id is a code immediate).

local M = {}
M.MUL, M.ADD = 0x343FD, 0x269EC3
M.CAP = 200000            -- re-roll tries (the game loops until it holds)
M.HOOH = { species = 250, level = 70, ot = 0x2740 } -- 0x80130890's immediates
M.VERSION = 1
M.stats = { made = 0 }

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

-- the game's generator from a 32-bit seed: rand() -> 0..65535
function M.rng(seed)
  local s = floor(tonumber(seed) or 0) % 4294967296
  return function()
    s = (s * M.MUL + M.ADD) % 4294967296
    return floor(s / 65536)
  end
end

function M.shiny(pid, tid, sid)
  local hi, lo = floor(pid / 65536), pid % 65536
  return bxor(bxor(hi, lo), bxor(tid or 0, sid or 0)) < 8
end

-- the constructor's draws: { pid, ivs (HP, Atk, Def, SpA, SpD, Spe: Colosseum's order), bit }
function M.construct(rand)
  local pid = rand() * 65536 + rand()
  local a, b = rand(), rand()
  local ivs = { a % 32, floor(a / 32) % 32, floor(a / 1024) % 32, floor(b / 32) % 32, floor(b / 1024) % 32, b % 32 }
  local bitAb = rand() % 2
  return { pid = pid, ivs = ivs, bit = bitAb }
end

-- the Gen 3 gender of a personality for a species' ratio: "m" / "f" / nil (genderless / unknown)
function M.genderOf(ratio, pid)
  ratio = tonumber(ratio)
  if ratio == nil or ratio == 255 then return nil end
  if ratio == 254 then return "f" end
  if ratio == 0 then return "m" end
  return ((pid or 0) % 256) < ratio and "f" or "m"
end

-- 0x80124410: want = { nature = 0..24 | nil, shiny = false | true | nil, tid, sid,
-- gender = "m" | "f" | nil, ratio = the species' gender ratio }
function M.reroll(rand, want)
  for _ = 1, M.CAP do
    local pid = rand() * 65536 + rand()
    local ok = true
    if want.nature and pid % 25 ~= want.nature then ok = false end
    if ok and want.gender and want.ratio and M.genderOf(want.ratio, pid) ~= want.gender then ok = false end
    if ok and want.shiny ~= nil and M.shiny(pid, want.tid, want.sid) ~= want.shiny then ok = false end
    if ok then return pid end
  end
  return nil
end

-- the member's seed (FNV-1a over what makes it this member, and the player's ids)
function M.seed(m, ids, k)
  local mv = {}
  for i, id in ipairs(type(m.moves) == "table" and m.moves or {}) do mv[i] = tostring(type(id) == "table" and id.id or id) end
  local s = ("v%d|%s|%s|%s|%s|%s|%s|%s|%d"):format(M.VERSION, tostring(ids and ids.tid), tostring(ids and ids.sid),
    tostring(m.species), tostring(m.metLevel or m.level), tostring(m.name), table.concat(mv, ","), tostring(m.shadow or ""), k or 0)
  local h = 2166136261
  for i = 1, #s do
    h = bxor(h % 65536, s:byte(i)) + floor(h / 65536) * 65536
    h = (h * 16777619) % 4294967296
  end
  return h
end

-- what the game asks of this member's re-roll (nil = the constructor alone)
local function genderWord(g)
  if g == 0 or g == "m" or g == "male" or g == "M" then return "m" end
  if g == 1 or g == "f" or g == "female" or g == "F" then return "f" end
  return nil
end
M.genderWord = genderWord

function M.ask(m, ids, starters, ratio)
  if m.species == M.HOOH.species and (m.metLevel or m.level) == M.HOOH.level and not m.shadow then
    return { shiny = false, tid = M.HOOH.ot, sid = 0, ot = M.HOOH.ot }
  end
  local want = { shiny = false, tid = ids and ids.tid or 0, sid = ids and ids.sid or 0 }
  for _, s in ipairs(starters or {}) do
    if s.species == m.species and s.level == (m.metLevel or m.level) then want.starter = true end
  end
  -- a snagged / deck POKeMON keeps the deck's nature
  if m.shadow or m.purified or m.caught then want.nature = tonumber(m.nature) end
  -- round 7: the gender (a starter a male; a known gender kept) when the
  -- species can be either
  ratio = tonumber(ratio)
  if ratio and ratio ~= 0 and ratio ~= 254 and ratio ~= 255 then
    local g = want.starter and "m" or genderWord(m.gender)
    if g then want.gender, want.ratio = g, ratio end
  end
  return want
end

-- gives m its personality / IVs / EVs / ability once; abilities = { a1, a2 } of its species.
-- Returns true when it changed m.
function M.ensure(m, ids, k, abilities, starters, ratio)
  if type(m) ~= "table" or not m.species or m.pid ~= nil then return false end
  local rand = M.rng(M.seed(m, ids, k))
  local c = M.construct(rand)
  local want = M.ask(m, ids, starters, ratio)
  local pid = c.pid
  if want then pid = M.reroll(rand, want) or c.pid end
  m.pid = pid
  if m.nature == nil then m.nature = pid % 25 end
  -- round 7: the gender is the personality's (when the cache has the ratio), in
  -- the game's own numbers (Battle19's HUD / Name31: 0 male, 1 female)
  if tonumber(ratio) then
    local g = M.genderOf(ratio, pid)
    m.gender = g == "m" and 0 or (g == "f" and 1 or nil)
  end
  m.ivs = c.ivs
  m.evs = m.evs or { 0, 0, 0, 0, 0, 0 }
  local a = abilities
  if type(a) == "table" and m.ability == nil then
    m.ability = (c.bit == 1 and a[2] and a[2] ~= 0) and a[2] or a[1]
  end
  if want and want.ot then m.otId, m.otSid = want.ot, 0
  else
    if m.otId == nil and ids and ids.tid then m.otId = ids.tid end
    if m.otSid == nil and m.otId == (ids and ids.tid) and ids and ids.sid then m.otSid = ids.sid end
  end
  m.metLevel = m.metLevel or m.level
  m.made6 = M.VERSION
  M.stats.made = M.stats.made + 1
  return true
end

-- every member of a party (in order; identical members numbered); summary =
-- the cache's summary species rows ({ a = { a1, a2 } }); genders = { [species] =
-- ratio } (Round41Import.genderMap) or nil. Returns the count made.
function M.ensureParty(party, ids, summary, starters, genders)
  local n, seen = 0, {}
  for _, m in ipairs(party or {}) do
    if type(m) == "table" and m.species and m.pid == nil then
      local key = M.seed(m, ids, 0)
      local k = seen[key] or 0
      seen[key] = k + 1
      local row = summary and summary[m.species]
      if M.ensure(m, ids, k, row and row.a, starters, genders and genders[m.species]) then n = n + 1 end
    end
  end
  return n
end

-- the field's party (FieldShop), saved when anything was made; f = the field
function M.ensureField(f, name)
  if not (f and f.scripts and f.scripts.shop and f.scripts.shop.st) then return 0 end
  local party = f.scripts.shop.st.party
  if type(party) ~= "table" then return 0 end
  local need = false
  for _, m in ipairs(party) do if type(m) == "table" and m.species and m.pid == nil then need = true end end
  if not need then return 0 end
  local ids = require("src.colosseum.online.ColoGen3").myIds(f, name)
  local okS, summary = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_summary.lua")
  local okP, starters = pcall(function() return require("src.colosseum.field.FieldParty").data(f).starters end)
  local okG, genders = pcall(function()
    local R41 = require("src.colosseum.Round41Import")
    return R41.genderMap(f.cache:loadLua(R41.PATH))
  end)
  if okG and type(genders) == "table" and next(genders) == nil then genders = nil end
  local n = M.ensureParty(party, ids, okS and type(summary) == "table" and summary.species or nil, okP and starters or nil,
                          okG and genders or nil)
  if n > 0 then
    local shop = f.scripts.shop
    if shop.save then pcall(shop.save, shop) end
  end
  return n
end

return M
