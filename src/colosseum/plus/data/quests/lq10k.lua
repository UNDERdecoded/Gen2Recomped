-- COLOSSEUM+ KYOGRE round 14 (owner of the line while RAYQUAZA is idle): the KEY QUEST of LQ10 "The Rock Vault" - "The
-- Keystone" -> the SEAL KEYSTONE (key item, + row 0x7E3A = 0x7E30 + 10, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys).
-- Opens at LQ10's own gate (E7's ask or the seal found: `desert.vault_found`). The SUNKEN SHRINE's seal answers - but the
-- stone door behind it will not turn: CRAG's diggers pried the seal's KEYSTONE out of its socket and buried it. Giver: DIG
-- WARDEN TAMAR (new) in the inner court. CRAG's lookout BRACK keeps watch over the east colonnade's drift (a sight trainer:
-- + Shadow RHYHORN, sh159); the keystone lies under the drift - TYPE PUZZLE GROUND (`sand_mound`; the RANGERS' loan when
-- nobody can) -> the KEYSTONE -> TAMAR sets it back: THE SEAL TURNS (scene). The vault door (plus/spire/SpireLink) wants the
-- key; a shut door says why at the seal's foot (A only).
local GATE = { any = { { flag = "e7.asked" }, { flag = "desert.vault_found" } } }
local HAVE = { any = { { flag = "lq10k.key" }, { flag = "lq10.hall_scene" }, { flag = "lq10.seal_open" }, { flag = "lq10.done" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
return {
  kind = "quest",
  id = "lq10k",
  title = "The Keystone",
  type = "main",
  chapter = "E7",
  legendKeyOf = "lq10",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:desert_ruin", x = -40, z = -110, label = "lq10k.where" },
  giver = "tamar",
  flags = { "met", "asked", "ask_scene", "beat_brack", "key", "turn_scene", "done" },
  speakers = {
    rui = { name = "rui_name" },
    tamar = { name = "tamar_name", npc = "lq10k_tamar" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:desert_ruin", x = -40, z = -110 } },
    { id = "brack", text = "step_brack", flag = "beat_brack", where = { room = "plus:desert_ruin", x = 112, z = -140 } },
    { id = "dig", text = "step_dig", flag = "key", where = { room = "plus:desert_ruin", x = 112, z = -186 } },
    { id = "turn", text = "step_turn", flag = "done", where = { room = "plus:desert_ruin", x = -40, z = -110 } },
  },
  roomAdds = {
    { room = "plus:desert_ruin",
      npcs = {
        { id = "lq10k_tamar", char = 43, x = -40, y = 0, z = -110, f = 0, --[[ (clear of the carved tablet's ledge) ]] talk = "lq10k.talk_tamar", name = "lq10k.tamar_name",
          when = { any = { { flag = "e7.asked" }, { flag = "desert.vault_seen" } } } },
        { id = "lq10k_brack", char = 29, x = 112, y = 0, z = -140, f = 0, trainer = "lq10k.brack", sight = 60, name = "lq10k.brack_name",
          when = { flag = "lq10k.asked" } },
      },
      obstacles = {
        -- TYPE PUZZLE GROUND: the drift the diggers heaped over the keystone (solved = the key found)
        { id = "lq10k_drift", kind = "type", thing = "sand_mound", x = 112, y = 0, z = -186, f = 0, --[[ (open sand: at 162, -118 the stylobate's broken wall hid the dig from the camera) ]] flag = "lq10k.key", look = "lq10k.drift_look",
          when = GATE, uxHint = { icon = "hand" } },
      },
      triggers = {
        -- the shut stone door says why (A only, TOUCH-TEXT): the seal has answered, the keystone is missing
        { id = "lq10k_door_shut", x = 56, y = 0, z = -234, w = 22, d = 8, --[[ (at the court's north edge beside the door, as the seal's own trigger: polish11's rule keeps triggers off the raised court's middle) ]] h = 40, script = "lq10k.door_shut",
          when = { all = { { flag = "desert.vault_found" }, { flag = "lq10k.key", is = false }, { flag = "lq10.hall_scene", is = false },
            { flag = "lq10.seal_open", is = false }, { flag = "lq10.done", is = false } } } },
      },
      props = {
        { id = "k14_dig_tools", piece = "original2.rope_coil", x = 136, y = 0, z = -176, f = 30, solid = false },
        { id = "k14_dig_crate", piece = "pyrite.crate_pair", x = 150, y = 0, z = -130, f = 10, scale = 0.8 },
      },
    },
  },
  scripts = {
    door_shut = function(p)
      p.speaker(nil)
      p.say(p.flag("asked") and "door_shut_known" or "door_shut")
    end,
    talk_tamar = function(p)
      p.speaker("tamar")
      if p.flag("done") then p.say("tamar_after"); return end
      if not (p.flag("e7.asked") or p.flag("desert.vault_found")) then p.say("tamar_wait_seal"); return end
      if not p.flag("met") then p.setFlag("met") end
      if not p.flag("asked") then
        play(p, "ask_scene", {
          { on = "lq10k_tamar", frame = "two", with = "player", from = 300, elev = 24, who = "tamar", say = "tamar_seal" },
          { on = "sh_seal_c", frame = "medium", from = 0, elev = 38, secs = 1.6, who = "tamar", say = "tamar_socket" },
          { on = "lq10k_drift", frame = "medium", from = 300, elev = 24, secs = 1.6, who = "tamar", say = "tamar_drift" },
          { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_ask" },
        }, { title = "lq10k.title" })
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      if not p.flag("key") then p.say(p.flag("beat_brack") and "tamar_wait_dig" or "tamar_wait_brack"); return end
      sound(p, 0x3CA)
      play(p, "turn_scene", {
        { on = "lq10k_tamar", frame = "two", with = "player", from = 300, elev = 24, who = "tamar", say = "tamar_key" },
        { on = "sh_seal_c", frame = "medium", from = 0, elev = 38, secs = 1.8, shake = 0.5, say = "seal_turns" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_turn" },
      }, { title = "lq10k.title_turn" })
      p.setFlag("done")
      p.giveItem(2, 5)    -- ULTRA BALL x5
      p.giveItem(19, 1)   -- FULL RESTORE
      if p.quest() ~= "done" then p.setQuest("done") end
      p.speaker(nil); p.say("lq10k_done")
    end,
  },
}
