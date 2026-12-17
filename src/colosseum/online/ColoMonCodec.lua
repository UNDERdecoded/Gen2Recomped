-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A COLOSSEUM POKeMON ON THE WIRE (online round 2).
--
-- The cartridge games send MonCodec packets (src/online/MonCodec: a per-gen
-- allowlist of fields). Colosseum's party member is the port's own record
-- (field/FieldShop st.party: what FieldParty, FieldSummary15, Battle19 /
-- Battle20 and Relic29 write), so it gets its own packet, wire "colo1":
--
--   identity  sp (Colosseum's species index), lv, exp, pid (personality),
--             nat (nature 0..24), ab (ability id), gen (gender as stored),
--             nm (name), nick (renamed), met (met level), ot (sender's name)
--   battle    mv (<= 4 move ids), hp / mx (current / max HP), st (stats),
--             sts (status), it (held item), fr (friendship), fb (pending
--             friendship bonus), iv / ev (6 each), rb (ribbons)
--   SHADOW    sh (the shadow id; nil / 0 = not shadow), hc (heart counter),
--             hy (Hyper Mode), pu (purified: the shadow id it had), se
--             (EXP stored while shadow), cg (caught: snagged)
--   ORIGIN    (round 5, for Gen 3 cross-play) tid / sid (the original
--             trainer's id and secret id: the member's own, else the
--             player's), bl (the ball it was caught in: an item id)
--
-- Only these keys go out and only these come in (unknown keys dropped), each
-- checked for type and range; validate() adds the checks the receiving game
-- (or a world host with the cache) can make with its own data: the species
-- and the moves exist. No game data in this file.

local C = {}

C.WIRE = "colo1"
C.MAX_SPECIES = 1023
C.MAX_MOVE = 1023
C.MAX_ITEM = 1023
C.NAME_MAX = 12
C.STATUS = { slp = true, psn = true, brn = true, frz = true, par = true, tox = true }

local function int(v, lo, hi)
  if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
  v = math.floor(v)
  if v < lo or v > hi then return nil end
  return v
end

local function name(v)
  if type(v) ~= "string" then return nil end
  v = v:gsub("[%z\1-\31]", "")
  if v == "" then return nil end
  if #v > C.NAME_MAX * 3 then v = v:sub(1, C.NAME_MAX * 3) end
  return v
end

local function list(v, n, lo, hi)
  if type(v) ~= "table" then return nil end
  local out = {}
  for i = 1, n do
    local x = int(v[i], lo, hi)
    if v[i] ~= nil and x == nil then return nil end
    out[i] = x
  end
  return out
end

-- a member -> a packet (nil, why when it is not a POKeMON)
function C.pack(m, opts)
  opts = opts or {}
  if type(m) ~= "table" then return nil, "not a POKeMON" end
  local sp = int(m.species, 1, C.MAX_SPECIES)
  if not sp then return nil, "no species" end
  local p = { wire = C.WIRE, sp = sp, lv = int(m.level, 1, 100) or 5 }
  p.exp = int(m.exp, 0, 2 ^ 31 - 1)
  p.pid = int(m.pid, 0, 2 ^ 32 - 1)
  p.nat = int(m.nature, 0, 24)
  p.ab = int(m.ability, 0, 1023)
  p.gen = int(m.gender, 0, 255)
  p.nm = name(m.name)
  p.nick = m.nickname and true or nil
  p.met = int(m.metLevel, 1, 100)
  p.ot = name(m.ot or opts.ot)
  if type(m.moves) == "table" then
    local mv = {}
    for i = 1, 4 do
      local id = int(m.moves[i], 1, C.MAX_MOVE)
      if id then mv[#mv + 1] = id end
    end
    p.mv = mv
  end
  p.mx = int(m.max, 1, 999)
  p.hp = int(m.hp, 0, p.mx or 999)
  if type(m.stats) == "table" then p.st = list(m.stats, 6, 0, 999) end
  p.sts = C.STATUS[m.status] and m.status or nil
  p.it = int(m.item, 1, C.MAX_ITEM)
  p.fr = int(m.friendship, 0, 255)
  p.fb = int(m.friendBonus, 0, 255)
  p.iv = list(m.ivs, 6, 0, 31)
  p.ev = list(m.evs, 6, 0, 255)
  p.rb = int(m.ribbons, 0, 255)
  local sh = int(m.shadow, 0, 65535)
  if sh and sh ~= 0 then p.sh = sh end
  p.hc = int(m.heart, -100000, 100000)
  p.hy = m.hyper and true or nil
  p.pu = int(m.purified, 0, 65535)
  p.se = int(m.storedExp, 0, 2 ^ 31 - 1)
  p.cg = m.caught and true or nil
  -- round 5: the OT's ids (a member that came by trade keeps its own; the
  -- player's own POKeMON take the player's) and the ball
  p.tid = int(m.otId, 0, 65535) or int(opts.tid, 0, 65535)
  p.sid = int(m.otSid, 0, 65535) or (m.otId == nil and int(opts.sid, 0, 65535)) or nil
  p.bl = int(m.ball, 1, 255)
  return p
end

-- the checks anyone can make (no game data): shape and ranges, shadow
-- consistency. Returns true or false, why.
function C.check(p)
  if type(p) ~= "table" or p.wire ~= C.WIRE then return false, "not a Colosseum POKeMON" end
  if not int(p.sp, 1, C.MAX_SPECIES) then return false, "bad species" end
  if not int(p.lv, 1, 100) then return false, "bad level" end
  if p.mv ~= nil then
    if type(p.mv) ~= "table" or #p.mv > 4 then return false, "bad moves" end
    local seen = {}
    for _, id in ipairs(p.mv) do
      if not int(id, 1, C.MAX_MOVE) then return false, "bad move" end
      if seen[id] then return false, "a move twice" end
      seen[id] = true
    end
  end
  if p.mx ~= nil and not int(p.mx, 1, 999) then return false, "bad HP" end
  if p.hp ~= nil and not int(p.hp, 0, p.mx or 999) then return false, "bad HP" end
  if p.iv ~= nil then
    if type(p.iv) ~= "table" then return false, "bad IVs" end
    for i = 1, 6 do if p.iv[i] ~= nil and not int(p.iv[i], 0, 31) then return false, "bad IVs" end end
  end
  if p.ev ~= nil then
    if type(p.ev) ~= "table" then return false, "bad EVs" end
    local sum = 0
    for i = 1, 6 do
      local v = p.ev[i]
      if v ~= nil and not int(v, 0, 255) then return false, "bad EVs" end
      sum = sum + (v or 0)
    end
    if sum > 510 then return false, "EVs over 510" end
  end
  if p.nat ~= nil and not int(p.nat, 0, 24) then return false, "bad nature" end
  if p.fr ~= nil and not int(p.fr, 0, 255) then return false, "bad friendship" end
  if p.sts ~= nil and not C.STATUS[p.sts] then return false, "bad status" end
  -- shadow: a shadow POKeMON is not also purified; Hyper Mode only on a shadow one
  if p.sh ~= nil and not int(p.sh, 1, 65535) then return false, "bad shadow id" end
  if p.sh and p.pu and p.pu ~= 0 then return false, "shadow and purified" end
  if p.hy and not p.sh then return false, "Hyper Mode without a shadow" end
  if p.nm ~= nil and (type(p.nm) ~= "string" or #p.nm > C.NAME_MAX * 3) then return false, "bad name" end
  if p.tid ~= nil and not int(p.tid, 0, 65535) then return false, "bad trainer id" end
  if p.sid ~= nil and not int(p.sid, 0, 65535) then return false, "bad secret id" end
  if p.bl ~= nil and not int(p.bl, 1, 255) then return false, "bad ball" end
  return true
end

-- data = { species = { [sp] = row }, moves = { [id] = row } } (either may be
-- nil: those checks are skipped)
function C.validate(p, data)
  local ok, why = C.check(p)
  if not ok then return false, why end
  if data and data.species and not data.species[p.sp] then return false, "no such species" end
  if data and data.moves and p.mv then
    for _, id in ipairs(p.mv) do if not data.moves[id] then return false, "no such move" end end
  end
  return true
end

-- a packet -> a member (nil, why). opts.name(sp) gives the species name
-- when the packet has none.
function C.unpack(p, data, opts)
  opts = opts or {}
  local ok, why = C.validate(p, data)
  if not ok then return nil, why end
  local m = { species = p.sp, level = p.lv }
  m.exp, m.pid, m.nature, m.ability, m.gender = p.exp, p.pid, p.nat, p.ab, p.gen
  m.name = p.nm or (opts.name and opts.name(p.sp)) or ("#" .. p.sp)
  m.nickname = p.nick or nil
  m.metLevel = p.met
  m.ot = p.ot
  m.moves = {}
  for i, id in ipairs(p.mv or {}) do m.moves[i] = id end
  m.max = p.mx
  m.hp = p.hp or p.mx
  if p.st then m.stats = {}; for i = 1, 6 do m.stats[i] = p.st[i] end end
  m.status = p.sts
  m.item = p.it
  m.friendship, m.friendBonus = p.fr, p.fb
  if p.iv then m.ivs = {}; for i = 1, 6 do m.ivs[i] = p.iv[i] end end
  if p.ev then m.evs = {}; for i = 1, 6 do m.evs[i] = p.ev[i] end end
  m.ribbons = p.rb
  m.shadow, m.heart, m.hyper, m.purified, m.storedExp = p.sh, p.hc, p.hy, p.pu, p.se
  m.caught = p.cg
  m.otId, m.otSid, m.ball = p.tid, p.sid, p.bl
  m.traded = true
  return m
end

function C.isShadow(m)
  local sh = type(m) == "table" and (m.shadow or m.sh)
  return type(sh) == "number" and sh ~= 0
end

-- the data validate() reads, from a running field (the cache)
function C.fieldData(f)
  if not f then return nil end
  local out = {}
  pcall(function()
    local d = require("src.colosseum.field.FieldParty").data(f)
    out.species = d and d.species or nil
  end)
  pcall(function()
    local v = f.cache:loadLua("data/generated/colosseum_battle.lua")
    out.moves = v and v.moves or nil
  end)
  return out
end

return C
