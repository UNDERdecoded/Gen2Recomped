-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHAT PLAY OPENS ON POKEMON XD (round 1; round 2: the start from the disc): the Colosseum field app
-- (field/FieldApp: the field, the viewer one button away) on the XD cache.
--
-- Round 1 has no XD script VM yet (TCOD: round 2), so the field shows the
-- room, its collision, the player (the index's row 1: XD's hero, XdImport)
-- and the free camera; the room list (the field's room keys / the viewer)
-- reaches every imported room. The start room is the first of START that
-- the cache holds: the Pokemon HQ Lab, where Michael's story opens.
-- If the field cannot open (an incomplete cache), the viewer opens instead.

local A = {}

A.START = { "M5_labo_1F", "M5_out", "M5_labo_2F" } -- round 1's fallback (a cache without index.xdStart)

-- The new game's first field room (round 2): index.xdStart, read at import
-- from the disc (start.dol enters the opening event's floor; its main
-- function's floor change names the room and entry: XdImport._floors).
-- Returns room archive, entry (1-based) or nil.
function A.startRoom(index)
  local have = {}
  for _, rec in ipairs(index and index.rooms or {}) do
    if rec.ccd then have[rec.archive] = true; have[rec.name] = true end
  end
  local st = index and index.xdStart
  if st and st.room and have[st.room] then return st.room, st.entry end
  for _, r in ipairs(A.START) do if have[r] then return r end end
  return nil
end

-- Round 3: Play opens XD's title first (XdTitle); NEW GAME starts a new game
-- state (XdState) at the new game's first floor, CONTINUE the saved state at
-- the saved room / spot. opts.room / opts.screen (the viewer, harnesses) skip
-- the title as before.
A.TITLE = true
A.BOOT = true -- xd39o9: the Nintendo logo + the TPC / GS movies before the title (src/xd/Xd39Boot.lua)

function A.begin(app, isNew)
  local St = require("src.xd.XdState")
  local st
  if isNew then st = St.begin(St.new()) else st = St.begin(St.load() or St.new()) end
  if not st.party or #st.party == 0 then pcall(function() st.party = St.starterParty(app.cache) end) end -- xd4: the new game's POKeMON
  if isNew and A.pendingName then st.name = A.pendingName; A.pendingName = nil end -- xd4: the typed name
  local room, entry = A.startRoom(app.index)
  if isNew then local okO, r15, e15 = pcall(function() return require("src.xd.Xd15Opening").startRoom(app.index) end); if okO and r15 then room, entry = r15, e15 end end -- xd15: NEW GAME plays the opening floor first (start.dol 0x8002FA6C: room 0xB6)
  if isNew then pcall(function() require("src.xd.Xd19Audio").play(app.cache, require("src.xd.Xd19Audio").SILENCE) end) end -- xdaud3: start.dol 0x8002FA5C plays sound 8 (the title song stops) before the new game's floor
  local at = not isNew and st.at
  if at and at.room then room, entry = at.room, nil end
  local ok, err = pcall(app.openField, app, room, entry)
  if not ok then
    A.lastError = tostring(err)
    pcall(function() require("src.core.Logger").warn("xd: the field did not open (%s); opening the viewer", A.lastError) end)
    return app:openViewer()
  end
  local f = app.screen
  if at and at.x and f and f.player and f.rec and f.rec.archive == at.room then
    f.player.x, f.player.y, f.player.z, f.player.facing = at.x, at.y, at.z, at.f or f.player.facing
  end
  if isNew then St.save(st) end
end

-- xd4: NEW GAME opens XD's name entry (XdName) first; its name starts the new game's state
A.NAME_ENTRY = true
function A.nameEntry(app)
  local St = require("src.xd.XdState")
  local okT, txt = pcall(app.cache.loadLua, app.cache, require("src.xd.XdName").TEXT)
  local text = okT and type(txt) == "table" and txt or {}
  local ok, scr = pcall(function()
    local N = require("src.xd.XdName")
    local e = N.new({ text = text, defaults = St.defaultNames(text) or {}, done = function(name)
      A.pendingName = name
      A.begin(app, true)
    end })
    e:loadArt(app.cache, app.index)
    return e
  end)
  if not ok or not scr then A.lastError = tostring(scr); return A.begin(app, true) end
  if app.screen and app.screen.quit and app.screen ~= scr then pcall(app.screen.quit, app.screen) end
  app.screen, app.mode = scr, "front"
end

-- xd5: the music player runs with the app (its update queues the decoded buffers; quit stops it)
function A.hookMusic(app)
  if app._xdMusic then return end
  app._xdMusic = true
  pcall(function() require("src.xd.Xd19Audio").installFront() end) -- xd19: the title's / name entry's keys sound
  local M = require("src.xd.XdMusic")
  local up, quit = app.update, app.quit
  app.update = function(self, dt, ...) local r = up(self, dt, ...); pcall(M.update, dt or 0); return r end
  if quit then app.quit = function(self, ...) pcall(M.stop); return quit(self, ...) end end
end

function A.new(opts)
  opts = opts or {}
  pcall(function() require("src.xd.XdRun").installApp(A) end) -- xdrun1: NEW GAME -> the RUN MODES setup (Nuzlocke / randomizer) in XD's window
  if A.TITLE and not opts.room and opts.screen ~= "viewer" and not opts.noTitle then -- xd3: the title first
    local FieldApp = require("src.colosseum.field.FieldApp")
    local cache = opts.cache or require("src.colosseum.ColosseumCache").open(opts.version or "xd")
    local index = cache:loadLua(require("src.xd.XdImport").INDEX)
    if type(index) == "table" then
      local app = setmetatable({ opts = opts, host = opts.host, cache = cache, index = index }, FieldApp)
      local okT, title = pcall(require("src.xd.XdTitle").new, { cache = cache,
        start = function(isNew) if isNew and A.NAME_ENTRY then A.nameEntry(app) else A.begin(app, isNew) end end, quit = function() app:quit() end }) -- xd4: NEW GAME -> the name entry
      if okT and title then
        app.screen, app.mode = title, "front"
        A.hookMusic(app) -- xd5: XD's streamed music (XdMusic): the title's song, the rooms' songs
        local function titleSong() pcall(function() local d = require("src.xd.Xd5Import").load(cache); if d and d.titleSong then require("src.xd.XdMusic").play(cache, d.titleSong) end end) end
        local B = A.BOOT and require("src.xd.Xd39Boot") -- xd39o9: the boot logos / movies before the title (Xd39Boot; off in harness runs)
        local okB, boot = false, nil
        if B and B.enabled() then okB, boot = pcall(B.new, { cache = cache, done = function() app.screen, app.mode = title, "front"; titleSong() end }) end -- xd39o9
        if okB and boot then if not boot.done then app.screen = boot end else titleSong() end -- xd39o9 (a boot with nothing to show has already called done)
        return app
      end
      A.lastError = tostring(title)
    end
  end
  local FieldApp = require("src.colosseum.field.FieldApp")
  local cache = opts.cache or require("src.colosseum.ColosseumCache").open(opts.version or "xd")
  local o = {}
  for k, v in pairs(opts) do o[k] = v end
  o.cache = cache
  if not o.room and o.screen ~= "viewer" then
    local index = cache:loadLua(require("src.xd.XdImport").INDEX)
    o.room, o.entry = A.startRoom(index)
  end
  local ok, app = pcall(FieldApp.new, o)
  if ok then A.hookMusic(app); return app end -- xd5
  A.lastError = tostring(app)
  pcall(function() require("src.core.Logger").warn("xd: the field did not open (%s); opening the viewer", A.lastError) end)
  o.screen = "viewer"
  return FieldApp.new(o)
end

return A
