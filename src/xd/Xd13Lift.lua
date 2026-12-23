-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: LIFTS RIDE WITH THEIR DOORS (round 13). No game data here.
--
-- XD's common script (the TCOD inside common_rel) has Colosseum's lift functions under their own
-- names: function 6 "elevator" (this lift, target room, target lift, direction) and function 7
-- "elevator_out" (lift, direction), and 43.24 takes the modes of Colosseum's native 197 - read:
--   elevator: 43.18; 35.62 (the player, and a follower per 43.47); 43.24 (room, lift, 0x81, 0) the
--     door opens, the player walks to the set's joint and turns, the door closes; 43.24 mode 0xA4
--     (direction 0) / 0xA8 the ride clip, its length / 100 s; 39.21 (length - 0.5 s); 41.16 (3, 0.5)
--     the fade out; 43.20 queues elevator_out (target lift, direction); 38.49 the room change; 43.19.
--   elevator_out: 43.18; 38.24 (room, lift, 3) the door shut at once; 43.24 (room, lift, 0x100, 1),
--     then 0x24 (direction 0) / 0x28 the ride on arrival; the camera on the player (33.17 / 33.18);
--     41.16 (2, 0.5) the fade in; 0xC0 the ride clip waited, its sound stopped; 0x82 the door opens,
--     the player walks out, the door closes; 43.19.
-- The door rows have Colosseum's layout too (Xd13Import.lifts), so models/LiftDoors - the port of that
-- very sequence - runs XD's lifts once Door23.table answers on an XD floor. It answers with the LIFT
-- rows only (kind 2): XD's come-near doors stay with Xd13Door / XdDoors (their open flags are XD's
-- flag store, not the Colosseum one the rest of Door23 reads).
-- RECONSTRUCTED as in LiftDoors (the walk speed, the straight walks); the door / ride sounds are
-- Colosseum's ids there (XD's MusyX effects are not ported: silent).
-- xd19: on an XD floor LiftDoors.SND is XD's door 0x27 / ride 0x29 / stop 0x2A (Xd19Audio).

local M = { ON = true }
M.stats = { tables = 0 }

local function isXd(f)
  local sc = f and f.scripts
  local XS = package.loaded["src.xd.XdFieldScripts"]
  return sc and XS and getmetatable(sc) == XS
end

function M.rows(f)
  local d = require("src.xd.Xd13Import").load(f.cache)
  return d and d.lifts or nil
end

function M.install(XS)
  if XS._xd13lift then return end
  XS._xd13lift = true
  local D23 = require("src.colosseum.field.Door23")
  local oTable = D23.table
  D23.table = function(f)
    if M.ON and f and isXd(f) then
      if f.lift13 == nil then
        local ok, rows = pcall(M.rows, f)
        f.lift13 = ok and type(rows) == "table" and next(rows) ~= nil and rows or false
        M.stats.tables = M.stats.tables + 1
      end
      return f.lift13 or nil
    end
    return oTable(f)
  end
end

return M
