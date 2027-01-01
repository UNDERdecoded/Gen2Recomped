-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 17: THE PROLOGUE P1 "LAST JOB" (COLOSSEUM_PLUS.md 3.4 P1, 9 #1) - played BEFORE the game's
-- opening, and handed over to it without touching the opening's own state.
--
-- OPT-IN: only a COLOSSEUM+ NEW GAME whose start row is "PROLOGUE: LAST JOB" (PlusLauncher; PlusMode start
-- "prologue") runs it. A vanilla run never loads this file's hooks (PlusBoot only runs with a + launch request);
-- a + CONTINUE of a save past the opening never starts it (the + state's `p1.state` is "done" / absent there).
--
-- HOW IT STAYS OUT OF THE OPENING'S WAY:
--   * START: the new game's field opens the prologue's first room instead of the opening's (Field21.beforeStart
--     is wrapped: after the game's own new-game set-up - bag, floor, restart place - only the start ROOM changes,
--     to `plus:p1_hall` (round 18: the opening's own intact hallway, walkable through prologue/DiscColl; round 17: p1_bunks).
--     With the front end on, NEW GAME's name entry runs first; the opening movie is held back (FrontEnd.go is
--     wrapped: when the movie would start while the prologue is due, the front end hands over at once).
--   * NO SAVES: while the prologue runs, the port's saves are dropped (PlusSaveRules' shop.save wrapper, one
--     "-- plus17" line): nothing of the prologue's field reaches the slot's game files.
--   * THE HAND-OFF (the last beat calls p.prologueEnd): the + state is written (`p1.state` = "done", the P1
--     flags / journal), the prologue's field is closed WITHOUT saving, the slot's run files are cleared (kept:
--     the player's name, settings), and the game's front end plays the OPENING MOVIE and starts the story
--     exactly as its own NEW GAME does (FrontEnd.handoff -> a fresh field: the vanilla new game, its flags, its
--     party, its bag, the opening's first room). Without a front-end import the fresh field starts directly.
--   * RESUME: quitting in the middle leaves `p1.state` = "running"; the next start of that slot clears any run
--     files the prologue's field left and plays the prologue from its start (it is short and keeps nothing).

local M = {}
M.START_ROOM = "plus:p1_hall"  -- round 18: the hideout's own hallway (S2_hallway_1, the opening's intact rooms)
M.START_ENTRY = 1
M.HANDOFF_S = 22.0             -- round 18: the opening movie picks up here (Wes with the machine on his arm, the smoke)
M.ASK_TEXT = "Play the prologue first?" -- round 18: NEW GAME's question (the launcher's + page and the game's own menu)
M.VAR = "p1.state"            -- "running" | "done"
M.KEEP = { colosseum_names60 = true, colosseum_options = true, colosseum_gfx = true, colosseum_tex = true, colosseum_online = true }
M.CARD_S = 3.2                -- the chapter card's time on screen
M.stats = { installs = 0, starts = 0, redirects = 0, heldMovies = 0, savesDropped = 0, handoffs = 0, cleared = 0, resumes = 0 }
M.session = nil

local function fs() return love and love.filesystem end

-- the slot's game files (not the + state, not the player's settings / name)
function M.runFiles(dir)
  local F = fs()
  local out = {}
  if not (F and F.getDirectoryItems and dir) then return out end
  for _, n in ipairs(F.getDirectoryItems(dir) or {}) do
    local stem = n:match("^(colosseum_[%w_]+)%.")
    if stem and not M.KEEP[stem] and not stem:match("^colosseum_front") then
      local info = F.getInfo and F.getInfo(dir .. "/" .. n)
      if not info or info.type == "file" then out[#out + 1] = n end
    end
  end
  table.sort(out)
  return out
end

-- remove them (paths with a folder are never remapped by PlusSave)
function M.clearRun(dir)
  local F = fs()
  if not (F and F.remove) then return 0 end
  pcall(function() require("src.colosseum.field.SaveQueue42").flush() end) -- queued writes land first, then go
  local n = 0
  for _, name in ipairs(M.runFiles(dir)) do if F.remove(dir .. "/" .. name) then n = n + 1 end end
  M.stats.cleared = M.stats.cleared + n
  return n
end

-- only the RUNNING + session's prologue (a vanilla run in the same process after a + run: PlusBoot.active is nil,
-- so every hook here is a no-op there)
function M.active(s)
  s = s or M.session
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return s ~= nil and s.prologue == true and B ~= nil and B.active == s
end

-- ---- round 18: the opening's own rooms (no collision on the disc) as + rooms ----------------------------------------
-- A + room with `visual = "<disc room>"` is drawn with THAT room's model and door props (its record from the index, by
-- reference) over its `base` (a room with a .ccd, needed only to enter the field's room list); with `discColl = { ... }`
-- its collision is built from the visual room's own render triangles (prologue/DiscColl) instead of the base's .ccd.
-- Wrapped from here (no shared file edit): PlusField.roomIndex (the record), FieldCollision.new (the one call the room
-- load makes while such a room loads).
M.discNext = nil
-- smallbugs: `dirt = { x0, z0, x1, z1, u = { u0, u1 }, v = { v0, v1 }, mul = { r, g, b } }`: the broken wall's bare plaster round a breach (the
-- vault's: pure white, a jagged ring round Wes from the play camera; the movie saw it through smoke) takes the wall's grey. Only this room's copy.
function M.dirt(mesh, d)
  if not (mesh and d and mesh.getVertexCount) then return 0 end
  local n = 0
  for i = 1, mesh:getVertexCount() do
    local x, _, z = mesh:getVertexAttribute(i, 1)
    if x >= d.x0 and x <= d.x1 and z >= d.z0 and z <= d.z1 then
      local u, v = mesh:getVertexAttribute(i, 2)
      if u >= d.u[1] and u <= d.u[2] and v >= d.v[1] and v <= d.v[2] then
        local r, g, b, a = mesh:getVertexAttribute(i, 3)
        mesh:setVertexAttribute(i, 3, r * d.mul[1], g * d.mul[2], b * d.mul[3], a)
        n = n + 1
      end
    end
  end
  return n
end

function M.wrapDisc()
  local PF = require("src.colosseum.plus.PlusField")
  if not PF._p18 then
    PF._p18 = true
    local oIndex = PF.roomIndex
    PF.roomIndex = function(self, f, name)
      local ix = oIndex(self, f, name)
      local rec = ix and f.rooms[ix]
      local def = rec and rec.plusRoom
      if def and def.visual and not rec._p18visual then
        for _, r in ipairs((f.index and f.index.rooms) or {}) do
          if r.name == def.visual then
            rec.file, rec.props, rec.bmin, rec.bmax, rec.visualRoom = r.file, r.props, r.bmin, r.bmax, r.name
            if r.ambient ~= nil then rec.ambient = r.ambient end
            break
          end
        end
        rec._p18visual = true
      end
      return ix
    end
  end
  local FCm = require("src.colosseum.field.FieldCollision")
  if not FCm._p18 then
    FCm._p18 = true
    local oNew = FCm.new
    FCm.new = function(bytes, ...)
      local d = M.discNext
      if d then
        M.discNext = nil
        local okB, c = pcall(require("src.colosseum.plus.prologue.DiscColl").build, d.bytes, d.opts)
        if okB and c then M.stats.discColls = (M.stats.discColls or 0) + 1; return c end
        M.stats.discErr = tostring(c)
      end
      return oNew(bytes, ...)
    end
  end
  local Field = require("src.colosseum.field.Field")
  if not Field._p18 then
    Field._p18 = true
    local oLoad = Field.loadRoom
    Field.loadRoom = function(self, i, entryIx)
      local n = #(self.rooms or {})
      local rec = n > 0 and self.rooms[(i - 1) % n + 1]
      local def = rec and rec.plusRoom
      local cache, hidden, file
      if def and rec.visualRoom and (def.discColl or def.hide) then
        local Cmdl = require("src.colosseum.CmdlFormat")
        local bytes = Cmdl.decompress(self.cache:read(rec.file) or "")
        -- the damage layer out (DiscColl.hide): the room loads THIS copy of its model (drawn, camera, collision)
        if bytes and def.hide then
          M._hidden = M._hidden or {}
          local key = rec.file .. "|" .. tostring(def.id)
          if not M._hidden[key] then M._hidden[key] = require("src.colosseum.plus.prologue.DiscColl").hide(bytes, def.hide) end
          bytes, hidden, file, cache = M._hidden[key], M._hidden[key], rec.file, self.cache
        end
        if bytes and def.discColl then M.discNext = { bytes = bytes, opts = def.discColl } end
      end
      local origRead = cache and rawget(cache, "read")
      if cache then
        local through = cache.read
        cache.read = function(c, path, ...) if path == file then return hidden end; return through(c, path, ...) end
      end
      local okL, r = pcall(oLoad, self, i, entryIx)
      if cache then cache.read = origRead end
      M.discNext = nil
      if not okL then error(r, 0) end
      if def and def.dirt and self.room then local okD, n = pcall(M.dirt, self.room.mesh, def.dirt); M.stats.dirt = okD and n or tostring(n) end -- smallbugs
      return r
    end
  end
end

-- PlusBoot.newSession ("-- plus17" line), before the save paths are redirected
function M.install(session, req)
  M.stats.installs = M.stats.installs + 1
  M.session = session
  pcall(M.wrapDisc) -- round 18 (idempotent; acts only on + rooms with `visual` / `discColl`)
  local st = session.store
  local dir = require("src.colosseum.plus.PlusMode").slotDir(req.slot)
  -- round 18: the launcher's NEW GAME already asked the question (its answer is the start row): the game's own menu
  -- does not ask again in this launch; a CONTINUE launch's NEW GAME (the game's top menu) asks it there
  session.prologueAsked = req.newGame and (req.start == "prologue" or req.start == "normal") or false
  M.wrapFront()
  if req.newGame and req.start == "prologue" then
    st:setVar(M.VAR, "running")
    st:setFlag("p1.optin", true)
    session.prologue = true
    pcall(st.save, st)
  elseif not req.newGame and st:var(M.VAR) == "running" then
    -- quit in the middle: whatever the prologue's field left goes, the prologue starts again
    M.clearRun(dir)
    session.prologue = true
    M.stats.resumes = M.stats.resumes + 1
  end
  if session.prologue then
    session.startOpt = nil -- (the prologue chooses the start room itself)
    M.wrapStart()
  end
  return session.prologue == true
