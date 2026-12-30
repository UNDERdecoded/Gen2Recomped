-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- HEART OF ORRE: THE RUNNING SHOES (user request). ROAD WARDEN TESS gives them to Wes at the Outskirt Stand once he has
-- won the first battle there (disc flag 986, READ ONLY). A save already past that gets them too: at the Stand from TESS,
-- anywhere else as a pair she left in his pack - the first time the field is at rest.
-- With them: hold B (a pad's B, the touch B; BACKSPACE or X on a keyboard) while walking and Wes runs M.SPEED times his
-- full speed. On foot only: not while riding, surfing, climbing or jumping, and never in a scene.
-- Field:update asks M.apply for the speed; Partner44 asks M.active so Rui keeps up. Nothing here runs outside a + game.

local M = {}
M.ROW = 0x7E90
M.KEY = "running_shoes"
M.FLAG = "shoes1.got"
M.BATTLE_FLAG = 986      -- the Stand's first battle
M.SPEED = 1.6            -- x the full walk-stick speed (43 u/s -> 69)
M.CLIP = 1.35            -- the run clip's rate at that speed (the feet's own speed is 51 u/s)
M.REST_T = 1.0           -- s the field has to be at rest before the shoes are handed over
M.MEET = 20              -- u: how close TESS walks up
M.stats = { given = 0, runs = 0 }
M.active = false

function M.installRow()
  if M._row then return end
  local ok, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  if not ok or type(PI) ~= "table" or not PI.ROWS then return end
  M._row = true
  if PI.ROWS[M.ROW] == nil then
    local r = { key = M.KEY, id = M.ROW }
    PI.ROWS[M.ROW] = r
    PI.BY_KEY[M.KEY] = r
  end
end

function M.session()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return type(B) == "table" and B.active or nil
end

function M.owned(store)
  if not store then local s = M.session(); store = s and s.store end
  if not store then return false end
  local ok, v = pcall(store.flag, store, M.FLAG)
  return ok and v and true or false
end

-- is B held? (the pads come through front/Input13, so a remapped B and the touch B count)
function M.held()
  if love.keyboard and love.keyboard.isDown("backspace", "x") then return true end
  local ok, list = pcall(love.joystick.getJoysticks)
  for _, j in ipairs(ok and list or {}) do
    local okB, d = pcall(function()
      if j:isGamepad() then return j:isGamepadDown("b") end
      local P = require("src.colosseum.PadInput41")
      for i = 1, math.min(16, j:getButtonCount()) do if P.rawName(i) == "b" and j:isDown(i) then return true end end
    end)
    if okB and d then return true end
  end
  return false
end

local function loaded(name) local m = package.loaded[name]; return type(m) == "table" and m or nil end

-- on his own two feet, under the player's own hand
function M.onFoot(f)
  if f.autoMove or f.battle then return false end
  local HS = loaded("src.colosseum.plus.hm.HmSurf")
  if HS and HS.surfing(f) then return false end
  local HO = loaded("src.colosseum.plus.hm.HmObstacles")
  if HO and HO.state and HO.state.climb then return false end
  local WJ = loaded("src.colosseum.plus.jump.WesJump")
  if WJ and WJ.st then return false end
  return true
end

-- Field:update: the walking speed this frame (units a second), and the run clip's rate
function M.apply(f, p, speed, walk)
  M.active = false
  if not walk and M.session() and M.owned() and M.held() and M.onFoot(f) then
    M.active = true
    M.stats.runs = M.stats.runs + 1
    p.rate = M.CLIP
    p._shoes = true
    return speed * M.SPEED
  end
  M.rest(p)
  return speed
end

-- standing still, or not running: the clip's own rate again
function M.rest(p)
  M.active = false
  if p and p._shoes then p.rate = 1; p._shoes = nil end
end

-- a clear way from (x0, z0) to (x1, z1) at height y for a body of radius r?
local function clear(f, x0, z0, x1, z1, y, r, floor)
  local n = math.max(1, math.ceil(math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) / 4))
  for i = 0, n do
    local cx, cz = x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n
    if floor then
      local fy = f.coll:floorAt(cx, cz, y + 5, 10)
      if not fy then return false end
      y = fy
    end
    local wx, wz = f.coll:pushWalls(cx, y, cz, r, 12)
    if math.abs(wx - cx) + math.abs(wz - cz) > 1 then return false end
  end
  return true
end

