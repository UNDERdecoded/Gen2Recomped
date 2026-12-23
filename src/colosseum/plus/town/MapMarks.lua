-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MAPMARKS round 1 (user 2026-12-22: "newly added cities that are added to the map should use the games own
-- map city markers"): the + towns (town/TownMap) and the road camps (hm/HmFlyCamps) on the world map's FLY / FAST TRAVEL
-- screen are drawn AS THE DISC'S OWN PLACE MARKERS.
--
-- What the disc's marker is (window 0xBD, worldmap/WorldMapScreen; FORMATS "The world map screen"): one 33 x 33 element per
-- place, all nine with the SAME sprite (the red / white diamond of world_map's small atlas) at element alpha 191, flag 0x80
-- (choosable). The element's second sprite (the menu runner's cursor object) has sprite alpha 0 - the game shows the choice
-- with its own cursor instead: the crosshair lines through the marker, the four corner brackets whose spread bounces 12 <->
-- 20, the glide from marker to marker by cos(timer), the description fading out and in, and the "you are here" dot (alpha
-- bouncing 64 <-> 255) on the HOME marker. A place whose flag is clear is NOT drawn and cannot be chosen. That is all the
-- disc has: no per-place art, no "not visited" look, no smaller marker.
--
-- So here (nothing hand-drawn; every pixel is the user's own disc atlas, read at run time):
--   * each + town is an EXTRA ELEMENT of the screen's own element list, a copy of the place markers' element (sprite,
--     size, alpha), inserted right after the disc's markers - drawn by WorldMapScreen's own loop, so the field fade, the
--     crosshair / brackets / dot over it and touch hit-tests behave exactly as for a disc place; not visited = not there;
--   * a road camp is the same marker element drawn smaller (21 x 21, centred where a 33 marker would be): secondary;
--   * the cursor's glide, brackets and crosshair need nothing: they follow the element's position;
--   * the description box: the disc's own text element and fade (WorldMap.showing), with the town's lines;
--   * HOME (the dot) sits on the town when the map is opened in it;
--   * the pad / keys / taps: direction links to and from every + marker (a copy of the disc's table; see M.plan).
-- Per screen only: the disc's cached layout / element list are never changed (a per-screen overlay table).

local M = {}
M.CAMP = 21                 -- the camps' marker size (the disc's 33 scaled)
M.CONE = 1.25               -- a straight direction takes markers within |perp| <= 1.25 x along
M.DIAG = 0.6                -- a diagonal one within 0.6 x along of its 45-degree line
M.stats = { syncs = 0, towns = 0, camps = 0, links = 0, moved = 0, dropped = 0, errors = 0 }

local VEC = { [1] = { 0, -1 }, [2] = { 1, 0 }, [4] = { 0, 1 }, [8] = { -1, 0 },
  [3] = { 0.70710678, -0.70710678 }, [6] = { 0.70710678, 0.70710678 }, [12] = { -0.70710678, 0.70710678 }, [9] = { -0.70710678, -0.70710678 } }
M.DIRS = { 1, 2, 4, 8, 3, 6, 12, 9 }
local OPP = { [1] = 4, [2] = 8, [4] = 1, [8] = 2, [3] = 12, [6] = 9, [12] = 3, [9] = 6 }
M.OPP = OPP

-- pure: a direction mask from a screen delta (up 1, right 2, down 4, left 8): the dominant axis
function M.maskOf(dx, dy)
  if math.abs(dx) >= math.abs(dy) then return dx >= 0 and 2 or 8 end
  return dy >= 0 and 4 or 1
end

-- pure: the score of a marker dx, dy away in direction dir (nil = not that way); smaller = better
function M.cone(dir, dx, dy)
  local v = VEC[dir]
  if not v then return nil end
  local along = dx * v[1] + dy * v[2]
  if along <= 0.5 then return nil end
  local perp = math.abs(dy * v[1] - dx * v[2])
  local lim = (dir == 1 or dir == 2 or dir == 4 or dir == 8) and M.CONE or M.DIAG
  if perp > along * lim then return nil end
  return along * along + 2 * perp * perp
end

-- pure: the place markers' element (the first place row's: sprite, size, alpha), or nil
function M.template(d)
  local L = d and d.layout
  for _, p in ipairs(d and d.model and d.model.places or {}) do
    local e = L and L.elements and L.elements[p.part]
    if e and e.s and e.s > 0 and e.w and e.w > 0 then return e, p.part end
  end
  return nil
end

-- pure: the direction links for the + markers.
--   nodes = { [el] = { x, y } } every marker on the map now (top-left of a 33 box), plus = { { el, near = el? } } in order,
--   claimed = { ["from:dir"] = true } pairs already taken (the camps' links)
-- IN: each + marker is reached from its `near` marker in the dominant direction toward it (that link goes in front of the
-- disc's table: the press lands on the + marker first; pressing on carries to the disc's next marker through the + marker's
-- own OUT links); a near that is not on the map (or whose direction is taken) falls back to the nearest marker with a free
-- direction. OUT: from each + marker, every direction (and diagonal) still free goes to the nearest marker that way.
function M.plan(nodes, plus, claimed)
  claimed = claimed or {}
  local links = {}
  local function add(from, to, dir)
    links[#links + 1] = { from = from, to = to, dir = dir, plusMark = true }
    claimed[from .. ":" .. dir] = true
  end
  local ids = {}
  for el in pairs(nodes) do ids[#ids + 1] = el end
  table.sort(ids)
  for _, p in ipairs(plus) do
    local me = nodes[p.el]
    if me then
      local cands = {}
      if p.near and nodes[p.near] and p.near ~= p.el then cands[1] = p.near end
      local rest = {}
      for _, el in ipairs(ids) do
        if el ~= p.el and el ~= p.near then
          local q = nodes[el]
          rest[#rest + 1] = { el = el, d = (q[1] - me[1]) ^ 2 + (q[2] - me[2]) ^ 2 }
        end
      end
      table.sort(rest, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.el < b.el end)
      for _, r in ipairs(rest) do cands[#cands + 1] = r.el end
      for _, from in ipairs(cands) do
        local q = nodes[from]
        local m = M.maskOf(me[1] - q[1], me[2] - q[2])
        if not claimed[from .. ":" .. m] then
          add(from, p.el, m)
          if not claimed[p.el .. ":" .. OPP[m]] then add(p.el, from, OPP[m]) end
          break
        end
      end
    end
  end
  for _, p in ipairs(plus) do
    local me = nodes[p.el]
    if me then
      for _, dir in ipairs(M.DIRS) do
        if not claimed[p.el .. ":" .. dir] then
          local best, bs
          for _, el in ipairs(ids) do
            if el ~= p.el then
              local q = nodes[el]
              local sc = M.cone(dir, q[1] - me[1], q[2] - me[2])
              if sc and (not bs or sc < bs) then best, bs = el, sc end
            end
          end
          if best then add(p.el, best, dir) end
        end
      end
    end
  end
  return links
end

-- pure: a free spot beside an anchor for a marker of size `size` (top-left of its 33 box), away from every node
M.SPOTS = { { 38, 10 }, { -38, 10 }, { 4, 38 }, { 4, -38 }, { 38, 40 }, { -38, 40 }, { 38, -30 }, { -38, -30 }, { 70, 10 }, { -70, 10 } }
function M.freeSpot(nodes, ax, ay, self)
  for _, o in ipairs(M.SPOTS) do
    local x, y = ax + o[1], ay + o[2]
    local ok = x >= 0 and y >= 0 and x <= 607 and y <= 300
    for el, q in pairs(nodes) do
      if ok and el ~= self and math.abs(q[1] - x) < 30 and math.abs(q[2] - y) < 30 then ok = false end
    end
    if ok then return x, y end
  end
  return ax + 38, ay + 10
end

M.NUDGE = { { 0, 8 }, { 0, -8 }, { 8, 0 }, { -8, 0 }, { 0, 14 }, { 0, -14 }, { 14, 0 }, { -14, 0 }, { 10, 10 }, { -10, 10 }, { 10, -10 }, { -10, -10 },
  { 0, 20 }, { 0, -20 }, { 20, 0 }, { -20, 0 } }

-- the camps whose road starts and ends at the same place (a loop road such as THE NORTHREACH's): HmFlyCamps put them
-- on that place's own marker. They go beside the road's TOWN marker (or the place's) instead; a camp that IS the town's
-- landing (same room + entry) is dropped (the town's marker already takes Wes there).
function M.fixCamps(scr, nodes)
  local st = scr.st
  local moved, drop = {}, {}
  local townOf = {}
  for _, t in ipairs(scr.plusTowns or {}) do townOf[t.id] = t end
  local seenId = {}
  for _, c in ipairs(scr.plusCamps or {}) do
    if c.el and seenId[c.id] then drop[c.el] = true end -- a stop listed twice on its road (same id, same spot): one marker
    for _, t in ipairs(scr.plusTowns or {}) do if c.el and t.title == c.title then drop[c.el] = true end end -- mapmarks2: a town's own landing stop (the sea's DRIFTWOOD ISLE quay): the town's marker is it
    seenId[c.id] = true
    if drop[c.el] then
    elseif c.a and c.a == c.b and c.el then
      local t = townOf[c.room]
      if t and t.entry == c.entry then
        drop[c.el] = true
      else
        local anchor = t and t.el or c.anchorEl
        local ap = anchor and scr.pos[anchor]
        if not ap then
          for el, q in pairs(nodes) do if el ~= c.el and scr.pos[c.el] and q[1] == scr.pos[c.el][1] and q[2] == scr.pos[c.el][2] then ap = q; anchor = el end end
        end
        if ap then
          local x, y = M.freeSpot(nodes, ap[1], ap[2], c.el)
          scr.pos[c.el] = { x, y }
          nodes[c.el] = { x, y }
          moved[#moved + 1] = { el = c.el, near = anchor }
          M.stats.moved = M.stats.moved + 1
        end
      end
    end
  end
  -- every camp off the other markers: a few pixels' slide (its road's spot between two towns can touch a third marker)
  local function box(el, q)
    local isCamp = false
    for _, c in ipairs(scr.plusCamps or {}) do if c.el == el then isCamp = true end end
    local off, w = 0, 33
    if isCamp then off = math.floor((33 - M.CAMP) / 2); w = M.CAMP end
    return q[1] + off, q[2] + off, w
  end
  for _, c in ipairs(scr.plusCamps or {}) do
    local q = c.el and not drop[c.el] and nodes[c.el]
    if q then
      local function clear(x, y)
        local ax, ay, aw = box(c.el, { x, y })
        for el, o in pairs(nodes) do
          if el ~= c.el and not drop[el] then
            local bx, by, bw = box(el, o)
            if ax < bx + bw + 1 and bx < ax + aw + 1 and ay < by + bw + 1 and by < ay + aw + 1 then return false end
          end
        end
        return true
      end
      if not clear(q[1], q[2]) then
        for _, o in ipairs(M.NUDGE) do
          local x, y = q[1] + o[1], q[2] + o[2]
          if clear(x, y) then
            nodes[c.el] = { x, y }; scr.pos[c.el] = { x, y }
            M.stats.nudged = (M.stats.nudged or 0) + 1
            break
          end
        end
      end
    end
  end
  if next(drop) then
    local keep = {}
    for _, c in ipairs(scr.plusCamps) do if not drop[c.el] then keep[#keep + 1] = c end end
    scr.plusCamps = keep
    local ch = {}
    for _, e in ipairs(st.choosable) do if not drop[e] then ch[#ch + 1] = e end end
    st.choosable = ch
    for el in pairs(drop) do st.shown[el] = nil; nodes[el] = nil; M.stats.dropped = M.stats.dropped + 1 end
  end
  return moved, drop
end

-- the town / camp description lines (title + the + text file's lines)
function M.lines(title, blurb)
  local out = { tostring(title or "") }
  if type(blurb) == "table" then for _, l in ipairs(blurb) do out[#out + 1] = tostring(l) end
  elseif type(blurb) == "string" and blurb ~= "" then out[#out + 1] = blurb end
  return out
end

local function plusText(key)
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = B and B.active
  if not s then return nil end
  local C = require("src.colosseum.plus.PlusContent")
  local ns, k = tostring(key or ""):match("^([^%.]+)%.(.+)$")
  if not ns then return nil end
  local v = C.text(s.watcher.content, ns, k, "en")
  return v
end
M.text = plusText

-- the screen's + markers: element overlay, links, the description lines (called after TownMap / HmFlyCamps add theirs)
function M.sync(scr)
  M.install()
  local st = scr.st
  local d = scr.d0 or scr.d
  scr.d0 = d
  local tpl = M.template(d)
  if not tpl then return false end
  M.stats.syncs = M.stats.syncs + 1
  -- every marker on the map now
  local nodes = {}
  for _, e in ipairs(st.choosable) do local p = scr.pos[e]; if p then nodes[e] = { p[1], p[2] } end end
  local moved = M.fixCamps(scr, nodes)
  -- the links: the disc's table + the camps' own (HmFlyCamps: town -> camp -> town in front), then the + markers'
  local movedSet = {}
  for _, m in ipairs(moved) do movedSet[m.el] = true end
  local base, claimed = {}, {}
  for _, k in ipairs(st.links or {}) do
    local keep = not k.plusMark and not k.plusTown
    if keep and k.plusCamp and (movedSet[k.from] or movedSet[k.to] or not nodes[k.from] or not nodes[k.to]) then keep = false end
    if keep then
      base[#base + 1] = k
      if k.plusCamp then claimed[k.from .. ":" .. k.dir] = true end
    end
  end
  local plus = {}
  for _, t in ipairs(scr.plusTowns or {}) do if nodes[t.el] then plus[#plus + 1] = { el = t.el, near = t.nearEl } end end
  for _, m in ipairs(moved) do plus[#plus + 1] = m end
  local mine = M.plan(nodes, plus, claimed)
  local links = {}
  for _, k in ipairs(mine) do links[#links + 1] = k end
  for _, k in ipairs(base) do links[#links + 1] = k end
  st.links = links
  M.stats.links = M.stats.links + #mine
  -- the elements: copies of the place markers' element, after the disc's markers in the window's order
  local extra, text = {}, {}
  for _, t in ipairs(scr.plusTowns or {}) do
    local p = scr.pos[t.el]
    if p and nodes[t.el] then
      extra[#extra + 1] = { i = t.el, e = { x = p[1], y = p[2], w = tpl.w, h = tpl.h, s = tpl.s, s2 = tpl.s2, a = tpl.a, f = tpl.f, m = 0, plusMark = "town" } }
      text[t.el] = { plusLines = t.lines or M.lines(t.title) }
      M.stats.towns = M.stats.towns + 1
    end
  end
  for _, c in ipairs(scr.plusCamps or {}) do
    local p = scr.pos[c.el]
    if p and nodes[c.el] then
      local off = math.floor((tpl.w - M.CAMP) / 2)
      extra[#extra + 1] = { i = c.el, e = { x = p[1] + off, y = p[2] + off, w = M.CAMP, h = M.CAMP, s = tpl.s, s2 = tpl.s2, a = tpl.a, f = tpl.f, m = 0, plusMark = "camp" } }
      local blurb = plusText("mapmarks.camp_" .. tostring(c.id)) or plusText("mapmarks.camp") or { "A place to rest and save on", "the open road." } -- mapmarks2: each stop's own lines
      text[c.el] = { plusLines = M.lines(c.title, blurb) }
      M.stats.camps = M.stats.camps + 1
    end
  end
  local elements = setmetatable({}, { __index = d.layout.elements })
  for _, x in ipairs(extra) do elements[x.i] = x.e end
  local layout = setmetatable({ elements = elements }, { __index = d.layout })
  local els, last = {}, 0
  for k, el in ipairs(d.els) do if st.rowOf[el.i] then last = k end end
  for k, el in ipairs(d.els) do
    els[#els + 1] = el
    if k == last then for _, x in ipairs(extra) do els[#els + 1] = x end end
  end
  if last == 0 then for _, x in ipairs(extra) do els[#els + 1] = x end end
  scr.d = setmetatable({ els = els, layout = layout }, { __index = d })
  st.plusText = text
  scr.mapMarks = { towns = #(scr.plusTowns or {}), camps = #(scr.plusCamps or {}), extra = #extra, links = #mine }
  -- HOME: the map opened in a + town -> the dot on its marker
  local here = scr.E and scr.E._plusTravel and scr.E._plusTravel.here
  for _, t in ipairs(scr.plusTowns or {}) do if here and t.id == here and nodes[t.el] then st.home = t.el end end
  pcall(M.pictures, scr) -- mapmarks2: the towns' pictures in the place-picture frame
  M.last = scr.mapMarks
  return true
end

-- ---- MAPMARKS round 2: the town's PICTURE in the description panel's picture frame ----------------------------------
-- The disc's place picture: element 2331's 134 x 100 rectangle, filled with a 134 x 100 "mapsnap" texture (the whole
-- picture, no letterbox), the old one fading out over it while the cursor glides. A + town's picture is made the same
-- size from the player's OWN loading picture of the town's room (src/colosseum/LoadPics: the 40-degree establishing
-- shot, actors hidden, saved in colosseum_loadpics/ the first time the room is up) - centre-cropped to the frame's
-- aspect and scaled down; a town not pictured yet: when the map is opened IN it, the room is pictured now (LoadPics'
-- own capture, once; the file arrives from its thread a moment later and the frame picks it up); otherwise a styled
-- stand-in (the town's area colour as LoadPics' backdrop, a horizon band, its name). Nothing is shipped.
-- The pictures are textures of the screen's own ui (registered per ui; GameUi:release frees them with the rest).
M.PIC_BASE = 0x7E00            -- the fake picture ids (word >> 16) of the + pictures (the disc's are file ids ~0x0C5x)
M.picStats = { real = 0, fallback = 0, captures = 0, refresh = 0 }

local function picFrame(d)
  local S = require("src.colosseum.worldmap.WorldMapScreen")
  local e = d.layout.elements[S.EL.PIC]
  if e and e.w and e.h and e.w > 0 and e.h > 0 then return math.abs(e.w), math.abs(e.h) end
  return nil
end

-- pure: the source rectangle that centre-crops an iw x ih picture to the w : h aspect
function M.crop(iw, ih, w, h)
  local a = w / h
  if iw / ih > a then local cw = ih * a; return (iw - cw) / 2, 0, cw, ih end
  local ch = iw / a
  return 0, (ih - ch) / 2, iw, ch
end

local function loadPicFile(id)
  local LP = require("src.colosseum.LoadPics")
  local rec = LP.index().rooms[id]
  local file = rec and rec.file
  if file and love.filesystem.getInfo(LP.DIR .. "/" .. file) then return LP.DIR .. "/" .. file end
  return nil
end
M.loadPicFile = loadPicFile

-- a w x h Image of town t: its loading picture, or the stand-in; -> Image, real (bool)
function M.makePicture(t, w, h)
  local g = love.graphics
  local LP = require("src.colosseum.LoadPics")
  local path = loadPicFile(t.id)
  local cv = g.newCanvas(w, h, { dpiscale = 1 })
  local real = false
  g.push("all")
  g.setCanvas(cv)
  g.origin(); g.setShader(); g.clear(0, 0, 0, 1)
  if path then
    local ok, img = pcall(g.newImage, path)
    if ok and img then
      img:setFilter("linear", "linear")
      local iw, ih = img:getDimensions()
      local sx, sy, sw, sh = M.crop(iw, ih, w, h)
      g.setColor(1, 1, 1, 1)
      g.draw(img, g.newQuad(sx, sy, sw, sh, iw, ih), 0, 0, 0, w / sw, h / sh)
      img:release()
      real = true
    end
  end
  if not real then
    local c = LP.areaColour(LP.area(t.id))
    for y = 0, h - 1 do
      local k = 0.55 + 0.65 * (y / h)
      g.setColor(c[1] * k, c[2] * k, c[3] * k, 1)
      g.rectangle("fill", 0, y, w, 1)
    end
    g.setColor(c[1] * 1.6, c[2] * 1.6, c[3] * 1.6, 0.55)
    g.rectangle("fill", 0, math.floor(h * 0.62), w, 2)
    g.setColor(1, 1, 1, 0.9)
    local f = g.getFont()
    local name = tostring(t.title or "")
    local sc = math.min(1, (w - 8) / math.max(1, f:getWidth(name)))
    g.print(name, math.floor((w - f:getWidth(name) * sc) / 2), math.floor(h * 0.62 - f:getHeight() * sc - 4), 0, sc, sc)
  end
  g.pop()
  local data = cv:newImageData()
  cv:release()
  local img = g.newImage(data)
  img:setFilter("linear", "linear")
  return img, real
end

-- every town of the screen gets its picture word (st.plusPic) and its texture in the screen's ui
function M.pictures(scr)
  local st, ui = scr.st, scr.ui
  if not (ui and ui.doc and ui.images and scr.d) then return end
  local w, h = picFrame(scr.d)
  if not w then return end
  st.plusPic = st.plusPic or {}
  local base = scr.d0 or scr.d
  local ids = setmetatable({}, { __index = base.wmap and base.wmap.ids or {} })
  ui._mmPic = ui._mmPic or {}
  local here = scr.E and scr.E._plusTravel and scr.E._plusTravel.here
  for k, t in ipairs(scr.plusTowns or {}) do
    local name = "mmpic_" .. tostring(t.id):gsub("[^%w_]", "_")
    local key = "mapmarks:" .. t.id
    local have = ui._mmPic[key]
    local file = ui._mmFile and ui._mmFile[key] or (key .. ":f")
    -- the map opened in a town with no picture yet: picture its room now (LoadPics' capture, once per run)
    if t.id == here and not loadPicFile(t.id) and not (M.asked or {})[t.id] then
      M.asked = M.asked or {}
      M.asked[t.id] = true
      pcall(function()
        local LP = require("src.colosseum.LoadPics")
        local rec = LP.index().rooms[t.id]
        LP.pending = { room = t.id, t0 = 0, counts = { models = rec and rec.models or 0, textures = rec and rec.textures or 0, pieces = rec and rec.pieces or 0 }, picture = true }
        if LP.capture({ game = scr.f }) then M.picStats.captures = M.picStats.captures + 1; st._mmRetry = 0 end
      end)
    end
    if not (have and ui.images[file]) or (have == "fallback" and loadPicFile(t.id)) then
      local img, real = M.makePicture(t, w, h)
      -- a new file key per picture state: GameUi keeps per-file copies (tex/TexUi5's crisp upscales) that a
      -- replaced image under the same key would not refresh; the stand-in stays loaded until the ui is released
      file = key .. (real and ":r" or ":f")
      ui._mmFile = ui._mmFile or {}
      ui._mmFile[key] = file
      ui.images[file] = img
      ui._mmPic[key] = real and "real" or "fallback"
      ui.doc.textures[name] = { file = file, w = w, h = h, archive = "plus_mapmarks" }
      if real then M.picStats.real = M.picStats.real + 1 else M.picStats.fallback = M.picStats.fallback + 1 end
    end
    local word = (M.PIC_BASE + k) * 65536
    ids[M.PIC_BASE + k] = name
    st.plusPic[t.el] = word
    t.picture = ui._mmPic[key]
  end
  local wm = setmetatable({ ids = ids }, { __index = base.wmap or {} })
  local d2 = scr.d
  rawset(d2, "wmap", wm)
  st._mmScr = scr
end

-- a picture taken on open arrives from LoadPics' thread a moment later: look again a few times
function M.retry(st)
  if not st._mmRetry or not st._mmScr then return end
  st._mmRetry = st._mmRetry + 1
  if st._mmRetry % 20 ~= 0 then return end
  if st._mmRetry > 400 then st._mmRetry = nil; return end
  local scr = st._mmScr
  for _, t in ipairs(scr.plusTowns or {}) do
    if t.picture == "fallback" and loadPicFile(t.id) then
      M.picStats.refresh = M.picStats.refresh + 1
      pcall(M.pictures, scr)
      st._mmRetry = nil
      return
    end
  end
end

-- the description: the disc's fade (WorldMap.showing) with a + marker's lines when the cursor / target is one
function M.install()
  local WM = require("src.colosseum.worldmap.WorldMap")
  if not WM._mapMarks then
    WM._mapMarks = true
    local oShow = WM.showing
    function WM.showing(s)
      local out = oShow(s)
      local pt = s.plusText
      if not pt then return out end
      local function tx(index) local e = WM.element(s, index); return e and pt[e] end
      local t
      if s.moving then
        if s.timer > WM.TIMER_HALF then t = tx(s.cur) else t = tx(s.target) end
      else
        t = tx(s.cur)
      end
      if t then out.text = t end
      local pp = s.plusPic -- mapmarks2: a + town's picture in the place-picture frame (the disc's fade)
      if pp then
        local pc, pt = pp[WM.element(s, s.cur)], pp[WM.element(s, s.target)]
        if pt then out.picture = pt end
        if pc then out.oldPicture = pc end
        pcall(M.retry, s)
      end
      return out
    end
  end
  local okS, S = pcall(require, "src.colosseum.worldmap.WorldMapScreen")
  if okS and type(S) == "table" and not S._mapMarks then
    S._mapMarks = true
    local oLabel = S.label
    function S:label(id)
      if type(id) == "table" and id.plusLines then return id.plusLines end
      return oLabel(self, id)
    end
  end
end

return M
