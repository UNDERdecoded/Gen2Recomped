-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ZELDA RANDOMIZER: ITEM DROPS (round 103, both Zelda games; OURS -- not a
-- cartridge feature).
--
-- User request: "a randomizer setting for item drops from grass, pots and
-- enemies etc".  Off by default.  The setting belongs to a run, so it lives in
-- the game's save, in the same shape as the app's run modes
-- (save.runModes.random for the Pokemon games):
--   The Minish Cap:      save.rando103 = { drops = mode, seed = n }
--   A Link to the Past:  save.alttp.progress.rando103 (game.progress.rando103)
-- (the Pokemon run-mode screens only know Pokemon data, so the Zelda games get
-- their own page in the Zelda system menu: ZELDA RANDOMIZER).
--
-- MODES
--   off      the cartridge's drops, byte for byte: every hook calls the
--            original routine with the original arguments and nothing else.
--   shuffle  SHUFFLE TABLES: the cartridge's weights stay, but each source
--            uses another of the cartridge's tables (a permutation of the
--            tables, from the seed).  Minish Cap: the drop table numbers
--            (enemy tables 1-12, the area / object tables 15-23); A Link to
--            the Past: the enemy prize packs (7) and, for grass / bushes /
--            pots / rocks, which drop item a secret gives.
--   chaos    CHAOS: whether something drops is still the cartridge's roll;
--            what drops is any item of the pool, evenly.
-- The seed (24 bits, shown as 6 hex digits) makes a run shareable: the same
-- seed gives the same table shuffle.  CHAOS' picks come from a stream
-- seeded with it.
--
-- SAFETY (the pools only hold the normal drop items: hearts, rupees, magic
-- jars, bombs, arrows, fairies, Kinstone pieces, Mysterious Shells; never a
-- key, sword or progression item; keys / enemies a source holds are never
-- touched):
--   * ammo only when it is useful: bombs need the bomb bag (TMC), arrows the
--     bow (both games; ALttP's no-bow rule still turns them into rupees);
--   * a fairy only from a source whose own cartridge table can give one;
--   * Mysterious Shells only with the Earth Element and Kinstones only with
--     the bag (TMC's CreateItemDrop gates, kept).

local bit = require("bit")
local band, bxor, lshift, rshift = bit.band, bit.bxor, bit.lshift, bit.rshift

local Z = {}

Z.MODES = { "off", "shuffle", "chaos" }
Z.LABELS = { off = "OFF", shuffle = "SHUFFLE TABLES", chaos = "CHAOS" }
Z.HELP = {
  off = { "THE CARTRIDGE'S OWN DROPS." },
  shuffle = { "SAME WEIGHTS, BUT EACH SOURCE", "USES ANOTHER DROP TABLE." },
  chaos = { "IF SOMETHING DROPS, IT IS ANY", "ITEM OF THE POOL, EVENLY." },
}
Z.SEED_DIGITS = 6
Z.SEED_MAX = 0xFFFFFF

-- ------------------------------------------------------------------ the setting
-- the table that holds rando103 for a game object (nil before a file exists)
function Z.holder(game)
  if type(game) ~= "table" then return nil end
  if type(game.saveData) == "table" then return game.saveData end -- The Minish Cap
  if type(game.progress) == "table" then return game.progress end -- A Link to the Past
  return nil
end

function Z.state(game)
  local h = Z.holder(game)
  local s = h and h.rando103
  return type(s) == "table" and s or nil
end

function Z.mode(game)
  local s = Z.state(game)
  local m = s and s.drops
  if m == "shuffle" or m == "chaos" then return m end
  return "off"
end

function Z.seed(game)
  local s = Z.state(game)
  return s and tonumber(s.seed) or nil
end

function Z.newSeed()
  local r
  if love and love.math and love.math.random then r = love.math.random(1, Z.SEED_MAX)
  else r = (os.time() * 2654435761 + math.floor(os.clock() * 1e6)) % Z.SEED_MAX + 1 end
  return r
end

-- write mode / seed into the game's save table; returns the state
function Z.set(game, mode, seed)
  local h = Z.holder(game)
  if not h then return nil end
  local s = type(h.rando103) == "table" and h.rando103 or {}
  if mode ~= nil then s.drops = (mode == "shuffle" or mode == "chaos") and mode or "off" end
  if seed ~= nil then s.seed = band(seed, Z.SEED_MAX) end
  if s.drops ~= "off" and not s.seed then s.seed = Z.newSeed() end
  h.rando103 = s
  if type(game) == "table" then game.rando103Stream = nil end
  -- r104: STORY ITEMS follows the seed while the file is still fresh (Z.storyFresh)
  if type(s.story) == "table" and s.story.on and s.seed and Z.storyFresh(game) then s.story.seed = s.seed end
  return s
end

-- ------------------------------------------------------------------ r104: STORY ITEMS
-- A Link to the Past only (src/zelda/alttp/StoryLogic.lua + StoryRando.lua):
-- rando103.story = { on = true, seed = n, got = { [location] = item } }.
-- Chosen on a fresh file (no item, no sword yet); from the first item on the
-- setting and its seed are locked, so a change never rewrites what was found.
-- The Minish Cap has no row (not validated: see docs/zelda/PROGRESS-minishcap.md r104).
Z.STORY_GAMES = { alttp = true }
function Z.story(game)
  local s = Z.state(game)
  local st = s and s.story
  return type(st) == "table" and st or nil
end
function Z.storyOn(game)
  local st = Z.story(game)
  return st and st.on and true or false
end
-- nothing found yet on this file (A Link to the Past: no item, no sword)
function Z.storyFresh(game)
  local p = type(game) == "table" and game.progress
  if type(p) ~= "table" then return false end
  if p.sword then return false end
  if type(p.items) == "table" and #p.items > 0 then return false end
  if type(p.inv) == "table" and next(p.inv) ~= nil then return false end
  local st = Z.story(game)
  if st and type(st.got) == "table" and next(st.got) ~= nil then return false end
  return true
end
-- turn STORY ITEMS on / off; false when the file is not fresh (locked)
function Z.setStory(game, on)
  if not Z.storyFresh(game) then return false end
  local h = Z.holder(game)
  if not h then return false end
  local s = type(h.rando103) == "table" and h.rando103 or { drops = "off" }
  h.rando103 = s
  if on then
    if not s.seed then s.seed = Z.newSeed() end
    s.story = { on = true, seed = s.seed, got = {} }
  else
    s.story = nil
  end
  if type(game) == "table" then game.storyPlan, game.storyCache = nil, nil end
  return true
end

function Z.seedText(seed)
  if not seed then return "------" end
  return string.format("%06X", band(seed, Z.SEED_MAX))
end

-- ------------------------------------------------------------------ seeded numbers
local U32 = 4294967296
local function u32(x) return x % U32 end
-- (a * b) mod 2^32, exact in doubles (a, b < 2^32)
local function mul32(a, b)
  a, b = u32(a), u32(b)
  local ahi, alo = math.floor(a / 65536), a % 65536
  return u32((ahi * b % U32) * 65536 + alo * b)
end
local function mix(x)
  x = u32(x)
  x = u32(bxor(x, rshift(x, 16))); x = mul32(x, 0x45D9F3B)
  x = u32(bxor(x, rshift(x, 16))); x = mul32(x, 0x45D9F3B)
  return u32(bxor(x, rshift(x, 16)))
end
-- a stable number 0 .. 2^32-1 from (seed, salt string, i)
function Z.hash(seed, salt, i)
  local h = mix((seed or 0) + 0x9E3779B9)
  for c = 1, #(salt or "") do h = mix(h + salt:byte(c) * 31) end
  return mix(h + (i or 0) * 0x632BE5AB)
end

-- a seeded permutation of `list`: returns map[original] = replacement
function Z.perm(seed, salt, list)
  local a = {}
  for i, v in ipairs(list) do a[i] = v end
  for i = #a, 2, -1 do
    local j = Z.hash(seed, salt, i) % i + 1
    a[i], a[j] = a[j], a[i]
  end
  local map = {}
  for i, v in ipairs(list) do map[v] = a[i] end
  return map
end

-- CHAOS' stream (xorshift32 from the seed; one per game session)
function Z.pick(game, n)
  if n <= 0 then return nil end
  local st = game.rando103Stream
  if not st then
    st = { s = Z.hash(Z.seed(game) or 1, "chaos", 0) }
    if st.s == 0 then st.s = 0x1234567 end
    game.rando103Stream = st
  end
  local x = st.s
  x = bxor(x, lshift(x, 13)); x = bxor(x, rshift(x, 17)); x = bxor(x, lshift(x, 5))
  x = x % 4294967296
  st.s = x
  return x % n + 1
end

-- a log of what the randomizer changed (tests / harness)
function Z.note(game, rec)
  local l = game.rando103Log or {}
  game.rando103Log = l
  l[#l + 1] = rec
  if #l > 400 then table.remove(l, 1) end
end

-- ------------------------------------------------------------------ the menu page (ZeldaMenu.lua)
-- the on-disk copy of the setting: The Minish Cap at the top, A Link to the Past under alttp.progress
local function diskHolder(version, tbl)
  if type(tbl) ~= "table" then return nil end
  if version == "alttp" then
    local a = type(tbl.alttp) == "table" and tbl.alttp
    return a and type(a.progress) == "table" and a.progress or nil
  end
  return tbl
end

-- write only the setting into the slot's save file (not the game's progress); true when written
function Z.persist(host)
  if not host or (host.extra and host.extra.noSaves) then return false end
  local game = host.game
  local s = Z.state(game)
  if not s then return false end
  local ok, done = pcall(function()
    local Saves = require("src.zelda.ZeldaSaves")
    local tbl, slot = Saves.load(host.version, host.slot)
    local h = diskHolder(host.version, tbl)
    if not h then return false end
    local copy = { drops = s.drops, seed = s.seed }
    -- r104: STORY ITEMS is only written into a file that is fresh on disk too;
    -- a file already under way keeps its own story setting untouched
    local diskStory = type(h.rando103) == "table" and h.rando103.story or nil
    if Z.storyFresh({ progress = h }) then
      if type(s.story) == "table" then
        copy.story = { on = s.story.on, seed = s.story.seed, got = {} }
        for k, v in pairs(s.story.got or {}) do copy.story.got[k] = v end
      end
    else
      copy.story = diskStory
    end
    h.rando103 = copy
    return Saves.write(host.version, slot or host.slot, tbl) and true or false
  end)
  return ok and done or false
end

function Z.pageRows(host)
  local game = host.game
  local m = host.menu or {}
  local rows = {}
  if not Z.holder(game) then
    rows[#rows + 1] = { id = "rando:none", label = "START OR LOAD A FILE FIRST", info = true }
    rows[#rows + 1] = { id = "back", label = "BACK" }
    return rows
  end
  local mode = Z.mode(game)
  local seed = Z.seed(game)
  rows[#rows + 1] = { id = "rando:mode", label = "ITEM DROPS", value = Z.LABELS[mode] }
  for _, line in ipairs(Z.HELP[mode]) do rows[#rows + 1] = { id = "rando:info", label = "  " .. line, info = true } end
  local txt = Z.seedText(seed)
  if seed and m.seedDigit then
    local d = m.seedDigit
    txt = txt:sub(1, d - 1) .. "[" .. txt:sub(d, d) .. "]" .. txt:sub(d + 1)
  end
  rows[#rows + 1] = { id = "rando:seed", label = "SEED", value = txt }
  rows[#rows + 1] = { id = "rando:newseed", label = "NEW RANDOM SEED" }
  rows[#rows + 1] = { id = "rando:info", label = "  A ON SEED: PICK A DIGIT,", info = true }
  rows[#rows + 1] = { id = "rando:info", label = "  LEFT / RIGHT: CHANGE IT.", info = true }
  -- r104: STORY ITEMS (A Link to the Past only)
  if Z.STORY_GAMES[host.version or ""] then
    local on, fresh = Z.storyOn(game), Z.storyFresh(game)
    local val = on and "ON" or "OFF"
    if not fresh then val = val .. " (LOCKED)" end
    rows[#rows + 1] = { id = "rando:story", label = "STORY ITEMS", value = val }
    if on then
      rows[#rows + 1] = { id = "rando:info", label = "  KEY ITEMS ARE SHUFFLED; THE", info = true }
      rows[#rows + 1] = { id = "rando:info", label = "  START SWORD AND SHIELD STAY.", info = true }
    else
      rows[#rows + 1] = { id = "rando:info", label = "  SHUFFLES THE KEY ITEMS (NOT THE", info = true }
      rows[#rows + 1] = { id = "rando:info", label = "  START SWORD AND SHIELD).", info = true }
    end
    rows[#rows + 1] = { id = "rando:info", label = fresh and "  SET IT NOW: NEW FILES ONLY." or "  SET ON A NEW FILE ONLY.", info = true }
    if on then rows[#rows + 1] = { id = "rando:spoiler", label = "WRITE SPOILER LOG" } end
  end
  rows[#rows + 1] = { id = "back", label = "BACK" }
  return rows
end

-- r104: the spoiler log next to the save (saves/<version>/<slot>_story_<SEED>.txt); path or nil, why
function Z.writeSpoiler(host)
  local game = host.game
  local st = Z.story(game)
  if not (st and st.on) then return nil, "STORY ITEMS IS OFF" end
  local ok, text = pcall(function()
    local L = require("src.zelda." .. host.version .. ".StoryLogic")
    local plan = L.plan(st.seed)
    return plan and L.spoiler(plan, Z.seedText(st.seed)) or nil
  end)
  if not ok or not text then return nil, "NO PLACEMENT" end
  local name = string.format("saves/%s/%s_story_%s.txt", host.version, tostring(host.slot or "slot"), Z.seedText(st.seed))
  local wrote = pcall(function()
    local fs = require("src.core.SaveData").persistenceFs()
    if fs.createDirectory then fs.createDirectory("saves/" .. host.version) end
    assert(fs.write(name, text))
  end)
  if not wrote then return nil, "COULD NOT WRITE" end
  return name
end

local function changed(host, what)
  local m = host.menu
  local ok = Z.persist(host)
  if m then
    m.note = ok and (what .. ": SAVED TO THE FILE") or (what .. ": SAVE THE GAME TO KEEP IT")
    m.noteT = 180
  end
end

-- left / right (dir) on a page row; true when handled
function Z.step(host, row, dir)
  local game = host.game
  if row.id == "rando:mode" then
    local cur = Z.mode(game)
    local i = 1
    for k, v in ipairs(Z.MODES) do if v == cur then i = k end end
    i = (i - 1 + (dir or 1)) % #Z.MODES + 1
    Z.set(game, Z.MODES[i])
    changed(host, "ITEM DROPS " .. Z.LABELS[Z.MODES[i]])
    return true
  elseif row.id == "rando:seed" then
    local seed = Z.seed(game)
    if not seed then Z.set(game, nil, Z.newSeed()); changed(host, "SEED"); return true end
    local m = host.menu
    local d = m.seedDigit or Z.SEED_DIGITS
    local shift = (Z.SEED_DIGITS - d) * 4
    local v = band(rshift(seed, shift), 0xF)
    v = (v + (dir or 1)) % 16
    seed = band(seed, bit.bnot(lshift(0xF, shift))) + lshift(v, shift)
    Z.set(game, nil, seed)
    changed(host, "SEED " .. Z.seedText(seed))
    return true
  elseif row.id == "rando:newseed" then
    Z.set(game, nil, Z.newSeed())
    changed(host, "SEED " .. Z.seedText(Z.seed(game)))
    return true
  elseif row.id == "rando:story" then -- r104
    local m = host.menu
    if not Z.setStory(game, not Z.storyOn(game)) then
      if m then m.note = "STORY ITEMS: LOCKED (NEW FILE ONLY)"; m.noteT = 180 end
      return true
    end
    changed(host, "STORY ITEMS " .. (Z.storyOn(game) and "ON" or "OFF"))
    return true
  end
  return row.info and true or false
end

-- A on a page row; true when handled
function Z.activate(host, row)
  local m = host.menu
  if row.id == "rando:seed" then
    if not Z.seed(host.game) then return Z.step(host, row, 1) end
    m.seedDigit = ((m.seedDigit or 0) % Z.SEED_DIGITS) + 1
    return true
  elseif row.id == "rando:mode" or row.id == "rando:newseed" or row.id == "rando:story" then
    return Z.step(host, row, 1)
  elseif row.id == "rando:spoiler" then -- r104
    local path, why = Z.writeSpoiler(host)
    m.note = path and ("SPOILER: " .. path:upper()) or ("SPOILER: " .. tostring(why))
    m.noteT = 240
    return true
  end
  return row.info and true or false
end

Z.FOOT = "A / LEFT / RIGHT: CHANGE   B: BACK"

return Z
