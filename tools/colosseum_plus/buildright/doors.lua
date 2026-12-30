-- cpdoor1 (CPLUS-DOORS-1, 2026-12-28): the BUILD-RIGHT DOOR SWEEP -> doors.tsv (room, door, check, sev, detail).
-- Runs inside the buildright app (BR_AUDITS "doors"; started offline by a kit, then buildright_audit.py --grade-only).
-- For every + door that wears a panel in each room of BR_ROOMS:
--   OPENING  a prop stands in the doorway or right before it (its own building's frame, canopy and shell excepted)
--   PERSON   somebody stands in the doorway
--   CUT      a wall, bank or solid thing over the frame / the steps, per side in u (LOOK: turn or move the building)
--   LEAF     the moving leaf leaves its opening (over the wall, out of a side wall), or does not move at all
--   SEEN     from right in front the door is not on the picture (LOOK: the audit's camera spot may be blocked - check by eye)
--   HIDDEN   with a wall between the camera and the door (from behind and from the side) the door still draws: two frames of a
--            still scene, with and without the doors, must be the same picture there - shut and open
-- Audits only: FIXTURE warps, camera and door state set by hand. BR_DOORSHOTS=1 keeps the frames (front, side, behind).
local H = ...
local f, pf, L, wait = H.f, H.pf, H.L, H.wait
local DH = require("src.colosseum.plus.polish.DoorHall")
local HD = require("src.colosseum.plus.hm.HmDoor")
local SHOTS = os.getenv("BR_DOORSHOTS") == "1"
local out = assert(io.open(H.OUT .. "doors.tsv", "w"))
out:write("room\tdoor\tcheck\tsev\tdetail\n")
local n = 0
local function row(room, id, check, sev, detail) n = n + 1; out:write(table.concat({ room, tostring(id), check, sev, detail }, "\t"), "\n"); out:flush() end
pcall(function() require("src.colosseum.plus.scene.SceneTour").OFF = true end)

-- one frame of the field as image data; `cam` puts the camera back every frame (a road's camera drifts by itself)
local cam
local function hold(k) for _ = 1, k do if cam then cam() end; wait(1) end end
local function grab()
  local img
  hold(1)
  love.graphics.captureScreenshot(function(i) img = i end)
  for _ = 1, 10 do hold(1); if img then return img end end
end
local function save(img, name)
  if not (SHOTS and img) then return end
  local fh = io.open(H.OUT .. name, "wb"); if fh then fh:write(img:encode("png"):getString()); fh:close() end
end
-- pixels that come and go WITH the doors: alike in both frames that have them (a, a2), different in the one between (b)
-- - looked for where the door would be on the screen only (a blinking HUD mark elsewhere is not a door)
local function doorRect(o)
  local vp, x0, y0, x1, y1 = f.viewProj, 1e9, 1e9, -1e9, -1e9
  for i = 0, 7 do
    local x, z = DH.toWorld(o, (i % 2 == 0 and -1 or 1) * o.w / 2, (i < 4) and 2 or -(o.depth or 2))
    local y = o.y + (math.floor(i / 2) % 2) * o.h
    local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
    if cw > 0.01 then
      local sx = ((vp[1] * x + vp[2] * y + vp[3] * z + vp[4]) / cw * 0.5 + 0.5) * love.graphics.getWidth()
      local sy = (0.5 - (vp[5] * x + vp[6] * y + vp[7] * z + vp[8]) / cw * 0.5) * love.graphics.getHeight()
      x0, y0, x1, y1 = math.min(x0, sx), math.min(y0, sy), math.max(x1, sx), math.max(y1, sy)
    end
  end
  return x0 - 6, y0 - 6, x1 + 6, y1 + 6
end
local function diff(a, b, a2, b2, x0, y0, x1, y1)
  if not (a and b and a2 and b2) then return -1 end
  local w, h, c = a:getWidth(), a:getHeight(), 0
  x0, y0, x1, y1 = math.max(0, math.floor(x0)), math.max(0, math.floor(y0)), math.min(w - 1, math.floor(x1)), math.min(h - 1, math.floor(y1))
  local function dd(p, q, x, y)
    local r1, g1, b1 = p:getPixel(x, y)
    local r2, g2, b2 = q:getPixel(x, y)
    return math.abs(r1 - r2) + math.abs(g1 - g2) + math.abs(b1 - b2)
  end
  for y = y0, y1, 2 do for x = x0, x1, 2 do
    if dd(a, b, x, y) > 0.12 and dd(a2, b, x, y) > 0.12 and dd(a, a2, x, y) < 0.05 and dd(b, b2, x, y) < 0.05 then c = c + 1 end
  end end
  return c
end

for room in (os.getenv("BR_ROOMS") or ""):gmatch("%S+") do
  H.warpTo(room, 1); H.drive("doors", {}, 1500); H.unbox()
  for _, d in ipairs((pf:roomSet(f) or {}).doors or {}) do if d.look then d.when = nil end end -- FIXTURE: the story's locked doors are looked at too
  wait(40)
  for _ = 1, 6 do -- a map / menu a stray key opened
    local HB = package.loaded["src.colosseum.plus.ux.HudBlock"]
    local okU, up = pcall(function() return HB and HB.up(f) end)
    if not (okU and up) then break end
    H.key("escape", 20)
  end
  -- (and anything else over the whole picture, e.g. the world map: the picture must follow the camera)
  for try = 1, 6 do
    local y0 = f.camYaw
    local p1 = grab(); f.camYaw = (y0 or 0) + 1.2; wait(20); local p2 = grab(); f.camYaw = y0; wait(20)
    local c, tot = 0, 0
    if p1 and p2 then for y = 60, p1:getHeight() - 60, 24 do for x = 60, p1:getWidth() - 60, 24 do
      local r1, g1, b1 = p1:getPixel(x, y); local r2, g2, b2 = p2:getPixel(x, y)
      tot = tot + 1; if math.abs(r1 - r2) + math.abs(g1 - g2) + math.abs(b1 - b2) > 0.06 then c = c + 1 end
    end end end
    if c > tot * 0.12 then break end
    if try == 6 then row(room, "-", "BLIND", "HIT", "something covers the picture: nothing seen in this room") end
    L("doors: " .. room .. " the picture does not follow the camera (" .. c .. " of " .. tot .. "): escape"); H.key("escape", 30)
  end
  local st = HD.state
  for _, e in ipairs(st and st.rec == f.rec and st.list or {}) do
    local d, o = e.def, e.hall
    if not o then row(room, d.id, "NOHALL", "INFO", "a way toward the camera or across a real passage: the game's own pane")
    elseif not e.a.hidden then
      -- what stands in the way
      for _, a in ipairs(f.npcs or {}) do
        if a.x and not a.hidden and not a.hmObstacle and math.abs(a.x - o.x) < 120 and math.abs(a.z - o.z) < 120 then
          local info = a.m and a.m.piece and a.m.piece.info
          local id = a.plus and a.plus.id or "?"
          local ref = tostring(a.plus and a.plus.piece or "")
          if info and info.bmin then
            local W = a:world()
            local lo, hi = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
            for i = 0, 7 do
              local x = (i % 2 == 0) and info.bmin[1] or info.bmax[1]
              local y = (math.floor(i / 2) % 2 == 0) and info.bmin[2] or info.bmax[2]
              local z = (i < 4) and info.bmin[3] or info.bmax[3]
              local wx, wy, wz = W[1] * x + W[2] * y + W[3] * z + W[4], W[5] * x + W[6] * y + W[7] * z + W[8], W[9] * x + W[10] * y + W[11] * z + W[12]
              local u, v = DH.toLocal(o, wx, wz)
              for k, q in ipairs({ u, wy - o.y, v }) do lo[k] = math.min(lo[k], q); hi[k] = math.max(hi[k], q) end
            end
            local own = ref:find("shell") or ref:find("door_frame") or ref:find("portal") or ref:find("%.hall$") or ref:find("arch")
            if not own and hi[1] > -o.w / 2 + 1 and lo[1] < o.w / 2 - 1 and hi[3] > 0.6 and lo[3] < 14 and hi[2] > 2.5 and lo[2] < o.h * 0.75
              and hi[3] - lo[3] < 60 and hi[1] - lo[1] < 90 and (function()
                -- (its round footprint, not its box's corners; a lamp is its post, not its arms; a sign on two posts frames the way)
                local cu, cv, ru, rv = (lo[1] + hi[1]) / 2, (lo[3] + hi[3]) / 2, (hi[1] - lo[1]) / 2, (hi[3] - lo[3]) / 2
                if ref:find("street_lamp") then ru, rv = 1.5, 1.5 end
                if ref:find("%.sign$") and lo[1] < -o.w / 2 and hi[1] > o.w / 2 then return false end
                for u = -o.w / 2 + 1, o.w / 2 - 1, 1 do for v = 0.6, 12, 1 do if ((u - cu) / ru) ^ 2 + ((v - cv) / math.max(rv, 0.6)) ^ 2 <= 1 then return true end end end
                return false
              end)() then
              row(room, d.id, "OPENING", "HIT", ("%s (%s) across %.0f..%.0f, before the door %.0f..%.0f, high %.0f..%.0f"):format(id, ref, lo[1], hi[1], lo[3], hi[3], lo[2], hi[2]))
            end
          elseif a ~= f.player then
            local u, v = DH.toLocal(o, a.x, a.z)
            if math.abs(u) < o.w / 2 + 3 and v > -4 and v < 13 and math.abs((a.y or 0) - o.y) < 14 then row(room, d.id, "PERSON", "HIT", id .. (" at %.0f, %.0f"):format(u, v)) end
          end
        end
      end
      -- CUT: a wall, a bank or a solid thing reaches over the frame / the steps (each side: how far in from the frame's edge)
      do
        local W2, worst = o.w / 2 + 2, { [-1] = 0, [1] = 0 }
        local bank, at = 0, { [-1] = 0, [1] = 0 }
        for v = 6, 20, 2 do for k = 0, 12 do
          local u = -W2 + k * W2 / 6
          local x, z = DH.toWorld(o, u, v)
          local okP, px, pz = pcall(f.coll.pushWalls, f.coll, x, o.y + 1, z, 2, 15)
          local okF, y = pcall(f.coll.floorAt, f.coll, x, z, o.y + 12, 30)
          local blocked = okP and type(px) == "number" and (px - x) ^ 2 + (pz - z) ^ 2 > 0.6
          local cx, cz = DH.toWorld(o, 0, 18)      -- (a bank is higher than the ground he comes over)
          local okC, y1 = pcall(f.coll.floorAt, f.coll, cx, cz, o.y + 12, 30)
          local high = okF and okC and type(y) == "number" and type(y1) == "number" and y - math.max(o.y, y1) or -99
          if high > 3 then blocked = true; bank = math.max(bank, high) end
          if blocked then local s = u < 0 and -1 or 1; local inn = W2 - math.abs(u) + 0.01; if inn > worst[s] then worst[s], at[s] = inn, v end end
        end end
        for _, s in ipairs({ -1, 1 }) do if worst[s] > 1 then
          row(room, d.id, "CUT", "LOOK", ("%s side (looking at the door): %.0f of %.0f u of the frame / steps, %d u before it%s; faces %.0f deg"):format(s < 0 and "left" or "right", worst[s], W2, at[s],
            bank > 3 and (", the ground %.0f u over the sill"):format(bank) or "", math.deg(math.atan2(o.nx, o.nz)) % 360))
        end end
      end
      -- the leaf
      if e.leaves then
        local L0 = e.leaves.L
        local worst, m0, m1 = 0, DH.leafMats(o, L0, 0), DH.leafMats(o, L0, 1)
        for k = 0, 10 do for _, W in ipairs(DH.leafMats(o, L0, k / 10)) do for _, x in ipairs({ 0, L0.w }) do
          local u = DH.toLocal(o, W[1] * x + W[4], W[9] * x + W[12]); worst = math.max(worst, math.abs(u) - o.w / 2)
        end end end
        if worst > 0.3 then row(room, d.id, "LEAF", "HIT", ("%.1f u past the jamb"):format(worst)) end
        local mv = 0; for i = 1, 12 do mv = mv + math.abs(m0[1][i] - m1[1][i]) end
        if mv < 0.3 then row(room, d.id, "LEAF", "HIT", "does not move") end
      end
      -- hidden behind a wall: the scene held still, the camera put behind and beside the door
      local p = f.player
      local keep = { p.x, p.y, p.z, f.camYaw, f.camPitch, f.camDist, f.noOcclusion, e.a.state }
      local upd, zoneDraw = f.update, nil
      p.x, p.z = DH.toWorld(o, 0, 40); p.y = f.coll:floorAt(p.x, p.z, o.y + 20, 60) or o.y
      wait(20)
      f.update = function() end                  -- (a still scene)
      f.noOcclusion = true
      local yaw = math.atan2(o.nx, o.nz)
      for _, view in ipairs({ { "front", 0, 90, 0 }, { "side", math.pi / 2, 120, 1 }, { "behind", math.pi, 170, 1 }, { "far", math.pi * 0.8, 420, 0 } }) do
        for _, state in ipairs((SHOTS or view[4] == 1) and { "closed", "open" } or view[1] == "front" and { "closed" } or {}) do
          e.a.state = state
          cam = function()
            f.camYaw, f.camPitch, f.camDist, f.camDistEff = yaw + view[2], 0.42, view[3], view[3]
            f.camTarget = { o.x, o.y + 10, o.z }
          end
          DH.skip = false; hold(10); local a1 = grab()
          save(a1, ("%s_%s_%s_%s.png"):format(room:gsub("%W", "_"), d.id, view[1], state))
          -- (from in front the door must be there: a menu over the picture, or a door nobody can see, would pass every hidden test)
          if view[1] == "front" and state == "closed" then
            DH.skip = true; hold(4); local a0 = grab(); DH.skip = false
            hold(4); local a2 = grab()
            DH.skip = true; hold(4); local a3 = grab(); DH.skip = false
            save(a0, ("%s_%s_front_closed_without.png"):format(room:gsub("%W", "_"), d.id))
            local c = diff(a1, a0, a2, a3, doorRect(o))
            row(room, d.id, "SEEN", c < 60 and "LOOK" or "OK", ("front: %d px come and go with the door"):format(c))
          end
          if view[4] == 1 then
            DH.skip = true; hold(4); local a0 = grab(); DH.skip = false
            hold(4); local a2 = grab()
            save(a0, ("%s_%s_%s_%s_without.png"):format(room:gsub("%W", "_"), d.id, view[1], state))
            DH.skip = true; hold(4); local a3 = grab(); DH.skip = false
            local c = diff(a1, a0, a2, a3, doorRect(o))
            -- (from the side the leaf may stand a hair before a solid wall: a sliver is right)
            local lim = (view[1] == "side") and 260 or 30
            row(room, d.id, "HIDDEN", (c > lim) and ((o.nz < -0.5 and view[1] == "behind") and "INFO" or "HIT") or "OK", -- (INFO: a door in the low wall by the camera, seen through its own gap)
 ("%s %s: %d px come and go with the door"):format(view[1], state, c))
          end
        end
      end
      cam = nil
      f.update = nil
      if f.update ~= upd then f.update = upd end
      p.x, p.y, p.z, f.camYaw, f.camPitch, f.camDist, f.noOcclusion, e.a.state = keep[1], keep[2], keep[3], keep[4], keep[5], keep[6], keep[7], keep[8]
      f.camDistEff = nil
      wait(5)
    end
  end
  L("doors: " .. room .. " done, rows " .. n)
end
out:close()
