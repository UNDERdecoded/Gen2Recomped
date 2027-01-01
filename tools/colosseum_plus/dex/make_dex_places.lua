-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- dexw1: THE STRATEGY MEMO's AREA TABLE (src/colosseum/plus/data/dex/places.lua). Turns the all-386 audit (plus/dex/DexAudit:
-- the REAL loaded content, what is really rolled) into a small static table of places in words. The audit lists source
-- files, which a phone cannot do, so it runs here, never in the game. No disc data goes in: evolutions, eggs and the
-- story's own Shadows are read from the player's import when the page opens (plus/dex/DexArea, plus/dex/StoryShadows).
-- Run from the repo:  python tools/run_lua_check.py tools/colosseum_plus/dex/make_dex_places.lua
-- tests/colosseum_dexw1_test.lua builds it again and fails when the file is older than the content.

local T = {}
T.OUT = "src/colosseum/plus/data/dex/places.lua"

-- ---- words ------------------------------------------------------------------------------------------------------------
-- a chapter = its main quest's own title
T.CHAPTER_QUEST = { P1 = "p1", P2 = "p2", SV = "salv" } -- (the others: the id in small letters, I3 -> i3)
T.GATE = {
  ["first + ride"] = "from your first ride out", ["Phenac arrival"] = "once you reach Phenac City",
  ["SURF + DIVE (gyms 4 / 7)"] = "needs SURF and DIVE", ["the Under visited"] = "once you have been to The Under",
  ["FLASH for the lower floor"] = "the lower floor needs FLASH", ["badge 1 + ROCK SMASH"] = "needs badge 1 and ROCK SMASH",
  ["the mayor scene + the stadium"] = "after the mayor and the stadium in Phenac", ["Pyrite Colosseum won"] = "after winning the Pyrite Colosseum",
  ["first Relic Stone purification"] = "after your first purification at the Relic Stone", ["Dakim beaten"] = "after beating Dakim",
  ["Dakim beaten + badge 2"] = "after beating Dakim, needs badge 2", ["the Under's lab chain"] = "after the lab story in The Under",
  ["the freight line"] = "once the freight line opens", ["the subway ride"] = "after the subway ride",
  ["R2's cove track; SURF (badge 4) for the sea"] = "by the cove track off R2; the water needs SURF", ["SURF (badge 4)"] = "needs SURF (badge 4)",
  ["E5 + DIVE"] = "needs DIVE", ["E5 done + DIVE"] = "after the chapter, needs DIVE", ["E6 part 2"] = "later in the chapter",
  ["E3 done"] = "after \"Snagem Regroups\"", ["E3 done + STRENGTH"] = "after \"Snagem Regroups\", needs STRENGTH",
  ["3 sealed hearts opened"] = "once the three sealed hearts are open", ["E9 halfway"] = "halfway through the chapter",
  ["E10 (revisit daily)"] = "you can go back every day", ["E10 done"] = "after \"Echoes of Orre\"", ["credits"] = "after the credits",
  ["E13 done"] = "after \"The Collector\"", ["R10 open (E4 started)"] = "once the chapter has started",
  ["Highmesa reached + ROCK CLIMB"] = "from Highmesa, needs ROCK CLIMB", ["E5 done + SURF"] = "after the chapter, needs SURF",
  ["E14 done"] = "after the chapter", ["Pyrite's marker"] = "once Pyrite Town is on your map", ["Agate's marker"] = "once Agate Village is on your map",
  ["Mt. Battle's marker"] = "once Mt. Battle is on your map", ["the lab's marker"] = "once the Shadow Lab is on your map",
  ["Realgam's marker"] = "once Realgam Tower is on your map", ["the hideout's marker"] = "once the Snagem Hideout is on your map",
}
-- a wild table whose area is not in the plan: the plan area (or { chapter, words }) that opens its room, by room prefix
T.ROOM_GATE = {
  { "plus:road_r15", { "", "after the wreck is found, off R1" } }, { "plus:aerie_ruins", { "", "at the end of R15" } },
  { "plus:road_r16", { "I9", "" } }, { "plus:i9_", { "I9", "" } }, { "plus:salv_", { "SV", "" } },
  { "plus:ice_", { "ice", "after the credits" } }, { "plus:vr_", { "league", "needs all 8 badges" } },
  { "plus:cinder", "r5" }, { "plus:desert_ruin", { "", "the hidden shrine in R1's deep sand" } },
  { "plus:r1_", "r1" }, { "plus:r2_", "r2" }, { "plus:r3_", "r3" }, { "plus:r4_", "r4" }, { "plus:r5_", "r5" }, { "plus:r6_", "r6" },
  { "plus:r8_", "r8" }, { "plus:r9_", "r9" }, { "plus:sea_s1_deep", "deep" }, { "plus:sea_", "sea1" }, { "plus:saltwind_isles", "isles" },
  { "plus:hm_lab", "quarry" }, { "plus:relic_circle", "relic_hollow" }, { "plus:i5_vista", "mtb_trails" },
}
-- rooms whose wild table was borrowed from another area: what opens the ROOM counts (before the table's own area)
T.ROOM_FIRST = { { "plus:wreck_", { "E5", "needs SURF" } }, { "plus:hollowmere", { "E5", "needs DIVE" } } }
-- the hunts' rooms (plus:lqNN_...): their chapter
T.HUNT = { lq01 = "I5", lq02 = "I6", lq03 = "I7", lq04 = "E4", lq05 = "E5", lq09 = "E6", lq10 = "E7", lq11 = "E7", lq12 = "E7", lq13 = "E8", lq14 = "E8", lq15 = "E9" }
-- once-only meetings (a scripted scene with a flag; never a place to go back to)
T.ONCE = { ["roadkit.r5_guest"] = true, --[[ roadkit1 ]] ["i4.natu"] = true, ["i5.phanpy"] = true, ["p2.trail"] = true, ["dex_salv.hollow_guard"] = true, ["dex_salv.roost_flock"] = true, ["dex_salv.roost_leader"] = true }
T.HOW = { ["hm.rock_bits"] = "smash" }
T.ROOM_OF = { ["roadkit.r5_guest"] = "plus:rk_r5_ridge", --[[ roadkit1 ]] ["dex_salv.hollow_guard"] = "plus:salv_hollow", ["dex_salv.roost_flock"] = "plus:salv_roost", ["dex_salv.roost_leader"] = "plus:salv_roost" }
-- the side roads that hang off another road (their own row on the map is only their base town): where they branch off
T.PARENT = { ["plus:road_r7"] = "plus:road_r4", ["plus:road_r16"] = "plus:road_r4", ["plus:road_r13"] = "plus:road_r3", ["plus:road_r14"] = "plus:road_r1",
  ["plus:road_r15"] = "plus:road_r1", ["plus:road_r10"] = "plus:road_r5", ["plus:road_r12"] = "plus:road_r5", ["plus:road_r11"] = "plus:road_r6",
  ["plus:sea_s1"] = "plus:saltwind_cove", ["plus:sea_s1_deep"] = "plus:saltwind_cove" }
-- rooms reached by a ride / a dive / a scripted warp (no door chain): where their way in is
T.VIA = { ["plus:vr_exit"] = "plus:vr_gate", ["plus:vr_spring"] = "plus:vr_gate", ["plus:vr_sunken"] = "plus:vr_gate", ["plus:whirl_grotto"] = "plus:whirl_shoals",
  ["plus:morrow_hold"] = "plus:whirl_shoals", ["plus:oasis_r2_deep"] = "plus:oasis_r2", ["plus:i9_heart"] = "plus:i9_claim",
  ["plus:lq14_dock"] = "plus:lq14_yard", ["plus:lq14_drift"] = "plus:lq14_yard", ["plus:lq14_spine"] = "plus:lq14_yard", ["plus:lq14_lander"] = "plus:lq14_yard",
  ["plus:lq14_moon"] = "plus:lq14_yard", ["plus:lq14_lab0"] = "plus:lq14_yard", ["plus:lq14_lab1"] = "plus:lq14_yard", ["plus:lq14_lab2"] = "plus:lq14_yard",
  ["plus:lq14_lab3"] = "plus:lq14_yard" }
-- where a scripted Shadow fight stands (checked by hand against the quest files / rooms); every other one is found through its
-- room's person, its room file or its quest step
T.FIGHT = {
  ["roads2.depot_admin"] = "plus:road_r2", ["roads2.scrap_boss"] = "plus:road_r9", ["i2.sluice2"] = "plus:i2_transfer",
  ["i6.sable"] = "plus:i6_roof", ["i7.vesk"] = "plus:i7_cars", ["i8.vesk"] = "plus:i8_vault", ["lq14.marrick2"] = "plus:lq14_lab3", ["lq14.corven"] = "plus:lq14_lander",
  ["lq14k.harke"] = "plus:lq14_control", ["lq12.brask"] = "plus:lq12_upper", ["e17.harrow"] = "plus:e17_pumps", ["e17.lisette"] = "plus:e17_control",
  ["e17.thane"] = "plus:e17_chamber", ["e17.thane2"] = "plus:e17_chamber", ["e3.drayce"] = "plus:e3_office", ["e8.solenne"] = "plus:e8_scar",
  ["e11.vorn"] = "plus:e11_deep", ["e13.nix"] = "plus:e13_flats", ["e13.brask"] = "plus:e13_engine", ["e13.vesk"] = "plus:e13_deck",
  ["e14.rhet"] = "plus:e14_gate", ["e14.cela"] = "plus:e14_echo", ["lq09.brandt"] = "plus:lq09_dock", ["choir.quillon"] = "plus:choir_heart",
  ["tw.dredge"] = "plus:tidewrack_cave", ["sq49.moss"] = "plus:e3_dig", ["lq05k.vask"] = "plus:lq05_trench", ["lq15.fenn"] = "plus:lq15_heart",
  ["lq16.cinder"] = "plus:e12_crown", ["lq18.vane"] = "plus:e14_heart", ["lq17.collector"] = "plus:e13_vault", ["e4.carran"] = "plus:e4_head",
  ["e2.rusk"] = "plus:e2_cellar", ["e2.voss"] = "plus:e2_coldstore", ["e2.holle"] = "plus:e2_rootcellar", ["e2.garnet"] = "plus:e2_quarry", ["e2.mott"] = "plus:e2_pumproom",
  ["e5.skate"] = "plus:saltwind_cove", ["lq05.ondra"] = "plus:lq05_cage", ["lq13.vesk"] = "plus:lq13_dome",
  ["e2.esker"] = "plus:e2_depot", ["e2.dace"] = "plus:e2_shack", ["e2.brask"] = "plus:e2_pit",
}
-- the Shadows no trainer holds: words + rooms (the three roamers' rooms come from plus/daynight/Roamers)
T.LOOSE = {
  sh164 = { who = "caged at the Fernbrake enemy camp - free it", rooms = { "plus:road_r5" }, ch = { "I2", "" } },
}
T.RAID = "SHADOW RAID boss - use a RAID BEACON (after the credits)"
T.FOSSIL = { helix = "HELIX FOSSIL", dome = "DOME FOSSIL", root = "ROOT FOSSIL", claw = "CLAW FOSSIL" }

-- ---- build ------------------------------------------------------------------------------------------------------------
-- rep = DexAudit.run({}) (its live / roster / content parts) -> the table
function T.build(rep)
  local Content = require("src.colosseum.plus.PlusContent")
  local QD = require("src.colosseum.plus.ux.QuestDest")
  local Place = require("src.online.PlaceNames")
  local c = rep.content
  local out = { version = 1, places = {}, wild = {}, shadow = {}, gift = {} }
  local graph = QD.graphOf(c)
  local problems = {}
  local function problem(s) problems[#problems + 1] = s end

  local function questTitle(id) local q = c.quests[id]; return q and q.title or nil end
  local function chapterWords(ch, words)
    local t = ch ~= "" and ch and questTitle(T.CHAPTER_QUEST[ch] or ch:lower()) or nil
    local s = t and ("Chapter \"" .. t .. "\"") or nil
    if words and words ~= "" then s = s and (s .. " - " .. words) or (words:sub(1, 1):upper() .. words:sub(2)) end
    return s
  end
  local function areaWords(a)
    if not a then return nil end
    local w = T.GATE[a.gate or ""]
    if not w and a.gate and a.gate:match("^[PIE]%d+$") then w = "" end
    if not w then problem("no words for the gate '" .. tostring(a.gate) .. "' of area " .. tostring(a.id)); w = "" end
    return chapterWords(a.chapter, w)
  end
  local function roomWords(room)
    for _, r in ipairs(T.ROOM_GATE) do
      if room:sub(1, #r[1]) == r[1] then
        if type(r[2]) == "string" then return areaWords(rep.areaDef[r[2]]) end
        return chapterWords(r[2][1], r[2][2])
      end
    end
    local rn = room:match("^plus:road_(r%d+)$")
    if rn and rep.areaDef[rn] then return areaWords(rep.areaDef[rn]) end
    return nil
  end

  local function title(room)
    local r = c.rooms[room]
    local s = r and r.title
    if type(s) ~= "string" or s:find("^TEST") then return nil end
    if s:find("^No%. ") then return "No. " .. Place.titleCase(s:sub(5)) end
    if s:gsub("No%.", ""):upper() == s:gsub("No%.", "") then s = Place.titleCase(s) end
    s = s:gsub("([%-%(])(%l)", function(a, b) return a .. b:upper() end)
    return s
  end

  -- the way in: from `room` out through the doors to a room the world map knows -> anchor room, z of the door there
  local function classify(room)
    if room:sub(1, 5) ~= "plus:" then return "disc" end
    local r = c.rooms[room]
    if not r then return nil end
    if type(r.townMap) == "table" then return "town" end
    if T.PARENT[room] then return "side" end
    if r.road then return "road" end
    return nil
  end
  local function doorZ(from, to)
    for _, d in ipairs((c.rooms[from] or {}).doors or {}) do if d.to and d.to.room == to and tonumber(d.z) then return math.floor(d.z + 0.5) end end
    return nil
  end
  local function anchor(room)
    local z
    for _ = 1, 6 do
      room = T.VIA[room] or room
      local k = classify(room)
      if k == "side" then local p = T.PARENT[room]; z = doorZ(p, room); room = p
      elseif k then return room, z
      else
        local prev, frontier, hit = { [room] = room }, { room }, nil
        for _ = 1, QD.MAX_HOPS do
          local nx = {}
          for _, r in ipairs(frontier) do
            local nb = {}
            for n in pairs(graph[r] or {}) do nb[#nb + 1] = n end
            table.sort(nb)
            for _, n in ipairs(nb) do
              if not prev[n] then
                prev[n] = r
                if classify(n) then hit = hit or n elseif T.VIA[n] then prev[T.VIA[n]] = prev[T.VIA[n]] or n; nx[#nx + 1] = T.VIA[n] else nx[#nx + 1] = n end
              end
            end
          end
          if hit then break end
          frontier = nx
        end
        if not hit then
          -- (a ride or a time slip: QuestDest's own table of ways in)
          local a = QD.areaOf(c, room)
          return a and (a.kind == "disc" and a.room or a.id) or nil, nil
        end
        z = doorZ(hit, prev[hit])
        room = hit
      end
    end
    return room, z
  end

  -- what opens a room that a table of area `a` rolls in
  local function wordsFor(room, a)
    for _, r in ipairs(T.ROOM_FIRST) do if room:sub(1, #r[1]) == r[1] then return chapterWords(r[2][1], r[2][2]) end end
    if room:find("^plus:road_r%d+$") then local w = roomWords(room); if w then return w end end -- a road opens as the road does
    local pre = room:match("^plus:([ei]%d+)_")
    local ch = pre and pre:upper() or T.HUNT[room:match("^plus:(lq%d+)_") or ""]
    if ch and a and a.chapter ~= ch then return chapterWords(ch, "") end
    return areaWords(a) or roomWords(room)
  end

  local placeIx = {}
  local function place(room, name, words)
    local key = room .. "|" .. (name or "") .. "|" .. (words or "")
    if placeIx[key] then return placeIx[key] end
    local nm = name or title(room)
    local disc = room:sub(1, 5) ~= "plus:"
    if not nm and not disc then problem("no readable name for " .. room) end
    local at, z = anchor(room)
    if not at then problem("no way in on the map for " .. room) end
    local p = { room = room, name = nm, at = at ~= room and at or nil, z = z, opens = words }
    out.places[#out.places + 1] = p
    placeIx[key] = #out.places
    return #out.places
  end

  -- weather zones: table -> its zone (name, room)
  local zoneOf = {}
  do
    local W2 = require("src.colosseum.plus.weather.WeatherZones2")
    local function refs(v, z, room, depth)
      if type(v) == "string" then if c.encounters[v] then zoneOf[v] = zoneOf[v] or {}; zoneOf[v][room .. z.id] = { z = z, room = room } end
      elseif type(v) == "table" and depth < 5 then for _, x in pairs(v) do refs(x, z, room, depth + 1) end end
    end
    for room, zs in pairs(W2.ZONES) do for _, z in ipairs(zs) do refs(z, z, room, 0) end end
  end

  -- ---- wild ----------------------------------------------------------------------------------------------------------
  local refs = {}
  for ref in pairs(rep.live) do if not ref:find("^test") then refs[#refs + 1] = ref end end
  table.sort(refs)
  local wild = {} -- [dex][place .. how] = row
  local roomText = {} -- one line per room: the one that asks for the most, when several tables are rolled there
  local spotsOf = {}
  for _, ref in ipairs(refs) do
    local t = c.encounters[ref]
    local how = T.ONCE[ref] and "once" or T.HOW[ref] or t.method or "walk"
    local spots = {}
    local a = rep.areaDef[t.area or ""]
    if zoneOf[ref] then
      for _, z in pairs(zoneOf[ref]) do
        local nm = z.z.name or z.z.title
        if type(nm) ~= "string" then problem("no name for weather zone " .. tostring(z.z.id)) end
        local w = roomWords(z.room) or ""
        if z.z.mode == "schedule" then w = w .. (w ~= "" and " - " or "") .. "while it rains there" end
        spots[#spots + 1] = { room = z.room, name = Place.titleCase(nm or "?") .. ", " .. (title(z.room) or ""), words = w ~= "" and w or nil }
      end
    else
      local seen = {}
      if T.ROOM_OF[ref] then seen[T.ROOM_OF[ref]] = true end
      for w in pairs(rep.live[ref].where) do
        local r = not w:find("^UNLINKED") and (w:match("^(plus:[%w_]+)") or w:match("^overlay:([%w_]+)") or w:match("^fish[^@]*@(plus:[%w_]+)") or w:match("^fish[^@]*@overlay:([%w_]+)") or w:match("^fish[^@]*@([%w_:]+)$"))
        if r then seen[r] = true end
      end
      if ref == "i4.natu" then seen = { ["plus:relic_circle"] = true } end
      for r in pairs(seen) do spots[#spots + 1] = { room = r, plain = true }
        local w = wordsFor(r, a)
        if w and (not roomText[r] or #w > #roomText[r] or (#w == #roomText[r] and w < roomText[r])) then roomText[r] = w end
      end
    end
    if #spots == 0 then problem("no room for the wild table " .. ref) end
    table.sort(spots, function(x, y) return x.room .. (x.name or "") < y.room .. (y.name or "") end)
    spotsOf[#spotsOf + 1] = { t = t, how = how, spots = spots }
  end
  for _, so in ipairs(spotsOf) do
    local t, how = so.t, so.how
    for _, s in ipairs(so.spots) do
      local px = place(s.room, s.name, s.plain and roomText[s.room] or s.words)
      for _, m in ipairs(t.mons or {}) do
        local d = m.dex or rep.idx2dex[m.species]
        if d and (m.weight or 1) > 0 then
          wild[d] = wild[d] or {}
          local key = px .. how
          local r = wild[d][key]
          local time = (t.time == "day" or t.time == "night") and t.time or nil
          if not r then wild[d][key] = { p = px, how = how, t = time, a = m.min, b = m.max or m.min }
          else
            if r.t ~= time then r.t = nil end
            r.a, r.b = math.min(r.a, m.min), math.max(r.b, m.max or m.min)
          end
        end
      end
    end
  end
  local RANK = { walk = 1, smash = 2, surf = 3, fish = 4, dive = 5, once = 9 }
  local function easier(x, y)
    if (x.how == "once") ~= (y.how == "once") then return y.how == "once" end
    if x.a ~= y.a then return x.a < y.a end
    if x.how ~= y.how then return (RANK[x.how] or 6) < (RANK[y.how] or 6) end
    if x.p ~= y.p then return x.p < y.p end
    return x.b < y.b
  end
  for d, set in pairs(wild) do
    local l = {}
    for _, r in pairs(set) do l[#l + 1] = r end
    table.sort(l, easier)
    out.wild[d] = l
  end

  -- ---- Heart of Orre's own Shadows -----------------------------------------------------------------------------------
  local function fightRoom(key)
    if T.FIGHT[key] then return T.FIGHT[key] end
    local w = rep.trainerPlaced[key] or ""
    local r = w:match("^(plus:[%w_]+)$") or w:match("^overlay:([%w_]+)$")
    if r then return r end
    local f = w:match("^ref:data/rooms/([%w_]+)%.lua$")
    if f and c.rooms["plus:" .. f] then return "plus:" .. f end
    local ns, id = key:match("^([^%.]+)%.(.+)$")
    local q = c.quests[ns]
    for _, s in ipairs(q and q.steps or {}) do
      if (s.flag == "beat_" .. id or s.id == id) and type(s.where) == "table" and s.where.room then return s.where.room end
    end
    for rid, rm in pairs(c.rooms) do for _, n in ipairs(rm.npcs or {}) do if n.talk == ns .. ".talk_" .. id then return rid end end end
    return nil
  end
  local Roam = require("src.colosseum.plus.daynight.Roamers")
  local roam = {}
  for _, r in ipairs(Roam.LIST) do roam[r.key] = r end
  for _, row in ipairs(rep.roster.list) do
    local d = row.dex
    local list = out.shadow[d] or {}
    out.shadow[d] = list
    local key
    do -- the row's own holder first (a rematch / a guard can field the same row), then by name: the same answer every run
      local ks, hold = {}, (row.holder or ""):lower()
      for _, k in ipairs(rep.rowFielded[row.id] or {}) do if rep.trainerPlaced[k] and not rep.trainerPlaced[k]:find("^UNLINKED") then ks[#ks + 1] = k end end
      table.sort(ks, function(x, y)
        local hx, hy = hold:find(x:match("%.(.+)$"), 1, true) ~= nil, hold:find(y:match("%.(.+)$"), 1, true) ~= nil
        if hx ~= hy then return hx end
        return x < y
      end)
      key = ks[1]
    end
    if row.side == "raid" then list[#list + 1] = { who = T.RAID, lv = row.level }
    elseif roam[row.id] then
      local r = roam[row.id]
      local rooms, seen = {}, {}
      for _, x in ipairs(r.rooms or {}) do if not seen[x] then seen[x] = true; rooms[#rooms + 1] = x end end
      for room, zs in pairs(require("src.colosseum.plus.weather.WeatherZones2").ZONES) do for _, z in ipairs(zs) do for _, id in ipairs(r.zones or {}) do if z.id == id and not seen[room] then seen[room] = true; rooms[#rooms + 1] = room end end end end
      table.sort(rooms)
      local ps = {}
      for _, x in ipairs(rooms) do ps[#ps + 1] = place(x, nil, roomWords(x)) end
      list[#list + 1] = { who = "roams the wild", t = (r.hours == "day" or r.hours == "night") and r.hours or nil, w = r.hours == "weather" and "in the weather zones, while the weather blows" or nil, lv = row.level, ps = ps }
    elseif T.LOOSE[row.id] then
      local x = T.LOOSE[row.id]
      list[#list + 1] = { who = x.who, lv = row.level, ps = { place(x.rooms[1], nil, chapterWords(x.ch[1], x.ch[2])) } }
    elseif key then
      local tr = c.trainers[key]
      local nm = tr.name and Content.text(c, key:match("^([^%.]+)"), tr.name, "en") or nil
      if type(nm) == "table" then nm = table.concat(nm, " ") end
      local room = fightRoom(key)
      if not room then problem("no room for the Shadow fight " .. key .. " (" .. row.id .. ")") end
      if not nm then problem("no name for the trainer " .. key) end
      list[#list + 1] = { who = "held by " .. (nm or "?"), lv = row.level, ps = room and { place(room, nil, chapterWords(row.chapter, "")) } or nil }
    else problem("no way for the Shadow row " .. row.id) end
  end

  -- ---- gifts ---------------------------------------------------------------------------------------------------------
  local function gift(d, g) out.gift[d] = out.gift[d] or {}; for _, x in ipairs(out.gift[d]) do if x.who == g.who then return end end; table.insert(out.gift[d], g) end
  for d = 1, 386 do
    local srcs = {}
    for i, s in ipairs(rep.src[d]) do srcs[i] = s end
    table.sort(srcs, function(x, y) if x.kind ~= y.kind then return x.kind < y.kind end return x.where < y.where end)
    for _, s in ipairs(srcs) do
      if s.kind == "gift" or s.kind == "gift_egg" or s.kind == "gift_choice" then
        local lv = tonumber(s.where:match("Lv(%d+)"))
        local qid = s.where:match("^data/quests/([%w_]+)%.lua")
        local cup = s.where:match("^e12 (%w+) cup prize")
        local fos = s.where:match("^e12 fossil (%w+)")
        if s.where:find("^disc starter pair") then gift(d, { who = "with you from the start of the story" })
        elseif s.where:find("^disc story gift") then gift(d, { who = "a gift from Duking in the original story", ps = { place("M2_out", nil, nil) } })
        elseif cup then gift(d, { who = "prize of Realgam's " .. cup:upper() .. " CUP", lv = lv, ps = { place("D4_out", nil, chapterWords("E12", "")) } })
        elseif fos then
          local site = s.where:match("site (plus:[%w_]+)")
          gift(d, { who = "revive the " .. T.FOSSIL[fos] .. " at Realgam's cups - the fossil lies here:", lv = lv, ps = { place(site, nil, chapterWords("E12", "")) } })
        elseif s.kind == "gift_choice" then
          local q = c.quests.sq05
          gift(d, { who = "a choice of one of two in the quest \"" .. q.title .. "\"", lv = 15, ps = q.where and { place(q.where.room, nil, nil) } or nil })
        elseif qid then
          local q = c.quests[qid]
          gift(d, { who = (s.kind == "gift_egg" and "an EGG" or "a gift") .. " in the " .. (q.type == "main" and "chapter" or "side quest") .. " \"" .. q.title .. "\"", lv = lv,
            ps = q.where and q.where.room and { place(q.where.room, nil, nil) } or nil })
        else problem("no words for the gift " .. s.where) end
      end
    end
  end

  -- places nothing uses any more never appear: every one was added by a row above
  out.problems = problems
  return out
end

-- ---- the file ---------------------------------------------------------------------------------------------------------
local function q(s) return ("%q"):format(s):gsub("\\\n", "\\n") end
function T.serialize(o)
  local L = {}
  local function add(s) L[#L + 1] = s end
  add("-- GENERATED by tools/colosseum_plus/dex/make_dex_places.lua (dexw1) - do not edit: run the tool after any change to the wild")
  add("-- tables, the Shadow roster, the gifts or the rooms' titles (tests/colosseum_dexw1_test.lua says when it is old).")
  add("-- places = { room, name (nil = a disc room: its own name from the player's import), at / z = where its way in is on the map, opens }")
  add("-- wild[dex] = { { p = place, how, t = day / night, a / b = levels } } easiest first; shadow / gift[dex] = { { who, lv, ps = places } }")
  add("return {")
  add(" version = " .. o.version .. ",")
  add(" places = {")
  for i, p in ipairs(o.places) do
    local s = { "room = " .. q(p.room) }
    if p.name then s[#s + 1] = "name = " .. q(p.name) end
    if p.at then s[#s + 1] = "at = " .. q(p.at) end
    if p.z then s[#s + 1] = "z = " .. p.z end
    if p.opens then s[#s + 1] = "opens = " .. q(p.opens) end
    add("  { " .. table.concat(s, ", ") .. " }, -- " .. i)
  end
  add(" },")
  add(" wild = {")
  for d = 1, 386 do
    if o.wild[d] then
      local r = {}
      for _, w in ipairs(o.wild[d]) do r[#r + 1] = "{ p = " .. w.p .. ", how = " .. q(w.how) .. (w.t and (", t = " .. q(w.t)) or "") .. ", a = " .. w.a .. ", b = " .. w.b .. " }" end
      add("  [" .. d .. "] = { " .. table.concat(r, ", ") .. " },")
    end
  end
  add(" },")
  for _, k in ipairs({ "shadow", "gift" }) do
    add(" " .. k .. " = {")
    for d = 1, 386 do
      if o[k][d] and #o[k][d] > 0 then
        local r = {}
        for _, w in ipairs(o[k][d]) do
          r[#r + 1] = "{ who = " .. q(w.who) .. (w.t and (", t = " .. q(w.t)) or "") .. (w.w and (", w = " .. q(w.w)) or "") .. (w.lv and (", lv = " .. w.lv) or "") .. (w.ps and (", ps = { " .. table.concat(w.ps, ", ") .. " }") or "") .. " }"
        end
        add("  [" .. d .. "] = { " .. table.concat(r, ", ") .. " },")
      end
    end
    add(" },")
  end
  add("}")
  return table.concat(L, "\n") .. "\n"
end

if not DEXW1_TOOL_ONLY then
  package.path = "./?.lua;./?/init.lua;" .. package.path
  love = love or {}; love.timer = love.timer or { getTime = os.clock }
  local rep = require("src.colosseum.plus.dex.DexAudit").run({})
  local o = T.build(rep)
  for _, s in ipairs(o.problems) do print("PROBLEM " .. s) end
  local n = 0
  for _ in pairs(o.wild) do n = n + 1 end
  print(("places %d, species with a wild place %d, problems %d"):format(#o.places, n, #o.problems))
  if #o.problems == 0 then
    local fh = assert(io.open(T.OUT, "wb")); fh:write(T.serialize(o)); fh:close()
    print("wrote " .. T.OUT)
  end
end

return T
