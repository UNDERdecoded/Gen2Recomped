-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LOADING PICTURES (xbox round 2, user request): the LOADING screen of a COLOSSEUM+ run shows the room
-- being loaded - a picture of it, its name, and a thin progress bar across the bottom.
--
-- The pictures are made on the PLAYER'S machine from their own game, never shipped:
--   * lazily: the first time a room has been up for CAPTURE_AFTER seconds with no scene camera running, the field's
--     3D view is drawn once more from an establishing camera (higher and further back than play, the same bearing)
--     into the field's own canvas BEFORE the frame's normal draw (which then covers the screen: nothing is seen);
--     that canvas is scaled down to at most MAX_W pixels wide, read back once, and a love.thread encodes the PNG
--     and writes it with the index (no encode / file write on the main thread);
--   * stored in the save folder: colosseum_loadpics/<room>.png + index.lua (each room's last load size: models,
--     textures, pieces - the next load of that room gets a true progress bar);
--   * a room not pictured yet shows a picture of its AREA (another room with the same name prefix: "M1_", "plus:lq05_")
--     or a styled backdrop (the room's name on a colour taken from its area).
-- The picture is decoded when a load begins and released when it ends. Vanilla rooms get pictures too in a
-- COLOSSEUM+ run; a vanilla run keeps the plain LOADING screen (LoadSlice).

local M = {}
M.ON = true
M.DIR = "colosseum_loadpics"
M.MAX_W = 960
M.CAPTURE_AFTER = 1.5   -- seconds of field after a load before the room is pictured
M.VERSION = 2 -- round 3: the 40-degree shot (version 1 pictures are taken again)
M.stats = { captures = 0, shown = 0, fallbacks = 0, failed = 0 }

local index = nil       -- { version, rooms = { [room] = { file, models, textures, pieces } } }

local function now() return love.timer.getTime() end

-- pure: a file-safe name for a room ("plus:lq05_shelf" -> "plus_lq05_shelf")
function M.safe(room) return (tostring(room):gsub("[^%w_%-]", "_")) end

-- pure: the area of a room - its name up to the first "_" ("M1_out" -> "M1", "plus:lq05_shelf" -> "plus:lq05")
function M.area(room)
  room = tostring(room or "")
  return room:match("^([^_]+)_") or room
end

-- pure: the backdrop colour of an area (a stable hue from its name), dark enough for white text
function M.areaColour(area)
  local h = 0
  for i = 1, #tostring(area) do h = (h * 31 + tostring(area):byte(i)) % 360 end
  local s, v = 0.45, 0.32
  local c = v * s
  local x = c * (1 - math.abs((h / 60) % 2 - 1))
  local m = v - c
  local r, g, b
  if h < 60 then r, g, b = c, x, 0 elseif h < 120 then r, g, b = x, c, 0 elseif h < 180 then r, g, b = 0, c, x
  elseif h < 240 then r, g, b = 0, x, c elseif h < 300 then r, g, b = x, 0, c else r, g, b = c, 0, x end
  return { r + m, g + m, b + m }
end

-- pure: a progress fraction from the counts so far and the room's last load (or a curve that never reaches 1)
function M.progress(done, expected)
  done = done or 0
  if expected and expected > 0 then return math.max(0, math.min(0.97, done / expected)) end
  return 0.9 * (1 - math.exp(-done / 40))
end

-- pure: a readable title for a disc room archive name ("S1_shop_1F" -> "S1 SHOP 1F")
function M.prettify(room)
  return (tostring(room):gsub("^plus:", ""):gsub("_", " "):upper())
end

-- ---- the index ---------------------------------------------------------------------------------------------
function M.index()
  if index then return index end
  index = { version = M.VERSION, rooms = {} }
  pcall(function()
    local path = M.DIR .. "/index.lua"
    if not love.filesystem.getInfo(path) then return end
    local chunk = love.filesystem.load(path)
    local t = chunk and setfenv(chunk, {})()
    if type(t) == "table" and t.version == M.VERSION and type(t.rooms) == "table" then index = t end
  end)
  return index
end

local function serialize(t)
  local keys = {}
  for k in pairs(t.rooms) do keys[#keys + 1] = k end
  table.sort(keys)
  local out = { ("return { version = %d, rooms = {"):format(t.version) }
  for _, k in ipairs(keys) do
    local r = t.rooms[k]
    out[#out + 1] = ("  [%q] = { file = %q, models = %d, textures = %d, pieces = %d },"):format(k, tostring(r.file or ""),
      tonumber(r.models) or 0, tonumber(r.textures) or 0, tonumber(r.pieces) or 0)
  end
  out[#out + 1] = "} }\n"
  return table.concat(out, "\n")
end
M._serialize = serialize

-- ---- the room's title (a + room's own title; a disc room's archive name) -----------------------------------
-- round 3: the disc's own place names (the world map's place descriptions, imported by WmapImport / Mail27Import:
-- colosseum_wmap1.lua texts + colosseum_mail27.lua place rows). A place row's floor is a room's floor id
-- (rec.field.rid, the town's own room); its description's first line is the place's name. -> { [room] = name,
-- [area prefix] = name } (pure)
function M.placeTable(places, wmap, rooms)
  local out = {}
  wmap = wmap or {}
  for i, p in ipairs(places or {}) do
    local idx = i - 1
    if idx > 9 then idx = 0 end
    local col = (wmap.column or {})[idx + 1] or 0
    local name
    for _, d in ipairs(wmap.desc or {}) do
      local id = d.t and d.t[col + 1]
      local txt = id and id ~= 1 and wmap.texts and wmap.texts[id]
      if type(txt) == "string" then name = txt:match("^([^\1\n]+)"); if name and name ~= "" then break end end
    end
    if name then
      for _, r in ipairs(rooms or {}) do
        if r.field and r.field.rid == p.floor and r.name == r.archive then
          out[r.name] = name
          local a = M.area(r.name)
          if out[a] == nil then out[a] = name end
        end
      end
    end
  end
  return out
end

local placeNames = nil
function M.places(field)
  if placeNames then return placeNames end
  if not (field and field.cache and field.index) then return nil end
  local ok, t = pcall(function()
    local mail = field.cache:loadLua("data/generated/colosseum_mail27.lua")
    local wmap = field.cache:loadLua("data/generated/colosseum_wmap1.lua")
    return M.placeTable(type(mail) == "table" and mail.places or {}, type(wmap) == "table" and wmap or {}, field.index.rooms or {})
  end)
  placeNames = ok and t or {}
  return placeNames
end

function M.title(room, field)
  if not tostring(room):find("^plus:") then
    local names = M.places(field)
    local n = names and (names[room] or names[M.area(room)])
    if n then return n end
  end
  local ok, t = pcall(function()
    local PB = package.loaded["src.colosseum.plus.PlusBoot"]
    local s = PB and PB.active
    local c = s and s.watcher and s.watcher.content
    local rec = c and c.rooms and c.rooms[room]
    return rec and rec.title
  end)
  if ok and type(t) == "string" and t ~= "" then return t:upper() end
  return M.prettify(room)
end

-- ---- the picture for a load (decoded now, released by M.release) -------------------------------------------
-- -> { image = Image | nil, area = bool, title, colour, expected = steps | nil }
function M.forLoad(room, field)
  if not (M.ON and room) then return nil end
  local idx = M.index()
  local rec = idx.rooms[room]
  local p = { room = room, title = M.title(room, field), colour = M.areaColour(M.area(room)) }
  if rec then p.expected = (rec.models or 0) + (rec.textures or 0) + (rec.pieces or 0) end
  local file = rec and rec.file
  if not (file and love.filesystem.getInfo(M.DIR .. "/" .. file)) then
    -- the area's picture: another room of the same area
    local a = M.area(room)
    file = nil
    for k, r in pairs(idx.rooms) do
      if k ~= room and M.area(k) == a and r.file and love.filesystem.getInfo(M.DIR .. "/" .. r.file) then file = r.file; p.area = true; break end
    end
  end
  if file then
    local ok, img = pcall(love.graphics.newImage, M.DIR .. "/" .. file)
    if ok and img then pcall(img.setFilter, img, "linear", "linear"); p.image = img; M.stats.shown = M.stats.shown + 1 end
  end
  if not p.image then M.stats.fallbacks = M.stats.fallbacks + 1 end
  return p
end

function M.release(p)
  if p and p.image then pcall(p.image.release, p.image); p.image = nil end
end

-- ---- capture -------------------------------------------------------------------------------------------------
M.pending = nil -- { room, t0, counts = { models, textures, pieces } } set when a load finishes

function M.loadDone(room, counts)
  if not (M.ON and room) then return end
  local idx = M.index()
  local rec = idx.rooms[room]
  local c = counts or {}
  local have = rec and rec.file and love.filesystem.getInfo(M.DIR .. "/" .. rec.file)
  M.pending = { room = room, t0 = now(), counts = { models = c.models or 0, textures = c.textures or 0, pieces = c.pieces or 0 }, picture = not have }
  if have then M.pending = nil end -- pictured already (its load size is kept by setCounts)
end

-- a sliced load's counts for its room (the pending picture's, or the index row's)
function M.setCounts(room, c)
  if not (room and c) then return end
  local n = { models = c.models or 0, textures = c.textures or 0, pieces = c.pieces or 0 }
  local p = M.pending
  if p and p.room == room then p.counts = n end
  local rec = M.index().rooms[room]
  if rec then rec.models, rec.textures, rec.pieces = n.models, n.textures, n.pieces end
end

local THREAD = [[
require("love.image"); require("love.filesystem")
local job = love.thread.getChannel("colosseum_loadpics"):demand(10)
if not job then return end
love.filesystem.createDirectory(job.dir)
local ok, fd = pcall(job.data.encode, job.data, "png")
if ok and fd then love.filesystem.write(job.dir .. "/" .. job.file, fd) end
love.filesystem.write(job.dir .. "/index.lua", job.index)
pcall(job.data.release, job.data)
]]

-- the field to picture (a Field with a 3D view) or nil
local function fieldOf(host)
  local g = host and host.game
  local f = g and g.screen or g
  if f and type(f.draw3d) == "function" and f.rec then return f end
  return nil
end

-- called by LoadSlice's draw before the frame's own draw: is it time to picture the room?
function M.due(host)
  local p = M.pending
  if not (M.ON and p and p.picture) then return false end
  if now() - p.t0 < M.CAPTURE_AFTER then return false end
  local f = fieldOf(host)
  if not f or not f.rec or f.rec.name ~= p.room then M.pending = nil; return false end -- left the room before
  local cut = f.scripts and f.scripts.cut
  if cut and cut.cam then return false end -- a scene's camera: wait for play
  return true
end

-- the establishing camera (round 3, coordinator: not a steep top-down): about 40 degrees down, aimed at the room's
-- centre at the player's floor height (not the player's feet), far enough back to frame the room; the field's own
-- bearing. -> { pitch, dist, yaw, target } (pure: field fields -> values)
M.PITCH = math.rad(40)
function M.establishing(f)
  local bm, bx = f.rec and f.rec.bmin, f.rec and f.rec.bmax
  local size = (bm and bx) and math.max(bx[1] - bm[1], bx[3] - bm[3]) or 400
  local p = f.player
  local floorY = (p and p.y) or (bm and bx and (bm[2] + bx[2]) / 2) or 0
  local cx = (bm and bx) and (bm[1] + bx[1]) / 2 or (p and p.x) or 0
  local cz = (bm and bx) and (bm[3] + bx[3]) / 2 or (p and p.z) or 0
  local dist = math.max(140, math.min(900, size * 0.55))
  return { pitch = M.PITCH, dist = dist, yaw = f.camYaw or 0, target = { cx, floorY + 12, cz } }
end

function M.capture(host)
  local p = M.pending
  M.pending = nil
  local f = fieldOf(host)
  if not (p and f) then return false end
  local ok, err = pcall(function()
    local g = love.graphics
    local e = M.establishing(f)
    local saved = { f.camPitch, f.camDistEff, f.camDist, f.camYaw, f.camTarget, f.playerHidden, f.partner }
    f.camPitch, f.camDistEff, f.camDist, f.camYaw, f.camTarget = e.pitch, e.dist, e.dist, e.yaw, e.target
    -- round 3: the shot without the player, the partner, the walking POKeMON and the quest markers
    f.playerHidden, f.partner = true, nil
    local hidden = {}
    for _, m in ipairs({ "src.colosseum.follow.Follow", "src.colosseum.plus.ux.QuestMarkers" }) do
      local mod = package.loaded[m]
      if type(mod) == "table" and type(mod.draw3d) == "function" then hidden[#hidden + 1] = { mod, mod.draw3d }; mod.draw3d = function() end end
    end
    -- league6 (CPLUS-LEAGUE-6 item 3, the 1-frame Wes vanish in the lobby): with ANTI-ALIASING = TAA the picture's draw
    -- went through the temporal pass - its Wes-less image became the history and its camera the "last" one; the lobby's
    -- 40-degree establishing shot is close enough to the field camera that no cut was seen, so the next real frame
    -- blended 88 % of a picture without Wes over him. The history ping-pong and the last camera are put back after the
    -- picture (the picture wrote only the buffer the next frame writes again).
    local GP = package.loaded["src.colosseum.render.gfx.GfxPost"]
    local taaPrev, taaFlip = GP and GP.taaPrev, GP and GP.taaFlip
    local L = f:layout()
    local okD, eD = pcall(f.draw3d, f, L)
    if GP then GP.taaPrev, GP.taaFlip = taaPrev, taaFlip end -- league6
    for _, h in ipairs(hidden) do h[1].draw3d = h[2] end
    f.camPitch, f.camDistEff, f.camDist, f.camYaw, f.camTarget, f.playerHidden, f.partner = saved[1], saved[2], saved[3], saved[4], saved[5], saved[6], saved[7]
    if not okD then error(eD, 0) end
    local src = f.canvas
    if not src then error("no field canvas", 0) end
    local sw, sh = src:getDimensions()
    local w = math.min(M.MAX_W, sw)
    local h = math.max(1, math.floor(sh * w / sw + 0.5))
    local small = g.newCanvas(w, h, { dpiscale = 1 })
    g.push("all")
    g.setCanvas(small)
    g.clear(0, 0, 0, 1)
    g.setShader()
    g.setColor(1, 1, 1, 1)
    g.origin()
    g.draw(src, 0, 0, 0, w / sw, h / sh)
    g.pop()
    local data = small:newImageData()
    small:release()
    local idx = M.index()
    local file = M.safe(p.room) .. ".png"
    idx.rooms[p.room] = { file = file, models = p.counts.models, textures = p.counts.textures, pieces = p.counts.pieces }
    love.thread.getChannel("colosseum_loadpics"):push({ dir = M.DIR, file = file, data = data, index = serialize(idx) })
    love.thread.newThread(THREAD):start()
  end)
  if ok then M.stats.captures = M.stats.captures + 1 else M.stats.failed = M.stats.failed + 1; M.lastError = tostring(err) end
  pcall(function() require("src.colosseum.LoadLog").fineStep(ok and ("loading picture of " .. tostring(p.room)) or ("loading picture failed: " .. tostring(err))) end)
  return ok
end

-- ---- the screen ------------------------------------------------------------------------------------------------
local fonts = {}
local function font(px)
  px = math.max(10, math.floor(px))
  if not fonts[px] then fonts[px] = love.graphics.newFont(px) end
  return fonts[px]
end

-- p = M.forLoad's table; frac = 0..1; sub = a line above the bar ("Preparing graphics 2 / 6") or nil
function M.draw(p, frac, sub, t)
  local g = love.graphics
  local w, h = g.getDimensions()
  local u = math.min(w, h)
  local c = p.colour or { 0.15, 0.15, 0.2 }
  g.clear(0, 0, 0, 1)
  if p.image then
    local iw, ih = p.image:getDimensions()
    local s = math.min(w / iw, h / ih)
    g.setColor(1, 1, 1, 1)
    g.draw(p.image, (w - iw * s) / 2, (h - ih * s) / 2, 0, s, s)
  else
    -- the styled backdrop: the area's colour, darker toward the bottom, a soft band behind the name
    local steps = 24
    for i = 0, steps - 1 do
      local k = 1 - i / steps * 0.7
      g.setColor(c[1] * k, c[2] * k, c[3] * k, 1)
      g.rectangle("fill", 0, h * i / steps, w, h / steps + 1)
    end
    local f0 = font(u * 0.09)
    g.setFont(f0)
    g.setColor(1, 1, 1, 0.10)
    g.printf(p.title or "", 0, h * 0.30, w, "center")
  end
  -- the bottom band: the name, the line above the bar, the bar
  local bandH = u * 0.20
  for i = 0, 15 do
    g.setColor(0, 0, 0, 0.55 * i / 15)
    g.rectangle("fill", 0, h - bandH + bandH * i / 16, w, bandH / 16 + 1)
  end
  local pad = math.max(16, w * 0.04)
  local f1, f2 = font(u * 0.055), font(u * 0.026)
  local barH = math.max(3, math.floor(u * 0.008))
  local barY = h - math.max(10, u * 0.035) - barH
  g.setFont(f1)
  g.setColor(1, 1, 1, 0.95)
  g.print(p.title or "", pad, barY - f1:getHeight() - f2:getHeight() * 1.5)
  g.setFont(f2)
  g.setColor(0.85, 0.88, 0.95, 0.9)
  local line = sub or (p.area and "LOADING  ·  " .. "area picture" or "LOADING")
  g.print(line, pad, barY - f2:getHeight() * 1.35)
  g.setColor(1, 1, 1, 0.18)
  g.rectangle("fill", 0, barY, w, barH)
  g.setColor(0.92, 0.95, 1, 0.95)
  g.rectangle("fill", 0, barY, w * math.max(0, math.min(1, frac or 0)), barH)
  -- a moving glint on the bar while it waits (the app is alive)
  local x = (((t or now()) * 0.5) % 1) * w
  g.setColor(1, 1, 1, 0.35)
  g.rectangle("fill", math.max(0, x - w * 0.04), barY, w * 0.04, barH)
  g.setColor(1, 1, 1, 1)
end

return M
