-- COLOSSEUM+ POSTGAME round 2: SQ49 "Scaffold Sabotage" (side, E3; COLOSSEUM_PLUS.md 4 / 3.5 E3). The scaffold climbing the new
-- dig's west face carries the gang's new wing. Three PINS hold it (the ledge, the chamber's mouth, the tower foot): pull
-- all three and it comes down - and RIGGER MOSS, who built it, comes running with the rebuilt hideout's guard, Shadow
-- LARVITAR (the plan's sh24). Any order; each pin asks first; nothing to break (never a soft-lock).
local function pinCount(p) local n = 0; for i = 1, 3 do if p.flag("pin" .. i) then n = n + 1 end end; return n end
local function pin(p, i)
  p.speaker(nil)
  if p.flag("pins") then p.say("scaffold_down"); return end
  if p.flag("pin" .. i) then p.say("pin_pulled"); return end
  if not p.flag("asked") then p.say("scaffold_look"); p.setFlag("asked"); p.setQuest("active") end
  p.say("pin_" .. i)
  if not p.yesno("pin_ask") then return end
  p.setFlag("pin" .. i)
  local n = pinCount(p)
  if n < 3 then p.say("pin_out", { n = n }); return end
  p.say("pin_last")
  if p.sceneShake then p.sceneShake(1.2, 1.2) end
  p.wait(1.2)
  p.setFlag("pins")
  p.say("scaffold_falls")
end
return {
  kind = "quest",
  id = "sq49",
  title = "Scaffold Sabotage",
  type = "side",
  chapter = "E3",
  offer = { flag = "e3.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e3_dig", x = -90, z = -40, label = "sq49.where" },
  giver = "moss",
  flags = { "asked", "pin1", "pin2", "pin3", "pins", "beat_moss", "done" },
  speakers = { moss = { name = "moss_name", npc = "sq49_moss" } },
  steps = {
    { id = "pins", text = "step_pins", flag = "pins", where = { room = "plus:e3_dig", x = -90, z = -40 } },
    { id = "moss", text = "step_moss", flag = "done", where = { room = "plus:e3_dig", x = -70, z = -10 } },
  },
  scripts = {
    pin1 = function(p) pin(p, 1) end,
    pin2 = function(p) pin(p, 2) end,
    pin3 = function(p) pin(p, 3) end,
    talk_moss = function(p)
      p.speaker("moss")
      if p.flag("done") then p.say("moss_after"); return end
      p.say("moss_intro")
      local r = p.trainer("moss")
      if r ~= "won" then return end
      p.setFlag("beat_moss")
      p.speaker("moss"); p.say("moss_beaten")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
