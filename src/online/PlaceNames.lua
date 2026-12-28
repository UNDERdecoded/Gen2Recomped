-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHERE YOU ARE, AS THE GAME ITSELF NAMES IT (onlplaces1). -- onlplaces1
--
-- User (2026-12-26): "make it so the game says where you actually are in
-- Discord or the in-game friends list - it currently says M1_out etc. for
-- some maps in Colosseum". Every line that tells someone else where a player
-- is (Discord Rich Presence details, the Link Hub friends list's "game -
-- place", a world's PLAYERS list) asks this module and never shows an
-- internal id (a room archive "M1_out", a header "D01R0101", "MAP_G03_N09",
-- a map number). The names come from the player's own imported data:
--
--   Gen 1      the town map's entry for the map (field.townMap.locations)
--   Gen 2      the map's LANDMARK in the town map's landmark table (the
--              Pokegear / map-sign names)
--   Gen 3      the header's region-map SECTION (constants.gen3MapSections,
--              FireRed's gen3FRLGRegionMap.names) -- the map-name popup's
--   Gen 4      the header's location name (gen4_area_popup -> text bank 433,
--              the area sign's)
--   Gen 5      the zone's place name (maps.Zxxx.label, the gate boards')
--   Colosseum  the world map's place names by area (LoadPics.places:
--              colosseum_wmap1 + colosseum_mail27, already in the cache)
--   XD         the common text's area names by area (Xd20MenuData.placeName)
--   Colosseum+ the room's own title (its data/rooms/<id>.lua `title`)
--
-- Anything that still looks like an id falls back to the region ("Orre",
-- "Kanto", ...). Nothing here holds game text: only region names and the
-- rules. Privacy: Place.hidden(audience) -- see there.

local Place = {}

Place.UNION = "@union"

-- the region a version is set in (proper nouns, the last fallback)
Place.REGION = {
  red = "Kanto", blue = "Kanto", yellow = "Kanto", firered = "Kanto", leafgreen = "Kanto",
  gold = "Johto", silver = "Johto", crystal = "Johto", prism = "Johto", polishedcrystal = "Johto",
  heartgold = "Johto", soulsilver = "Johto",
  ruby = "Hoenn", sapphire = "Hoenn", emerald = "Hoenn",
  diamond = "Sinnoh", pearl = "Sinnoh", platinum = "Sinnoh", renegadeplatinum = "Sinnoh",
  black = "Unova", white = "Unova",
  colosseum = "Orre", xd = "Orre",
}
Place.BY_GEN = { [1] = "Kanto", [2] = "Johto", [3] = "Hoenn", [4] = "Sinnoh", [5] = "Unova" }

local function GV()
  local ok, m = pcall(require, "src.core.GameVersion")
  return ok and m or nil
end

function Place.region(version)
  local g = GV()
  version = version or (g and g.get and g.get())
  local r = Place.REGION[version or ""]
  if r then return r end
  local okG, gen = pcall(function() return g and g.generation(version) end)
  return okG and Place.BY_GEN[gen] or nil
end

