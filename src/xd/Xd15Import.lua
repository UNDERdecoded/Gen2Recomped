-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD ROUND 15'S IMPORT PIECE (cacheVersion 16). No love.* here, no game data in this file.
--
-- 1. SCENE CAMERAS. XD's scenes load a camera animation with 38.17 (a, b, file ref) and play it with 33.27
--    (handle, ?, start frame, ?) -> start.dol 0x801971C8 (rate 0.5 per tick: 0x800EBE28(cam, r2 - 0x5C74
--    = 0.5), the start frame through 0x800EBD68) and 33.31 (1). The ref is `file id << 16 | 0x18 << 8`, but
--    the file is NOT a type-0x18 camera DAT: in the opening (opening_event.fsys) it is a type-0x04 DAT
--    (cam_light_01 .. _17: 2-4 KB, a scene_data whose camera set is an animated camera + four lights).
--    Read on the disc by the kit (xd15 tools/op15.lua): all 17 cam_light DATs decode with EventCamera
--    unchanged (22 .. 250 frames). So every XD archive's type-0x18 DATs AND its small type-0x04 DATs
--    whose scene_data carries an ANIMATED camera go into the Colosseum camera table (EventCamera.PATH,
--    keyed by file id), which field/FieldEventCam already plays.
-- 2. THE OPENING'S FLOOR. The new game's first floor (start.dol 0x8002FA6C: room 0xB6, the archive
--    opening_event) has no collision file and its room DAT (type 0x02) holds no meshes (a camera and
--    lights only), so round 1's import kept no room record and the port started at the floor change's
--    target. The floor gets a record here: its model = the room DAT imported as a model (it is one
--    animated prop: RoomProps took all of it), else the archive's sea model (the type-0x04 DAT named like
--    the archive), the collision = a zero-triangle collision file another room already has
--    (nothing walks: the scene hides the player and takes the control away, 43.18), its script and text;
--    XdImport._floors then gives it its REL's characters / entries like every other floor.

local M = {}
M.SMALL = 0x8000 -- a type-0x04 DAT under this size is tried as a camera holder
M.OPENING = "opening_event"
M.stats = { cams = 0, tried = 0, synth = 0 }

-- (pure) is this decoded camera an animation worth keeping?
function M.animated(cam)
  return type(cam) == "table" and (cam.frames or 0) > 0 and (cam.eyeT ~= nil or cam.atT ~= nil)
end

function M.collect(imp, fs, archive)
  if type(archive) ~= "string" then return end
  local EC = require("src.colosseum.EventCamera")
  local HalDat = require("src.colosseum.HalDat")
  imp.xd15 = imp.xd15 or { cams = {}, models = {} }
  for _, e in ipairs(fs.entries) do
    local t = e.fileType
    if archive == M.OPENING and t == 0x02 and not imp.xd15.room then
      -- the opening's room DAT is ONE animated prop (RoomProps takes it whole, the static part is empty:
      -- no room record): kept here as a model (skeleton + clips) and drawn as the floor's room
      local fake = setmetatable({ fileType = 0x04 }, { __index = e })
      local okM, rec = pcall(imp._model, imp, fs, fake, archive)
      if okM and rec then rec.name = archive .. "_room"; rec.type = 4; imp.xd15.room = rec
      else imp.log[#imp.log + 1] = "round 15: opening room model: " .. tostring(rec) end
    end
    if e.id and (t == 0x18 or (t == 0x04 and (e.size or e.length or 0) <= M.SMALL)) then
      local okR, s = pcall(fs.read, fs, e)
      if okR and type(s) == "string" and (t == 0x18 or #s <= M.SMALL) then
        M.stats.tried = M.stats.tried + 1
        local okD, dat = pcall(HalDat.parse, s)
        local okC, cam = false, nil
        if okD and dat then okC, cam = pcall(EC.decode, dat) end
        if okC and cam and (t == 0x18 or M.animated(cam)) then
          cam.archive, cam.name = archive, e.name
          if t == 0x04 then -- xd39o3 (cache 29): a cam_light DAT's own light sets (GfxLightsImport's reader), applied with its camera
            local okL, lights = pcall(require("src.colosseum.GfxLightsImport").read, dat)
            if okL and lights then cam.lights = lights; M.stats.lights = (M.stats.lights or 0) + 1 end
          end
          imp.xd15.cams[e.id] = cam
          M.stats.cams = M.stats.cams + 1
        end
      end
    end
  end
end

-- (pure) the synthesized record of an event floor without a room model / collision:
-- models = index.models, rooms = index.rooms; returns the record or nil, why
function M.eventRoom(archive, models, rooms)
  local sea
  for _, m in ipairs(models or {}) do
    if m.archive == archive and m.name == archive and m.file then sea = m; break end
  end
  if not sea then return nil, "no model named like the archive" end
  local ccdRec
  for _, r in ipairs(rooms or {}) do
    if r.ccd and (r.ccdTris or 0) == 0 then ccdRec = r; break end
  end
  if not ccdRec then return nil, "no zero-triangle collision to borrow" end
  local rec = { archive = archive, name = archive, type = 2, file = sea.file, mat = sea.mat, anim = sea.anim,
    bmin = sea.bmin, bmax = sea.bmax, cmin = sea.cmin, cmax = sea.cmax, tex = sea.tex, lights = sea.lights,
    ccd = ccdRec.ccd, ccdTris = 0, xd15Event = true }
  return rec
end

-- called by XdImport after the rooms' collisions / scripts are set, before _floors
function M.rooms(imp, index)
  for _, r in ipairs(index.rooms or {}) do
    if r.archive == M.OPENING and r.name == M.OPENING then
      -- a record exists (the room DAT shared with the model above): it only lacks the collision
      if not r.ccd then
        local z = M.eventRoom(M.OPENING, { { archive = M.OPENING, name = M.OPENING, file = r.file } }, index.rooms)
        if z then r.ccd, r.ccdTris, r.xd15Event = z.ccd, 0, true; M.stats.synth = M.stats.synth + 1 end
      end
      return
    end
  end
  local d = imp.xd15
  local models = index.models
  if d and d.room then models = { d.room }; d.room.name = M.OPENING end -- the room DAT itself (above), else the sea model
  local rec, why = M.eventRoom(M.OPENING, models, index.rooms)
  if not rec then imp.log[#imp.log + 1] = "round 15: opening floor: " .. tostring(why); return end
  rec.text = imp.texts and imp.texts[M.OPENING]
  rec.xd = imp.scripts and imp.scripts[M.OPENING]
  index.rooms[#index.rooms + 1] = rec
  M.stats.synth = M.stats.synth + 1
end

function M.finish(imp)
  local d = imp.xd15
  if not d then return end
  local EC = require("src.colosseum.EventCamera")
  local Base = require("src.colosseum.ColosseumImport")
  imp:_write(EC.PATH, "return " .. Base.serialize(d.cams) .. "\n")
  imp.stats.xd15Cams, imp.stats.xd15Synth = M.stats.cams, M.stats.synth
  imp.xd15 = nil
end

return M
