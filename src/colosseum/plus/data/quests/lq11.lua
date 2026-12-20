-- COLOSSEUM+ RAYQUAZA round 3 (the LIGHT agent line): LQ11 "The Ice Vault" - REGICE's legendary quest, chapter E7 THE GOLEM
-- VAULTS (COLOSSEUM_PLUS.md 3.5 E7, 8 LQ11, 9 #17, 31.10). RIME, a Snagem vault digger (CRAG's sister), has broken into the
-- ICE VAULT and branded its sleeper - REGICE - with a FROST BRAND engine that turns it into a Shadow.
-- Two doors, one vault: ELDER ORWIN's cleft behind HIGHMESA's north rise (E7's ask), and the DEEP RIME's seal in the
-- NORTHREACH (ICE r1's RIME KEY: `ice.vault_found` - plus/spire/SpireLink adds that seal's door at content load).
--   * THE COLD CAVES (plus:lq11_caves): three CARVED TABLETS (the vault script, plus/spire/VaultRules: two words each), the
--     diggers' camp and their WRONG chalk crib (KITE = wake?), DIGGER DRIFT (+ Shadow DEWGONG), and THE GLYPH SEAL - three
--     stone rings; "Name me as I am: the COLD STONE that SLEEPS." -> KITE, SEEDS, STRATA. Any ring turns again any time.
--   * THE RIME FLOOR (plus:lq11_floor): the ice-slide floor (VaultRules.FLOOR: 7 slides at best, no dead end), its rest
--     stone, DIGGER SHALE (+ Shadow CLOYSTER) on the north landing.
--   * THE ICE VAULT (plus:lq11_vault): REGICE in a cage of frost-light; the FROST BRAND engine - the TAKEOVER: a LIGHT
--     POKeMON douses its core and the inner vault's barrier falls; RIME (Shadow REGICE Lv 66 + WALREIN / GLALIE / JYNX);
--     snag-then-loss -> `rime2`. REGICE's heart is a NORMAL one (section 8: "normal heart; large gauge") - the Relic Stone.
-- Cutscenes (SceneCam, shots on subjects, once per save): the caves' arrival, the seal opening, the floor's arrival, the
-- vault's reveal (the captive), RIME's two-shot, her exit. Never a soft-lock: the rings turn back round, a slide always
-- ends on ice or floor that can move again (VaultRules.noDeadEnd), the brand retries, RIME can be fought again.
local GLYPHS = { "KITE", "SEEDS", "STRATA", "BOUND", "EYE", "ARCH" } -- = VaultRules.GLYPHS (the test checks)
local SEAL = { 1, 2, 3 }                                                -- KITE, SEEDS, STRATA = VaultRules.SEAL
local START = { 3, 4, 5 }                                               -- the rings as the diggers left them: BOUND, EYE, ARCH = VaultRules.START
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
  if not sealOpen(p) then p.say("seal_frost"); return end
  p.setFlag("seal_open")
  sound(p, 0x3CA)
  play(p, "seal_scene", {
    { on = "lq11_seal", frame = "medium", from = 0, elev = 20, shake = 0.8, say = "seal_open" },
    { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_seal" },
  })
end
return {
  kind = "quest",
  id = "lq11",
  title = "The Ice Vault",
  type = "main",
  chapter = "E7",
  legend = "LQ11",
  offer = { any = { { flag = "e7.asked" }, { flag = "ice.vault_found" } } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:lq11_caves", x = 0, z = 280, label = "lq11.where" },
  flags = { "asked", "caves_scene", "first_aid", "tablet1", "tablet2", "tablet3", "crib", "seal_open", "seal_scene", "floor_scene", "floor_crossed",
    "vault_scene", "brand_out", "beat_rime", "snagged", "rime_ko", "rime_gone", "done" },
  speakers = { rui = { name = "rui_name" }, rime = { name = "rime_name", npc = "lq11_rime" } },
  steps = {
    { id = "caves", text = "step_caves", flag = "asked", where = { room = "plus:lq11_caves", x = 0, z = 280 } },
    { id = "seal", text = "step_seal", flag = "seal_open", where = { room = "plus:lq11_caves", x = 0, z = -190 } },
    { id = "floor", text = "step_floor", flag = "floor_crossed", where = { room = "plus:lq11_floor", x = 12, z = -200 } },
    { id = "brand", text = "step_brand", flag = "brand_out", where = { room = "plus:lq11_vault", x = 150, z = 20 } },
    { id = "rime", text = "step_rime", flag = "done", where = { room = "plus:lq11_vault", x = 0, z = -90 } },
  },
  scripts = {
    caves_in = function(p)
      if not p.flag("asked") then p.setFlag("asked"); if p.quest() ~= "active" then p.setQuest("active") end end
      play(p, "caves_scene", {
        { on = "lq11_caves_lamp", frame = "medium", from = 0, elev = 22, say = "caves_arrive" },
        { on = "lq11_seal", frame = "wide", from = 0, elev = 30, secs = 2.0, say = "caves_seal" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_caves" },
      }, { title = "lq11.title_caves" })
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
    floor_in = function(p)
      play(p, "floor_scene", {
        { on = "lq11_floor_rest", frame = "wide", from = 0, elev = 40, say = "floor_arrive" },
      }, { title = "lq11.title_floor" })
    end,
    floor_sign = function(p) p.speaker(nil); p.say("floor_sign") end,
    floor_done = function(p)
      if p.flag("floor_crossed") then return end
      p.setFlag("floor_crossed")
      p.speaker(nil); p.say("floor_done")
    end,
    vault_in = function(p)
      play(p, "vault_scene", {
        { on = "captives:1", frame = "wide", from = 0, elev = 14, dist = 260, say = "vault_arrive" },
        { on = "lq11_rime", frame = "medium", from = 245, elev = 16, secs = 1.4, alert = "lq11_rime", say = "vault_rime" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, who = "rui", say = "rui_vault" },
      }, { title = "lq11.title_vault" })
    end,
    -- THE TAKEOVER: the FROST BRAND's engine - a LIGHT POKeMON douses its core; the inner vault's barrier falls
    brand = function(p)
      if p.flag("brand_out") then return end -- (spent)
      p.speaker(nil)
      p.say("brand_look")
      local tier, name = 0, nil
      if p.spireLight then tier, name = p.spireLight() end
      if (tier or 0) < 1 then p.say("brand_cold"); return end
      if not p.yesno("brand_ask", { mon = name }) then return end
      p.setFlag("brand_out")
      sound(p, 0x3CA)
      play(p, nil, {
        { on = "lq11_brand", frame = "medium", from = 330, elev = 18, shake = 0.6, say = "brand_out" },
        { on = "lq11_barrier", frame = "medium", from = 0, elev = 20, secs = 1.4 },
      })
    end,
    barrier_shut = function(p) p.speaker(nil); if not p.flag("brand_out") then p.say("barrier_shut") end end,
    talk_rime = function(p)
      p.speaker("rime")
      if p.flag("beat_rime") then p.say("rime_after"); return end
      play(p, nil, { { on = { "player", "lq11_rime" }, frame = "two", say = "rime_intro", who = "rime" } })
      local r = p.trainer(p.flag("shadow.snag_sh35") and "rime2" or "rime")
      if p.flag("shadow.snag_sh35") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_rime")
      p.speaker("rime")
      if p.flag("shadow.snag_sh35") then p.setFlag("snagged"); p.say("rime_beaten") else p.setFlag("rime_ko"); p.say("rime_ko") end
      p.lock()
      if p.walk then pcall(p.walk, "lq11_rime", 0, 200) end
      p.setFlag("rime_gone")
      p.speaker(nil); p.say("rime_gone")
      play(p, nil, { { on = "captives:1", frame = "wide", from = 0, elev = 14, dist = 260, say = "vault_done" } })
      p.say("reward")
      p.giveItem(110, 2)  -- NUGGET x2
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(71, 1)   -- PP MAX
      p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("lq11_done")
      p.speaker("rui"); p.say("rui_done"); p.speaker(nil)
      p.unlock()
    end,
  },
}
