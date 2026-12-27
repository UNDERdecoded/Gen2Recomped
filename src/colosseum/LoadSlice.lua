-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- LOADS SPREAD OVER FRAMES, WITH A LOADING SCREEN (xbox round 1).
--
-- User report (Xbox): after the opening movie the screen stays BLACK for minutes. MEASURED (kit xbox1, desktop):
-- the front end's NEW GAME hand-off builds the whole field inside ONE update (FrontEnd:handoff -> the real
-- newGame: the run files moved, Field.new, the room, its models and textures, the scripts' first frame) - 3 - 6 s
-- with the JIT, 10 s without; a COLOSSEUM+ first field frame cuts its library pieces from disc rooms in the same
-- way (1.5 s warm, 21 - 28 s cold / without the JIT). Nothing is presented while that one call runs: on a slower
-- console the screen is black the whole time and the app looks hung.
--
-- What this does (one "-- xbox1" line in ColosseumRuntime.boot, installed last = the outermost wrap):
--   * the runtime host's update runs inside a coroutine; the loaders yield it at their natural seams (each model,
--     each texture, each COLOSSEUM+ piece, each room) once the frame's time BUDGET is spent - only when the
--     running coroutine IS this module's (a script's or another job's own coroutine is never yielded), and through
--     pcall (a seam reached across a C boundary such as require just goes on without yielding);
--   * while an update is suspended, nothing of the half-built game is drawn or fed input: the frame shows a black
--     screen and, after SHOW_AFTER seconds, LOADING with the current step, the counts and a moving bar (the app is
--     visibly alive); presses are dropped, releases are replayed when the update finishes (no stuck buttons);
--   * an update that never reaches the budget runs exactly as before (one resume, no yield): short frames and
--     ordinary loads are unchanged. The desktop budget is long (DESKTOP_BUDGET), so only loads that already
--     froze the window are sliced there;
--   * every seam is also a LoadLog step (colosseum_load.txt), so a crash names where the load was;
--   * after a sliced load on a console / phone, one full garbage collection (the load's garbage is not left to
--     raise the peak), and COLOSSEUM+'s parsed-room cache is kept small there (Pieces.MAX_ROOMS).
-- Off: LoadSlice.ON = false, or env COLO_NOSLICE=1 (harnesses comparing the old behaviour).

local LoadLog = require("src.colosseum.LoadLog")

local S = {}
S.ON = true
S.BUDGET = 0.06          -- seconds of loading work per frame on consoles / phones
S.DESKTOP_BUDGET = 0.25  -- desktop: only loads that already froze the window are sliced
S.SHOW_AFTER = 0.35      -- the loading text shows once a load has run this long
S.CONSOLE_MAX_ROOMS = 2  -- COLOSSEUM+ parsed rooms kept on a console / phone (Pieces.MAX_ROOMS, 6 on desktop)
S.WATCHDOG_IDLE = 2      -- seconds without a new seam: the rest of the load runs synchronously
S.WATCHDOG_MAX = 60      -- seconds of one sliced load at most
S.cur = nil              -- the running update: { co, t0, slice, yields, label }
S.load = nil             -- the load in progress (from its first yield): { t0, label, models, textures, pieces, yields }
S.stats = { frames = 0, sliced = 0, yields = 0, blocked = 0, loads = 0, longest = 0, dropped = 0, replayed = 0 }

local function now()
  if love and love.timer and love.timer.getTime then return love.timer.getTime() end
  return os.clock()
end

local function platform()
  local ok, os_ = pcall(function() return love.system.getOS() end)
  return ok and os_ or "?"
end
function S.console(os_)
  os_ = os_ or platform()
  return os_ == "UWP" or os_ == "NX" or os_ == "PS5" or os_ == "Android" or os_ == "iOS"
end
function S.budget() return S.console() and S.BUDGET or S.DESKTOP_BUDGET end

-- ---- the seams -------------------------------------------------------------------------------------
-- a fine step: counted, remembered by the log, and a yield point when the frame's budget is spent
function S.seam(kind, label)
  local P = S.pload
  if P then if kind then P[kind] = (P[kind] or 0) + 1 end; S.presentTick() end -- round 3: the desktop picture screen
  local L = S.load
  if L and kind then L[kind] = (L[kind] or 0) + 1 end
  if label then LoadLog.fineStep(label) end
  local c = S.cur
  if not c or coroutine.running() ~= c.co then return end
  if label then c.label = label end
  c.seams = (c.seams or 0) + 1
  if c.sync or now() - c.slice < c.budget then return end
  -- another staged loader is running its own frames (COLOSSEUM+ road9's staged enter: one 45 ms step per field update,
  -- its own progress bar over a held fade). Slicing around it starved it (MEASURED, desktop with slicing on: a road
  -- entry 51 s instead of 6 s) - while it runs, this module never yields.
  if S.foreignStaged() then return end
  if not S.load then S.load = { t0 = c.t0, label = c.label, coarse = c.coarse, models = 0, textures = 0, pieces = 0, yields = 0 }; if kind then S.load[kind] = 1 end; if c.room then S.setRoom(c.room) end end
  S.load.label = c.label
  local ok = pcall(coroutine.yield, "loadslice")
  if not ok then S.stats.blocked = S.stats.blocked + 1 end