end

-- round 18: the game's own NEW GAME (its top menu) answered YES to "Play the prologue first?": the prologue is due from here
function M.enable(session)
  session = session or M.session
  if not session or session.prologue then return false end
  local st = session.store
  st:setVar(M.VAR, "running")
  st:setFlag("p1.optin", true)
  session.prologue = true
  session.startOpt = nil
  pcall(st.save, st)
  M.wrapStart()
  M.stats.enabled = (M.stats.enabled or 0) + 1
  return true
end

-- a + run's front end (the game's title / top menu shown for this + session), never a vanilla one
function M.plusFront(fe)
  local s = M.session
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return s ~= nil and B ~= nil and B.active == s and fe ~= nil and fe.host ~= nil and fe.host.plus == s
end

-- ---- the start room -----------------------------------------------------------------------------------
function M.wrapStart()
  local F21 = require("src.colosseum.field.Field21")
  if F21._p17 then return end
  F21._p17 = true
  local orig = F21.beforeStart
  F21.beforeStart = function(field, opts)
    local r = orig(field, opts)
    pcall(M.redirect, field, opts)
    return r
  end
end

-- a fresh new game's start (no save) -> the prologue's first room
function M.redirect(field, opts)
  local s = M.session
  if not (M.active(s) and s.field) then return false end
  local F21 = require("src.colosseum.field.Field21")
  local d = F21.doc(field)
  local ng = d and d.newGame
  if not (ng and opts.room == ng.archive) then return false end
  local ix = s.field:roomIndex(field, M.START_ROOM)
  if not ix then return false end
  opts.room, opts.entry = M.START_ROOM, M.START_ENTRY
  M.stats.redirects = M.stats.redirects + 1
  return true
