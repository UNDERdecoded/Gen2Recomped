-- polishwrap1 (COLOSSEUM+ POLISH-WRAP round 1, 2026-12-22): the BUILD-RIGHT audit as ONE command.
-- Runs the REAL app (the repo's main.lua) on a save dir that already holds the Colosseum cache and a COLOSSEUM+ slot, goes
-- launcher -> COLOSSEUM+ -> slot BR_SLOT -> CONTINUE, then runs the audits on the rooms asked for:
--   scan     per ACTOR placement (FLOOR / WALL / PROP / WATER / REACH) on the live collision      -> scan.tsv
--   density  the density standard (doc 22: walk share, near spacing, landmarks, levels, shape)   -> density.tsv
--   sweep    the sweep audit (a REACH / b FLAT / c SOUTH / d LANE / e VOID; doc 19.22)            -> sweep.tsv
-- Start it through tools/colosseum_plus/buildright_audit.py (it sets the env, runs LOVE, grades the tables).
-- Env: BR_OUT (output folder), BR_ROOMS ("plus:a plus:b ..."), BR_AUDITS ("scan density sweep"), BR_SLOT (1), BR_SPEED (6),
-- BR_REPO (the repo; default = three folders up from this app). Audits only: FIXTURE warps / teleports, no play claims.
local REPO = _G.BR_REPO or os.getenv("BR_REPO")
local OUT = (os.getenv("BR_OUT") or (REPO .. "/tools/colosseum_plus/buildright/out")):gsub("\\", "/"):gsub("/?$", "/")
os.execute(('mkdir "%s" 2>NUL'):format(OUT:gsub("/", "\\")))
local logf = io.open(OUT .. "app.log", "w")
local function L(...) local s = table.concat({ ... }, " "); print(s); if logf then logf:write(s, "\n"); logf:flush() end end
package.path = REPO .. "/?.lua;" .. REPO .. "/?/init.lua;" .. package.path
do
  local ffi = require("ffi")
  pcall(ffi.cdef, "int PHYSFS_mount(const char *newDir, const char *mountPoint, int appendToPath);")
  local ok, l = pcall(function() return ffi.load("love") end)
  if not (ok and l and l.PHYSFS_mount(REPO, "", 1) ~= 0) then pcall(function() return ffi.C.PHYSFS_mount(REPO, "", 1) end) end
end
-- (a cache bump not yet published as a shared cache: BR_CACHEPIN pins the version the save dir's cache was built for)
do local okC, CC = pcall(require, "src.colosseum"); local pin = tonumber(os.getenv("BR_CACHEPIN") or "0") or 0
  if okC and CC and pin > 0 and (CC.cacheVersion or 0) > pin then L("buildright: cacheVersion " .. CC.cacheVersion .. " pinned to " .. pin); CC.cacheVersion = pin end end
-- (BR_PRELOAD = a Lua file of YOUR kit run before the game loads: stub a module for a "before" frame, e.g. package.preload)
if (os.getenv("BR_PRELOAD") or "") ~= "" then local ch, e = loadfile(os.getenv("BR_PRELOAD")); if ch then ch(); L("buildright: preload " .. os.getenv("BR_PRELOAD")) else L("buildright: preload failed " .. tostring(e)) end end
assert(loadfile(REPO .. "/main.lua"))()
L("buildright: repo " .. REPO .. " save dir " .. tostring(love.filesystem.getSaveDirectory()))

local function shot(name)
  if love.window.isMinimized and love.window.isMinimized() then love.window.restore() end
  love.graphics.captureScreenshot(function(img) local fh = io.open(OUT .. name, "wb"); if fh then fh:write(img:encode("png"):getString()); fh:close() end end)
end
local function wait(n) for _ = 1, n do coroutine.yield() end end
local function key(k, n) love.event.push("keypressed", k, k, false); wait(2); love.event.push("keyreleased", k, k); wait(n or 8) end
local function click(x, y) love.event.push("mousepressed", x, y, 1, false, 1); wait(2); love.event.push("mousereleased", x, y, 1, false, 1); wait(2) end
local function center(r) return r.x + (r.width or r.w) / 2, r.y + (r.height or r.h) / 2 end
local function upv(fn, name, depth, seen)
  depth, seen = depth or 0, seen or {}
  if type(fn) ~= "function" or seen[fn] or depth > 4 then return nil end
  seen[fn] = true
  local i = 1
  while true do local n, v = debug.getupvalue(fn, i); if not n then break end; if n == name then return v end; i = i + 1 end
  i = 1
  while true do
    local n, v = debug.getupvalue(fn, i); if not n then break end
    if type(v) == "function" then local r = upv(v, name, depth + 1, seen); if r ~= nil then return r end end
    i = i + 1
  end
end

SPEED = 1
local RUNSPEED = tonumber(os.getenv("BR_SPEED") or "6") or 6
function setSpeed(n) SPEED = n end

-- the field helpers the audits use (from the agents' harness, trimmed)
local function helpers(G)
  local V = G.game
  local f = V.screen
  local plus = G.plus
  local pf = plus.field
  local HA = require("src.colosseum.plus.hm.HmAnim")
  local function busyNow() return plus.runner:busy() or f.battle ~= nil or f.events.box ~= nil or f.events.choiceBox ~= nil end
  local function settle(cap)
    for _ = 1, cap or 600 do
      if not f.events.phase and not f.events.box and not f.events.choiceBox and not plus.runner:busy() and not f.battle and not HA.busy() then return true end
      wait(1)
    end
    return false
  end
  local function fight()
    for i = 1, 20000 do
      local bt = f.battle
      if not bt then return end
      if bt.phase == "command" and bt.cmd then bt.cmd.sel = 1; key("return", 12)
      else wait(1); if i % 40 == 0 then key("return", 2) end end
    end
  end
  local function drive(tag, opt, cap)
    opt = opt or {}
    for i = 1, cap or 3000 do
      local ev = f.events
      if f.battle then L("buildright: a battle started (" .. tag .. ") - fought through"); fight()
      elseif ev.choiceBox then
        local cb = ev.choiceBox
        cb.sel = opt.choice and opt.choice(cb.opts or {}) or 1
        key("return", 20)
      elseif ev.box then wait(6); key("return", 10)
      elseif not plus.runner:busy() and not HA.busy() and not ev.phase then return true
      else wait(1) end
    end
    return false
  end
  local function warpTo(room, entry)
    pf:warp(room, entry)
    for i = 1, 400 do wait(1); if f.rec and f.rec.name == room and not f.events.phase then break end end
    wait(40); settle(300)
  end
  local function unbox() for _ = 1, 40 do if not (f.events.box or f.events.choiceBox) then return end; key("return", 6) end end
  local function clock(hhmm) pcall(function() love.filesystem.createDirectory("colosseum_plus/dev"); love.filesystem.write("colosseum_plus/dev/clock.txt", hhmm) end); wait(80) end
  local ser = function(t) return require("src.colosseum.plus.PlusSave").serialize(t):gsub("%s+", " ") end
  return { f = f, plus = plus, pf = pf, L = L, wait = wait, key = key, shot = shot, ser = ser, busyNow = busyNow, settle = settle,
    drive = drive, warpTo = warpTo, unbox = unbox, clock = clock, OUT = OUT, SPD = RUNSPEED }
end

local function drive()
  wait(90)
  local Imp = upv(ORIG_UPDATE, "Importer")
  if not Imp then key("return", 60) end
  for i = 1, 1200 do if Imp then break end; wait(1); Imp = upv(ORIG_UPDATE, "Importer") end
  if not Imp then L("buildright: no launcher"); return end
  for _, r in ipairs(Imp._sb.nav or {}) do if r.id == "games" then click(center(r)) end end
  wait(20); Imp.gamesView = "consoles"; wait(10)
  local hit
  for _, r in ipairs(Imp._sb.consoles or {}) do if r.console == "gc" then hit = r end end
  if hit then click(center(hit)) end; wait(20); hit = nil
  for _, r in ipairs(Imp._sb.series or {}) do if r.series == "pokemon" then hit = r end end
  if hit then click(center(hit)) end; wait(20); hit = nil
  for _, r in ipairs(Imp._sb.tiles or {}) do if r.version == "colosseum" then hit = r end end
  if hit then click(center(hit)) end; wait(30)
  local PL = require("src.ui.colosseum.plus.PlusLauncher")
  key("p")
  if not Imp._coloPlus and Imp.coloPlusRect then click(center(Imp.coloPlusRect)); wait(10) end
  if not Imp._coloPlus then L("buildright: no COLOSSEUM+ list (is the Colosseum cache in this save dir?)"); return end
  for _ = 2, tonumber(os.getenv("BR_SLOT") or "1") do key("down") end
  key("return")
  for i, r in ipairs(PL.rows(Imp._coloPlus)) do if r.id == "continue" then for _ = 2, i do key("down") end; break end end
  key("return")
  wait(90)
  local Gf = upv(ORIG_UPDATE, "Game")
  for i = 1, 4000 do -- the front end (title, top menu; CONTINUE's question opens on NO)
    local g = Gf and Gf.game
    if not g or g.mode == "field" or not g.state then break end
    if g.state == "top" then
      key("return", 60)
      if g.state == "top" then key("up", 15); key("return", 60) end
    elseif g.state == "title" or g.state == "nlogo" or g.state == "movie" then key("return", 30)
    else wait(1) end
  end
  wait(60)
  local G = upv(ORIG_UPDATE, "Game")
  if not (G and G.game and G.plus) then L("buildright: no COLOSSEUM+ field"); return end
  local f = G.game.screen
  for i = 1, 900 do if f.player and f.rec and not (f.events and f.events.phase) then break end; wait(1) end
  wait(60)
  if f.showHud then key("h", 10) end
  local H = helpers(G)
  setSpeed(RUNSPEED)
  local here = REPO .. "/tools/colosseum_plus/buildright/"
  for a in (os.getenv("BR_AUDITS") or "scan density sweep"):gmatch("%S+") do
    local chunk, err = loadfile(here .. a .. ".lua")
    if not chunk then L("buildright: no audit " .. a .. ": " .. tostring(err))
    else
      local t0 = love.timer.getTime()
      local ok, e = pcall(chunk, H)
      L(("buildright: audit %s %s (%.0f s)"):format(a, ok and "done" or ("ERROR " .. tostring(e)), love.timer.getTime() - t0))
    end
  end
  setSpeed(1)
  local fh = io.open(OUT .. "DONE.txt", "w"); if fh then fh:write("done\n"); fh:close() end
end
ORIG_UPDATE = love.update
local co = coroutine.create(drive)
local frame, cap = 0, tonumber(os.getenv("BR_FRAMES") or "") or 600000
love.update = function(dt)
  for _ = 1, math.max(1, SPEED) do
    ORIG_UPDATE(SPEED > 1 and 1 / 60 or dt)
    frame = frame + 1
    if co and coroutine.status(co) ~= "dead" then
      local ok, err = coroutine.resume(co)
      if not ok then L("buildright: driver error " .. tostring(err)); co = nil end
    elseif co then co = nil; love.event.quit() end
    if frame > cap then L("buildright: frame cap"); love.event.quit() end
    if not co then break end
  end
end