-- TESS's way round the scenery: a flood over M.CELL cells from Wes to her, its corners cut where the straight line is
-- clear. Returns the points she walks (the last one is where she stops, M.MEET from Wes), or nil
M.CELL, M.CELLS = 8, 2600
function M.route(f, a, p)
  local C = M.CELL
  local function key(i, j) return i * 4096 + j end
  local gi, gj = math.floor((a.x - p.x) / C + 0.5), math.floor((a.z - p.z) / C + 0.5)
  local seen, queue, head, hit = { [key(0, 0)] = { 0, 0, p.y } }, { { 0, 0, p.y } }, 1, nil
  while queue[head] and head <= M.CELLS do
    local c = queue[head]; head = head + 1
    if math.abs(c[1] - gi) + math.abs(c[2] - gj) <= 1 and clear(f, p.x + c[1] * C, p.z + c[2] * C, a.x, a.z, c[3], 4, true) then hit = c; break end
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local i, j = c[1] + d[1], c[2] + d[2]
      if not seen[key(i, j)] then
        seen[key(i, j)] = true
        local x, z = p.x + i * C, p.z + j * C
        local y = f.coll:floorAt(x, z, c[3] + 5, 10)
        if y and clear(f, x - d[1] * C, z - d[2] * C, x, z, c[3], 5, true) then queue[#queue + 1] = { i, j, y, c } end
      end
    end
  end
  if not hit then return nil end
  local pts = { { a.x, a.z, a.y } }
  while hit do pts[#pts + 1] = { p.x + hit[1] * C, p.z + hit[2] * C, hit[3] }; hit = hit[4] end
  local way, i = {}, 1
  while i < #pts do
    local k = #pts
    while k > i + 1 and not clear(f, pts[i][1], pts[i][2], pts[k][1], pts[k][2], pts[i][3], 5, true) do k = k - 1 end
    way[#way + 1] = { pts[k][1], pts[k][2], pts[k][3] }
    i = k
  end
  -- stop short of him on the last leg (legs that end closer than that are dropped)
  while #way > 0 do
    local from = way[#way - 1] or pts[1]
    local dx, dz = from[1] - p.x, from[2] - p.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d > M.MEET then way[#way] = { p.x + dx / d * M.MEET, p.z + dz / d * M.MEET, p.y }; break end
    way[#way] = nil
  end
  return way
end

-- the scene at the Stand: her way to Wes (at.way; none = she is beside him already, or has no way to him), the way he
-- turns to her, and a camera beside the two of them on a side with nothing in the way
function M.staging(session, f)
  local a = session.field.npcIndex and session.field.npcIndex.p2_tess
  local p = f.player
  if not a then return {} end
  local at = { hf = a.facing, way = {}, back = {} }
  local tx, tz = a.x, a.z
  if (a.x - p.x) ^ 2 + (a.z - p.z) ^ 2 > (M.MEET + 4) ^ 2 then
    at.way = M.route(f, a, p) or {}
    for i = #at.way - 1, 1, -1 do at.back[#at.back + 1] = at.way[i] end
    if #at.way > 0 then at.back[#at.back + 1] = { a.x, a.z }; tx, tz = at.way[#at.way][1], at.way[#at.way][2] end
  end
  local dx, dz = tx - p.x, tz - p.z
  local want = math.deg(math.atan2(dx, dz))
  at.turn = function(k) -- k 0..1: Wes turns to her
    at.from = at.from or p.facing
    p.facing = at.from + ((want - at.from + 180) % 360 - 180) * k
  end
  local mx, mz = (p.x + tx) / 2, (p.z + tz) / 2
  local gap = math.sqrt((tx - p.x) ^ 2 + (tz - p.z) ^ 2)
  if gap < 60 then
    local dist = 58 + gap * 0.5
    local side = math.atan2(dx, dz) + math.pi / 2
    local best, bestD
    for _, turn in ipairs({ 0, math.pi, 0.5, -0.5, math.pi + 0.5, math.pi - 0.5 }) do
      local yaw = side + turn -- the camera stands at +(sin, cos) x dist (Field's follow camera)
      if clear(f, mx, mz, mx + math.sin(yaw) * dist, mz + math.cos(yaw) * dist, p.y, 4) then
        local off = math.abs(((yaw - (f.camYaw or 0)) + math.pi) % (2 * math.pi) - math.pi)
        if not best or off < bestD - 0.6 then best, bestD = yaw, off end
      end
    end
    if best then at.cam = { x = mx, z = mz, yaw = math.deg(best), pitch = 13, dist = dist, secs = 0.9 } end
  end
  return at
end

function M.tick(session, f, dt)
  M.installRow()
  local store = session.store
  if M.owned(store) then
    local ok, has = pcall(store.flag, store, "items.has_" .. M.KEY)
    if ok and not has then pcall(store.setFlag, store, "items.has_" .. M.KEY, true) end
    return
  end
  local won = f and f.player and f.flags and f.flags.test and f.flags:test(M.BATTLE_FLAG)
  if not won or session.prologue == true or f.autoMove or not session.field:idle(f) then M.restT = 0; return end
  M.restT = (M.restT or 0) + dt
  if M.restT < M.REST_T then return end
  M.restT = 0
  M.stats.given = M.stats.given + 1
  local tess = f.rec and f.rec.name == "S1_out" and session.field.npcIndex and session.field.npcIndex.p2_tess
  if tess then
    local at = M.staging(session, f)
    at.got = function() store:setFlag(M.FLAG, true) end
    if #(at.back or {}) > 0 then at.goBack = function() session.runner:start("shoes1.go_back", { interactive = false, arg = at }) end end
    session.runner:start("shoes1.give", { interactive = true, arg = at })
  else session.runner:start("shoes1.give_late", { interactive = true }) end
end

return M