end

function S.foreignStaged()
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  return type(RP) == "table" and RP._entering ~= nil
end

-- a coarse step: written to the log now
function S.step(label)
  LoadLog.step(label)
  local c = S.cur
  if c then c.coarse = label end
  if S.load then S.load.coarse = label end
  S.seam(nil, nil)
end

local wrapped = {}
local plusRun = false -- the COLOSSEUM+ seams are required only in a + run (a vanilla run never loads those modules)
local PLUS = "^src%.colosseum%.plus%."
local function wrap(mod, fn, make)
  local key = mod .. "." .. fn
  if wrapped[key] then return end
  if mod:find(PLUS) and not plusRun and not package.loaded[mod] then return end
  local ok, M = pcall(require, mod)
  if not ok or type(M) ~= "table" or type(M[fn]) ~= "function" then return end
  wrapped[key] = true
  S.nWrapped = (S.nWrapped or 0) + 1
  M[fn] = make(M[fn])
end
S.N_SEAMS = 13

function S.installSeams(host)
  if host and host.plus then plusRun = true end
  -- coarse: the hand-off, the field, rooms, COLOSSEUM+
  wrap("src.colosseum.front.FrontEnd", "handoff", function(o) return function(self, newGame, ...)
    S.step("front end -> game (" .. (newGame and "NEW GAME" or "CONTINUE") .. ")")
    local r = o(self, newGame, ...)
    S.step("game built: " .. tostring(self and self.next and (self.next.mode or "?")))
    return r
  end end)
  wrap("src.colosseum.front.FrontEnd", "newGameFiles", function(o) return function(...)
    S.step("NEW GAME: putting the old run aside")
    return o(...)
  end end)
  wrap("src.colosseum.field.Field", "loadRoom", function(o) return function(self, i, ...)
    local rec = self and self.rooms and i and self.rooms[((i - 1) % math.max(1, #self.rooms)) + 1]
    S.step("room " .. tostring(rec and rec.name or i))
    S.lastField = self
    if rec and rec.name then local c = S.cur; if c then c.room = rec.name end; if S.load then S.setRoom(rec.name) end end -- round 2: the loading picture
    if rec and rec.name and S.presentMode and not S.pload then S.pload = { t0 = now(), room = rec.name, field = self, models = 0, textures = 0, pieces = 0, presents = 0 } end -- round 3
    local r = o(self, i, ...)
    if S.pics() and self and self.rec and self.rec.name then pcall(function() require("src.colosseum.LoadPics").loadDone(self.rec.name) end) end -- round 2: pictured once it is up
    S.step("room ready " .. tostring(self and self.rec and self.rec.name or "?") .. (self and self.loadMs and (" (%.0f ms)"):format(self.loadMs) or ""))
    return r
  end end)
  wrap("src.colosseum.plus.PlusBoot", "newSession", function(o) return function(...)
    S.step("HEART OF ORRE session") -- cprename1: shown on the LOADING screen (display name; was "COLOSSEUM+ ...")
    local r = o(...)
    S.step("HEART OF ORRE session ready") -- cprename1
    return r
  end end)
  wrap("src.colosseum.plus.PlusContent", "load", function(o) return function(...)
    S.step("HEART OF ORRE content") -- cprename1
    local r = o(...)
    S.step(("HEART OF ORRE content: %d files, %d errors"):format(r and r.files and #r.files or 0, r and r.errors and #r.errors or 0))
    return r
  end end)
  wrap("src.colosseum.plus.PlusField", "inject", function(o) return function(self, f, ...)
    -- (a re-inject of the same room - a model not ready yet, a changed condition - runs every second: not logged)
    local newRoom = self and f and f.rec ~= self.roomRef
    if newRoom then S.step("HEART OF ORRE room " .. tostring(f.rec and f.rec.name or "?")) end -- cprename1
    local r = o(self, f, ...)
    if newRoom then S.step("HEART OF ORRE room ready") end -- cprename1
    return r
  end end)
  wrap("src.colosseum.plus.assets.Pieces", "roomGeo", function(o) return function(cache, index, name, ...)
    S.seam(nil, "COLOSSEUM+ piece source room " .. tostring(name))
    return o(cache, index, name, ...)
  end end)
  -- fine: models, textures, pieces
  wrap("src.colosseum.field.FieldActor", "model", function(o) return function(field, rec, ...)
    S.seam("models", "model " .. tostring(rec and rec.name))
    return o(field, rec, ...)
  end end)
  wrap("src.colosseum.render.CmdlMesh", "load", function(o) return function(cache, file, ...)
    S.seam("models", "mesh " .. tostring(file))
    return o(cache, file, ...)
  end end)
  wrap("src.colosseum.render.TexCache", "_load", function(o) return function(self, hash, ...)
    S.seam("textures", nil)
    return o(self, hash, ...)
  end end)
  wrap("src.colosseum.plus.assets.Pieces", "cutModel", function(o) return function(field, ref, ...)
    S.seam("pieces", "COLOSSEUM+ piece " .. tostring(ref))
    return o(field, ref, ...)
  end end)
  wrap("src.colosseum.plus.PlusModelImport", "fieldModel", function(o) return function(field, id, ...)
    S.seam("pieces", "COLOSSEUM+ model " .. tostring(id))
    return o(field, id, ...)
  end end)
  -- file reads / writes inside a load (the cache's rooms and models, NEW GAME's run files: MEASURED 0.5 - 1 s per
  -- write on a Windows desktop with on-access scanning) are seams too - a no-op outside this module's coroutine
  if love and love.filesystem and not S._fsSeams then
    S._fsSeams = true
    for _, fn in ipairs({ "read", "write", "remove" }) do
      local o = love.filesystem[fn]
      if type(o) == "function" then love.filesystem[fn] = function(...) if S.cur then S.seam(nil, nil) end; return o(...) end end
    end
  end
  -- the shader warm-up runs in a draw (no yield there): logged, so a GPU-side stall or crash is named
  wrap("src.colosseum.render.gfx.Gfx", "prewarm", function(o) return function(st, ...)
    local G = package.loaded["src.colosseum.render.gfx.Gfx"]
    -- (called every frame: logged only when it is about to compile - the same tests Gfx.prewarm makes)
    local okK, wk = pcall(function() return G.warmKey(st.mrt, st) end)
    local okE, eff = pcall(function() return st.eff or G.eff() end)
    if not (okK and okE and st and not G.disabled and type(eff) == "table" and eff.shaderWarm ~= false and not G.warmed[wk]) then
      return o(st, ...)
    end
    LoadLog.step("shader warm-up")
    local r = o(st, ...)
    LoadLog.step(("shader warm-up done: %s variants, %.0f ms"):format(tostring(r), G and G.stats and G.stats.warmMs or -1))
    return r
  end end)
  S.allWrapped = (S.nWrapped or 0) >= S.N_SEAMS
end

-- ---- the loading screen ----------------------------------------------------------------------------
local fonts = {}
local function font(px)
  px = math.max(10, math.floor(px))
  if not fonts[px] then fonts[px] = love.graphics.newFont(px) end
  return fonts[px]
end

function S.text(L, t)
  L = L or {}
  local secs = t and L.t0 and (t - L.t0) or 0
  local counts = {}
  if (L.models or 0) > 0 then counts[#counts + 1] = L.models .. " models" end
  if (L.textures or 0) > 0 then counts[#counts + 1] = L.textures .. " textures" end
  if (L.pieces or 0) > 0 then counts[#counts + 1] = L.pieces .. " HEART OF ORRE pieces" end -- cprename1
  counts[#counts + 1] = ("%.0f s"):format(secs)
  return tostring(L.coarse or L.label or "Loading"), table.concat(counts, "  ·  ")
end

-- ---- round 2: COLOSSEUM+ loading pictures (LoadPics) ---------------------------------------------------------
function S.pics() return S.PICS ~= false end -- round 4: installed only with LOADING SCREEN = ON (any run)
function S.setRoom(room)
  local L = S.load
  if not L or L.room == room then return end
  L.room = room
  if not S.pics() then return end
  local okP, LP = pcall(require, "src.colosseum.LoadPics")
  if not okP then return end
  if L.pic then LP.release(L.pic) end
  local okF, pic = pcall(LP.forLoad, room, S.lastField)
  L.pic = okF and pic or nil
end
local function releasePic(L) if L and L.pic then pcall(function() require("src.colosseum.LoadPics").release(L.pic) end); L.pic = nil end end

function S.drawLoading(L, label, frac)
  if L and L.pic then
    local LP = package.loaded["src.colosseum.LoadPics"]
    if LP then
      local g = love.graphics
      g.push("all")
      local ok = pcall(function()
        g.origin(); g.setCanvas(); g.setShader(); g.setScissor()
        if not L.t0 or (now() - L.t0) < S.SHOW_AFTER then g.clear(0, 0, 0, 1); return end
        local done = (L.models or 0) + (L.textures or 0) + (L.pieces or 0)
        LP.draw(L.pic, frac or LP.progress(done, L.pic.expected), label, now())
      end)
      g.pop()
      if ok then return true end
    end
  end
  return S.drawLoadingPlain(L, label)
end

function S.drawLoadingPlain(L, label)
  local g = love.graphics
  g.push("all")
  local ok = pcall(function()
    g.origin()
    g.setCanvas()
    g.setShader()
    g.setScissor()
    g.clear(0, 0, 0, 1)
    local t = now()
    if not L or not L.t0 or (t - L.t0) < S.SHOW_AFTER then return end
    local w, h = g.getDimensions()
    local u = math.min(w, h)
    local f1, f2 = font(u * 0.06), font(u * 0.032)
    local step, counts = S.text(L, t)
    step = label or step
    g.setColor(1, 1, 1, 0.92)
    g.setFont(f1)
    g.printf("LOADING", 0, h * 0.40, w, "center")
    g.setFont(f2)
    g.setColor(0.75, 0.8, 0.9, 0.9)
    g.printf(step, w * 0.08, h * 0.40 + f1:getHeight() * 1.3, w * 0.84, "center")
    g.setColor(0.55, 0.6, 0.7, 0.85)
    g.printf(counts, w * 0.08, h * 0.40 + f1:getHeight() * 1.3 + f2:getHeight() * 1.6, w * 0.84, "center")
    -- a bar that keeps moving while the game works
    local bw, bh = w * 0.36, math.max(3, u * 0.008)
    local bx, by = (w - bw) / 2, h * 0.40 + f1:getHeight() * 1.3 + f2:getHeight() * 3.4
    g.setColor(1, 1, 1, 0.15)
    g.rectangle("fill", bx, by, bw, bh)
    local p = ((t - L.t0) * 0.6) % 1
    local seg = bw * 0.25
    g.setColor(0.85, 0.9, 1, 0.85)
    local x0 = bx + (bw + seg) * p - seg
    local a, b = math.max(bx, x0), math.min(bx + bw, x0 + seg)
    if b > a then g.rectangle("fill", a, by, b - a, bh) end
  end)
  g.pop()
  return ok
end

-- ---- the previous session's notice ----------------------------------------------------------------
-- A session that ended without "SESSION END" (killed, crashed - or closed from the console's home screen, which
-- runs no quit) leaves colosseum_load_prev.txt. The notice shows for NOTICE_SECS only when that session stopped
-- in the MIDDLE of a load (its last step is not one of the settled ones), so an ordinary close stays silent.
S.BEAT = 60
S.NOTICE_SECS = 12
S.SETTLED = { "^load done", "^room ready", "^game built", "^after the load", "^shader warm%-up done", "^alive",
  "^runtime ready", "^COLOSSEUM%+ room ready", "^COLOSSEUM%+ session ready", "^boot$",
  "^HEART OF ORRE room ready", "^HEART OF ORRE session ready" } -- cprename1: the renamed steps (old logs keep matching)
-- pure: prev = LoadLog.previous ({ last = the last log line }) -> the notice or nil
function S.noticeFor(prev)
  if type(prev) ~= "table" or type(prev.last) ~= "string" then return nil end
  local step = prev.last:match("^%s*[%d%.]+ s  (.-)%s+heap ") or prev.last
  step = step:gsub("%s+$", "")
  for _, pat in ipairs(S.SETTLED) do if step:find(pat) then return nil end end
  return { step = step, path = prev.path }
end
function S.drawNotice()
  local n = S.notice
  if not n or now() - (n.t0 or 0) > S.NOTICE_SECS then S.notice = nil; return end
  local g = love.graphics
  g.push("all")
  pcall(function()
    g.origin(); g.setCanvas(); g.setShader(); g.setScissor()
    local w, h = g.getDimensions()
    local f = font(math.min(w, h) * 0.024)
    g.setFont(f)
    local text = "The last session stopped while loading: " .. tostring(n.step) .. "   (save folder: " .. tostring(n.path) .. ")"
    local th = f:getHeight() * 2.2
    g.setColor(0, 0, 0, 0.7)
    g.rectangle("fill", 0, h - th, w, th)
    g.setColor(1, 0.85, 0.5, 0.95)
    g.printf(text, w * 0.02, h - th + f:getHeight() * 0.6, w * 0.96, "left")
  end)
  g.pop()
end

-- ---- round 3: desktop AUTO in a COLOSSEUM+ run - the room's picture WITHOUT slicing ----------------------------
-- The coordinator (user request: desktop players never saw the picture screens): no yield, no coroutine. A room load
-- runs in one go as before; at its natural seams (models, textures, pieces) the picture + name + bottom bar are drawn
-- and love.graphics.present()ed - only once the load has run PRESENT_AFTER s (a short load never flashes), at most
-- every PRESENT_EVERY s and PRESENT_MAX times, never inside a draw, never with a canvas bound, never during
-- COLOSSEUM+ road9's staged enter (it has its own bar). The cost of each present is logged (pload.cost).
S.PRESENT_AFTER = 0.3
S.PRESENT_EVERY = 0.35
S.PRESENT_MAX = 8
S.pload = nil
S.presentMode = false
S.presentStats = { loads = 0, presents = 0, cost = 0, longest = 0 }

function S.presentTick()
  local P = S.pload
  if not P or S.inDraw then return end
  local t = now()
  if t - P.t0 < S.PRESENT_AFTER then return end
  if P.last and t - P.last < S.PRESENT_EVERY then return end
  if P.presents >= S.PRESENT_MAX or S.foreignStaged() then return end
  local g = love.graphics
  if not (g and g.isActive and g.isActive()) then return end
  if g.getCanvas() then return end
  local okL, LP = pcall(require, "src.colosseum.LoadPics")
  if not okL then return end
  local t0 = now()
  if P.pic == nil then local okF, pic = pcall(LP.forLoad, P.room, P.field); P.pic = okF and pic or false end
  if not P.pic then return end
  g.push("all")
  pcall(function()
    g.origin(); g.setShader(); g.setScissor()
    LP.draw(P.pic, LP.progress((P.models or 0) + (P.textures or 0) + (P.pieces or 0), P.pic.expected), nil, t)
  end)
  g.pop()
  g.present()
  P.last = now()
  P.presents = P.presents + 1
  P.cost = (P.cost or 0) + (P.last - t0)
end

local function finishPload()
  local P = S.pload
  S.pload = nil
  if not P then return end
  local dt = now() - P.t0
  S.presentStats.loads = S.presentStats.loads + 1
  S.presentStats.presents = S.presentStats.presents + P.presents
  S.presentStats.cost = S.presentStats.cost + (P.cost or 0)
  if dt > S.presentStats.longest then S.presentStats.longest = dt end
  if P.presents > 0 then LoadLog.step(("room %s: %.2f s, %d picture presents (%.0f ms)"):format(tostring(P.room), dt, P.presents, (P.cost or 0) * 1000)) end
  pcall(function() require("src.colosseum.LoadPics").setCounts(P.room, P) end)
  if P.pic then pcall(function() require("src.colosseum.LoadPics").release(P.pic) end) end
end

function S.installPresent(host)
  local okW, open = pcall(function() return love.window and love.window.isOpen and love.window.isOpen() end)
  if not (okW and open) or host._loadPresent then return false end
  host._loadPresent = true
  S.presentMode = true
  S.installSeams(host)
  LoadLog.step("loading screen: pictures without slicing (" .. platform() .. ")")
  local oUpdate, oDraw, oQuit = host.update, host.draw, host.quit
  host.update = function(h, ...)
    local ok, r = xpcall(oUpdate, debug.traceback, h, ...)
    finishPload()
    if not ok then error(r, 0) end
    return r
  end
  host.draw = function(h, ...)
    S.inDraw = true
    if S.pics() then local LP = package.loaded["src.colosseum.LoadPics"]; if LP and LP.pending and LP.due(h) then pcall(LP.capture, h) end end
    local ok, r = xpcall(oDraw, debug.traceback, h, ...)
    S.inDraw = false
    if not ok then error(r, 0) end
    return r
  end
  host.quit = function(h, ...)
    S.pload = nil
    if not h.quitting then LoadLog.finish("quit") end
    return oQuit(h, ...)
  end
  return true
end

-- ---- the host wrap ---------------------------------------------------------------------------------
S.INPUT_DROP = { "keypressed", "gamepadpressed", "touchpressed", "touchmoved", "textinput", "wheelmoved",
  "joystickpressed", "joystickhat", "gamepadaxis" }
S.INPUT_REPLAY = { "keyreleased", "gamepadreleased", "touchreleased", "joystickreleased" }

function S.suspended() return S.cur ~= nil end

-- After a long load on OpenGL ES (Xbox / ANGLE, phones) with NEXT-GEN off: the scene shader variants the first
-- frame's SHADER WARM-UP would compile all at once inside one draw (MEASURED through ANGLE: 6 x 1.4 - 1.6 s even
-- as lite variants, render/gfx/GfxLiteEs) are compiled here instead, one per update, behind the loading screen
-- ("Preparing graphics n / 6"). Same keys as the frame's (NEXT-GEN off: no MRT, no PCSS, no motion / AO / depth
-- write), so the first draw finds them all cached. Nothing changes on desktop GL or with NEXT-GEN on.
-- ngdefault2: with NEXT-GEN on (the shipped default) the list is Gfx.warmJobs - the next-gen variants not yet
-- compiled (the front end's idle screens usually warmed them already), on every platform.
function S.warmList(host)
  local okG, G = pcall(require, "src.colosseum.render.gfx.Gfx")
  if not okG or type(G) ~= "table" or G.disabled or type(G.variant) ~= "function" then return nil end
  local okE, eff = pcall(G.eff)
  if okE and type(eff) == "table" and eff.nextgen and eff.shaderWarm ~= false and type(G.warmJobs) == "function" then
    -- ngdefault2: NEXT-GEN on (the shipped default): its scene variants (the slow ones) behind the loading screen
    local okJ, jobs = pcall(G.warmJobs, eff)
    return (okJ and type(jobs) == "table" and #jobs > 0) and jobs or nil
  end
  if not (okE and type(eff) == "table") or eff.nextgen or eff.shaderWarm == false then return nil end
  local okL, LE = pcall(require, "src.colosseum.render.gfx.GfxLiteEs")
  if not (okL and LE.active and LE.active()) then return nil end
  local okW, wk = pcall(G.warmKey, false, { eff = eff })
  if okW and G.warmed and G.warmed[wk] then return nil end -- this option set is warm already
  -- only a scene that will draw with the variants (Gfx: shadow maps, the room's local lights or its fog) - a room
  -- drawn with the classic shaders (a COLOSSEUM+ hall without lights: MEASURED 0 variant draws) is not kept waiting
  local f = host and host.game and (host.game.screen or host.game)
  local okN, needs = pcall(function()
    if eff.shadows == "map" then return true end
    if eff.roomLights == false and eff.fog == false then return false end
    local GL = require("src.colosseum.render.gfx.GfxLights")
    local rec = GL.forOwner(f, "field")
    return rec ~= nil and ((eff.roomLights ~= false and GL.hasLocals(rec)) or (eff.fog ~= false and GL.fog(rec) ~= nil))
  end)
  if not (okN and needs) then return nil end
  local list = { { bucket = nil } }
  local okC, CS = pcall(require, "src.colosseum.render.CmdlSkin")
  for _, b in ipairs(okC and CS.BUCKETS or {}) do list[#list + 1] = { bucket = b } end
  return list
end

local function warmStep(h)
  local w = S.warm
  local item = table.remove(w.list, 1)
  if item then
    local G = require("src.colosseum.render.gfx.Gfx")
    local t0 = now()
    pcall(G.variant, item.bucket, item.mrt or false, item.st or { eff = G.eff() }) -- ngdefault2: + the next-gen jobs' mrt / state
    w.done = w.done + 1
    LoadLog.fineStep(("scene shader %s (%.0f ms)"):format(tostring(item.bucket or "static"), (now() - t0) * 1000))
    if item.key and #w.list == 0 then G.warmed[item.key] = true end -- ngdefault2: the set is warm (the first frame's prewarm skips it)
  end
  if #w.list == 0 then
    LoadLog.step(("shaders ready: %d in %.1f s"):format(w.done, now() - w.t0))
    releasePic(w.L)
    S.warm = nil
  end
end

local function finish(host, c, okRun, err)
  S.cur = nil
  if c.yields > 0 then
    local dt = now() - c.t0
    S.stats.loads = S.stats.loads + 1
    if dt > S.stats.longest then S.stats.longest = dt end
    local L = S.load or {}
    LoadLog.step(("load done in %.1f s over %d frames (%d models, %d textures, %d pieces)"):format(dt, c.yields + 1,
      L.models or 0, L.textures or 0, L.pieces or 0))
    S.lastLoad = { secs = dt, frames = c.yields + 1, shown = dt >= S.SHOW_AFTER }
    -- the first frame of the new scene may compile shaders for a while: one more loading frame says so
    if dt >= S.SHOW_AFTER then
      local shown = { t0 = L.t0 or c.t0, coarse = "Preparing graphics", models = L.models, textures = L.textures, pieces = L.pieces, pic = L.pic }
      L.pic = nil -- (the picture stays up through the shader frames: released with them)
      local list = (host.game and host.game.mode == "field") and S.warmList(host) or nil -- (the field's load: the front end's title draws no scene variant)
      if list then S.warm = { host = host, list = list, n = #list, done = 0, L = shown, t0 = now() }; LoadLog.step(("shaders: %d scene variants, one per frame"):format(#list))
      else S.prepFrame = shown end
    end
    if S.console() then
      local k0 = collectgarbage("count")
      collectgarbage("collect")
      LoadLog.step(("after the load: garbage collected %.1f -> %.1f MB"):format(k0 / 1024, collectgarbage("count") / 1024))
    end
    -- releases that came in while the update was suspended reach the game now (no stuck buttons)
    local q = S.queue
    S.queue = nil
    for _, e in ipairs(q or {}) do
      local f = host["_ls_" .. e.name]
      if f then S.stats.replayed = S.stats.replayed + 1; pcall(f, host, unpack(e.args, 1, e.args.n)) end
    end
  end
  if S.load and S.load.room and S.pics() then pcall(function() require("src.colosseum.LoadPics").setCounts(S.load.room, S.load) end) end -- round 2: the room's load size (next time: a true bar)
  releasePic(S.load)
  S.load = nil
  if not okRun then error(err, 0) end
end

-- ---- rounds 2-4: the OPTIONS row (user decision 2026-12-22: "make the loading screen optional and OFF by default") --
-- LOADING SCREEN = OFF (default, every platform) | ON, in the OPTIONS hub (DISPLAY), read when the game starts.
--   OFF: nothing of this module is installed - loads run exactly as before round 1 (no coroutine, no yield, no
--        picture capture, no extra present). The load log (LoadLog) and the OpenGL ES lite shaders (GfxLiteEs) stay.
--   ON:  consoles / phones (UWP, NX, PS5, Android, iOS): the sliced loads + LOADING screen + the GLES shader frames;
--        desktop: no slicing - the room's picture, name and bottom bar are drawn and presented at the load's own
--        seams (round 3: "present mode"). Rooms are pictured in both (LoadPics), COLOSSEUM+ and vanilla runs alike.
-- A saved value other than "on" (round 2's "auto", a file that never had the row) is OFF.
-- Env (harnesses): COLO_NOSLICE=1 forces OFF, COLO_SLICE=1 forces the sliced mode, COLO_PRESENT=1 the present mode.
S.OPTION = { section = "DISPLAY", id = "loadScreen", label = "LOADING SCREEN", values = { "off", "on" },
  labels = { off = "OFF", on = "ON" },
  note = "ON: long room loads show a picture of the room (taken the first time you visit it), its name and a progress bar instead of a frozen or black window. OFF (default): loads as before. Applies the next time the game starts." }
function S.addOption()
  local ok, GS = pcall(require, "src.colosseum.GfxSettings")
  if not ok or type(GS) ~= "table" or type(GS.SCHEMA) ~= "table" or GS.BY_ID[S.OPTION.id] then return end
  local at = #GS.SCHEMA + 1
  for i, e in ipairs(GS.SCHEMA) do if e.id == "shaderWarm" then at = i + 1 end end
  table.insert(GS.SCHEMA, at, S.OPTION)
  for i, e in ipairs(GS.SCHEMA) do e.order = i end
  GS.BY_ID[S.OPTION.id] = S.OPTION
  if GS.PERSONAL_DEFAULTS and GS.PERSONAL_DEFAULTS[S.OPTION.id] == nil then GS.PERSONAL_DEFAULTS[S.OPTION.id] = "off" end
end
-- pure: the setting, the platform, the env overrides -> nil (OFF) | "slice" | "present"
function S.mode(setting, os_, envOff, envSlice, envPresent)
  if envOff then return nil end
  if envSlice then return "slice" end
  if envPresent then return "present" end
  if setting ~= "on" then return nil end
  return S.console(os_) and "slice" or "present"
end

function S.install(host)
  if not S.ON or not host or host._loadSlice then return false end
  pcall(S.addOption)
  local setting
  pcall(function() setting = require("src.colosseum.GfxSettings").eff().loadScreen end)
  local env = function(k) return os.getenv and os.getenv(k) == "1" end
  local mode = S.mode(setting, nil, env("COLO_NOSLICE"), env("COLO_SLICE"), env("COLO_PRESENT"))
  if mode == "present" then return S.installPresent(host) end
  if mode ~= "slice" then
    LoadLog.step("loading screen off (" .. tostring(setting or "default") .. ", " .. platform() .. ")")
    return false
  end
  -- a window to draw the loading screen in (tests and windowless tools keep the plain update)
  local okW, open = pcall(function() return love.window and love.window.isOpen and love.window.isOpen() end)
  if not (okW and open) then return false end
  host._loadSlice = true
  S.installSeams(host)
  S.beat = now()
  S.notice = S.noticeFor(LoadLog.previous)
  if S.notice then S.notice.t0 = now() end
  if S.console() then
    pcall(function() local P = require("src.colosseum.plus.assets.Pieces"); if (P.MAX_ROOMS or 0) > S.CONSOLE_MAX_ROOMS then P.MAX_ROOMS = S.CONSOLE_MAX_ROOMS end end)
  end
  local oUpdate, oDraw = host.update, host.draw
  host.update = function(h, dt, ...)
    S.stats.frames = S.stats.frames + 1
    local c = S.cur
    if c and c.host ~= h then S.cur, S.load, c = nil, nil, nil end -- a load of a host that has quit
    if S.warm then
      if S.warm.host == h then return warmStep(h) end
      S.warm = nil
    end
    if not c and now() - (S.beat or 0) >= S.BEAT then S.beat = now(); if S.stats.frames > 1 then LoadLog.step("alive") end end -- the memory trend before a crash that is not a load
    if not c then
      if not S.allWrapped and S.stats.frames % 30 == 1 then pcall(S.installSeams, h) end -- (a + session's modules loaded since)
      local args = { n = select("#", ...), ... }
      c = { t0 = now(), yields = 0, budget = S.budget(), host = h }
      c.co = coroutine.create(function()
        return xpcall(function() return oUpdate(h, dt, unpack(args, 1, args.n)) end, debug.traceback)
      end)
      S.cur = c
    end
    c.slice = now()
    local okR, okRun, err = coroutine.resume(c.co)
    if not okR then return finish(h, c, false, okRun) end
    if coroutine.status(c.co) == "dead" then return finish(h, c, okRun, err) end
    -- suspended at a seam: the frame shows the loading screen
    c.yields = c.yields + 1
    -- WATCHDOG: a sliced update that stops progressing (no new seam for WATCHDOG_IDLE s) or runs past
    -- WATCHDOG_MAX s finishes the rest in one go on the next frame (as without this module) - never stuck loading
    local t = now()
    local Lp = S.load
    local sig = (Lp and ((Lp.models or 0) + (Lp.textures or 0) + (Lp.pieces or 0)) or 0) .. "|" .. tostring(c.coarse) .. "|" .. tostring(c.label)
    if sig ~= c.lastSig then c.lastSig, c.progressT = sig, t end
    if not c.sync and (t - (c.progressT or t) > S.WATCHDOG_IDLE or t - c.t0 > S.WATCHDOG_MAX) then
      c.sync = true
      S.stats.watchdog = (S.stats.watchdog or 0) + 1
      LoadLog.step(("watchdog: the load runs to its end now (%.1f s, %d frames)"):format(t - c.t0, c.yields))
    end
    S.stats.yields = S.stats.yields + 1
    if c.yields == 1 then S.stats.sliced = S.stats.sliced + 1 end
    if S.load then S.load.yields = c.yields end
  end
  local oQuit = host.quit
  host.quit = function(h, ...)
    if S.cur and S.cur.host == h then S.cur, S.load, S.queue = nil, nil, nil end
    if S.warm then releasePic(S.warm.L) end
    releasePic(S.prepFrame); releasePic(S.load)
    S.warm, S.prepFrame = nil, nil
    if not h.quitting then LoadLog.finish("quit") end
    return oQuit(h, ...)
  end
  host.draw = function(h, ...)
    if S.cur and S.cur.host == h then return S.drawLoading(S.load) end
    if S.warm and S.warm.host == h then
      return S.drawLoading(S.warm.L, ("Preparing graphics  %d / %d"):format(S.warm.done + 1, S.warm.n), S.warm.done / math.max(1, S.warm.n))
    end
    if S.prepFrame then
      local p = S.prepFrame
      S.prepFrame = nil
      local r = S.drawLoading(p, "Preparing graphics", 1)
      releasePic(p)
      return r
    end
    if S.pics() then local LP = package.loaded["src.colosseum.LoadPics"]; if LP and LP.pending and LP.due(h) then pcall(LP.capture, h) end end -- round 2: the room's picture (drawn before this frame's own draw, which covers it)
    local r = oDraw(h, ...)
    if S.notice then pcall(S.drawNotice) end
    return r
  end
  for _, name in ipairs(S.INPUT_DROP) do
    local o = host[name]
    if type(o) == "function" then
      host[name] = function(h, ...)
        if (S.cur and S.cur.host == h) or (S.warm and S.warm.host == h) then S.stats.dropped = S.stats.dropped + 1; return end
        return o(h, ...)
      end
    end
  end
  for _, name in ipairs(S.INPUT_REPLAY) do
    local o = host[name]
    if type(o) == "function" then
      host["_ls_" .. name] = o
      host[name] = function(h, ...)
        if S.cur and S.cur.host == h then
          S.queue = S.queue or {}
          S.queue[#S.queue + 1] = { name = name, args = { n = select("#", ...), ... } }
          return
        end
        return o(h, ...)
      end
    end
  end
  return true
end

return S
