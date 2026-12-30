-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap3 buildright audit WESSEEN: is Wes to be seen from the room's own camera, wherever he can walk? The room's floor is walked by
-- a flood fill over the live collision, up to WS_N spots (24) are visited, the picture is drawn with him and without him, and the
-- difference inside his own outline's box is what a player sees of him (a wall, a roof or a sheet of ice in front of the eye leaves
-- next to nothing; polish/CutAway1's hole counts as seen). Each spot also with the picture as it was before CPLUS-MAPS-3 (its cameras
-- and polish/CamEdge3 off), so a fault of ours is told from an old one.
-- Env: BR_ROOMS ("plus:a plus:b"; empty = every + room that has either), WS_PART "1/2", WS_N, WS_MIN (0.05), WS_SHOTS=1 (a picture of each LOST spot)
-- wesseen.tsv: room x z seen_new seen_old grade (LOST = hidden now and not before, OLD = hidden in both, OK)
local H = ...
local f, pf, L, wait, OUT = H.f, H.pf, H.L, H.wait, H.OUT
local CE = require("src.colosseum.plus.polish.CamEdge3")
local R3 = require("src.colosseum.plus.polish.RoomLook3")
local HG = require("src.colosseum.plus.hm.HmGround")
local PC = require("src.colosseum.plus.PlusContent")
if H.drive then H.drive("start", {}, 3000) end
wait(30)
pcall(function() require("src.colosseum.plus.scene.SceneTour").OFF = true end)
pcall(function() require("src.colosseum.plus.daynight.DayClock").setGameMinute(12 * 60) end)
love.window.setVSync(0)
R3.ON = false; local before = PC.load(); R3.ON = true
local N, MIN = tonumber(os.getenv("WS_N") or "24"), tonumber(os.getenv("WS_MIN") or "0.05")
local W, HH = 640, 360
local VW = { view = { x = 0, y = 0, w = W, h = HH } }
local list = {}
if (os.getenv("BR_ROOMS") or "") ~= "" then for r in os.getenv("BR_ROOMS"):gmatch("%S+") do list[#list + 1] = r end
else for id, r in pairs(pf:content().rooms) do if type(r.ground) == "table" and not id:find("road_") and (not CE.SKIP[id] or R3.ROOMS[id]) then list[#list + 1] = id end end end
table.sort(list)
local pk, pn = (os.getenv("WS_PART") or "1/1"):match("(%d+)/(%d+)"); pk, pn = tonumber(pk), tonumber(pn)
local S = 10
local function flood(cap)
  local p, c = f.player, f.coll
  local q, h, seen = { { p.x, p.z, p.y or 0, 0, 0 } }, 1, { ["0,0"] = true }
  while h <= #q and #q < cap do
    local n = q[h]; h = h + 1
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local i, j = n[4] + d[1], n[5] + d[2]
      if not seen[i .. "," .. j] then
        seen[i .. "," .. j] = true
        local x, z = q[1][1] + i * S, q[1][2] + j * S
        local ok, y = pcall(c.floorAt, c, x, z, n[3] + 9, 9)
        if ok and type(y) == "number" and math.abs(y - n[3]) < 12 then
          local okP, ox, oz = pcall(c.pushWalls, c, x, y, z, 4.5, 17)
          if okP and ((ox - x) ^ 2 + (oz - z) ^ 2) < 1 then q[#q + 1] = { x, z, y, i, j } end
        end
      end
    end
  end
  return q
end
local function box() -- his outline's box on the picture
  local m, p = f.viewProj, f.player
  local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
  for _, dx in ipairs({ -5, 5 }) do for _, dy in ipairs({ 1, 17 }) do
    local x, y, z = p.x + dx, (p.y or 0) + dy, p.z
    local w = m[13] * x + m[14] * y + m[15] * z + m[16]
    if w < 1 then return nil end
    local sx, sy = ((m[1] * x + m[2] * y + m[3] * z + m[4]) / w * 0.5 + 0.5) * W, (0.5 - (m[5] * x + m[6] * y + m[7] * z + m[8]) / w * 0.5) * HH
    x0, y0, x1, y1 = math.min(x0, sx), math.min(y0, sy), math.max(x1, sx), math.max(y1, sy)
  end end
  x0, y0, x1, y1 = math.max(0, math.floor(x0)), math.max(0, math.floor(y0)), math.min(W, math.ceil(x1)), math.min(HH, math.ceil(y1))
  if x1 - x0 < 2 or y1 - y0 < 2 then return nil end
  return x0, y0, x1 - x0, y1 - y0
end
-- cpmap5: CutAway1 looks once every 0.12 s and reads one model a look: 18 frames were too few for a prop's hole to open, so spots
-- where the game does show him read as hidden (annex_dock, e17_control, e9_shift, i3_haulage). Settled at once here, and the hole stays
-- open in the picture without him, so the difference is Wes alone and not the hole
local CA5 = require("src.colosseum.plus.polish.CutAway1")
local subject5 = CA5.subject
CA5.subject = function(ff) local h = ff.playerHidden; ff.playerHidden = nil; local ok, s = pcall(subject5, ff); ff.playerHidden = h; return ok and s or nil end
CA5.FORCE_NOW = true
local function seen()
  f:draw3d(VW)
  local x, y, w, h = box()
  if not x then return 0 end
  local k = f.canvas:getWidth() / W
  local function grab() return f.canvas:newImageData(nil, nil, math.floor(x * k), math.floor(y * k), math.max(1, math.floor(w * k)), math.max(1, math.floor(h * k))) end
  local a = grab(); f.playerHidden = true; f:draw3d(VW); local b = grab(); f.playerHidden = nil
  local s, n = 0, 0
  for j = 0, a:getHeight() - 1 do for i = 0, a:getWidth() - 1 do
    local r, g, bl = a:getPixel(i, j); local r2, g2, b2 = b:getPixel(i, j)
    s = s + math.min(1, (math.abs(r - r2) + math.abs(g - g2) + math.abs(bl - b2)) / 0.15); n = n + 1 -- (share of his box that changes)
  end end
  a:release(); b:release()
  return s / math.max(1, n)
end
-- a scene's own camera is on (the followed point is not the picture's middle): not the room's camera, not judged
local function scene()
  f:draw3d(VW)
  local m, c = f.viewProj, f.camTarget
  local w = m[13] * c[1] + m[14] * c[2] + m[15] * c[3] + m[16]
  if w < 1 then return true end
  return math.abs((m[1] * c[1] + m[2] * c[2] + m[3] * c[3] + m[4]) / w) > 0.06 or math.abs((m[5] * c[1] + m[6] * c[2] + m[7] * c[3] + m[8]) / w) > 0.06
end
local tsv = io.open(OUT .. "wesseen.tsv", "w"); tsv:write("room\tx\tz\tseen_new\tseen_old\tgrade\n")
local tot, lost, old, shot = 0, 0, 0, nil
for idx, room in ipairs(list) do if (idx - 1) % pn == pk - 1 then
  local ok, er = pcall(function()
    for _ = 1, 3 do -- (a scene or a slow load can swallow the first try)
      setSpeed(6); H.warpTo(room, 1); H.drive("arrive", { choice = function(o) return #o end }, 1500); H.unbox(); setSpeed(1); wait(80)
      if f.rec and f.rec.name == room then break end
    end
    if not (f.rec and f.rec.name == room) then L("wesseen SKIP " .. room); return end
    local rec, was = f.rec.plusRoom, before.rooms[room]
    local def = HG.state and HG.state.legendLook and HG.state.legendLook.def
    local lk = HG.state and HG.state.legendLook
    local newCam, oldCam = def and def.cam, was and was.look and was.look.cam
    local base = lk and lk.camSaved or { 95, f.camPitch }
    local function mode(new, x, z, y)
      local p = f.player; p.x, p.z, p.y = x, z, y
      if f.partner then f.partner.x, f.partner.y, f.partner.z = x + 12, y, z + 6 end
      CE.ON = new
      local cam = nil; if new then cam = newCam else cam = oldCam end
      if def then def.cam = cam end
      f.camYaw = 0
      if R3.ROOMS[room] or cam then f.camDist, f.camPitch = (cam and cam.dist) or base[1], (cam and cam.pitch) or base[2] end
      f.camDistEff = f.camDist
      local tx, tz = CE.hold(f, x, z); f.camTarget[1], f.camTarget[2], f.camTarget[3] = tx, y + 9, tz
      wait(18); H.unbox()
    end
    local q = flood(4000)
    local pick, used = {}, {}
    for i, c in ipairs(q) do
      local k = math.floor(c[1] / 40) .. "," .. math.floor(c[2] / 40)
      local free = not used[k]
      for _, l in ipairs({ "triggers", "doors", "npcs" }) do for _, t in ipairs(rec[l] or {}) do if t.x and math.abs(t.x - c[1]) < (t.w or 30) / 2 + 12 and math.abs(t.z - c[2]) < (t.d or 30) / 2 + 12 then free = false end end end
      if free then used[k] = true; pick[#pick + 1] = c end
    end
    local step = math.max(1, #pick / N)
    local a = 1
    while a <= #pick do
      local c = pick[math.floor(a)]; a = a + step
      mode(true, c[1], c[2], c[3]); if f.rec.name ~= room then break end
      if scene() then -- (the spot set one off: let it play, then once more)
        setSpeed(6); H.drive("scene", { choice = function(o) return #o end }, 1500); H.unbox(); setSpeed(1)
        if f.rec.name ~= room then break end
        mode(true, c[1], c[2], c[3])
      end
      local cut = scene()
      local sn = cut and 1 or seen()
      local so, g = "-", cut and "SCENE" or "OK"
      if sn < MIN then
        if os.getenv("WS_SHOTS") == "1" then f:draw3d(VW); shot = shot or love.graphics.newCanvas(W, HH, { dpiscale = 1 }); local lg = love.graphics; lg.push("all"); lg.reset(); lg.setCanvas(shot); lg.setBlendMode("replace", "premultiplied"); lg.draw(f.canvas, 0, 0, 0, W / f.canvas:getWidth(), HH / f.canvas:getHeight()); lg.pop(); local d = shot:newImageData(); d:mapPixel(function(_, _, r, gg, b) return r, gg, b, 1 end); local fh = io.open(OUT .. room:gsub("^plus:", "") .. ("_%d_%d.png"):format(c[1], c[2]), "wb"); fh:write(d:encode("png"):getString()); fh:close(); d:release() end
        mode(false, c[1], c[2], c[3]); so = seen()
        g = so < MIN and "OLD" or "LOST"
        if g == "LOST" then lost = lost + 1 else old = old + 1 end
        so = ("%.3f"):format(so)
      end
      tot = tot + 1
      tsv:write(("%s\t%.0f\t%.0f\t%.3f\t%s\t%s\n"):format(room, c[1], c[2], sn, so, g)); tsv:flush()
    end
    if def then def.cam = newCam end
  end)
  CE.ON = true; f.playerHidden = nil
  if not ok then L("wesseen ERROR " .. room .. " " .. tostring(er)) end
end end
CA5.FORCE_NOW, CA5.subject = nil, subject5 -- cpmap5
tsv:close()
L(("audit wesseen: %d spots, %d LOST, %d OLD"):format(tot, lost, old))
