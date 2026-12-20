-- COLOSSEUM+ KYOGRE round 1: HOLLOWMERE's people (the rest house, the stores, the townsfolk's lines; ns "hollowmere").
local function line(key) return function(p) p.say(key) end end
return {
  kind = "quest",
  id = "hollowmere",
  martApi = true, -- kyogre5: assets/Buildings wraps its scripts (p.mart, p.pc)
  title = "Hollowmere",
  placeholder = true,
  flags = { "seen" },
  scripts = {
    rest = function(p)
      p.say("rest_hello")
      if p.yesno("rest_ask") then p.heal(); p.say("rested") end
      -- kyogre5: the PC (the POKeMON storage) at the nurse's counter
      if p.pc and p.yesno("pc_ask") then p.pc() end -- kyogre5: the POKeMON storage PC (assets/Buildings p.pc)
      if p.yesno("save_ask") then if p.save() then p.say("saved") else p.say("not_saved") end end
    end,
    mart = function(p)
      p.say("clerk_hello")
      if p.mart then p.mart(10) end
      p.say("clerk_bye")
    end,
    folk1 = line("folk1"), folk2 = line("folk2"), folk3 = line("folk3"), folk4 = line("folk4"),
  },
}
