-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE DISC'S HO-OH GIFT (story round 73, start.dol USA).
--
-- FROM CODE: no room script gives HO-OH (native 217 is used once on the disc, M2_guild_1F_1 fn 13). The gift is
-- start.dol 0x800886D0, run by the game-start path 0x80063060 (0x80062948, from the front end's state machine
-- 0x8007581C and the top menu 0x80059BDC) - i.e. when a save is CONTINUEd into the field. It gives HO-OH only when:
--   * 0x8006A76C() = 0: 0x801D04E8 = the memory-card manager's (r13 - 0x544C) byte +0x41, set to 1 by the card state
--     machine 0x801CDB04 when it found the game's save file (states 1-4, with the file's time stamp at +0x48 / +0x4C) -
--     story r74: i.e. the session came from a save on the card; a CONTINUE always has one (true here),
--   * 0x8006AE18() = 0: value 2222 is 0 - story r74: 2222 is the session's MODE, written by the top menu 0x80059BDC
--     (0x8005A294 / 0x8005A3CC / 0x8005B6F4 / 0x8005B82C store 1 / 2 for its other entries) and read by about 40 places
--     (the scripts' Mt. Battle branches among them); 0 = the story. With 2222 not 0 the save's record at block 14 +0xB328
--     must have type 1 (types 2 / 3 / 0x309 / 0x308 refuse) - those modes' meaning **unverified**; a story CONTINUE has 0,
--   * 0x801EE398(): every one of the 48 Shadow ids listed at 0x80375240 has its PURIFIED flag (Shadow row +0x14)
--     set - the same 48 ids as the Shadow rows with a snag flag (colosseum_shadow22; checked id for id), their
--     PURIFIED flags from colosseum_round29 (`purified[id]`, set by the Relic's purification, field/Relic29),
--   * flag 1144 is set (0x80035F64 sets it after the ending: floor 0x76 with flag 1142 - the story is cleared),
--   * flag 2813 (0xAFD) is clear (set right after the gift).
-- Then: gift row 4 (colosseum_battle `gifts`[4] = HO-OH Lv70) by 0x801CADA8(4): -1 = sent to the PC, -2 = no room
-- (the party and the PC copied back), else the party. The scene 0x80265F94 shows message 17594 ("To celebrate your
-- mastery of purification and battling, HO-OH arrived!"), then 17596 (party) / 17595 (PC) / 17593 (no room: nothing
-- given, 2813 stays clear - the next CONTINUE asks again). After a gift: flag 2813 set, value 2222 = 0, the game saved.
-- PORT: FrontEnd's CONTINUE hand-off sets M.pending; Field:update calls M.tick, which runs the scene on the first
-- idle frame; Field:draw calls M.draw (story r74).
-- THE SCENE (story r74, 0x80265F94 read): 0x8012640C(0, 250, 0x66, 0) = species 250's own model (the species row's
-- model file, kind 0x66 < 0x6D); 0x801DE190 makes it, 0x801DDD28 sets its animation (sda2 -0x4FA8 = 161), 0x801DA4E8
-- shows it, 0x801C41C8(2, 0.5) fades in over 0.5 s (sda2 -0x4FA4) while the animation steps; then the CRY - not a
-- song: 0x8011E778(250) is the species row, 0x8011E15C its cry, 0x80166A28 plays it, waited for (0x801666BC = 2); then
-- message 17594 over the model, the result line (0x8026613C: 0 party 17596, 1 PC 17595, else 17593), and the fade out
-- 0x801C41C8(3, 0.5). Ported: the model through the summary picture's renderer (FieldSummary17.view / render: its
-- idle clip and framing - the game's animation 161 and camera are RECONSTRUCTED), a black backdrop, the fades, the cry
-- (Evo31.cry), the lines. The save question (0x3C37) is a plain save.
--
-- SEAM FOR COLOSSEUM+ (POSTGAME LQ16): M.HOLD = function(f, why) ... end. When set and it returns true on an eligible
-- save, the vanilla gift is NOT given (no flag 2813, no HO-OH) and M.stats.held counts it; the + side records its own
-- moment. M.HOLD is nil on a vanilla run: the disc's gift exactly as above. M.eligible(...) is pure for tests.
-- No game data here.

local M = {}
M.ON = true
M.GIFT_ROW = 4
M.FLAG_CLEARED, M.FLAG_GIVEN, M.VALUE_MODE = 1144, 2813, 2222
M.MSG = { ARRIVED = 17594, PARTY = 17596, PC = 17595, FULL = 17593 }
M.HOLD = nil
M.pending = false
M.FADE = 0.5     -- sda2 -0x4FA4
M.scene = nil
M.stats = { checks = 0, eligible = 0, given = 0, pc = 0, full = 0, held = 0, why = nil }

-- flags: a StoryFlags-like object (test / get); shadowDoc: colosseum_shadow22; purDoc: colosseum_round29
function M.eligible(flags, shadowDoc, purDoc)
  if not (flags and shadowDoc and purDoc) then return false, "no data" end
  if not flags:test(M.FLAG_CLEARED) then return false, "story not cleared (1144)" end
  if flags:test(M.FLAG_GIVEN) then return false, "already given (2813)" end
  if (flags:get(M.VALUE_MODE) or 0) ~= 0 then return false, "value 2222 not 0" end
  local n = 0
  for sid, r in pairs(shadowDoc.flags or {}) do
    if type(r) == "table" and r.snag then
      n = n + 1
      local pf = purDoc.purified and purDoc.purified[sid]
      if not (pf and flags:test(pf)) then return false, "Shadow " .. tostring(sid) .. " not purified" end
    end
  end
  if n == 0 then return false, "no Shadow list" end
  return true, n
end

local function load(f, path)
  local ok, v = pcall(f.cache.loadLua, f.cache, path)
  return ok and type(v) == "table" and v or nil
end

-- where the gift goes: "party" / "pc" / "full"
function M.place(st, member)
  st.party = st.party or {}
  if #st.party < 6 then st.party[#st.party + 1] = member; return "party" end
  local Pc = require("src.colosseum.field.Pc33")
  local b, i = Pc.firstFree(st, 1)
  if b then Pc.boxes(st)[b][i] = member; return "pc" end
  return "full"
end

function M.tick(f, dt)
  if M.scene then M.step(dt or 1 / 60) end
  if not (M.pending and M.ON) then return end
  local ev, sc = f and f.events, f and f.scripts
  if not (ev and sc and sc.flags and f.cache) then return end
  if ev.box or ev.choiceBox or ev.phase or ev.map or f.battle or (sc.busy and sc:busy()) then return end
  M.pending = false
  M.stats.checks = M.stats.checks + 1
  if f.rec and (f.rec.plusRoom or f.rec.xd) then return end
  local ok, why = M.eligible(sc.flags, load(f, require("src.colosseum.Shadow22Import").PATH),
    load(f, require("src.colosseum.field.Relic29").DATA))
  M.stats.why = why
  if not ok then return end
  M.stats.eligible = M.stats.eligible + 1
  if M.HOLD then
    local okH, held = pcall(M.HOLD, f, why)
    if okH and held then M.stats.held = M.stats.held + 1; return end
  end
  local shop = sc.shop
  local battle = load(f, "data/generated/colosseum_battle.lua")
  local g = battle and battle.gifts and battle.gifts[M.GIFT_ROW]
  if not (shop and shop.st and g) then M.stats.why = "no gift row / shop"; return end
  M.scene = { t = 0, a = 0, dir = 1, f = f }
  pcall(function() M.scene.cryFrames = require("src.colosseum.field.Evo31").cry(f, 250) end)
  M.scene.after = function() ev:openText(M.MSG.ARRIVED, nil, function()
    local m = require("src.colosseum.field.FieldParty").member(f, g.species, g.level, g.moves)
    if m then m.gift = M.GIFT_ROW; pcall(function() require("src.colosseum.battle.ExpRule2").claim(f.cache:loadLua("data/generated/colosseum_text/common.lua"), m) end) end -- exprule2
    local where = m and M.place(shop.st, m) or "full"
    local function out() if M.scene then M.scene.dir = -1 end end
    if where == "full" then
      M.stats.full = M.stats.full + 1
      ev:openText(M.MSG.FULL, nil, out)
      return
    end
    sc.flags:set(M.FLAG_GIVEN, 1)
    sc.flags:set(M.VALUE_MODE, 0)
    if where == "pc" then M.stats.pc = M.stats.pc + 1 end
    M.stats.given = M.stats.given + 1
    pcall(shop.save, shop)
    ev:openText(where == "pc" and M.MSG.PC or M.MSG.PARTY, nil, out)
  end) end
end

-- the scene's fades (M.tick runs it every field frame)
function M.step(dt)
  local s = M.scene
  if not s then return end
  s.t = s.t + dt
  s.a = math.max(0, math.min(1, s.a + s.dir * dt / M.FADE))
  if s.dir > 0 and s.a >= 1 and s.after then local a = s.after; s.after = nil; a() end
  if s.dir < 0 and s.a <= 0 then M.scene = nil end
end

-- Field:draw: the black backdrop and HO-OH's model over the room, under the message box
function M.draw(f, L)
  local s = M.scene
  if not s then return end
  local g = love.graphics
  local W, H = g.getDimensions()
  g.setColor(0, 0, 0, s.a)
  g.rectangle("fill", 0, 0, W, H)
  local S17 = require("src.colosseum.field.FieldSummary17")
  if s.view == nil then
    local ok, v = pcall(S17.view, s, { species = 250, pid = 0 })
    s.view = ok and v or false
    if s.view and s.view.cam then pcall(require("src.colosseum.field.HoOh78").apply, s.view, require("src.colosseum.field.HoOh78").doc(s.f), W / H) end -- story78: the game's camera (sequence 161, field/HoOh78)
  end
  if s.view and s.view.model and s.view.cam and s.view.hooh78 then -- story78: full screen through the game's camera
    local ok, cv = pcall(S17.render, s.view, W, H)
    if ok and cv then g.setColor(1, 1, 1, s.a); g.draw(cv, 0, 0) end
  elseif s.view and s.view.model and s.view.cam then
    local side = math.floor(math.min(W, H) * 0.7)
    local ok, cv = pcall(S17.render, s.view, side, side)
    if ok and cv then
      g.setColor(1, 1, 1, s.a)
      g.draw(cv, math.floor((W - side) / 2), math.floor(H * 0.42 - side / 2))
    end
  end
  g.setColor(1, 1, 1, 1)
end

return M
