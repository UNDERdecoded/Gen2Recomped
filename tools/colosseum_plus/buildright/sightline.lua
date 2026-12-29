-- townfit3 (CPLUS-TOWNFIT-3, 2026-12-28): the build-right "sightline" audit - do our overlay pieces cover what a DISC town
-- shows? For every room of BR_ROOMS Wes is put on each arrival spot and on spots every SIGHT_STEP u (default 72) along the
-- town's floor, the game's own camera settles, and the same frame is taken three times: with our pieces, without them, and
-- without them again (the third = what moves by itself: water, people). A picture point that differs with / without, and
-- does not move by itself, is a point our pieces cover. Then the disc's own landmarks on screen are looked up:
--   WES      Wes himself behind our piece (HIGH)
--   PERSON   a disc person behind our piece (HIGH)
--   EXIT     a disc door / exit behind our piece (HIGH)
--   SCREEN   our pieces cover more than COVER of the picture (MED), more than COVER_HI (HIGH)
-- Out: sightline.tsv (room, spot, x, z, check, grade, detail), s_<room>_<spot>.png + _v.png for the flagged spots
-- (SIGHT_SHOTS=1: for every spot). SIGHT_SPOTS="room|x,z|name;..." = extra spots. Every + `when` forced true unless WALK_LIVE=1.
-- FIXTURES: teleports, forced conditions.
local H = ...
local f, pf, L, wait = H.f, H.pf, H.L, H.wait
local OUT = H.OUT
local STEP = tonumber(os.getenv("SIGHT_STEP") or "") or 72
local COVER, COVER_HI = 0.22, 0.38
local GAP, PX = 60, 6 -- (colour distance that counts, sample step in pixels)
local FC = require("src.colosseum.field.FieldCollision")
-- townfit4: why it read 0% partway through long runs: every `when` was forced true DURING an arrival, which started the room's
-- story scenes (their own camera), and Wes set down on a town's way out opened the world map, which then stayed over every later
-- picture. Now: forced only once the room has settled, no + scene and no world map starts, no disc door takes Wes
local liveC, liveW, liveI = pf.cond, pf.condWhy, pf.idle
local function force(on)
  if os.getenv("WALK_LIVE") == "1" then return end
  if on then pf.cond = function() return true end; pf.condWhy = function() return nil end; pf.idle = function() return false end -- (idle: our walk-in triggers / doors must not fire)
  else pf.cond, pf.condWhy, pf.idle = liveC, liveW, liveI end
end
H.plus.runner.start = function() return false end
if f.events then f.events.openMap = function() end end
pcall(function() require("src.colosseum.plus.scene.SceneTour").OFF = true end)
pf.startWild = function() return nil end
if pf.updateSight then pf.updateSight = function() end end
pcall(function() require("src.colosseum.plus.weather.Weather2").OFF = true end)
pcall(H.clock, os.getenv("CLOCK") or "13:00")
local function hour() pcall(function() local DC = require("src.colosseum.plus.daynight.DayClock"); DC.setGameMinute(DC.parse(os.getenv("CLOCK") or "13:00")) end) end -- townfit6: the clock file alone changed nothing (a "night" run was filmed at noon)
hour()
local out = io.open(OUT .. "sightline.tsv", "wb")
out:write("room\tspot\tx\tz\tcheck\tgrade\tdetail\n")

local function grab()
  local got
  for _ = 1, 4 do -- townfit4: a minimised window draws nothing (no picture, an old view matrix): bring it back and ask again
    if love.window.isMinimized() or not love.graphics.isActive() then love.window.restore(); L("sightline: window brought back"); wait(20) end
    love.graphics.captureScreenshot(function(img) got = img end)
    for _ = 1, 30 do if got then break end; wait(1) end
    if got then break end
  end
  return got
end
local function save(img, name) if not img then return end; local fh = io.open(OUT .. name, "wb"); if fh then fh:write(img:encode("png"):getString()); fh:close() end end
local function project(vp, V, x, y, z)
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 1e-4 then return nil end
  return V.x + (cx / cw * 0.5 + 0.5) * V.w, V.y + (0.5 - cy / cw * 0.5) * V.h, cw
end
local function differ(a, b, x, y)
  local r1, g1, b1 = a:getPixel(x, y); local r2, g2, b2 = b:getPixel(x, y)
  return (math.abs(r1 - r2) + math.abs(g1 - g2) + math.abs(b1 - b2)) * 255 > GAP
end

