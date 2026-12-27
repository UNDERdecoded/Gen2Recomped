-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-LIGHT-1 (-- xdlight1): THE FIELD CHARACTERS ARE LIT BY THE ROOM'S LIGHTS. No game data here.
--
-- FROM CODE (start.dol USA):
--   * Only two functions ever turn a light-set description into a live light: 0x800EE830 (a light wrapper of 0x74
--     bytes in the pool [r13 - 0x4F30] / count [r13 - 0x4F2C]; +0x0C = the LObj chain from HSD's loader 0x802538AC)
--     and 0x800EEA34 (a blank grey light). 0x800EE830 is called only by the room loader (0x8002E90C), the scene-file
--     lights 38.58 (0x8002DAD8), the generic scene loader 0x8009DE14 (title / menu scenes) and a menu scene (0x80088D8C);
--     0x800EEA34 only by the model-view object 0x80113048 and a script native (0x802A0458). The field character code
--     (the scene_data readers 0x8011E224 / 0x8011F368 / 0x8011F53C, model lookups 0x80105AEC) never reads a character
--     DAT's scene_data light list (+0x08): A CHARACTER'S OWN LIGHT SET IS NEVER LOADED.
--   * 0x800EDC74 (cobj) builds the frame's light list: every wrapper in use (byte 0 = 1) whose byte 1 is set is chained
--     (+0x0C next), handed to HSD (0x802541E4) and set up for the camera (0x8025445C) - one list for everything the
--     camera draws. The room loader's tail 0x8011FF0C sets byte 1 (0x800EE634(w, 1)) on every light of the room's
--     scene_data (0x8012014C), so in the field that list = the room's light sets (scripts switch single lights with
--     0x801C7CE4 and move / recolour them with 44.20-44.23, src/xd/XdLight1).
--   * HSD moves each LObj through the camera like the normals: the set is fixed in the room's world.
--   * Every MObj of the field people checked (girl_2000, sand, rinto_0000/0100; disc read at run time, kit xd/light1
--     tools/l1mats.lua) has render mode DIFFUSE and material ambient 0x80 0x80 0x80 = HSD's ambient register is half
--     the ambient light (as Xd39BLight found for the battle models).
-- PORT BEFORE: FieldActor drew each character with its model's own light set in model space (o.lights = m.rec.lights):
--   9 of 801 models have ambient 0 with both lights from the front (girl_0000/1000/1100/2000, mana...) -> black from
--   behind; Sandshrew's front key left its back olive.
-- DRAWN: in an XD field (the room's scripts are XdFieldScripts) the player, the room's characters and the partner get
--   the room's record (Gfx's animated / scripted roomRec when the graphics pipeline holds it, else GfxLights.forOwner,
--   which XdLight1 already wraps) through FieldActor's lights19 hook, turned into each actor's model space by
--   Xd39BLight.forActor (ambient x 0.5, up to 4 infinite lights, point lights as infinite toward them with GX's
--   distance attenuation). A scene file's lights (lights39, cutscenes) and the battle's set keep winning; props and
--   Colosseum are untouched. XDFLIGHT1=0 = before.
-- RECONSTRUCTED: spot lights are left out of the characters' light (the CLASSIC CmdlMesh path draws none); the room
--   loader's lights are taken as all enabled until a script turns one off (the 0x801C7CE4 switch is not modelled).

local M = { ON = not (os and os.getenv and os.getenv("XDFLIGHT1") == "0") }
M.stats = { frames = 0, draws = 0, none = 0, gfx = 0, own = 0 }

local function isXd(f)
  local sc = type(f) == "table" and f.scripts
  local XS = package.loaded["src.xd.XdFieldScripts"]
  return sc ~= nil and sc ~= false and XS ~= nil and getmetatable(sc) == XS
end
M.isXd = isXd

-- (pure) is actor a one of the field's characters (player, room characters, partner)?
function M.isCharacter(f, a)
  if type(f) ~= "table" or a == nil then return false end
  if a == f.player or a == f.partner then return true end
  for _, n in ipairs(f.npcs or {}) do if n == a then return true end end
  return false
end

-- (pure) the room record as the world set, cached on the record table
local wsCache = setmetatable({}, { __mode = "k" })
function M.worldSet(rec)
  if type(rec) ~= "table" then return nil end
  local ws = wsCache[rec]
  if ws == nil then
    local okB, B = pcall(require, "src.xd.Xd39BLight")
    ws = okB and B.worldSet(rec, nil) or false
    wsCache[rec] = ws
  end
  return ws or nil
end

-- (pure) CmdlMesh's opts.lights for an actor at (x, y, z) with row-major world matrix w, lit by room record rec
function M.lightsFor(rec, w, x, y, z)
  local ws = M.worldSet(rec)
  if not ws then return nil end
  local B = require("src.xd.Xd39BLight")
  local l = B.forActor(ws, w, x, (y or 0) + 10, z)
  if l then l.xdflight1 = true end
  return l
end

-- the room record the field draws with this frame
function M.roomRec(f)
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local st = Gfx and Gfx.frame
  if st and st.owner == f and st.roomRec then M.stats.gfx = M.stats.gfx + 1; return st.roomRec end
  if f._xdfl1t ~= M.stats.frames then
    f._xdfl1t = M.stats.frames
    local rec
    pcall(function() rec = require("src.colosseum.render.gfx.GfxLights").forOwner(f, "field") end)
    f._xdfl1rec = rec or false
  end
  M.stats.own = M.stats.own + 1
  return f._xdfl1rec or nil
end

function M.install()
  if M._installed then return end
  M._installed = true
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  local oBind = Gfx.bind
  function Gfx.bind(owner, kind, ...)
    if kind == "field" and M.ON and isXd(owner) then M.cur = owner; M.stats.frames = M.stats.frames + 1 else M.cur = nil end
    return oBind(owner, kind, ...)
  end
  local oFinish = Gfx.finish
  function Gfx.finish(owner, ...)
    local r = { oFinish(owner, ...) }
    if M.cur == owner then M.cur = nil end
    return unpack(r)
  end
  local A = require("src.colosseum.field.FieldActor")
  local oDraw = A.draw
  function A.draw(self, vp, view, opts)
    local f = M.cur
    if f and M.ON and opts and not opts.lights39 and not opts.lights19 and self.m and self.m.rec and self.m.rec.lights and M.isCharacter(f, self) then
      local rec = M.roomRec(f)
      if rec then
        local o = {}
        for k, v in pairs(opts) do o[k] = v end
        o.lights19 = function(a, w)
          local ok, l = pcall(M.lightsFor, rec, w, a.x, a.y, a.z)
          if ok and l then M.stats.draws = M.stats.draws + 1; return l end
          return nil
        end
        return oDraw(self, vp, view, o)
      end
      M.stats.none = M.stats.none + 1
    end
    return oDraw(self, vp, view, opts)
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdflight1: on %s frames %d draws %d none %d gfx %d own %d"):format(tostring(M.ON), t.frames, t.draws, t.none, t.gfx, t.own)
end

return M
