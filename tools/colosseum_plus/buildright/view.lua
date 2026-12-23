-- polishwrap1: the build-right "view" audit - what the PLAYER's camera shows. Wes is put on each spot (FIXTURE teleport),
-- the camera is left to the game (the room's look.cam / roadCam / camera guard / camera cut all act; nothing forced), and
-- after it settles a SPEED 1 frame is taken: view_<name>_def.png, plus a wide frame (the camera dist x 2.2, pitch 0.8 =
-- the zoomed-out phone view) view_<name>_wide.png and a low one (pitch 0.35) view_<name>_low.png.
-- BR_VIEW = "room|x,z|name;room|spawn|name"  (spawn = where entry 1 lands); default: every BR_ROOMS room at its spawn.
-- Log lines "view ROOM ... cam dist / pitch / eye" + view.tsv (name, room, x, z, camDist, camPitch, eye y, the floor's y).
local H = ...
local f, pf, L, wait = H.f, H.pf, H.L, H.wait
local OUT = H.OUT

local spots = os.getenv("BR_VIEW")
if not spots or spots == "" then
  local t = {}
  for r in (os.getenv("BR_ROOMS") or ""):gmatch("%S+") do t[#t + 1] = r .. "|spawn|" .. r:gsub("^plus:", "") end
  spots = table.concat(t, ";")
end
H.clock(os.getenv("CLOCK") or "13:00")
pf.startWild = function() return nil end
if pf.updateSight then pf.updateSight = function() end end
local out = io.open(OUT .. "view.tsv", "wb")
out:write("name\troom\tx\tz\tcamDist\tcamPitch\teyeY\tfloorY\n")
for spec in spots:gmatch("[^;]+") do
  local room, pos, name = spec:match("^%s*([^|]+)|([^|]+)|([^|]+)")
  if room then
    if not (f.rec and f.rec.name == room) then
      pcall(H.warpTo, room, 1); H.unbox()
      if H.busyNow() then pcall(H.drive, "view", { choice = function(o) return #o end }, 2000); H.settle(150) end
    end
    if f.rec and f.rec.name == room then
      local p = f.player
      if pos ~= "spawn" then
        local t = {}; for v in pos:gmatch("-?[%d%.]+") do t[#t + 1] = tonumber(v) end
        p.x, p.z = t[1], t[2]
        local ok, fy = pcall(f.coll.floorAt, f.coll, t[1], t[2], (t[3] or p.y or 0) + 300, 1); if ok and fy then p.y = t[3] or fy end
      end
      p.facing = 180
      f.touching = {}
      setSpeed(1)
      wait(150)
      local d0, p0 = f.camDist, f.camPitch
      H.shot("view_" .. name .. "_def.png"); wait(4)
      local eye = f.camEye or (f.cam and f.cam.eye)
      out:write(table.concat({ name, room, ("%.0f"):format(p.x), ("%.0f"):format(p.z), ("%.0f"):format(d0 or 0), ("%.2f"):format(p0 or 0),
        eye and ("%.0f"):format(eye[2] or 0) or "-", ("%.0f"):format(p.y or 0) }, "\t"), "\n"); out:flush()
      L(("view ROOM %s %s at %.0f,%.0f cam dist %.0f pitch %.2f"):format(room, name, p.x, p.z, d0 or 0, p0 or 0))
      for _, c in ipairs({ { "wide", 0.8, (d0 or 150) * 2.2 }, { "low", 0.35, d0 or 150 } }) do
        for _ = 1, 30 do f.camPitch, f.camDist, f.camDistEff = c[2], c[3], c[3]; wait(1) end -- (held: a room's look.cam eases back)
        f.camPitch, f.camDist, f.camDistEff = c[2], c[3], c[3]
        H.shot("view_" .. name .. "_" .. c[1] .. ".png"); wait(4)
      end
      f.camPitch, f.camDist = p0, d0
      setSpeed(H.SPD)
    else
      L("view " .. room .. " warp failed (" .. tostring(f.rec and f.rec.name) .. ")")
    end
  end
end
out:close()
L("view done")
return true