end

-- ---- the front end: NEW GAME's opening movie waits for the prologue's end -------------------------------
function M.wrapFront()
  local ok, FE = pcall(require, "src.colosseum.front.FrontEnd")
  if not ok or type(FE) ~= "table" or FE._p17 then return end
  FE._p17 = true
  local oGo = FE.go
  FE.go = function(self, state, arg)
    -- round 18: NEW GAME's opening in a + run whose launch did not ask yet: the question first, in the game's own
    -- YES / NO window (FE:ask: its message window, its YES / NO labels and pointer); YES -> the prologue, NO -> the opening
    local s = M.session
    if state == "movie" and arg and arg.name == "openingdemo" and arg.after == "story" and s and not s.prologueAsked
      and not s.prologue and self.state == "top" and M.plusFront(self) then
      s.prologueAsked = true
      M.stats.asked = (M.stats.asked or 0) + 1
      local me = self
      self:ask(M.ASK_TEXT, true, 0x3C, 0xA6, function(yes)
        M.stats.answers = M.stats.answers or {}
        M.stats.answers[#M.stats.answers + 1] = yes and "yes" or "no"
        -- a NEW GAME from a CONTINUE launch: the + state's continue place (the last + room) must not pull the new game
        -- back there (PlusContinue.restore runs once per continued launch) - the new game starts at its own start
        if s.store and s.store.doc then s.store.doc.room, s.store.doc.cont = nil, nil; pcall(s.store.save, s.store); M.stats.contCleared = (M.stats.contCleared or 0) + 1 end
        if yes then M.enable(s) end
        FE.go(me, state, arg)
      end)
      return
    end
    local r = oGo(self, state, arg)
    -- the movie really started (the name entry / run-mode panels in between had their turn) while the prologue is due
    if state == "movie" and self.state == "movie" and arg and arg.name == "openingdemo" and arg.after == "story" and M.active() then
      M.stats.heldMovies = M.stats.heldMovies + 1
      self:handoff(true)
    end
    return r
  end
  -- cpprofix1 (user 2026-12-28: "after the capture cutscenes it auto plays the normal intro cutscene instead of waiting til I
  -- plant the charge"): the RUN MODES panel (runmodes/ColoRun) starts the movie from its own callback with the go it wrapped
  -- (inside this wrapper), so the check above never saw it and the whole opening played before the prologue. Whatever path
  -- starts it, NEW GAME's opening movie on screen while the prologue is due hands over at once (before it is drawn).
  local oUpd = FE.update
  FE.update = function(self, dt, ...)
    local st = self.st
    local a = st and st.arg
    if not self.next and not self.left and self.state == "movie" and type(a) == "table" and a.name == "openingdemo" and a.after == "story"
      and M.active() then
      M.stats.heldMovies = M.stats.heldMovies + 1
      M.stats.heldLate = (M.stats.heldLate or 0) + 1 -- cpprofix1
      return self:handoff(true)
    end
    return oUpd(self, dt, ...)
  end -- cpprofix1
end

-- ---- saves: dropped while the prologue runs (PlusSaveRules) -------------------------------------------
function M.dropSave()
  if not M.active() then return false end
  M.stats.savesDropped = M.stats.savesDropped + 1
  return true
end

-- ---- the chapter card and the hand-off (PlusBoot: tick / draw) -----------------------------------------
function M.card(lines, secs)
  M.cardState = { lines = lines, t = 0, secs = secs or M.CARD_S }
end

function M.requestHandoff()
  local s = M.session
  if not M.active(s) then return false end
  s.prologueHandoff = { t = 0 }
  return true
end

-- ---- the disc hideout's doors in a + room (`discDoors = true`) -----------------------------------------
-- A + room on disc geometry leaves the disc room's links out (PlusField), so its swing doors would stay shut and their
-- collision objects stay walls. For the P1 rooms the base room's DOOR rows are read again and opened at once with the
-- game's own door call (Door23.set state 1: the opened clip on the door's set, its collision object out) - the gang's
-- doors stand open; the same props, planes and rows the disc room uses, by reference.
function M.roomDoors(f)
  local def = f and f.rec and f.rec.plusRoom
  local coll = f.coll
  -- (once per collision: the room's load makes a new one; the object parts exist once it is decoded)
  if not (def and def.discDoors and coll and coll.slots and coll.decoded) or coll._p17doors then return 0 end
  coll._p17doors = true
  local base
  for _, r in ipairs(f.rooms or {}) do if r.name == f.rec.plusBase and not r.plusRoom then base = r; break end end
  local rid = base and base.field and base.field.rid
  if not rid then return 0 end
  local n = 0
  local okD, D = pcall(require, "src.colosseum.field.Door23")
  local rows = okD and D.table(f)
  local F21 = require("src.colosseum.field.Field21")
  for id, row in pairs(rows or {}) do
    if row.room == rid then
      -- the game's own native 96, state 1 (open at once): the door's set shows its opened clip, its collision object goes
      -- (models/PropAnim + field/Door23); the open flag it sets is a temporary area-2 flag of a field the hand-off throws away
      pcall(D.set, f, id, 1)
      if row.obj and row.obj >= 0 then local okS, r = pcall(F21.setObject, f, row.obj, false); if okS and r then n = n + 1 end end
    end
  end
  M.stats.doorRooms = (M.stats.doorRooms or 0) + 1
  M.stats.doorObjects = (M.stats.doorObjects or 0) + n
  return n
end

-- cpprofix1 (user 2026-12-27: "In the prologue a cheer constantly plays audio in the background instead of music"): the P1
-- rooms ran no music of their own (a + room on a disc base runs no room script, so no native 104 / 105 and no loop stop):
-- whatever the front end left sounding carried on - the opening movie's crowd-cheer cue loops (0x1D6 / 0x449, started
-- when the movie played before the prologue) and nothing else. Each P1 room now names its song (`music`, `musicNight`
-- once JORY's whisper starts the night shift; "road" = the world map's song the + roads play): on entering a room (and
-- when the night starts) every looping effect stops and the room's song plays (the same song again only carries on).
M.ROAD_SONG = "road"
function M.songFor(def, store)
  if type(def) ~= "table" then return nil end
  local id = def.music
  if def.musicNight ~= nil and store and store:flag("p1.whisper") then id = def.musicNight end
  if id == M.ROAD_SONG then
    local okW, WM = pcall(require, "src.colosseum.worldmap.WorldMap")
    id = okW and type(WM) == "table" and WM.MUSIC or nil
  end
  return type(id) == "number" and id or nil
end
function M.roomMusic(session, f)
  local def = f and f.rec and f.rec.plusRoom
  local id = M.songFor(def, session and session.store)
  local key = tostring(f and f.rec) .. "|" .. tostring(id)
  if M._musicKey == key then return false end
  M._musicKey = key
  if not id then return false end
  local okA, Audio = pcall(require, "src.colosseum.ColosseumAudio")
  local n = okA and Audio.stopLoops and Audio.stopLoops() or 0
  M.stats.loopsStopped = (M.stats.loopsStopped or 0) + (tonumber(n) or 0)
  local okM, Mu = pcall(require, "src.colosseum.ColosseumMusic")
  if okM and Mu and Mu.request then pcall(Mu.request, id, 1200, 127, f.cache) end
  M.stats.songs = (M.stats.songs or 0) + 1
  M.stats.lastSong = id
  return true
end -- cpprofix1

function M.tick(session, f, dt)
  if f then pcall(M.roomDoors, f) end
  if f and M.active(session) then pcall(M.roomMusic, session, f) end -- cpprofix1: the P1 room's own song, no leftover loops
  do -- round 18: the in-engine scenes' camera / shake / Wes's scripted walk (prologue/PrologueScene); none crosses a room change
    local SC = package.loaded["src.colosseum.plus.prologue.PrologueScene"]
    if SC then
      if f and M._sceneRec ~= f.rec then M._sceneRec = f.rec; pcall(SC.reset) end
      if f then pcall(SC.tick, f, dt) end
    end
  end
  if f then local okB, BD = pcall(require, "src.colosseum.plus.prologue.P1Backdrop"); if okB then pcall(BD.tick, f) end end -- the land around the hideout rooms (no void past their walls)
  do local okP, P2 = pcall(require, "src.colosseum.plus.prologue.P2Road"); if okP then pcall(P2.tick, session, f) end end -- P2's sandstorm over the drift
  if M.cardState then
    M.cardState.t = M.cardState.t + (dt or 0)
    if M.cardState.t >= M.cardState.secs then M.cardState = nil end
  end
  -- round 18: the night shift (P1's sight guards, lose = "continue"): a LOST fight ends that guard's watch as a won one
  -- does (the trainer flow only marks a win), so a guard can never stop Wes again and again on the way to the vault
  if f and f.rec and M.active(session) and f.rec.name == M.START_ROOM then
    local PB = package.loaded["src.colosseum.plus.PlusBattle"]
    local lost = PB and PB.stats and PB.stats.lost or 0
    if M._lost == nil then M._lost = lost end
    if lost > M._lost and not f.battle then
      M._lost = lost
      local pf = session.field
      for _, e in ipairs(f.rec.plusRoom.npcs or {}) do
        if e.trainer and e.sight and pf and pf.sightSeen and pf.sightSeen[e.id] then
          local id = e.trainer:match("^p1%.(.+)$")
          if id then session.store:setFlag("p1.beat_" .. id, true); M.stats.guardsLost = (M.stats.guardsLost or 0) + 1 end
        end
      end
    end
  end
  -- round 18: a prologue room's arrival scene (`arrive = "ns.script"`, the script itself plays once: its own flag)
  if f and f.rec and M.active(session) then
    if M._arriveRec ~= f.rec then M._arriveRec = f.rec; M._arrivePending = f.rec.plusRoom and f.rec.plusRoom.arrive end
    if M._arrivePending and not (f.events and f.events.phase) and not session.runner:busy() and not f.battle then
      local ref = M._arrivePending
      M._arrivePending = nil
      M.stats.arrivals = (M.stats.arrivals or 0) + 1
      pcall(session.runner.start, session.runner, ref, { interactive = true })
    end
  end
  local h = session.prologueHandoff
  if not h then
    -- the first frame in the prologue's room: the chapter's opening scene (quests/p1.lua)
    if M.active(session) and f and f.rec and f.rec.name == M.START_ROOM and not session.store:flag("p1.intro") and not session.p1IntroStarted
      and not (f.events and f.events.phase) then
      session.p1IntroStarted = true
      M.stats.starts = M.stats.starts + 1
      pcall(session.runner.start, session.runner, "p1.intro", { interactive = true })
    end
    return
  end
  h.t = h.t + (dt or 0)
  -- the last script line closes, the screen is black (the script faded out): hand over
  if session.runner:busy() and h.t < 10 then return end
  session.prologueHandoff = nil
  M.handoff(session)
end

function M.handoff(session)
  local host = session.host
  local st = session.store
  M.stats.handoffs = M.stats.handoffs + 1
  st:setVar(M.VAR, "done")
  st.doc.room, st.doc.cont = nil, nil -- (no + room to continue in: the story starts at the opening)
  session.prologue = false
  session.prologueDone = true
  -- cpprofix1 (user 2026-12-28: "After planting the charge ... I get a black screen instead of it moving along"): the theft
  -- scene ends on p.fade("out") and the hand-off follows; the + field's black veil (PlusField fadeA = 1) belongs to the
  -- session, not the room, so it stayed over the opening's fresh field after the movie - the story ran under a black
  -- screen. The veil is lifted here (the opening movie covers the cut), and a held fade / warp callback is dropped.
  do
    local pfx = session.field
    if type(pfx) == "table" then pfx.fade, pfx.fadeA, pfx.afterWarpCb, pfx.pendingWarp = nil, 0, nil, nil end
    M.stats.veilLifted = (M.stats.veilLifted or 0) + 1
  end -- cpprofix1
  pcall(st.save, st)
  -- the + save rules forget the prologue field's shop (a held save must not land after the hand-off)
  if session.saveRules then session.saveRules.pending = false; session.saveRules.shop = nil end
  local name
  pcall(function() local N = require("src.colosseum.front.Name60").load(); name = N and N.player end)
  -- the prologue's field closes without a save
  local app = host and host.game
  if app and app.screen and app.screen.quit then pcall(app.screen.quit, app.screen) end
  if app then app.screen = nil; app.left = true end
  collectgarbage("collect")
  M.clearRun(require("src.colosseum.plus.PlusSave").activeDir())
  -- the game's own opening: the front end's movie, then its NEW GAME hand-off (a fresh field)
  local real = require("src.colosseum")
  local opts = { version = host.version, cache = host.cache, root = host.cache, host = host }
  local okF, FE = pcall(require, "src.colosseum.front.FrontEnd")
  local fe
  if okF and type(FE) == "table" then
    if name then FE._name60Pending = name end
    local okN, e = pcall(FE.new, opts, real, host)
    if okN and e and not e.noFront then fe = e end
  end
  if fe then
    fe:go("movie", { name = "openingdemo", music = FE.SND.OPEN_MUSIC, after = "story" })
    -- round 18: the movie picks up where the prologue's theft leaves off (M.HANDOFF_S: the machine on Wes's arm, the
    -- smoke, then the escape and the explosion - the movie's own); its music from the same moment
    pcall(M.seekOpening, fe, M.HANDOFF_S)
    host.game = fe
  else
    local okG, g = xpcall(function() return real.newGame(opts) end, debug.traceback)
    if okG then host.game = g elseif host._fail then host:_fail("could not start", g) end
  end
  return true
end

-- ---- round 18: the opening movie from M.HANDOFF_S ------------------------------------------------------------------
-- The THP frames before it are stepped over without decoding (each frame's first word is the next one's size: the
-- reader video/init.lua uses for slow phones), the clock and the cue cursor move with them (the cues before it are past).
function M.seekMovie(mv, secs)
  if not (mv and mv.h and mv.read and mv.h.fps) then return 0 end
  local target = math.floor(secs * mv.h.fps + 0.5)
  local n = 0
  while mv.index < target and mv.index < mv.h.frames - 1 do
    local b = mv:read(mv.pos, 4)
    if type(b) ~= "string" or #b < 4 then break end
    local a1, a2, a3, a4 = b:byte(1, 4)
    mv.pos, mv.size, mv.index = mv.pos + mv.size, ((a1 * 256 + a2) * 256 + a3) * 256 + a4, mv.index + 1
    n = n + 1
  end
  mv.frame = mv.index - 1
  mv.t = mv.index / mv.h.fps
  local cues = mv.opts and mv.opts.cues
  while cues and cues[mv.cueAt] and cues[mv.cueAt][1] < mv.index do mv.cueAt = mv.cueAt + 1 end
  M.stats.seekFrames = n
  return n
end

-- the music's synth renders the song's first `secs` and drops them (MusicEngine "skip", one "-- plus18" line) - the
-- request's own send (ColosseumMusic keeps it local: read from the request's upvalues, nothing in that file changes)
function M.skipMusic(secs)
  local Mu = package.loaded["src.colosseum.ColosseumMusic"]
  if not (Mu and Mu.request and debug and debug.getupvalue) then return false end
  local send
  for i = 1, 60 do
    local name, v = debug.getupvalue(Mu.request, i)
    if not name then break end
    if name == "send" and type(v) == "function" then send = v; break end
  end
  if not send then return false end
  send({ cmd = "skip", frames = math.floor(secs * 32000) })
  M.stats.musicSkips = (M.stats.musicSkips or 0) + 1
  return true
end

-- the front end's opening movie from `secs`: the picture waits (first frame shown) until the music's first chunk past
-- the skip is queued (or 4 s), so the two start together
function M.seekOpening(fe, secs)
  local mv = fe and fe.st and fe.st.movie
  if not mv then return false end
  M.seekMovie(mv, secs)
  local Mu = package.loaded["src.colosseum.ColosseumMusic"]
  local skipped = M.skipMusic(secs)
  local hold = { t = 0, q0 = Mu and Mu.stats and Mu.stats.queued or 0, music = skipped }
  M.hold = hold
  local oU = mv.update
  mv.update = function(self, dt)
    if M.hold == hold then
      hold.t = hold.t + (dt or 0)
      if not self.image then local okS = pcall(self.step, self); if okS then self.frame = self.index - 1 end end
      local q = Mu and Mu.stats and Mu.stats.queued or 0
      if (hold.music and q > hold.q0 + 1) or not hold.music or hold.t > 4 then
        M.stats.holdS = hold.t
        M.hold = nil
      else return false end
    end
    return oU(self, dt)
  end
  return true
end

function M.draw(session)
  local c = M.cardState
  if not c then return end
  local g = love.graphics
  local w, h = g.getDimensions()
  local a = math.min(1, c.t / 0.6, (c.secs - c.t) / 0.6)
  if a <= 0 then return end
  g.push("all")
  g.origin()
  g.setColor(0, 0, 0, math.min(1, (c.secs - c.t) / 0.6))
  g.rectangle("fill", 0, 0, w, h)
  M._fonts = M._fonts or {}
  local kb, ks = math.max(16, math.floor(h / 16)), math.max(12, math.floor(h / 34))
  M._fonts[kb] = M._fonts[kb] or g.newFont(kb)
  M._fonts[ks] = M._fonts[ks] or g.newFont(ks)
  local big, small = M._fonts[kb], M._fonts[ks]
  do local okCT, CT = pcall(require, "src.colosseum.plus.ux.CineText"); if okCT and CT.ON then big, small = CT.font(kb), CT.font(ks) end end -- cinetext1: the chapter card's fonts linear filtered (smooth)
  local y = h * 0.38
  for i, line in ipairs(c.lines or {}) do
    local fnt = i == 2 and big or small
    g.setFont(fnt)
    if i == 2 then g.setColor(0.95, 0.72, 0.18, a) else g.setColor(0.86, 0.84, 0.8, a) end
    g.printf(line, 0, y, w, "center")
    y = y + fnt:getHeight() * 1.5
  end
  g.pop()
end

return M
