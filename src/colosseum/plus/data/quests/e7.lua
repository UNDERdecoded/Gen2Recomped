-- COLOSSEUM+ RAYQUAZA round 3: chapter E7 THE GOLEM VAULTS - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E7, 8 LQ10-LQ12, 9 #17,
-- 31.10). Continues from E6's council (e6.icevault: ORWIN's lead to the ICE VAULT under HIGHMESA's north face).
-- Gate: the credits + e6.icevault. Giver: ELDER ORWIN at the WINDWARD CAMP's north rise (after E6). His ask opens the COLD
-- CAVES' cleft (plus:e6_camp door `to_cold`) - LQ11 "The Ice Vault" (REGICE) starts there.
-- The chapter closes when all three golems are answered for: LQ11 (`lq11.done`), LQ10 (`lq10.done` - the ROCK VAULT behind the
-- Sunken Shrine's seal, DEEP DESERT r1's entrance; its rooms are a later round) and LQ12 (`lq12.done` - REGISTEEL in Rustgate's
-- deep lab, REGISTEEL r1). ORWIN then closes E7 (`e7.done`). The gang's ledger (E3's SQ48: three VAULT - SEALED - LATER
-- entries) names the same three vaults; nothing here requires E3.
local OFFER = { all = { { credits = true }, { flag = "e6.icevault" } } }
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
return {
  kind = "quest",
  id = "e7",
  title = "The Golem Vaults",
  type = "main",
  chapter = "E7",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e6_camp", x = -40, z = -200, label = "e7.where" },
  giver = "orwin",
  flags = { "asked", "done" },
  speakers = { rui = { name = "rui_name" }, orwin = { name = "orwin_name", npc = "e7_orwin" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e6_camp", x = -40, z = -200 } },
    { id = "ice", text = "step_ice", flag = "lq11.done", where = { room = "plus:e6_camp", x = -80, z = -286 } },
    { id = "rock", text = "step_rock", flag = "lq10.done", where = { room = "plus:desert_ruin" } },
    { id = "steel", text = "step_steel", flag = "lq12.done", where = { room = "M2_out" } },
    { id = "close", text = "step_close", flag = "done", where = { room = "plus:e6_camp", x = -40, z = -200 } },
  },
  scripts = {
    talk_orwin = function(p)
      p.speaker("orwin")
      if p.flag("done") then p.say("orwin_after"); return end
      if not p.flag("asked") then
        play(p, nil, {
          { on = { "e7_orwin", "player" }, frame = "two", from = 20, who = "orwin", say = "orwin_ask" },
          { on = "e7_cleft", frame = "medium", from = 20, elev = 22, secs = 1.6 },
        })
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        p.speaker(nil); p.say("got_notes")
        return
      end
      local ice, rock, steel = p.flag("lq11.done"), p.flag("lq10.done"), p.flag("lq12.done")
      if not ice then p.say("orwin_wait"); return end
      if not (rock and steel) then p.say("orwin_progress"); return end
      p.lock()
      play(p, nil, { { on = { "e7_orwin", "player" }, frame = "two", from = 340, who = "orwin", say = "orwin_close" } }, { title = "e7.title" })
      p.speaker(nil); p.say("reward")
      p.giveItem(109, 2)  -- STAR PIECE x2
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(68, 1)   -- RARE CANDY
      p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("e7_done")
      p.unlock()
    end,
    cleft = function(p) p.speaker(nil); p.say(p.flag("asked") and "cleft_sign" or "cleft_shut") end,
  },
}
