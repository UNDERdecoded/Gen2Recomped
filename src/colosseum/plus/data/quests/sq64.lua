-- COLOSSEUM+ KYOGRE round 1: side quest SQ64 "Lamps for the Mere" (COL; chapter E5; COLOSSEUM_PLUS.md 4, LQ05 as built).
-- LAMPLIGHTER WREN of HOLLOWMERE lights the quay with GLOWSHELLS - the shells of the deep's glowing anemones, which keep
-- their light for a year once they wash loose. Since the divers came, nobody from the crater dares the Mere Tunnel. Three
-- loose glowshells (walk onto one: it is picked up) - two in the Mere Tunnel (the siphon's middle air pocket, the Mere
-- Pool's east shelf), one at the Blackwater Trench's fork (east of the dome's hatch path). Bring three -> BIG PEARL x2.
-- Shells picked up before WREN asks still count (never a lock).
local function shell(n)
  return function(p)
    if p.flag("shell" .. n) then return end
    p.setFlag("shell" .. n)
    local c = 0
    for i = 1, 3 do if p.flag("shell" .. i) then c = c + 1 end end
    p.speaker(nil)
    p.say("shell_found", { n = c })
  end
end
return {
  kind = "quest",
  id = "sq64",
  title = "Lamps for the Mere",
  type = "side",
  chapter = "E5",
  offer = { flag = "lq05.mere" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:hollowmere", x = -46, z = 104, label = "sq64.where" },
  giver = "wren",
  flags = { "asked", "shell1", "shell2", "shell3", "done" },
  speakers = { wren = { name = "wren_name", npc = "sq64_wren" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:hollowmere", x = -46, z = 104 } },
    { id = "shell1", text = "step_shell1", flag = "shell1", where = { room = "plus:lq05_grotto", x = 40, z = 192 } },
    { id = "shell2", text = "step_shell2", flag = "shell2", where = { room = "plus:lq05_trench", x = 112, z = 196 } },
    { id = "shell3", text = "step_shell3", flag = "shell3", where = { room = "plus:lq05_grotto", x = -60, z = -246 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:hollowmere", x = -46, z = 104 } },
  },
  scripts = {
    shell1 = shell(1), shell2 = shell(2), shell3 = shell(3),
    talk_wren = function(p)
      p.speaker("wren")
      if p.flag("done") then p.say("wren_after"); return end
      if not p.flag("asked") then p.say("wren_ask"); p.setFlag("asked"); p.setQuest("active") end
      if p.flag("shell1") and p.flag("shell2") and p.flag("shell3") then
        p.say("wren_thanks")
        p.giveItem(107, 2)
        p.setFlag("done")
        p.setQuest("done")
        return
      end
      local c = 0
      for i = 1, 3 do if p.flag("shell" .. i) then c = c + 1 end end
      p.say("wren_count", { n = c })
    end,
  },
}
