-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- IS WES BUSY? (online-busy round 1; user bug: "if another player is talking
-- to an NPC or in a cutscene, I can still talk to them and it pulls up the
-- chat / trade / battle menu"). Colosseum's side of src/online/world/WorldBusy:
-- the player is busy while the field is not free (ColoOnline:fieldFree: a
-- battle, the field menu / bag, a talk or text box, a door / fade, an event
-- ride, a mart / PC / heal, a scene that drives Wes), a COLOSSEUM+ SceneCam
-- shot holds the camera, any online window is up (the ask / link / chat
-- windows, the counter's), or the app is not on the field at all (the P*DA,
-- the party / summary screens, a battle screen, the title). The same
-- debouncer (WorldBusy.feed) sends changes only, on the w_look busy field.
--
--   CB.busy(co) -> busy, why        CB.step(co, client)  (ColoOnline:postUpdate's line)
-- No game data in this file.

local CB = {}

function CB.busy(co)
  local f = co and co:field()
  if not f then return true, "screen" end
  local top = co.top and co:top()
  if top then return true, "window " .. tostring(top.kind) end
  if not co:fieldFree(f) then
    if f.battle then return true, "battle" end
    local ev = f.events
    if ev and (ev.box or ev.choiceBox) then return true, "talk" end
    if ev and ev.phase then return true, "door" end
    return true, "field held"
  end
  local ev = f.events
  if ev and ev.black67 then return true, "fade" end
  local hid = f.playerHidden; pcall(function() hid = require("src.colosseum.online.ColoCoopScene1").sceneHidden(f) end) -- pt_o1: the player's own first-person view is not busy
  if hid then return true, "hidden" end
  local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]
  if SC and SC.holds then
    local ok, h = pcall(SC.holds, f)
    if ok and h then return true, "scene camera" end
  end
  return false, nil
end

function CB.step(co, client)
  if not (client and client.state == "in") then return end
  local busy, why = CB.busy(co)
  CB.lastWhy = why
  require("src.online.world.WorldBusy").feed(client, busy)
end

return CB