-- (pure) one line, trimmed, codes gone
function Place.flat(s)
  if type(s) ~= "string" then return nil end
  s = s:gsub("[%c]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  return s ~= "" and s or nil
end

-- (pure) does this look like an internal id rather than a name a player reads?
--   "M1_out", "D4_out_2", "plus:road_r1", "ev:x", "MAP_G03_N09", "D01R0101",
--   "Z003", "T1", "42", "PalletTown" (a run-together label) -> true
function Place.isRawId(s)
  if type(s) ~= "string" then return true end
  s = Place.flat(s)
  if not s then return true end
  if s:find("_") or s:find(":") then return true end
  if s:match("^%-?%d+$") then return true end
  if s:match("^%a%d") then return true end              -- M1, Z003, D01R0101, R1
  if s:match("^MAP") and not s:find(" ") then return true end
  if not s:find(" ") and s:find("%l%u") then return true end -- CamelCase label
  if not s:find(" ") and s:find("%d") and #s <= 10 then return true end
  return false
end

-- (pure) "PHENAC CITY" -> "Phenac City"; mixed-case text is kept. Short
-- vowel-less words stay capitals (HQ, PC); "MT." -> "Mt."
function Place.titleCase(s)
  s = Place.flat(s)
  if not s then return nil end
  if s:upper() ~= s then return s end
  return (s:gsub("(%S+)", function(w)
    local letters = w:gsub("[^%a]", "")
    if w:gsub("%u%.", "") == "" then return w end -- S.S.
    if #letters <= 2 and not letters:find("[AEIOUaeiou]") and #letters > 0 and not w:find("%.") then return w end
    if #letters >= 2 and letters:match("^[IVX]+$") then return w end -- cpqflow2: roman numerals stay capitals ("AERIE II" was "Aerie Ii" in the tracked-quest callout)
    return w:sub(1, 1) .. w:sub(2):lower()
  end))
end

-- (pure) a run-together label -> words ("PalletTown" -> "Pallet Town",
-- "RedsHouse1F" -> "Reds House 1F"); nil when it is still an id after that
function Place.unlabel(s)
  if type(s) ~= "string" or not s:match("^%u%l") then return nil end
  local out = s:gsub("_", " "):gsub("(%l)(%u)", "%1 %2"):gsub("(%l)(%d)", "%1 %2")
  out = Place.flat(out)
  if not out or Place.isRawId(out) then return nil end
  return out
end

local function good(s)
  s = Place.flat(s)
  if s and not Place.isRawId(s) then return s end
  return nil
end

---------------------------------------------------------------- cartridge games

-- the place name of a cartridge map (game = Game: .data), never a raw id;
-- version defaults to the running one. Second value: where it came from.
function Place.cartridge(game, mapId, version)
  local g = GV()
  version = version or (g and g.get and g.get())
  local data = type(game) == "table" and game.data or nil
  local region = Place.region(version) or "the overworld"
  if not (data and mapId ~= nil) then return region, "region" end
  local gen = 1
  pcall(function() gen = g.generation(version) end)
  local def = type(data.maps) == "table" and data.maps[mapId] or nil
  local field = type(data.field) == "table" and data.field or {}
  local townMap = type(field.townMap) == "table" and field.townMap or {}
  local consts = type(data.constants) == "table" and data.constants or {}
  local name, src
  local function try(v, s) if not name then local n = good(v); if n then name, src = n, s end end end
  if def then
    if gen == 4 then
      local okH, n = pcall(function()
        local rec = data.gen4_area_popup
        local row = rec and rec.headers and rec.headers[tonumber(def.header) or -1]
        local text = row and row.text
        local t = data.text or {}
        return text and t[("TEXT_B0433_%05d"):format(tonumber(text) or 0)]
      end)
      try(okH and n, "gen4_area")
    elseif gen == 3 then
      local sec = def.regionMapSection
      if sec ~= nil then
        local names = consts.gen3MapSections
        try(type(names) == "table" and names[sec], "gen3_section")
        local frlg = consts.gen3FRLGRegionMap
        try(type(frlg) == "table" and type(frlg.names) == "table" and frlg.names[sec], "gen3_frlg")
      end
    elseif gen == 2 then
      local lm = def.landmark
      local landmarks = townMap.landmarks
      local e = lm ~= nil and type(landmarks) == "table" and landmarks[lm]
      try(type(e) == "table" and e.name, "gen2_landmark")
    end
  end
  local locations = type(townMap.locations) == "table" and townMap.locations or nil
  local e = locations and locations[mapId]
  try(type(e) == "table" and (e.name or e.label), "town_map")
  local warp = type(field.flyWarps) == "table" and field.flyWarps[mapId]
  try(type(warp) == "table" and warp.name, "fly_warp")
  if def then
    try(def.displayName, "display")
    try(def.name, "name")
    if gen == 5 then try(def.label, "gen5_zone") end -- Gen5Field: the zone's location name (or its id: caught)
    if gen == 4 then try(def.label, "gen4_label") end -- RomExtractorGen4: the header's map-label string
    if not name then local u = Place.unlabel(def.label); if u then name, src = u, "label" end end
  end
  if not name then return region, "region" end
  -- onlmods4: an interior gets its kind ("Goldenrod City - Pokemon Center")
  local kind = Place.interiorCartridge(mapId, def, version, gen)
  return Place.withInterior(Place.titleCase(name), kind), src
end

---------------------------------------------------------------- interiors   -- onlmods4
-- "Goldenrod City - Pokemon Center", "Pyrite Town - Hotel": the town / area name the game gives plus the
-- kind of building, read from the map's own id (Gen 1 / 2 "GOLDENROD_POKECENTER_1F", Gen 4 labels
-- "C02PC0101" / "C02FS0101" / "C02GYM0101", Colosseum / XD rooms "M2_hotel_1F") or, in R/S/E, the shared
-- interior layouts (pokeemerald's LAYOUT_HOUSE1 59, HOUSE2 60, POKEMON_CENTER_1F 61, _2F 62, MART 63).
-- Kinds are plain English UI words (no game text). Unknown interiors keep the plain town name;
-- onlmods5: FR/LG layouts (FRLG_LAYOUT_KINDS) and B/W Pokemon Centers (GEN5_PC_MUSIC / _MATRIX) now too;
-- other Gen 5 zones (Z028) keep the plain name. Place.SUFFIX = false turns it off.
Place.SUFFIX = not (os.getenv and os.getenv("PLACES_NO_SUFFIX") == "1")
Place.KIND = { pc = "Pokemon Center", mart = "Poke Mart", dept = "Dept. Store", gym = "Gym", lab = "Lab",
  house = "House", corner = "Game Corner", museum = "Museum", hotel = "Hotel", police = "Police",
  windmill = "Windmill", stadium = "Stadium", colosseum = "Colosseum", subway = "Subway", garage = "Garage" }
-- underscore words of a Gen 1 / 2 map id -> kind (first match wins, in this order)
Place.WORD_KINDS = {
  { "POKECENTER", "pc" }, { "POKEMON_CENTER", "pc" }, { "DEPT_STORE", "dept" }, { "POKEMART", "mart" }, { "MART", "mart" },
  { "GYM", "gym" }, { "GAME_CORNER", "corner" }, { "MUSEUM", "museum" }, { "LAB", "lab" }, { "HOUSE", "house" }, { "HOTEL", "hotel" },
}
Place.GEN3_LAYOUT_KINDS = { [59] = "house", [60] = "house", [61] = "pc", [62] = "pc", [63] = "mart" }
Place.RSE = { ruby = true, sapphire = true, emerald = true }
-- onlmods5: FR/LG's shared interior layouts, the same order as R/S/E's (checked on a FireRed import: 8 = the
-- 1F every Kanto Pokemon Center uses, warps to its town + 9; 9 = its 2F; 10 = the mart, clerk; 6 / 7 / 11 / 21
-- = the one-room 11x9 houses of the towns and the Sevii Islands)
Place.FRLG = { firered = true, leafgreen = true }
Place.FRLG_LAYOUT_KINDS = { [6] = "house", [7] = "house", [8] = "pc", [9] = "pc", [10] = "mart", [11] = "house", [21] = "house" }
-- onlmods5: B/W zones: every Pokemon Center plays the same music (1060; 16 zones, one per town + the League)
-- and most share matrix 13 (checked on Black + White imports). Other interiors keep the plain town name.
Place.GEN5_PC_MUSIC = 1060
Place.GEN5_PC_MATRIX = 13
-- Colosseum / XD room words ("M1_pc_1F", "M2_houseA_1F", "M4_hotel_B1", "M1_water_colo")
Place.ROOM_KINDS = { pc = "pc", shop = "mart", gym = "gym", house = "house", hotel = "hotel", police = "police",
  labo = "lab", windmill = "windmill", stadium = "stadium", colo = "colosseum", subway = "subway", garage = "garage" }

local function wordKind(id)
  if type(id) ~= "string" then return nil end
  local s = "_" .. id:upper() .. "_"
  for _, wk in ipairs(Place.WORD_KINDS) do
    if s:find("_" .. wk[1] .. "_", 1, true) or s:find("_" .. wk[1] .. "%d") then return wk[2] end
  end
  return nil
end

-- (pure) the kind of a cartridge map, or nil
function Place.interiorCartridge(mapId, def, version, gen)
  def = type(def) == "table" and def or {}
  if gen == 4 then
    for _, v in pairs({ def.label or false, def.id or false, mapId or false }) do
      if type(v) == "string" then
        local code = v:match("^%u%d%d(%u+)%d%d%d%d$")
        if code == "PC" then return "pc" elseif code == "FS" then return "mart" elseif code == "GYM" then return "gym" end
      end
    end
    return nil
  end
  if gen == 3 then
    if Place.RSE[version or ""] then return Place.GEN3_LAYOUT_KINDS[tonumber(def.layoutId) or -1] end
    if Place.FRLG[version or ""] then return Place.FRLG_LAYOUT_KINDS[tonumber(def.layoutId) or -1] end -- onlmods5
    return nil
  end
  if gen == 5 then -- onlmods5: B/W Pokemon Centers (the Poke Mart counter is inside them)
    local mus = type(def.music) == "table" and tonumber(def.music[1]) or tonumber(def.music)
    if mus == Place.GEN5_PC_MUSIC or tonumber(def.layout) == Place.GEN5_PC_MATRIX then return "pc" end
    return nil
  end
  if gen == 1 or gen == 2 then
    return wordKind(type(mapId) == "string" and mapId or def.id)
  end
  return nil
end

-- (pure) a Colosseum / XD room's kind, or nil ("M2_hotel_1F" -> hotel; "M1_out" -> nil)
function Place.interiorRoom(room)
  if type(room) ~= "string" then return nil end
  local w = room:match("^%u%d_(%a+)")
  if not w then return nil end
  w = w:lower()
  if w:find("^house") then w = "house" end -- houseA..houseD
  if Place.ROOM_KINDS[w] then return Place.ROOM_KINDS[w] end
  if room:match("_colo$") then return "colosseum" end -- "M1_water_colo", "D2_crater_colo"
  return nil
end

-- onlmods5: a place that must fit a box (PLAYERS lists): the longest of these that fits, else nil
--   "Azalea Town - Pokemon Center" -> "Azalea Town - PC" -> "Azalea - PC" -> "Azalea Town" -> "Azalea"
-- (case kept: the lists draw capitals). fits(s) -> bool.
Place.KIND_SHORT = { pc = "PC", mart = "Mart", dept = "Dept.", corner = "Casino", museum = "Museum", colosseum = "Colo",
  stadium = "Stadium", windmill = "Mill", police = "Police", subway = "Subway", garage = "Garage" }
function Place.shorten(text, fits)
  text = tostring(text or "")
  if fits(text) then return text end
  local town, kindWord = text:match("^(.-) %- (.+)$")
  local function short(t) return (t:gsub("%s+[Tt][Oo][Ww][Nn]$", ""):gsub("%s+[Cc][Ii][Tt][Yy]$", "")) end
  local tries = {}
  if town and town ~= "" then
    local abbr
    for k, word in pairs(Place.KIND) do
      if word:lower() == kindWord:lower() then abbr = Place.KIND_SHORT[k] break end
    end
    if abbr then
      if text:upper() == text then abbr = abbr:upper() end
      tries[#tries + 1] = town .. " - " .. abbr
      tries[#tries + 1] = short(town) .. " - " .. abbr
    end
    tries[#tries + 1] = short(town) .. " - " .. kindWord
    tries[#tries + 1] = town
    tries[#tries + 1] = short(town)
  else
    tries[#tries + 1] = short(text)
  end
  for _, t in ipairs(tries) do if t ~= "" and fits(t) then return t end end
  return nil
end

-- (pure) "Goldenrod City" + "pc" -> "Goldenrod City - Pokemon Center" (kept when the name already says it)
function Place.withInterior(name, kind)
  if not (Place.SUFFIX and type(name) == "string" and kind and Place.KIND[kind]) then return name end
  local word = Place.KIND[kind]
  if name:lower():find(word:lower(), 1, true) then return name end
  return name .. " - " .. word
end

---------------------------------------------------------------- Colosseum / XD / Colosseum+

-- Colosseum+ room title ("plus:driftwood_town" -> its data's title)
function Place.plusTitle(room)
  if type(room) ~= "string" then return nil end
  local t
  pcall(function()
    local PB = package.loaded["src.colosseum.plus.PlusBoot"]
    local s = PB and PB.active
    local c = s and s.watcher and s.watcher.content
    local rec = c and c.rooms and c.rooms[room]
    t = rec and rec.title
  end)
  if not good(t) then
    local id = room:match("^plus:([%w_]+)$") or room:match("^plus:([%w_]+)[:/]")
    if id then
      local ok, rec = pcall(require, "src.colosseum.plus.data.rooms." .. id)
      if ok and type(rec) == "table" then t = rec.title end
    end
  end
  return good(t)
end

local function coloTable(f)
  local ok, LP = pcall(require, "src.colosseum.LoadPics")
  if not ok then return nil, nil end
  local okT, names = pcall(LP.places, f)
  return okT and names or nil, LP
end

-- a room of the GameCube runtime (f = its field; engine "colosseum" | "xd")
-- -> place name, never a raw id ("Orre" when the disc has no name for it)
function Place.coloRoom(f, room, engine)
  if type(room) ~= "string" or room == "" then return Place.REGION.colosseum, "region" end
  if room == Place.UNION then return "Union Room", "union" end
  room = room:gsub("^ev:", "")
  local name, src
  local kind -- onlmods4: the building kind when the name is the area's
  if room:find("^plus:") then
    name, src = Place.plusTitle(room), "plus"
  elseif engine == "xd" then
    local ok, n = pcall(function() return require("src.xd.Xd20MenuData").placeName(f, room) end)
    name, src = ok and good(n) or nil, "xd_area"
    kind = Place.interiorRoom(room) -- onlmods4
  elseif f then
    local names, LP = coloTable(f)
    if names then
      name = good(names[room])
      if not name then name = good(names[LP.area(room)]); kind = Place.interiorRoom(room) end -- onlmods4: area name + kind
      src = "colo_area"
    end
  end
  if not name then return Place.REGION.colosseum, "region" end
  return Place.withInterior(Place.titleCase(name), kind), src -- onlmods4
end

-- a world member's place for the PLAYERS list (viewer = the ColoOnline
-- object or nil): their room when they play this same game, else a plain
-- word -- never their room id. Capitals, as the list draws them.
function Place.member(viewer, m, engine)
  local room = type(m) == "table" and type(m.pos) == "table" and m.pos.m or nil
  if room == nil then return "-" end
  if room == Place.HIDDEN_MAP then return "HIDDEN" end -- onlmods5: SHOW MY LOCATION off (the world host sends no map)
  do local okR, RS = pcall(require, "src.online.world.RoomShare"); if okR then room = RS.base(room) end end -- onlmods2: a cartridge sister's "<id>~<sig>"
  if room == Place.UNION then return "UNION ROOM" end
  local lk = type(m.look) == "table" and m.look.av or nil
  local theirs = type(lk) == "table" and lk.g or nil
  if theirs ~= "colosseum" and theirs ~= "xd" then return "ELSEWHERE" end -- a Gen 3 visitor out of the union room
  engine = engine or "colosseum"
  if theirs ~= engine then return Place.REGION.colosseum:upper() end -- the other GameCube game: our disc has not its names
  local f
  pcall(function() f = viewer and viewer.field and viewer:field() end)
  local name = Place.coloRoom(f, room, engine)
  return (name or Place.REGION.colosseum):upper()
end

---------------------------------------------------------------- privacy

-- should the place be left out for this audience ("discord" | "friends")?
--   MY GAME = PRIVATE (invite only)  -> nobody sees where you are
--   world view GROUP ONLY            -> nobody outside the group: hidden
--   world view FRIENDS ONLY          -> Link Hub friends still see it (the
--                                       hub shows presence to mutual friends
--                                       only), Discord (everyone on your
--                                       Discord friends list) does not
-- Place.HIDE forces it off everywhere (tests / a future option).
Place.HIDE = false
-- onlmods5: SHOW MY LOCATION (Discord menu + FRIENDS > PRIVACY & GROUP; a
-- device setting, Discord.settings().showLocation, default ON = the old
-- behaviour). OFF hides the place from every audience: Discord, the Link Hub
-- friends list / PUBLIC GAMES (the hub also drops it: presence `loc=false`,
-- AccountSocial.poll) and a world's PLAYERS list (audience "world": the
-- world host only tells players on your own map where you are, WorldHost).
Place.HIDDEN_MAP = "?hidden" -- onlmods5: the map a world host sends for a hidden player (no real map id looks like it)
function Place.showLocation() -- onlmods5
  local ok, on = pcall(function()
    local Dc = package.loaded["src.online.discord.Discord"] or require("src.online.discord.Discord")
    return Dc.settings().showLocation
  end)
  if ok and on == false then return false end
  return true
end
function Place.hidden(audience)
  if Place.HIDE then return true end
  if not Place.showLocation() then return true end -- onlmods5
  if audience == "world" then return false end -- onlmods5: view modes already decide who is in your world at all
  local st
  pcall(function() st = require("src.online.accounts.Social")._s end)
  if type(st) ~= "table" then return false end
  if st.access == "private" then return true end
  if st.view == "group" then return true end
  if st.view == "friends" and audience ~= "friends" then return true end
  return false
end

return Place
