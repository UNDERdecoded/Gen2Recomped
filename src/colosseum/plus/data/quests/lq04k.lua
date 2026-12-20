-- COLOSSEUM+ GROUDON round 1: the KEY QUEST of LQ04 "The Dry Season" - "The Furnace Key" -> the FURNACE KEY (key item,
-- + row 0x7E34 = 0x7E30 + 4, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys, 22).
-- Opens at LQ04's own gate (E4: the credits + E2 done - disc flag 1144 and + flag e2.done, read only). Giver: GEOLOGIST HALE
-- (new character; a disc character row by reference), the EMBER STATION's surveyor, on the INNER VOLCANO's spit
-- (plus:cinder_core, joined at load by plus/lava/LavaLink - COLOSSEUM+ r13's room file is not edited). The failing wells
-- (SABLE's last lead in E2) are being pulled from below: someone bolted a shaft into the volcano's throat.
-- Steps: HALE -> the crew's FLAME GRATE across the span onto the deep point (TYPE PUZZLE `fire_wall`: a WATER-type
-- POKeMON douses it; the ORRE RANGERS' loan when nobody can - no soft-lock) -> LOOKOUT CINDRA (a battle; + Shadow MAGMAR)
-- -> she hands over the FURNACE KEY at the hatch -> DONE. The hatch (door lq04_hatch) then opens into THE CINDER RIFT and
-- LQ04 starts there.
-- MIGRATION (LegendKeys): a save already below (any of LQ04's keep flags) has the key without this quest.
local GATE = { all = { { credits = true }, { flag = "e2.done" } } }
-- (a short SCENE at the key: the camera dips to the hatch as the key turns and the cage lift answers from below)
local function ease(p, a, b, secs, on)
  if p.easeShot and p.easeShot(a, b, secs, on) then return end -- scenes1: a SUBJECT shot (plus/scene/SceneCam), no orbit round Wes
  local steps = math.max(8, math.floor(secs * 24))
  for i = 1, steps do
    local t = i / steps
    t = t * t * (3 - 2 * t)
    p.camera({ yaw = a.yaw + (b.yaw - a.yaw) * t, pitch = a.pitch + (b.pitch - a.pitch) * t, dist = a.dist + (b.dist - a.dist) * t })
    p.wait(secs / steps)
  end
end
local KEPT = { all = { { flag = "lq04.asked", is = false }, { flag = "lq04.done", is = false } } }
return {
  kind = "quest",
  id = "lq04k",
  title = "The Furnace Key",
  type = "main",
  chapter = "E4",
  legendKeyOf = "lq04",
  offer = { all = { GATE, KEPT } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:cinder_core", x = 22, z = -176, label = "lq04k.where" },
  giver = "hale",
  flags = { "asked", "doused", "key", "told", "migrated" },
  speakers = { hale = { name = "hale_name", npc = "lq04_hale" }, cindra = { name = "cindra_name", npc = "lq04_cindra" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:cinder_core", x = 22, z = -176 } },
    { id = "grate", text = "step_grate", flag = "doused", where = { room = "plus:cinder_core", x = 0, z = -205 } },
    { id = "cindra", text = "step_cindra", flag = "beat_cindra", where = { room = "plus:cinder_core", x = 18, z = -240 } },
    { id = "key", text = "step_key", flag = "key", where = { room = "plus:cinder_core", x = -24, z = -230 } },
  },
  typePuzzles = {
    { id = "flame_grate", wired = true, obstacle = "lq04_grate", type = "WATER", room = "plus:cinder_core", at = "the metal span onto the deep point",
      what = "a WATER-type POKeMON douses the crew's flame grate across the span", alt = "no WATER type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  scripts = {
    talk_hale = function(p)
      p.speaker("hale")
      if not p.flag("asked") then
        p.say("hale_intro")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if p.flag("key") then
        if not p.flag("told") then p.say("hale_key"); p.say("hale_down"); p.setFlag("told") else p.say("hale_wait") end
        return
      end
      if not p.flag("doused") then p.say("hale_grate"); return end
      p.say("hale_cindra")
    end,
    -- the hatch's front (until the key): shut / locked / the key handed over
    hatch = function(p)
      p.speaker(nil)
      if not p.flag("asked") then p.say("hatch_shut"); return end
      if not p.flag("beat_cindra") then p.say("hatch_locked"); return end
      p.lock()
      p.speaker("cindra")
      p.say("cindra_key")
      p.setFlag("key")
      p.speaker(nil)
      p.say("got_key")
      p.setQuest("done")
      if p.lavaScene then p.lavaScene(true) end
      ease(p, { yaw = 0, pitch = 42, dist = 240 }, { yaw = 12, pitch = 22, dist = 150 }, 1.4, { "lq04_hatch_vent", "lq04_cindra" })
      if p.sound then pcall(p.sound, 0x44) end
      p.say("key_turns")
      ease(p, { yaw = 12, pitch = 22, dist = 150 }, { yaw = 0, pitch = 42, dist = 240 }, 1.2, false)
      p.camera()
      if p.lavaScene then p.lavaScene(false) end
      p.unlock()
    end,
  },
}
