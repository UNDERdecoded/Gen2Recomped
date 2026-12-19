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
--     to `plus:p1_bunks`, a + room on the disc hideout's geometry BY REFERENCE: no disc room script runs).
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
M.START_ROOM = "plus:p1_bunks"
M.START_ENTRY = 1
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

-- PlusBoot.newSession ("-- plus17" line), before the save paths are redirected
function M.install(session, req)
  M.stats.installs = M.stats.installs + 1
  M.session = session
  local st = session.store
  local dir = require("src.colosseum.plus.PlusMode").slotDir(req.slot)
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
    M.wrapFront()
  end
  return session.prologue == true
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
    local r = oGo(self, state, arg)
    -- the movie really started (the name entry / run-mode panels in between had their turn) while the prologue is due
    if state == "movie" and self.state == "movie" and arg and arg.name == "openingdemo" and arg.after == "story" and M.active() then
      M.stats.heldMovies = M.stats.heldMovies + 1
      self:handoff(true)
    end
    return r
  end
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

function M.tick(session, f, dt)
  if f then pcall(M.roomDoors, f) end
  if f then local okB, BD = pcall(require, "src.colosseum.plus.prologue.P1Backdrop"); if okB then pcall(BD.tick, f) end end -- the land around the hideout rooms (no void past their walls)
  do local okP, P2 = pcall(require, "src.colosseum.plus.prologue.P2Road"); if okP then pcall(P2.tick, session, f) end end -- P2's sandstorm over the drift
  if M.cardState then
    M.cardState.t = M.cardState.t + (dt or 0)
    if M.cardState.t >= M.cardState.secs then M.cardState = nil end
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
    host.game = fe
  else
    local okG, g = xpcall(function() return real.newGame(opts) end, debug.traceback)
    if okG then host.game = g elseif host._fail then host:_fail("could not start", g) end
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
