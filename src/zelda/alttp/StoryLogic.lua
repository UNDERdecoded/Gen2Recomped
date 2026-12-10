-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ZELDA RANDOMIZER: STORY ITEMS for A Link to the Past (round 104; OURS --
-- the logic rules are port logic, not cartridge data).  Pure Lua: no game,
-- no ROM.  StoryRando.lua hooks it into the game.
--
-- WHAT MOVES
--   The progression / key items of the locations below are shuffled among
--   them with an assumed fill (seeded), then a forward sweep checks that every
--   location and Ganon can be reached (else the next attempt).
--   Location keys: chests "cRRR_k" = room RRR's k-th entry of the cartridge
--   chest table (the k-th chest object, Interior.markChests' order); people
--   "npc:<name>" (the receipt id they give on the cartridge + their module).
--   The vanilla item ids in LOCS are receipt ids (kReceiveItem numbering).
--
-- WHAT STAYS (and why)
--   * the uncle's sword and shield (start), every sword (pedestal = 3
--     pendants, smiths, pyramid fairy) and every shield (mirror shield in
--     Turtle Rock's big chest, red shield from fairies / shops) -- the GBA
--     keeps one sword / shield level byte each, and the bosses and the
--     pedestal are written around them;
--   * the lamp in Link's house: the escape's dark sewers come before any other
--     location.  The castle's two other lamp chests (the secret passage, Zelda's
--     cell) give the lamp when Link has none (cartridge rule) and take only
--     filler here;
--   * dungeon keys, big keys, maps and compasses stay in their own chests
--     (vanilla), so each palace's own key layout still works;
--   * pendants / crystals / boss heart containers (the bosses);
--   * shovel + flute (they share one inventory byte on the cartridge, the
--     shovel would overwrite a flute), mushroom + magic powder (same: one byte,
--     the witch trades it), the silver arrows (pyramid fairy), the Lost Woods /
--     standing heart pieces, the waterfall fairy, the purple chest chain;
--   * locations whose way in is not certain (Mimic Cave, the bonk-rock cave
--     room 0x124) only take filler (REQ_FILLER), so a wrong guess can never
--     hide a progression item.
--   Gloves (power glove -> titan's mitt), mails (blue -> red) and boomerangs
--   (blue -> red) are progressive tokens: the first one found is the lower
--   level, so no find ever lowers a level byte.
--
-- THE LOGIC (no glitches; every rule is a superset of what the cartridge
-- needs, so a seed the sweep accepts can be played without tricks).  Bombs
-- are bought in Kakariko, so bomb walls are open after the escape; the lamp
-- is always owned after the escape.  A palace's chests all need its full
-- clear (every item any of its rooms needs), not just its entrance.
local L = {}

-- ------------------------------------------------------------------ items
-- progression tokens (strings), with the receipt ids they can resolve to
L.PROG = {
  bow = true, boom = true, hookshot = true, firerod = true, icerod = true, bombos = true, ether = true,
  quake = true, hammer = true, somaria = true, byrna = true, cape = true, mirror = true, glove = true,
  book = true, flippers = true, pearl = true, net = true, boots = true, bottle = true,
}
-- non-progression tokens that still need resolving at the chest
L.TOKENS = { mail = true, alt0C = true, alt12 = true }

-- receipt id -> token (ids not listed are filler and go in as numbers)
L.TOKEN_OF = {
  [0x0B] = "bow", [0x0C] = "boom", [0x2A] = "boom", [0x0A] = "hookshot", [0x07] = "firerod",
  [0x08] = "icerod", [0x0F] = "bombos", [0x10] = "ether", [0x11] = "quake", [0x09] = "hammer",
  [0x15] = "somaria", [0x18] = "byrna", [0x19] = "cape", [0x1A] = "mirror", [0x1B] = "glove",
  [0x1C] = "glove", [0x1D] = "book", [0x1E] = "flippers", [0x1F] = "pearl", [0x21] = "net",
  [0x4B] = "boots", [0x16] = "bottle", [0x22] = "mail", [0x23] = "mail",
}
-- single receipt id of a token (progressive ones resolve at the chest, StoryRando.resolve)
L.ID_OF = {
  bow = 0x0B, hookshot = 0x0A, firerod = 0x07, icerod = 0x08, bombos = 0x0F, ether = 0x10, quake = 0x11,
  hammer = 0x09, somaria = 0x15, byrna = 0x18, cape = 0x19, mirror = 0x1A, book = 0x1D, flippers = 0x1E,
  pearl = 0x1F, net = 0x21, boots = 0x4B, bottle = 0x16,
}
-- never placed anywhere by this randomizer (the tests check it)
L.NEVER = { [0x00] = "uncle's sword+shield", [0x01] = "master sword", [0x02] = "tempered sword",
            [0x03] = "golden sword", [0x49] = "fighter's sword", [0x04] = "fighter's shield",
            [0x05] = "red shield", [0x06] = "mirror shield", [0x12] = "lamp", [0x24] = "small key",
            [0x25] = "compass", [0x32] = "big key", [0x33] = "map", [0x3B] = "silver arrows",
            [0x13] = "shovel", [0x14] = "flute", [0x29] = "mushroom", [0x0D] = "magic powder" }

-- ------------------------------------------------------------------ the rules
local function counter(inv) return function(k, n) return (inv[k] or 0) >= (n or 1) end end

-- the events (palaces cleared, areas open) an inventory of tokens gives;
-- fixed-point, since they feed each other (flute <- Dark World <- Agahnim <- pendants <- mountain <- flute)
function L.derive(inv)
  local H = counter(inv)
  local e = {}
  local changed = true
  local function set(k, v)
    if v and not e[k] then e[k] = true; changed = true end
  end
  while changed do
    changed = false
    local g1, g2 = H("glove"), H("glove", 2)
    -- the shovel (the Dark World grove boy) then the flute (dug in the Light World grove)
    set("flute", e.dws and H("pearl"))
    set("dmw", g1 or e.flute)                                   -- lamp: always owned after the escape
    set("dme", e.dmw and (H("hookshot") or (H("mirror") and H("hammer"))))
    -- the pendants (each palace's full clear)
    set("ep", H("bow"))
    set("dp", H("book") and g1 and H("boots"))
    set("hera", e.dmw and (H("mirror") or (H("hookshot") and H("hammer"))))
    set("ms", e.ep and e.dp and e.hera)                          -- the Master Sword (vanilla pedestal)
    set("aga1", e.ms)                                            -- the barrier, Agahnim: the pyramid
    set("dwne", e.aga1 or (H("pearl") and ((H("hammer") and g1) or (g2 and H("flippers")))))
    set("dwnw", H("pearl") and ((e.dwne and H("hookshot") and (H("flippers") or g1 or H("hammer")))
                                or (H("hammer") and g1) or g2))
    set("dws", H("pearl") and (e.dwnw or (e.dwne and H("hammer"))))
    set("mire", e.flute and g2 and H("pearl"))
    set("ddme", e.dme and g2 and H("pearl"))
    set("melt", H("firerod") or H("bombos"))
    set("meds", H("bombos") and H("ether") and H("quake"))   -- either sealed entrance's medallion
    -- the crystals
    set("pod", H("pearl") and e.dwne and H("hammer") and H("bow"))
    set("sp", e.dws and H("mirror") and H("flippers") and H("hammer") and H("hookshot"))
    set("sw", e.dwnw and H("firerod"))
    set("tt", e.dwnw and H("hammer"))
    set("ip", H("pearl") and H("flippers") and g2 and e.melt and H("hammer") and H("hookshot"))
    set("mm", e.mire and e.meds and (H("boots") or H("hookshot")) and H("somaria"))
    set("tr", e.dme and g2 and H("hammer") and H("pearl") and H("somaria") and e.meds and H("firerod")
              and H("icerod") and (H("cape") or H("byrna")))
    set("crystals", e.pod and e.sp and e.sw and e.tt and e.ip and e.mm and e.tr)
    set("gt", e.crystals and e.ddme and H("hammer") and H("hookshot") and H("bow") and H("firerod")
              and H("somaria") and H("boots"))
    -- the silver arrows (pyramid fairy, vanilla): the super bomb to the crack
    set("silvers", e.crystals and e.dws and (H("hammer") or (H("mirror") and e.aga1)))
    set("ganon", e.gt and e.silvers and H("bow") and e.ms)
  end
  return e
end

-- requirement builders
local function ev(name) return function(H, e) return e[name] and true or false end end
local FREE = function() return true end
L.FREE = FREE
-- filler only: never satisfied while the fill places progression (see the header)
L.REQ_FILLER = "filler"

-- ------------------------------------------------------------------ the locations
-- { key, vanilla receipt id, rule, name }  (rule = function(H, e) or "filler")
local LOCS = {}
local function add(key, id, rule, name) LOCS[#LOCS + 1] = { key = key, vanilla = id, rule = rule, name = name } end
local function chest(room, k, id, rule, name) add(string.format("c%03X_%d", room, k), id, rule, name) end

-- the escape (Hyrule Castle): no find there is needed to finish the escape
chest(0x071, 1, 0x0C, FREE, "Hyrule Castle - Boomerang Chest")
chest(0x055, 1, 0x12, L.REQ_FILLER, "Secret Passage (lamp if Link has none)")
chest(0x080, 1, 0x12, L.REQ_FILLER, "Hyrule Castle - Zelda's Cell (lamp if Link has none)")
chest(0x012, 1, 0x3F, FREE, "Sanctuary")
for k, id in ipairs({ 0x28, 0x46, 0x44 }) do chest(0x011, k, id, FREE, "Sewers - Secret Room " .. k) end
-- Light World
for k, id in ipairs({ 0x17, 0x36, 0x36, 0x36, 0x28 }) do chest(0x02F, k, id, FREE, "Kakariko Well " .. k) end
for k, id in ipairs({ 0x17, 0x36, 0x36, 0x36, 0x36 }) do chest(0x11D, k, id, FREE, "Blind's Hideout " .. k) end
chest(0x103, 1, 0x16, FREE, "Kakariko Tavern (back)")
chest(0x108, 1, 0x0C, FREE, "Chicken House")
for k, id in ipairs({ 0x41, 0x28, 0x41 }) do chest(0x105, k, id, FREE, "Sahasrahla's Hut " .. k) end
chest(0x10A, 1, 0x17, FREE, "Aginah's Cave")
chest(0x10B, 1, 0x28, FREE, "Floodgate Chest")
chest(0x120, 1, 0x08, FREE, "Ice Rod Cave")
for k, id in ipairs({ 0x28, 0x36, 0x36, 0x44 }) do chest(0x123, k, id, FREE, "Mini Moldorm Cave " .. k) end
chest(0x113, 1, 0x19, function(H, e) return H("boots") and (H("glove", 2) or (H("mirror") and H("pearl") and e.dwnw)) end,
      "King's Tomb")
chest(0x124, 1, 0x17, L.REQ_FILLER, "Bonk Rock Cave (room 0x124)")
-- Death Mountain
for k = 1, 5 do chest(0x0EF, k, 0x36, ev("dme"), "Paradox Cave Lower " .. k) end
for k, id in ipairs({ 0x28, 0x44 }) do chest(0x0FF, k, id, ev("dme"), "Paradox Cave Upper " .. k) end
chest(0x0FE, 1, 0x41, function(H, e) return e.dme and H("hammer") end, "Spiral Cave")   -- upper ledge: hammer (conservative)
chest(0x10C, 1, 0x17, L.REQ_FILLER, "Mimic Cave")
-- Dark World
for k = 1, 4 do chest(0x03C, k, 0x41, function(H, e) return e.ddme and H("hookshot") and H("hammer") end, "Hookshot Cave " .. k) end
for k, id in ipairs({ 0x28, 0x36 }) do chest(0x0F8, k, id, function(H, e) return e.ddme and H("hammer") end, "Superbunny Cave " .. k) end
chest(0x117, 1, 0x18, function(H, e)
  return e.dmw and H("pearl") and H("hammer") and H("glove") and (H("cape") or (H("byrna") and H("bottle")))
end, "Spike Cave")
for k, id in ipairs({ 0x17, 0x36 }) do chest(0x10D, k, id, ev("mire"), "Mire Shed " .. k) end
for k = 1, 4 do chest(0x11E, k, 0x36, ev("dws"), "Hype Cave " .. k) end
chest(0x11C, 1, 0x46, ev("dwnw"), "Village of Outcasts (room 0x11C)")
chest(0x106, 1, 0x2A, ev("dwnw"), "Village of Outcasts (room 0x106)")
-- the palaces (their own keys / maps / compasses / big keys are not listed: they stay)
chest(0x0A9, 1, 0x0B, ev("ep"), "Eastern Palace - Big Chest")
chest(0x0B9, 1, 0x40, ev("ep"), "Eastern Palace - Cannonball Chest")
chest(0x073, 1, 0x1B, ev("dp"), "Desert Palace - Big Chest")
chest(0x027, 1, 0x1F, ev("hera"), "Tower of Hera - Big Chest")
chest(0x01A, 1, 0x09, ev("pod"), "Palace of Darkness - Big Chest")
chest(0x01A, 3, 0x35, ev("pod"), "Palace of Darkness - Harmless Hellway")
chest(0x019, 1, 0x28, ev("pod"), "Palace of Darkness - Dark Maze")
chest(0x06A, 1, 0x43, ev("pod"), "Palace of Darkness - Dark Basement")
chest(0x036, 1, 0x0A, ev("sp"), "Swamp Palace - Big Chest")
chest(0x034, 1, 0x36, ev("sp"), "Swamp Palace - West Chest")
chest(0x076, 1, 0x36, ev("sp"), "Swamp Palace - Flooded Room Left")
chest(0x076, 2, 0x36, ev("sp"), "Swamp Palace - Flooded Room Right")
chest(0x066, 1, 0x36, ev("sp"), "Swamp Palace - Waterfall Room")
chest(0x058, 1, 0x07, ev("sw"), "Skull Woods - Big Chest")
chest(0x044, 1, 0x1C, ev("tt"), "Thieves' Town - Big Chest")
chest(0x0CB, 1, 0x36, ev("tt"), "Thieves' Town - Ambush Chest")
chest(0x065, 1, 0x28, ev("tt"), "Thieves' Town - Attic")
chest(0x09E, 1, 0x22, ev("ip"), "Ice Palace - Big Chest")
chest(0x07E, 1, 0x28, ev("ip"), "Ice Palace - Freezor Chest")
chest(0x0C3, 1, 0x15, ev("mm"), "Misery Mire - Big Chest")
for k, id in ipairs({ 0x34, 0x35, 0x36 }) do chest(0x0D5, k, id, ev("tr"), "Turtle Rock - Eye Bridge " .. k) end
for k, id in ipairs({ 0x23, 0x44, 0x28, 0x44 }) do chest(0x08C, k, id, ev("gt"), "Ganon's Tower - Hope Room / Big Chest " .. k) end
for k, id in ipairs({ 0x28, 0x44, 0x36, 0x36 }) do chest(0x07B, k, id, ev("gt"), "Ganon's Tower - DMs Room " .. k) end
for k, id in ipairs({ 0x44, 0x44, 0x28, 0x28 }) do chest(0x07C, k, id, ev("gt"), "Ganon's Tower - Randomizer Room " .. k) end
for k, id in ipairs({ 0x34, 0x36, 0x44 }) do chest(0x09D, k + 1, id, ev("gt"), "Ganon's Tower - Compass Room " .. (k + 1)) end
for k, id in ipairs({ 0x44, 0x28 }) do chest(0x01C, k + 1, id, ev("gt"), "Ganon's Tower - Big Key Room " .. (k + 1)) end
for k, id in ipairs({ 0x28, 0x28 }) do chest(0x03D, k, id, ev("gt"), "Ganon's Tower - Mini Helmasaur Room " .. k) end
chest(0x04D, 1, 0x36, ev("gt"), "Ganon's Tower - Validation Chest")
-- people (StoryRando.NPC: the receipt id + the module that gives it)
add("npc:sasha", 0x4B, ev("ep"), "Sahasrahla (Pendant of Courage)")
add("npc:oldman", 0x1A, ev("dmw"), "Old Man (Death Mountain)")
add("npc:library", 0x1D, function(H) return H("boots") end, "Library (dash into the shelf)")
add("npc:zora", 0x1E, function(H) return H("glove") or H("flippers") end, "King Zora (500 rupees)")
add("npc:sickkid", 0x21, function(H) return H("bottle") end, "Sick Kid (a bottle)")
add("npc:merchant", 0x16, FREE, "Bottle Merchant (100 rupees)")
add("npc:catfish", 0x11, function(H, e) return H("pearl") and H("glove") and e.dwne end, "Catfish")
add("npc:ether", 0x10, function(H, e)
  return H("book") and e.ms and e.dmw and (H("mirror") or (H("hookshot") and H("hammer")))
end, "Ether Tablet")
add("npc:bombos", 0x0F, function(H, e) return H("book") and e.ms and H("mirror") and e.dws end, "Bombos Tablet")

L.LOCS = LOCS
L.BY_KEY = {}
for _, l in ipairs(LOCS) do L.BY_KEY[l.key] = l end

-- the pool item a location adds (its vanilla receipt as a token or a number)

function L.poolItem(loc)
  local id = loc.vanilla
  if id == 0x12 then return "alt12" end               -- a castle lamp chest: the lamp's alternate
  if id == 0x0C and loc.key ~= "c071_1" then return "alt0C" end  -- the second blue boomerang chest
  return L.TOKEN_OF[id] or id
end

-- ------------------------------------------------------------------ seeded numbers
local bit = require("bit")
local bxor, lshift, rshift = bit.bxor, bit.lshift, bit.rshift
local function stream(seed, attempt)
  local s = ((seed or 1) * 2654435761 + (attempt or 0) * 40503 + 0x9E3779B9) % 4294967296
  if s == 0 then s = 0x1234567 end
  return function(n)
    local x = s
    x = bxor(x, lshift(x, 13)); x = bxor(x, rshift(x, 17)); x = bxor(x, lshift(x, 5))
    x = x % 4294967296
    s = x
    return x % n + 1
  end
end
local function shuffle(list, rnd)
  for i = #list, 2, -1 do
    local j = rnd(i)
    list[i], list[j] = list[j], list[i]
  end
end

-- ------------------------------------------------------------------ reachability
local function reqOk(loc, H, e)
  if loc.rule == L.REQ_FILLER then return false end
  return loc.rule(H, e)
end

-- collect every placed item reachable from `inv` (tokens); returns inv, events, got set
function L.sweep(placement, inv0)
  local inv = {}
  for k, v in pairs(inv0 or {}) do inv[k] = v end
  local got = {}
  local changed = true
  local e
  while changed do
    changed = false
    e = L.derive(inv)
    local H = counter(inv)
    for _, loc in ipairs(LOCS) do
      if not got[loc.key] and reqOk(loc, H, e) then
        got[loc.key] = true
        local it = placement[loc.key]
        if type(it) == "string" and L.PROG[it] then inv[it] = (inv[it] or 0) + 1; changed = true end
      end
    end
  end
  return inv, e, got
end

-- a placement is beatable: the sweep from nothing reaches Ganon and every
-- location that can hold progression; returns ok, why
function L.validate(placement)
  local inv, e, got = L.sweep(placement, {})
  if not e.ganon then return false, "ganon" end
  for _, loc in ipairs(LOCS) do
    if loc.rule ~= L.REQ_FILLER and not got[loc.key] then return false, "unreached " .. loc.key end
    local it = placement[loc.key]
    if it == nil then return false, "empty " .. loc.key end
    if loc.rule == L.REQ_FILLER and type(it) == "string" and L.PROG[it] then return false, "progression in filler-only " .. loc.key end
  end
  return true, inv
end

-- the pool (progression tokens, everything else) of all the locations
function L.pool()
  local prog, rest = {}, {}
  for _, loc in ipairs(LOCS) do
    local it = L.poolItem(loc)
    if type(it) == "string" and L.PROG[it] then prog[#prog + 1] = it else rest[#rest + 1] = it end
  end
  return prog, rest
end

-- the placement for a seed: { [key] = item }, plus the attempt used.  Assumed
-- fill: each progression item (seeded order) goes to a random empty location
-- reachable with every other not-yet-placed progression item; the rest is
-- filler, shuffled into what is left.  Validated by L.validate; a failed
-- attempt reseeds (attempt + 1).
function L.plan(seed)
  for attempt = 0, 199 do
    local rnd = stream(seed, attempt)
    local prog, rest = L.pool()
    shuffle(prog, rnd)
    local placement = {}
    local ok = true
    while #prog > 0 do
      local item = table.remove(prog)
      local assumed = {}
      for _, t in ipairs(prog) do assumed[t] = (assumed[t] or 0) + 1 end
      local _, e, got = L.sweep(placement, assumed)
      local cand = {}
      for _, loc in ipairs(LOCS) do
        if placement[loc.key] == nil and got[loc.key] then cand[#cand + 1] = loc.key end
      end
      if #cand == 0 then ok = false break end
      placement[cand[rnd(#cand)]] = item
    end
    if ok then
      shuffle(rest, rnd)
      local i = 0
      for _, loc in ipairs(LOCS) do
        if placement[loc.key] == nil then i = i + 1; placement[loc.key] = rest[i] end
      end
      local valid = L.validate(placement)
      if valid then return placement, attempt end
    end
  end
  return nil, "no beatable placement"
end

-- the spoiler lines (location name: item name)
L.NAMES = {
  bow = "Bow", boom = "Boomerang (blue, then red)", hookshot = "Hookshot", firerod = "Fire Rod", icerod = "Ice Rod",
  bombos = "Bombos Medallion", ether = "Ether Medallion", quake = "Quake Medallion", hammer = "Magic Hammer",
  somaria = "Cane of Somaria", byrna = "Cane of Byrna", cape = "Magic Cape", mirror = "Magic Mirror",
  glove = "Power Glove (then Titan's Mitt)", book = "Book of Mudora", flippers = "Zora's Flippers",
  pearl = "Moon Pearl", net = "Bug-Catching Net", boots = "Pegasus Boots", bottle = "Bottle",
  mail = "Blue Mail (then Red Mail)", alt0C = "Boomerang chest's rupees", alt12 = "Lamp chest's rupees (lamp if none)",
}
L.ID_NAMES = { [0x17] = "Piece of Heart", [0x3F] = "Heart Container", [0x26] = "Heart Container",
  [0x28] = "3 Bombs", [0x27] = "Bomb", [0x31] = "10 Bombs", [0x34] = "1 Rupee", [0x35] = "5 Rupees",
  [0x36] = "20 Rupees", [0x40] = "100 Rupees", [0x41] = "50 Rupees", [0x46] = "300 Rupees", [0x47] = "20 Rupees",
  [0x43] = "1 Arrow", [0x44] = "10 Arrows", [0x45] = "Small Magic" }
function L.itemName(it)
  if type(it) == "string" then return L.NAMES[it] or it end
  return L.ID_NAMES[it] or string.format("item 0x%02X", it or 0)
end

function L.spoiler(placement, seedText)
  local out = { "ZELDA RANDOMIZER - STORY ITEMS (A Link to the Past)", "seed " .. tostring(seedText), "",
                "Not shuffled: the uncle's sword + shield, every sword and shield, the lamp in Link's house,",
                "dungeon keys / big keys / maps / compasses, pendants, crystals, shovel, flute, mushroom,",
                "magic powder, silver arrows.", "" }
  local prog, other = {}, {}
  for _, loc in ipairs(LOCS) do
    local it = placement[loc.key]
    local line = string.format("%-52s %s", loc.name, L.itemName(it))
    if type(it) == "string" and L.PROG[it] then prog[#prog + 1] = line else other[#other + 1] = line end
  end
  out[#out + 1] = "PROGRESSION"
  for _, l in ipairs(prog) do out[#out + 1] = "  " .. l end
  out[#out + 1] = ""
  out[#out + 1] = "EVERYTHING ELSE"
  for _, l in ipairs(other) do out[#out + 1] = "  " .. l end
  return table.concat(out, "\r\n") .. "\r\n"
end

return L
