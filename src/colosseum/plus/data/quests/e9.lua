-- COLOSSEUM+ LIGHT round 4: chapter E9 "Relic Depths" - its MAIN quest, the upper Depths (COLOSSEUM_PLUS.md 3.5 E9, 7.7,
-- 7.12). Gate: the three SEALED HEARTS (Shadow GROUDON, REGISTEEL, DEOXYS) opened by Light and purified - the + flag
-- e9.gate (plus/light/LightDepths watches the party: light.sealed_groudon / _registeel / _deoxys).
-- The story: the RELIC STONE sings; SEFA reads it - the sun-dais in the RELIC CIRCLE has opened (its drum slid aside, a
-- spiral stair down). THE SEALED STAIR (plus:e9_well): the three hearts' carvings, gold where they were opened, and the
-- keepers' late warning about the remnant's machines (7.7's lore); THE BEAM HALL (plus:e9_beams): the MIRROR STONES turn
-- only for a LIGHT lead (tier >= 1), the beam carried to the CRYSTAL opens the way north; its PRISM answers only an
-- IRIDESCENT lead (tier >= 3); THE SHIFTING HALL (plus:e9_shift): three arches, three right choices in a row (a RADIANT
-- lead, tier >= 2, SEES the right one; a LIGHT lead feels it) open the inner gate; at the end the TIME GROVE's great door
-- (E10's way in: left closed - the chapter's end hook). Trainers: two remnant delvers with + Shadows (10.6 sh72 / sh73)
-- and a scholar. Wild: DEX's dex_post.depths_up_floor (Lv 60-66).
local GATE = { flag = "e9.gate" }
-- a MIRROR STONE (LightDepths.turn: a LIGHT lead needed)
local function mirror(p, id)
  p.speaker(nil)
  p.say("mirror_look")
  if p.flag("beam") then return end
  if not p.yesno("mirror_turn") then return end
  local r, lit = p.lightTurn(id)
  if r == "cold" then p.say("mirror_cold"); return end
  p.say("mirror_turned")
  if lit and not p.flag("beam") then p.setFlag("beam"); p.say("mirror_lit") end
end
-- an arch of the SHIFTING HALL
local function arch(p, a)
  if p.flag("shifted") then return end
  local r = p.lightArch(a)
  p.speaker(nil)
  p.fade("out", 0.35)
  if r == "done" then p.setFlag("shifted") end
  -- (inside the same room: lightPlace, not p.warp - a same-room warp never finishes)
  if r == "done" then p.lightPlace(0, -104, 180) else p.lightPlace(0, 150, 180) end
  p.wait(0.2)
  p.fade("in", 0.35)
  p.say(r == "done" and "arch_done" or (r == "right" and "arch_right" or "arch_wrong"))
end
return {
  kind = "quest",
  id = "e9",
  title = "Relic Depths",
  type = "main",
  chapter = "E9",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_shrine_1F", x = 0, z = 20, label = "e9.where" },
  giver = "sefa",
  flags = { "gate", "asked", "seen_well", "seen_stair", "h_groudon", "h_registeel", "h_deoxys", "hearts", "seen_beam", "beam",
    "prism", "seen_shift", "shifted", "door", "done", "see_w", "see_c", "see_e", "feel_w", "feel_c", "feel_e" },
  speakers = {
    sefa = { name = "sefa_name", npc = "i4_sefa" },
  },
  steps = {
    { id = "ask", text = "step_ask", title = "step_ask", flag = "asked", where = { room = "M3_shrine_1F", x = 0, z = 20 } },
    { id = "well", text = "step_well", title = "step_well", flag = "seen_stair", where = { room = "plus:relic_circle", x = 0, z = -20 } },
    { id = "hearts", text = "step_hearts", title = "step_hearts", flag = "hearts", where = { room = "plus:e9_well", x = 0, z = -160 } },
    { id = "beam", text = "step_beam", title = "step_beam", flag = "beam", where = { room = "plus:e9_beams", x = 0, z = -110 } },
    { id = "shift", text = "step_shift", title = "step_shift", flag = "shifted", where = { room = "plus:e9_shift", x = 0, z = -60 } },
    { id = "door", text = "step_door", title = "step_door", flag = "door", where = { room = "plus:e9_shift", x = 0, z = -224 } },
  },
  scripts = {
    -- the RELIC STONE sings (a trigger on the walk up to the stone, once the gate is open)
    stone = function(p)
      if p.flag("asked") then return end
      p.lock()
      p.speaker(nil)
      p.say("stone_wakes")
      p.speaker("sefa")
      p.say("sefa_e9")
      p.say("sefa_go")
      p.setFlag("asked"); p.setQuest("active")
      p.unlock()
    end,
    talk_sefa = function(p)
      p.speaker("sefa")
      if p.flag("door") then p.say("sefa_back") else p.say("sefa_wait") end
    end,
    -- the opened drum in the RELIC CIRCLE (look only; the door itself is the room's)
    well = function(p)
      p.speaker(nil)
      if p.flag("asked") then p.say("well_look") else p.say("well_closed") end
    end,
    -- THE SEALED STAIR
    stair = function(p)
      if not p.flag("seen_stair") then p.setFlag("seen_stair"); p.speaker(nil); p.say("stair_first") end
    end,
    heart_groudon = function(p) p.speaker(nil); p.say("heart_groudon"); p.setFlag("h_groudon") end,
    heart_registeel = function(p) p.speaker(nil); p.say("heart_registeel"); p.setFlag("h_registeel") end,
    heart_deoxys = function(p) p.speaker(nil); p.say("heart_deoxys"); p.setFlag("h_deoxys") end,
    hearts_panel = function(p)
      p.speaker(nil)
      p.say("hearts_lore")
      if not p.flag("hearts") then p.setFlag("hearts"); p.say("hearts_done") end
    end,
    -- THE BEAM HALL
    beam = function(p) if not p.flag("seen_beam") then p.setFlag("seen_beam"); p.speaker(nil); p.say("beam_first") end end,
    mirror_a = function(p) return mirror(p, "a") end,
    mirror_b = function(p) return mirror(p, "b") end,
    mirror_c = function(p) return mirror(p, "c") end,
    mirror_d = function(p) return mirror(p, "d") end,
    mirror_e = function(p) return mirror(p, "e") end,
    crystal = function(p) p.speaker(nil); p.say(p.flag("beam") and "crystal_lit" or "crystal_look") end,
    dark = function(p) p.speaker(nil); p.say("dark_look") end,
    gate = function(p) if not p.flag("beam") then p.speaker(nil); p.say("beam_gate") end end,
    prism = function(p)
      p.speaker(nil)
      if p.flag("prism") then p.say("prism_done"); return end
      p.say("prism_look")
      if p.lightLead() < 3 then p.say("prism_cold"); return end
      p.say("prism_lit", { mon = p.lightLeadName() })
      p.giveItem(317, 1) -- TM29 PSYCHIC (the disc's row: TM01 = 289)
      p.lightAward(600, "e9 prism", 1)
      p.setFlag("prism")
    end,
    -- THE SHIFTING HALL
    shift = function(p) if not p.flag("seen_shift") then p.setFlag("seen_shift"); p.speaker(nil); p.say("shift_first") end end,
    shift_sign = function(p) p.speaker(nil); p.say("sign_shift") end,
    arch_w = function(p) return arch(p, "w") end,
    arch_c = function(p) return arch(p, "c") end,
    arch_e = function(p) return arch(p, "e") end,
    -- the TIME GROVE's door: the end hook (E10)
    grove_door = function(p)
      p.speaker(nil)
      if p.flag("done") and (p.flag("lq15k.key") or p.flag("lq15.asked")) then return end -- legends15: the HOURS KEY turns the ring (LQ15)
      if p.flag("done") then p.say("grove_door"); p.say("grove_keeper"); return end -- legends15: KEEPER LIORA's key quest (lq15k)
      p.say("grove_door")
      p.say("grove_wait")
      p.say("grove_end")
      if not p.flag("door") then
        p.setFlag("door"); p.setFlag("done"); p.setQuest("done")
        p.lightAward(1000, "e9 depths")
      end
    end,
    first_aid = function(p)
      p.speaker(nil)
      if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end
    end,
  },
}
