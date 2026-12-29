-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- STORY SCENES WITH OTHER PLAYERS IN THE ROOM (cpcoopscene1; user reports 2026-12-28: "Some people are getting
-- stuck in the windmill cutscene as well when we're playing it together on the official server and some cutscenes
-- will play for one person but not the other").
--
-- THE RULE (how co-op already works, now written down and enforced):
--   * EVERY PLAYER'S STORY IS THEIR OWN. Each game runs its own save's story: a story scene (an auto-start plane, a
--     talk, an item used on a spot, a COLOSSEUM+ quest scene) plays for the player whose game reaches it, on that
--     player's screen, from that player's flags. Nothing about it is sent, so it can never wait on the other game:
--     a partner who drops, lags or leaves mid-scene changes nothing in it. The other players see the one in the
--     scene as BUSY (ColoBusy: the name tag, no ask / trade / battle window) until it ends. A scene the partner
--     already saw in their own game plays for them again only if their own save hasn't seen it - that is why a
--     scene "plays for one person but not the other": each save gets every scene exactly once, none is skipped.
--   * Only the co-op STORY BATTLE is shared (ColoCoopBattle: the host's battle, the partner joins it if free);
--     it already has its timeouts (JOIN_WAIT, ACT_WAIT, TURN_WAIT) and never opens over a scene (CC.onCall: busy).
--   * NOTHING ONLINE MAY HOLD A SCENE: online windows that arrive by themselves (a world notice, a "left the world",
--     a co-op note) wait until the field is free again instead of opening over a scene (ColoOnline:say /
--     postUpdate), and A never opens the player ask window while the story has something in reach of A (an NPC Wes
--     faces, a press-A spot, an item spot): two players standing together at Pyrite's windmill gear spot or beside
--     the NPC who starts a scene used to get the ASK window on every A press (ghosts stand anywhere, so the partner
--     was nearly always "in front") - the scene could never be started: STUCK.
--   * SAFETY: a held window never waits forever (HOLD_MAX seconds, then it shows - by then a real stuck field is
--     better told than hidden).
-- No game data in this file.

local M = {}

M.ON = true
M.HOLD_MAX = 120 -- seconds a held online window waits for the field to be free
M.stats = { yielded = 0, held = 0, shown = 0, forced = 0 }

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end

-- does A have a STORY target in reach (what FieldEvents:pressA would run)? -> true, why
function M.storyTarget(f)
  local ev = f and f.events
  local p = f and f.player
  if not (ev and p) then return false end
  if ev.facingNpc then
    local okN, n = pcall(ev.facingNpc, ev)
    -- only an NPC A would talk to (a talk row, a message, a + NPC's talk / trainer); a statue or prop entity is not
    local talks = okN and n and ((n.source and n.source.msg) or (n.plus and (n.plus.talk or n.plus.trainer)))
    if okN and n and not talks and f.scripts and f.scripts.hasTalk then local okT, t = pcall(f.scripts.hasTalk, f.scripts, n); talks = okT and t end
    if talks then return true, "npc" end
  end
  if not (f.coll and f.rec) then return false end
  local ids = {}
  local okP, press = pcall(function() return require("src.colosseum.field.FieldPress").near(f.coll, p.x, p.y, p.z, (p.radius or 4) + 8, p.height) end)
  if okP then for _, id in ipairs(press or {}) do ids[id] = true end end
  local okT, near = pcall(f.coll.triggers, f.coll, p.x, p.y, p.z, (p.radius or 4) + 6, p.height)
  if okT then for _, t in ipairs(near or {}) do if t.id then ids[t.id] = true end end end
  if not next(ids) then return false end
  local okL, links = pcall(function() return ev.links and ev:links(f.rec) or {} end)
  for _, k in ipairs(okL and links or {}) do
    -- method 3 = press A (a message, the PC, a script), method 4 = an item used on the spot (the windmill's GEAR)
    if ids[k.t] and (k.m == 3 or k.m == 4) then return true, (k.m == 4 and "item spot" or "press spot") end
  end
  return false
end

-- a scene's WATCH: the GEAR scene parks Wes hidden in M2_out (no cutscene lock, no talk: fieldFree says free) while
-- the camera shows the windmill; nothing online may open or pull him away then (a co-op call, a notice, the ask window)
function M.watching(f)
  if not f then return false end
  if M.PT_O1 then -- pt_o1: Wes hidden by a SCENE only (not the player's own first-person view); a + scene's camera shot too
    if M.sceneHidden(f) then return true end
    local ev = f.events
    if ev ~= nil and (ev.phase ~= nil or ev.black67 ~= nil) then return true end
    local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]
    if SC and SC.holds then local okH, h = pcall(SC.holds, f); if okH and h then return true end end
    return false
  end
  if f.playerHidden then return true end
  local ev = f.events
  return ev ~= nil and (ev.phase ~= nil or ev.black67 ~= nil)
end

-- pt_o1 (PLAYTEST O1, 2026-12-28): is Wes hidden by a SCENE? The player's own FIRST-PERSON view (outpost/OutpostFirst16:
-- zoomed all the way in, his model hidden) is not a scene: a visitor walking a base in first person stays askable, sees the
-- others' name tags and gets world notices (before: busy "hidden", tags gone, A yielded, notices held up to HOLD_MAX).
M.PT_O1 = true
function M.sceneHidden(f)
  if not (f and f.playerHidden) then return false end
  if not M.PT_O1 then return true end
  local F16 = package.loaded["src.colosseum.plus.outpost.OutpostFirst16"]
  if F16 and F16.hid and F16.f == f and not F16.wasHidden then return false end
  return true
end

-- ColoOnline:ghostInFront's last word: should A go to the story instead of the player in front?
function M.yieldA(f)
  if not M.ON then return false end
  if M.watching(f) then M.stats.yielded = M.stats.yielded + 1; M.lastYield = "watch"; return true end
  local yes, why = M.storyTarget(f)
  if yes then M.stats.yielded = M.stats.yielded + 1; M.lastYield = why end
  return yes
end

-- may an online window that came by itself open now? (no: a scene / talk / door / menu holds the field)
function M.mayOpen(co, f)
  if not M.ON then return true end
  if not f then return true end            -- not on the field (a screen of its own): as before
  if f.battle then return false end        -- a battle tells its own ending
  if M.watching(f) then return false end   -- a hidden-Wes watch / a door fade
  local okF, free = pcall(co.fieldFree, co, f)
  if okF and not free then return false end
  return true
end

-- ColoOnline:say: hold the window while the field is held (true = held)
function M.holdSay(co, text)
  if not M.ON then return false end
  local f = co:field()
  if M.mayOpen(co, f) then return false end
  co._csHeld = co._csHeld or {}
  co._csHeld[#co._csHeld + 1] = { text = text, at = now() }
  M.stats.held = M.stats.held + 1
  return true
end

-- per frame (ColoOnline:postUpdate): one held window once the field is free (or HOLD_MAX passed)
function M.flush(co, push)
  local q = co._csHeld
  if not (q and q[1]) or co:top() then return end
  local f = co:field()
  local late = now() - q[1].at > M.HOLD_MAX
  if not late and not M.mayOpen(co, f) then return end
  local item = table.remove(q, 1)
  if late then M.stats.forced = M.stats.forced + 1 end
  M.stats.shown = M.stats.shown + 1
  push(item.text)
end

return M
