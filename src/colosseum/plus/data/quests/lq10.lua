-- COLOSSEUM+ RAYQUAZA round 4 (the LIGHT agent line): LQ10 "The Rock Vault" - REGIROCK's legendary quest, chapter E7 THE GOLEM
-- VAULTS (COLOSSEUM_PLUS.md 3.5 E7, 8 LQ10, 9 #17, 31.12). CRAG, RIME's brother and a Snagem vault digger, broke into the ROCK
-- VAULT under the Sable Deep's SUNKEN SHRINE and branded its sleeper - REGIROCK - with a STONE BRAND engine.
-- The way in: DEEP DESERT r1's seal in the shrine (`desert.vault_found`: after the credits with STRENGTH's badge) - plus/spire/
-- SpireLink adds the seal's door (desert_ruin's file untouched); E7's ask also offers the quest.
--   * THE STONE STAIR (plus:lq10_hall): three CARVED TABLETS (the vault script, other pairs - plus/spire/VaultRules.ROCK), CRAG's
--     diggers' camp and their WRONG crib (EYE = stone), DIGGER TALUS (+ Shadow KABUTOPS), THE GLYPH SEAL - "Free me: the STONE
--     that WAKES at the DOOR." -> SEEDS, EYE, ARCH from BOUND, BOUND, BOUND (7 turns).
--   * THE BOULDER GALLERY (plus:lq10_quarry): ROCK SMASH opens the west nook, STRENGTH pushes the counterweight BOULDER onto its
--     plate - the STONE GATE goes down for good (hm/HmObstacles switch / gate, flag lq10.gate_open); DIGGER SCREE (+ Shadow OMASTAR).
--   * THE ROCK VAULT (plus:lq10_vault): REGIROCK caged; the STONE BRAND - the TAKEOVER needs a RADIANT POKeMON (tier >= 2; a LIGHT
--     one's glow is swallowed); CRAG (Shadow REGIROCK Lv 66 + GOLEM / STEELIX / AGGRON); `crag2` after a snag-then-loss.
--     REGIROCK's heart is a NORMAL one (section 8) - the Relic Stone.
-- Cutscenes (SceneCam, shots on subjects, once per save). Never a soft-lock: the rings turn back round; the gallery's boulder and
-- crack come back on a room load and the plate's flag keeps the gate open; the brand retries; CRAG can be fought again.
local GLYPHS = { "KITE", "SEEDS", "STRATA", "BOUND", "EYE", "ARCH" } -- = VaultRules.GLYPHS (the test checks)
local SEAL = { 2, 5, 6 }                                                -- SEEDS, EYE, ARCH = VaultRules.ROCK.SEAL
local START = { 3, 3, 3 }                                               -- BOUND, BOUND, BOUND = VaultRules.ROCK.START
local RINGS = { "left", "middle", "right" }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
local function ringOf(p, i) return p.var("ring" .. i) or START[i] end
local function glyphOf(p, i) return GLYPHS[(ringOf(p, i) % 6) + 1] end
local function sealOpen(p) for i = 1, 3 do if (ringOf(p, i) % 6) + 1 ~= SEAL[i] then return false end end return true end
local function ring(p, i)
  if p.flag("seal_open") then return end -- (spent: plus/ux/ObjectHints reads this guard)
  p.speaker(nil)
  p.say("seal_look")
  p.say("ring_look", { n = RINGS[i], glyph = glyphOf(p, i) })
  if not p.yesno("ring_ask", { n = RINGS[i] }) then return end
  p.setVar("ring" .. i, (ringOf(p, i) + 1) % 6)
  sound(p, 0x47)
  p.say("ring_turned", { n = RINGS[i], glyph = glyphOf(p, i) })
  if not sealOpen(p) then p.say("seal_dust"); return end
  p.setFlag("seal_open")
  sound(p, 0x3CA)
  play(p, "seal_scene", {
    { on = "lq10_seal", frame = "medium", from = 0, elev = 20, shake = 0.8, say = "seal_open" },
    { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_seal" },
  })
end
return {
  kind = "quest",
  id = "lq10",
  title = "The Rock Vault",
  type = "main",
  chapter = "E7",
  legend = "LQ10",
  -- kyogre14: the KEY (plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys): the SEAL KEYSTONE from lq10k turns the vault's stone
  -- door (plus/spire/SpireLink's `lq10_vault_door` reads the same flags); a save already inside keeps access (migration)
  legendKey = { item = "seal_keystone", row = 0x7E3A, quest = "lq10k", keep = { "lq10.hall_scene", "lq10.seal_open", "lq10.done" }, locks = {} },
  offer = { any = { { flag = "e7.asked" }, { flag = "desert.vault_found" } } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:desert_ruin", x = 0, z = -230, label = "lq10.where" },
  flags = { "asked", "hall_scene", "first_aid", "tablet1", "tablet2", "tablet3", "crib", "seal_open", "seal_scene", "quarry_scene", "gate_open",
    "vault_scene", "brand_out", "beat_crag", "snagged", "crag_ko", "crag_gone", "done" },
  speakers = { rui = { name = "rui_name" }, crag = { name = "crag_name", npc = "lq10_crag" } },
  steps = {
    { id = "hall", text = "step_hall", flag = "asked", where = { room = "plus:desert_ruin", x = 0, z = -230 } },
    { id = "seal", text = "step_seal", flag = "seal_open", where = { room = "plus:lq10_hall", x = 0, z = -190 } },
    { id = "gate", text = "step_gate", flag = "gate_open", where = { room = "plus:lq10_quarry", x = -96, z = -40 } },
    { id = "brand", text = "step_brand", flag = "brand_out", where = { room = "plus:lq10_vault", x = 150, z = 20 } },
    { id = "crag", text = "step_crag", flag = "done", where = { room = "plus:lq10_vault", x = 0, z = -90 } },
  },
  scripts = {
    hall_in = function(p)
      if not p.flag("asked") then p.setFlag("asked"); if p.quest() ~= "active" then p.setQuest("active") end end
      play(p, "hall_scene", {
        { on = "lq10_hall_lamp", frame = "medium", from = 0, elev = 22, say = "hall_arrive" },
        { on = "lq10_seal", frame = "wide", from = 0, elev = 30, secs = 2.0, say = "hall_seal" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_hall" },
      }, { title = "lq10.title_hall" })
    end,
    tablet1 = function(p) p.speaker(nil); p.setFlag("tablet1"); p.say("tablet1") end,
    tablet2 = function(p) p.speaker(nil); p.setFlag("tablet2"); p.say("tablet2") end,
    tablet3 = function(p) p.speaker(nil); p.setFlag("tablet3"); p.say("tablet3") end,
    crib = function(p) p.speaker(nil); p.setFlag("crib"); p.say("crib") end,
    ring1 = function(p) return ring(p, 1) end,
    ring2 = function(p) return ring(p, 2) end,
    ring3 = function(p) return ring(p, 3) end,
    seal_shut = function(p) p.speaker(nil); if not p.flag("seal_open") then p.say("seal_shut_door") end end,
    first_aid = function(p) p.speaker(nil); if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end end,
    quarry_in = function(p)
      play(p, "quarry_scene", {
        { on = "lq10_quarry_lamp", frame = "medium", from = 0, elev = 24, say = "quarry_arrive" },
        { on = "lq10_gate_post_w", frame = "medium", from = 20, elev = 24, secs = 1.6 },
      }, { title = "lq10.title_quarry" })
    end,
    -- the STONE GATE before the plate is pressed (the plate is hm/HmObstacles' switch; its flag is lq10.gate_open)
    gate_shut = function(p) p.speaker(nil); if not p.flag("gate_open") then p.say("gate_shut") end end,
    vault_in = function(p)
      play(p, "vault_scene", {
        { on = "captives:1", frame = "wide", from = 0, elev = 14, dist = 260, say = "vault_arrive" },
        { on = "lq10_crag", frame = "medium", from = 245, elev = 16, secs = 1.4, alert = "lq10_crag", say = "vault_crag" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_vault" },
      }, { title = "lq10.title_vault" })
    end,
    -- THE TAKEOVER: the FROST BRAND's engine - a LIGHT POKeMON douses its core; the inner vault's barrier falls
    brand = function(p)
      if p.flag("brand_out") then return end -- (spent)
      p.speaker(nil)
      p.say("brand_look")
      local tier, name = 0, nil
      if p.spireLight then tier, name = p.spireLight() end
      if (tier or 0) < 1 then p.say("brand_cold"); return end
      if tier < 2 then p.say("brand_dim", { mon = name }); return end -- a RADIANT POKeMON only (LQ11's brand took a LIGHT one)
      if not p.yesno("brand_ask", { mon = name }) then return end
      p.setFlag("brand_out")
      sound(p, 0x3CA)
      play(p, nil, {
        { on = "lq10_brand", frame = "medium", from = 330, elev = 18, shake = 0.6, say = "brand_out" },
        { on = "lq10_barrier", frame = "medium", from = 0, elev = 20, secs = 1.4 },
      })
    end,
    barrier_shut = function(p) p.speaker(nil); if not p.flag("brand_out") then p.say("barrier_shut") end end,
    talk_crag = function(p)
      p.speaker("crag")
      if p.flag("beat_crag") then p.say("crag_after"); return end
      play(p, nil, { { on = { "player", "lq10_crag" }, frame = "two", say = "crag_intro", who = "crag" } })
      local r = p.trainer(p.flag("shadow.snag_sh34") and "crag2" or "crag")
      if p.flag("shadow.snag_sh34") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_crag")
      p.speaker("crag")
      if p.flag("shadow.snag_sh34") then p.setFlag("snagged"); p.say("crag_beaten") else p.setFlag("crag_ko"); p.say("crag_ko") end
      p.lock()
      if p.walk then pcall(p.walk, "lq10_crag", 0, 200) end
      p.setFlag("crag_gone")
      p.speaker(nil); p.say("crag_gone")
      play(p, nil, { { on = "captives:1", frame = "wide", from = 0, elev = 14, dist = 260, say = "vault_done" } })
      p.say("reward")
      p.giveItem(213, 1)  -- HARD STONE
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(109, 1)  -- STAR PIECE
      p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("lq10_done")
      p.speaker("rui"); p.say("rui_done"); p.speaker(nil)
      p.unlock()
    end,
  },
}