local function spot(room, name)
  local p = f.player
  hour(); setSpeed(1); wait(70) -- townfit6: hour
  for _ = 1, 60 do local ev = f.events; if not (ev and (ev.phase or (tonumber(ev.fade) or 0) > 0.02)) then break end; wait(5) end -- townfit6: still fading in
  -- a BLIND spot = our pieces were not on screen at all (a disc scene hides them: polish/SceneClearA; not injected yet): such
  -- a frame would read "0% covered" and pass, so it is a finding of its own
  local SC = require("src.colosseum.plus.polish.SceneClearA")
  for _ = 1, 20 do if not SC.sceneOn(f) then break end; if H.busyNow() then pcall(H.drive, "sightline", { choice = function(o) return #o end }, 600) end; wait(30) end
  local live = 0
  for _, a in ipairs(f.npcs or {}) do if a.plusId then live = live + 1 end end
  if SC.sceneOn(f) or live == 0 then
    out:write(("%s\t%s\t%.0f\t%.0f\tBLIND\tHIGH\tscene %s, %d of our pieces live\n"):format(room, name, p.x, p.z, tostring(SC.sceneOn(f)), live)); out:flush()
    L(("sightline %s %s BLIND scene %s live %d"):format(room, name, tostring(SC.sceneOn(f)), live)); setSpeed(H.SPD); return
  end
  local withP = grab()
  local npcs, keep = f.npcs, {}
  for _, a in ipairs(npcs) do if not (a.plus or a.plusId or a.plusKind or a.plusDoor) then keep[#keep + 1] = a end end
  local inj = pf.inject
  pf.inject = function() end
  f.npcs = keep
  wait(3); local v1 = grab()
  wait(3); local v2 = grab()
  f.npcs = npcs; pf.inject = inj
  wait(3); local withQ = grab() -- townfit6: our pieces once more: a picture still fading in (Phenac's arrival 8 read "56% covered") is not a cover
  local okL, La = pcall(f.layout, f)
  local V, vp = okL and La and La.view, f.viewProj
  if not (withP and v1 and v2 and V and vp) then out:write(("%s\t%s\t%.0f\t%.0f\tSHOT\tHIGH\tno picture\n"):format(room, name, p.x, p.z)); return end
  local W, Hh = withP:getDimensions()
  local function covered(x, y) return differ(withP, v1, x, y) and not differ(v1, v2, x, y) and not (withQ and differ(withP, withQ, x, y)) end
  local n, c = 0, 0
  for y = math.max(0, math.floor(V.y)), math.min(Hh - 1, math.floor(V.y + V.h) - 1), PX do
    for x = math.max(0, math.floor(V.x)), math.min(W - 1, math.floor(V.x + V.w) - 1), PX do
      n = n + 1; if covered(x, y) then c = c + 1 end
    end
  end
  local share = n > 0 and c / n or 0
  -- the share of a landmark's own patch (a body-sized upright strip) our pieces cover
  local function patch(x, y, z, h, w)
    local bx, by, cw = project(vp, V, x, y + 1, z)
    local _, ty = project(vp, V, x, y + h, z)
    if not bx or not ty then return nil end
    local half = math.max(3, math.abs(by - ty) * w)
    if bx < V.x + 8 or bx > V.x + V.w - 8 or by < V.y + 8 or ty > V.y + V.h - 8 then return nil end
    local m, k = 0, 0
    for yy = math.floor(math.max(V.y, ty)), math.floor(math.min(V.y + V.h - 1, by)), 3 do
      for xx = math.floor(math.max(V.x, bx - half)), math.floor(math.min(V.x + V.w - 1, bx + half)), 3 do
        if xx >= 0 and yy >= 0 and xx < W and yy < Hh then m = m + 1; if covered(xx, yy) then k = k + 1 end end
      end
    end
    return m > 4 and k / m or nil
  end
  local rows = {}
  local function flag(check, grade, detail) rows[#rows + 1] = ("%s\t%s\t%.0f\t%.0f\t%s\t%s\t%s\n"):format(room, name, p.x, p.z, check, grade, detail) end
  local w = patch(p.x, p.y or 0, p.z, 15, 0.22)
  if w and w > 0.45 then flag("WES", "HIGH", ("%.0f%% of Wes covered"):format(w * 100)) end
  for i, a in ipairs(keep) do
    if a.x and not a.hidden and (a.x - p.x) ^ 2 + (a.z - p.z) ^ 2 < 240 ^ 2 then
      local s = patch(a.x, a.y or 0, a.z, 14, 0.22)
      if s and s > 0.45 then flag("PERSON", "HIGH", ("disc person %d at %.0f,%.0f %.0f%%"):format(i, a.x, a.z, s * 100)) end
    end
  end
  local base = f.coll.hmBase or f.coll
  local tl = base.triggerList and base:triggerList() or {}
  for _, lk in ipairs(f.rec.field and f.rec.field.links or {}) do
    local e = tl[lk.t]
    if e and e.center and (e.center[1] - p.x) ^ 2 + (e.center[3] - p.z) ^ 2 < 240 ^ 2 then
      local s = patch(e.center[1], e.center[2] or 0, e.center[3], 20, 0.3)
      if s and s > 0.4 then flag("EXIT", "HIGH", ("exit %s at %.0f,%.0f %.0f%%"):format(tostring(lk.t), e.center[1], e.center[3], s * 100)) end
    end
  end
  if share > COVER then flag("SCREEN", share > COVER_HI and "HIGH" or "MED", ("%.0f%% of the picture"):format(share * 100)) end
  if share == 0 then -- a piece of ours close by and nothing of it in the picture: the comparison did not work (seen late in long runs)
    for _, a in ipairs(npcs) do if a.plusId and a.x and (a.x - p.x) ^ 2 + (a.z - p.z) ^ 2 < 60 ^ 2 then flag("BLIND", "HIGH", "0% with " .. tostring(a.plusId) .. " close by: film this spot in a short run"); break end end
  end
  if #rows == 0 then flag("OK", "-", ("%.0f%% of the picture"):format(share * 100)) end
  for _, r in ipairs(rows) do out:write(r) end
  out:flush()
  local bad = not rows[1]:find("\tOK\t", 1, true)
  if bad or os.getenv("SIGHT_SHOTS") == "1" then
    local r = room:gsub(":", "_")
    save(withP, ("s_%s_%s.png"):format(r, name)); save(v1, ("s_%s_%s_v.png"):format(r, name))
  end
  L(("sightline %s %s cover %.0f%% %s"):format(room, name, share * 100, bad and ("FLAG " .. #rows) or "ok"))
  setSpeed(H.SPD)
end

local function put(x, y, z)
  local p = f.player
  p.x, p.y, p.z = x, y, z
  f.touching = {}
  if f.camTarget then f.camTarget[1], f.camTarget[2], f.camTarget[3] = x, y + (f.camHeight or 9), z end
  wait(20); H.unbox()
  p.x, p.y, p.z = x, y, z
end
local function go(room, e)
  force(false)
  pcall(H.warpTo, room, e); H.unbox()
  if H.busyNow() then pcall(H.drive, "sightline", { choice = function(o) return #o end }, 2000); H.settle(150) end
  if f.coll then f.coll.triggers = function() return {} end end -- townfit4 (this room's copy only)
  force(true); pf.dirty = true; wait(30)
  return f.rec and f.rec.name == room
end

for room in (os.getenv("BR_ROOMS") or ""):gmatch("%S+") do
  local first
  if go(room, 1) then
    local ents = f.rec.field and f.rec.field.entries or {}
    for e = 1, #ents do
      if go(room, e) then first = first or { f.player.x, f.player.y, f.player.z }; spot(room, "arrival" .. e) end
    end
    -- the walk: floor flooded out from the arrivals on a coarse grid
    if STEP > 0 and first and go(room, 1) then
      local base = f.coll.hmBase or f.coll
      local G = 8 -- townfit6: the flood on an 8 u grid whatever STEP is (at 24 u it never got past Phenac's gate: 5 spots for the town)
      local EV = math.max(1, math.floor(STEP / G + 0.5))
      local g = {}
      local q, h, spots = { { 0, 0, first[2] } }, 1, {}
      g["0,0"] = true
      while q[h] do
        local c = q[h]; h = h + 1
        if c[1] % EV == 0 and c[2] % EV == 0 and h > 2 then spots[#spots + 1] = { first[1] + c[1] * G, c[3], first[3] + c[2] * G } end
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
          local i, j = c[1] + d[1], c[2] + d[2]
          local k = i .. "," .. j
          if not g[k] and math.abs(i) < 90 and math.abs(j) < 90 then
            local x, z = first[1] + i * G, first[3] + j * G
            local ok, y, t = pcall(base.floorAt, base, x, z, c[3] + 12, 24)
            if ok and y and math.abs(y - c[3]) < 12 and (not t or FC.walkable(t)) then
              local px, pz = base:pushWalls(x, y, z, 4, 17)
              if (px - x) ^ 2 + (pz - z) ^ 2 < 0.16 then g[k] = true; q[#q + 1] = { i, j, y } end
            end
          end
        end
      end
      for n, s in ipairs(spots) do if n <= 90 then put(s[1], s[2], s[3]); if f.rec.name == room then spot(room, "walk" .. n) else go(room, 1) end end end
      L(("sightline ROOM %s arrivals %d walk %d"):format(room, #ents, #spots))
    end
  else L("sightline " .. room .. " warp failed"); out:write(room .. "\t-\t-\t-\tWARP\tHIGH\tnot in room\n") end
end
for s in (os.getenv("SIGHT_SPOTS") or ""):gmatch("[^;]+") do
  local room, x, z, name = s:match("^(.-)|([%-%d%.]+),([%-%d%.]+)|(.+)$")
  if room and ((f.rec and f.rec.name == room) or go(room, 1)) then
    x, z = tonumber(x), tonumber(z)
    local ok, y = pcall(f.coll.floorAt, f.coll, x, z, (f.player.y or 0) + 40, 80)
    put(x, ok and y or f.player.y, z); spot(room, name)
  end
end
out:close()
L("sightline DONE")
