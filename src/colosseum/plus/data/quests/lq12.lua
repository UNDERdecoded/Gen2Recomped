-- COLOSSEUM+ REGISTEEL round 1 (the LIGHT agent line): LQ12 "The Deep Lab" - REGISTEEL's legendary quest, chapter E7
-- (COLOSSEUM_PLUS.md 3.5 E7, 8 LQ12, 9 #5, 28). User (2026-12-18): enemy captivity, a DIFFICULT LAB TAKEOVER that needs
-- LIGHT / RADIANT POKeMON, UNIQUE DIFFICULT PUZZLES and striking places, cutscenes at the key beats.
-- VOSSLER (the remnant engineer; new) dug a fourth level under RUSTGATE long ago - THE DEEP LAB - and keeps REGISTEEL there,
-- taken from its vault before the gang ever found the glyphs (E7), clamped in a TEST RIG: he is trying to make the Shadow
-- no heart can open (7.7's lore). BRASK, run out of every cell (I3, E2), found his back door here: the squad's last men
-- guard VOSSLER's doors. The way down is the OLD SHAFT's cage lift (key quest lq12k "The Winding Key", LegendKeys row
-- 0x7E3C) or, for a player who walked the mine, its FREIGHT STAIR (plus:i3_lab, joined by plus/deeplab/DeepLink).
--   * THE UPPER FLOOR (plus:lq12_upper): BRASK's GUARD POST. Three STEEL SHUTTERS read the party (PUZZLE 1: a STEEL type
--     standing; a STEEL type at the HEAD of the party; a STEEL lead with the HUB re-keyed); the SECURITY HUB - the
--     TAKEOVER's first step (a LIGHT POKeMON turns the lab's violet security lines gold); two guards; BRASK (+ Shadow
--     LAIRON) - and his back door again.
--   * THE MAGNET GALLERY (plus:lq12_magnet): an old stope crossed by MAGNET PLATES (PUZZLE 2: Wes's charge, swapped at the
--     posts; the same pole REPELS him along the plate's arrow over the drop, the other HOLDS him - a fall = back to the last
--     post); MAGNET TECH IONE (+ Shadow MAGNETON); the service catwalk's lever (the way back).
--   * THE LASER HALL (plus:lq12_lasers): four LASER CURTAINS that drop after each pulse of the lab's emitter (PUZZLE 3: the
--     window grows with the lead's Light: x1.6 LIGHT, x2.2 RADIANT); LIEUTENANT KORR (+ Shadow NOSEPASS); the PULSE CORE -
--     the TAKEOVER's second step: a RADIANT POKeMON overdrives the emitter (every curtain down, gold).
--   * THE WEIGHT VAULT (plus:lq12_vault): VOSSLER's BALANCE LOCK (PUZZLE 4: four pans at -2 / -1 / +1 / +2 on a beam, six
--     steel ingots marked 1-6: level the beam with the dial's load on it).
--   * THE TEST CHAMBER (plus:lq12_chamber): REGISTEEL in the TEST RIG (the captive reveal), VOSSLER (Shadow REGISTEEL Lv 68 +
--     MAGNETON / METANG / FORRETRESS / AGGRON; PHASES: the rig's magnets surge at half HP), his escape, THE FULL TAKEOVER (the
--     rig's console, a LIGHT POKeMON: every line gold, the clamps open), ODELL's end beat (LQ12 DONE), THE SEALED HEART
--     (7.7: LightRules.radiantsNeeded where the roster names it, otherwise the ritual's own 1 RADIANT or 3 LIGHT) ->
--     light.sealed_registeel (E9's gate, plus/light/LightDepths).
-- CUTSCENES: the scene lock holds input, A advances, every shot is an eye + a target on its subject (below), the field
-- camera comes back at the end; each runs once (its flag) - none can be replayed into a soft-lock.
-- SHOTS (coordinator / user 2026-12-19: scenes must not orbit Wes - every shot LOOKS AT its subject from a sensible eye, as
-- the disc's own scene cameras do): plus/space/SpaceScene's p.sceneCam({ eye, at, secs }) / sceneEnd / sceneBars /
-- sceneShake (DEOXYS r2's tools, in every + script's api). Every eye stands in the room's open air, under the cave's
-- crown and out of the rock (checked frame by frame at SPEED 1). The + var lq12.scene holds the room's framing camera
-- aside (plus/lava/LavaField) while a scene runs.
local function begin(p) p.lock(); p.setVar("scene", 1); if p.sceneBars then p.sceneBars(true) end end
local function shot(p, eye, at, secs, hold)
  if p.sceneCam then p.sceneCam({ eye = eye, at = at, secs = secs or 1.2 }) end
  p.wait((secs or 1.2) + (hold or 0.2))
end
local function done(p)
  if p.sceneEnd then p.sceneEnd(0.8) end
  p.wait(0.8)
  if p.sceneBars then p.sceneBars(false) end
  p.setVar("scene", 0)
  p.unlock()
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function shake(p, amt, secs) if p.sceneShake then p.sceneShake(amt, secs or 0.6) end; p.wait(secs or 0.6) end
-- a STEEL SHUTTER's reader
local function shutter(p, n, rule, flag)
  p.speaker(nil)
  if p.flag(flag) then return end
  p.say("shutter_look_" .. n)
  local ok, why, loan, lead, steel = p.deepShutter(rule)
  if not ok then
    if why == "not_lead" then p.say("shutter_not_lead", { mon = steel })
    elseif why == "hub" then p.say("shutter_hub")
    else p.say("shutter_refused") end
    return
  end
  if loan then p.say("shutter_loan") else p.say("shutter_reads", { mon = rule == "any" and steel or lead }) end
  p.lock()
  sound(p, 0x44)
  p.setFlag(flag)
  p.say("shutter_opens")
  p.wait(1.2)
  p.unlock()
end
-- a pan: put the carried ingot on it / take the one there; a level beam with the dial's load opens the vault
local function pan(p, i)
  p.speaker(nil)
  if p.flag("vault_open") then p.say("vault_open_now"); return end
  local v = p.deepVault()
  local here = v.pans[i] or 0
  if v.carry == 0 and here == 0 then p.say("pan_empty", { n = i }); return end
  local put, took = p.deepPan(i)
  if put > 0 and took > 0 then p.say("pan_swapped", { m = put, t = took })
  elseif put > 0 then p.say("pan_put", { m = put })
  else p.say("pan_took", { t = took }) end
  p.wait(0.8)
  local v2 = p.deepVault()
  if v2.ok then
    -- SCENE 8 - THE VAULT: on the beam as it settles level, then on the door as its bolts draw back
    begin(p)
    shot(p, { 0, 70, 20 }, { 0, 26, -60 }, 1.2)
    p.say("vault_level")
    p.setFlag("vault_open")
    sound(p, 0x44)
    shot(p, { 30, 60, -100 }, { 0, 28, -200 }, 1.2)
    shake(p, 1.4, 0.8)
    p.say("vault_opens")
    shot(p, { -40, 40, 40 }, { 0, 14, -20 }, 1.0)
    p.speaker("rui")
    p.say("rui_vault_open")
    p.speaker(nil)
    done(p)
  elseif v2.load > 0 and v2.torque ~= 0 then
    p.say(v2.torque < 0 and "beam_west" or "beam_east")
  end
end
return {
  kind = "quest",
  id = "lq12",
  title = "The Deep Lab",
  type = "main",
  chapter = "E7",
  legend = "LQ12",
  offer = { flag = "lq12k.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = 72, z = 264, label = "lq12.where" },
  -- the area KEY (plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys): the old shaft's cage and the mine's freight stair open
  -- only with the WINDING KEY from lq12k. `keep` = the migration rule (a save already below keeps access).
  legendKey = {
    item = "winding_key", row = 0x7E3C, quest = "lq12k",
    keep = { "lq12.asked", "lq12.sa", "lq12.beat_brask", "lq12.done" },
    locks = { { room = "M2_out", door = "lq12_cage" }, { room = "plus:i3_lab", door = "lq12_stair" } },
  },
  flags = { "asked", "first_aid", "sa", "sb", "sc", "hub", "seen_brask", "beat_brask", "brask_gone", "seen_magnet", "crossed", "catwalk",
    "seen_lasers", "curtains", "overdrive", "seen_vault", "vault_open", "seen_chamber", "beat_vossler", "vossler_gone", "registeel_ko",
    "resnag_done", "gone", "snagged", "takeover", "done", "unsealed", "odell_left" },
  speakers = { rui = { name = "rui_name" }, brask = { name = "brask_name", npc = "lq12_brask" }, vossler = { name = "vossler_name", npc = "lq12_vossler" },
    odell = { name = "odell_name", npc = "lq12_odell2" } },
  steps = {
    { id = "arrive", text = "step_arrive", flag = "asked", where = { room = "M2_out", x = 72, z = 264 } },
    { id = "sa", text = "step_sa", flag = "sa", where = { room = "plus:lq12_upper", x = 0, z = 150 } },
    { id = "sb", text = "step_sb", flag = "sb", where = { room = "plus:lq12_upper", x = 0, z = 46 } },
    { id = "hub", text = "step_hub", flag = "hub", where = { room = "plus:lq12_upper", x = 150, z = -28 } },
    { id = "sc", text = "step_sc", flag = "sc", where = { room = "plus:lq12_upper", x = 0, z = -68 } },
    { id = "brask", text = "step_brask", flag = "beat_brask", where = { room = "plus:lq12_upper", x = 0, z = -206 } },
    { id = "magnet", text = "step_magnet", flag = "crossed", where = { room = "plus:lq12_magnet", x = 0, z = -184 } },
    { id = "lasers", text = "step_lasers", flag = "curtains", where = { room = "plus:lq12_lasers", x = 60, z = -330 } },
    { id = "overdrive", text = "step_overdrive", flag = "overdrive", where = { room = "plus:lq12_lasers", x = 96, z = -350 } },
    { id = "vault", text = "step_vault", flag = "vault_open", where = { room = "plus:lq12_vault", x = 0, z = -60 } },
    { id = "vossler", text = "step_vossler", flag = "beat_vossler", where = { room = "plus:lq12_chamber", x = 0, z = -226 } },
    { id = "takeover", text = "step_takeover", flag = "takeover", where = { room = "plus:lq12_chamber", x = -80, z = -250 } },
    { id = "odell", text = "step_odell", flag = "done", where = { room = "plus:lq12_chamber", x = 50, z = -230 } },
  },
  scripts = {
    -- SCENE 1 - THE DESCENT: the cage on the landing; the shutter corridor north; RUI
    arrive = function(p)
      if p.flag("asked") then return end
      p.setFlag("asked")
      p.setQuest("active")
      begin(p)
      sound(p, 0x44)
      shot(p, { 60, 50, 236 }, { 0, 14, 210 }, 0.01, 0.1)
      shake(p, 1.0, 0.5)
      p.speaker(nil)
      p.say("arrive_first")
      shot(p, { 0, 120, 210 }, { 0, 24, 80 }, 2.2)
      p.say("arrive_shutters")
      shot(p, { -50, 40, 236 }, { 0, 16, 202 }, 1.6)
      p.speaker("rui")
      p.say("rui_arrive")
      p.speaker(nil)
      done(p)
    end,
    first_aid = function(p)
      p.speaker(nil)
      if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end
    end,
    shutter_a = function(p) return shutter(p, "a", "any", "sa") end,
    shutter_b = function(p) return shutter(p, "b", "lead", "sb") end,
    shutter_c = function(p) return shutter(p, "c", "lead_hub", "sc") end,
    -- THE SECURITY HUB: the TAKEOVER's first step - a LIGHT POKeMON standing (LightRules.tier >= 1)
    hub = function(p)
      p.speaker(nil)
      if p.flag("hub") then p.say("hub_done"); return end
      p.say("hub_look")
      local tier, name = p.deepLight()
      if (tier or 0) < 1 then p.say("hub_cold"); return end
      if not p.yesno("hub_ask", { mon = name }) then return end
      -- SCENE 2 - THE TAKEOVER (step 1): on the hub's readers, then out along the corridor's lines as they turn gold
      begin(p)
      shot(p, { 96, 44, 10 }, { 156, 22, -44 }, 1.0)
      p.say("hub_glow", { mon = name })
      p.setFlag("hub")
      sound(p, 0x3CA)
      shake(p, 1.2, 0.7)
      shot(p, { 60, 110, 90 }, { -20, 40, -10 }, 2.4)
      p.say("hub_taken")
      shot(p, { 110, 40, 10 }, { 150, 14, -28 }, 1.2)
      p.speaker("rui")
      p.say("rui_hub")
      p.speaker(nil)
      done(p)
    end,
    -- SCENE 3 - BRASK's reveal: across the north hall to BRASK at the stair head; RUI
    brask_in = function(p)
      if p.flag("seen_brask") then return end
      p.setFlag("seen_brask")
      begin(p)
      shot(p, { 30, 60, -140 }, { 0, 18, -226 }, 1.8)
      p.speaker("brask")
      p.say("brask_reveal")
      shot(p, { -40, 30, -80 }, { 0, 14, -112 }, 1.0)
      p.speaker("rui")
      p.say("rui_brask")
      p.speaker(nil)
      done(p)
    end,
    talk_brask = function(p)
      p.speaker("brask")
      if p.flag("beat_brask") then p.say("brask_after"); return end
      if not p.flag("sc") then p.say("brask_wait"); return end
      p.say("brask_intro")
      local r = p.trainer("brask")
      if r ~= "won" then return end
      p.setFlag("beat_brask")
      -- SCENE 4 - THE BACK DOOR: on BRASK as he backs to the stair and drops down it
      begin(p)
      shot(p, { 50, 50, -170 }, { 0, 18, -226 }, 1.0)
      p.say("brask_beaten")
      shot(p, { 50, 60, -200 }, { 0, 10, -280 }, 1.2, 0)
      p.walk("lq12_brask", 0, -286)
      sound(p, 0x44)
      p.setFlag("brask_gone")
      shot(p, { -40, 30, -170 }, { 0, 14, -210 }, 1.0)
      p.speaker("rui")
      p.say("rui_brask_gone")
      p.speaker(nil)
      done(p)
    end,
    -- SCENE 5 - the gallery: high over the plates and the black stope, then down along a red plate's arrow
    magnet_in = function(p)
      if p.flag("seen_magnet") then return end
      p.setFlag("seen_magnet")
      begin(p)
      shot(p, { 0, 170, 150 }, { 0, 0, -56 }, 2.2)
      p.speaker(nil)
      p.say("magnet_first")
      shot(p, { -70, 70, 30 }, { -16, 2, -40 }, 1.6)
      p.say("magnet_rule")
      shot(p, { 40, 40, 240 }, { 0, 14, 196 }, 1.2)
      p.speaker("rui")
      p.say("rui_magnet")
      p.speaker(nil)
      done(p)
    end,
    -- a CHARGE POST: swap the charge (asked, so walking over one changes nothing by accident)
    post = function(p)
      p.speaker(nil)
      local ch = p.deepCharge()
      p.say(ch == "n" and "post_now_n" or "post_now_s")
      if not p.yesno("post_ask") then return end
      ch = p.deepCharge(true)
      sound(p, 0x44)
      p.say(ch == "n" and "post_set_n" or "post_set_s")
    end,
    mag_goal = function(p)
      if p.flag("crossed") then return end
      p.setFlag("crossed")
      p.speaker(nil)
      p.say("mag_crossed")
    end,
    catwalk = function(p)
      p.speaker(nil)
      if p.flag("catwalk") then p.say("catwalk_out"); return end
      p.say("catwalk_look")
      if not p.yesno("catwalk_ask") then return end
      p.setFlag("catwalk")
      sound(p, 0x44)
      p.say("catwalk_done")
    end,
    -- SCENE 6 - the hall: the first curtain, then up the hall to the emitter's coil beating behind them all
    lasers_in = function(p)
      if p.flag("seen_lasers") then return end
      p.setFlag("seen_lasers")
      begin(p)
      shot(p, { 40, 60, 210 }, { 0, 20, 135 }, 1.4)
      p.speaker(nil)
      p.say("lasers_first")
      shot(p, { 10, 120, 40 }, { -128, 60, -86 }, 2.2)
      local ld = p.deepLead()
      shot(p, { 40, 40, 236 }, { 0, 14, 210 }, 1.4)
      p.speaker("rui")
      if (ld.tier or 0) >= 1 then p.say("rui_lasers_light", { mon = ld.name }) else p.say("rui_lasers_plain") end
      p.speaker(nil)
      done(p)
    end,
    lasers_done = function(p)
      if p.flag("curtains") then return end
      p.setFlag("curtains")
      p.speaker(nil)
      p.say("lasers_done")
    end,
    -- THE PULSE CORE: the TAKEOVER's second step - a RADIANT POKeMON standing (LightRules.tier >= 2)
    core = function(p)
      p.speaker(nil)
      if p.flag("overdrive") then p.say("core_done"); return end
      p.say("core_look")
      local tier, name = p.deepLight()
      if (tier or 0) < 2 then p.say(((tier or 0) >= 1) and "core_light_only" or "core_cold"); return end
      if not p.yesno("core_ask", { mon = name }) then return end
      -- SCENE 7 - THE TAKEOVER (step 2): on the core's housing as it takes the Light, then on the coil turning gold
      begin(p)
      shot(p, { 72, 34, -328 }, { 96, 16, -360 }, 1.0)
      p.say("core_burn", { mon = name })
      p.setFlag("overdrive")
      sound(p, 0x3CA)
      shake(p, 2.0, 1.0)
      shot(p, { -20, 110, -10 }, { -128, 70, -86 }, 2.6)
      p.say("core_overdriven")
      done(p)
    end,
    vault_in = function(p)
      if p.flag("seen_vault") then return end
      p.setFlag("seen_vault")
      begin(p)
      shot(p, { 0, 80, 70 }, { 0, 26, -60 }, 2.0)
      p.speaker(nil)
      p.say("vault_first")
      shot(p, { 30, 50, -110 }, { 0, 28, -200 }, 1.4)
      shot(p, { 40, 40, 236 }, { 0, 14, 192 }, 1.2)
      p.speaker("rui")
      p.say("rui_vault")
      p.speaker(nil)
      done(p)
    end,
    dial = function(p)
      p.speaker(nil)
      local v = p.deepVault()
      p.say("dial_look", { load = v.load, tq = v.torque })
    end,
    -- the ingot rack: take one (one at a time), or put the carried one back
    rack = function(p)
      p.speaker(nil)
      if p.flag("vault_open") then p.say("vault_open_now"); return end
      local v = p.deepVault()
      if v.carry > 0 then
        if p.yesno("rack_return", { m = v.carry }) then p.deepReturn(); p.say("rack_returned", { m = v.carry }) end
        return
      end
      if #v.rack == 0 then p.say("rack_empty"); return end
      local labels = {}
      for _, m in ipairs(v.rack) do labels[#labels + 1] = "INGOT " .. m end
      labels[#labels + 1] = "CANCEL"
      local i = p.choose("rack_ask", labels)
      local m = v.rack[i]
      if not m then return end
      p.deepTake(m)
      p.say("rack_took", { m = m })
    end,
    pan1 = function(p) return pan(p, 1) end,
    pan2 = function(p) return pan(p, 2) end,
    pan3 = function(p) return pan(p, 3) end,
    pan4 = function(p) return pan(p, 4) end,
    -- SCENE 9 - THE CAPTIVE REVEAL: the pit and the rig from the apron, REGISTEEL in its clamps, VOSSLER on his gallery
    chamber_in = function(p)
      if p.flag("seen_chamber") then return end
      p.setFlag("seen_chamber")
      begin(p)
      shot(p, { 0, 110, 120 }, { 0, 30, -86 }, 2.4)
      p.speaker(nil)
      p.say("chamber_first")
      sound(p, 0x44)
      shake(p, 0.8, 0.6)
      shot(p, { 30, 50, -10 }, { 0, 40, -86 }, 1.6)
      p.say("chamber_registeel")
      shot(p, { 64, 46, -272 }, { 0, 32, -226 }, 1.6)
      p.speaker("vossler")
      p.say("vossler_reveal")
      shot(p, { -40, 36, 236 }, { 0, 14, 200 }, 1.4)
      p.speaker("rui")
      p.say("rui_chamber")
      p.speaker(nil)
      done(p)
    end,
    talk_vossler = function(p)
      p.speaker("vossler")
      if p.flag("beat_vossler") then p.say("vossler_after"); return end
      begin(p)
      shot(p, { 60, 44, -270 }, { 0, 32, -226 }, 1.2)
      p.say("vossler_intro")
      done(p)
      local r = p.trainer(p.flag("shadow.snag_sh36") and "vossler2" or "vossler")
      if p.flag("shadow.snag_sh36") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_vossler")
      p.speaker("vossler")
      if p.flag("shadow.snag_sh36") then p.setFlag("snagged"); p.say("vossler_snagged")
      else p.setFlag("registeel_ko"); p.say("vossler_ko") end
      -- SCENE 10 - THE ESCAPE: on VOSSLER as he backs into the service lift and rides it up
      begin(p)
      shot(p, { 60, 44, -270 }, { 0, 32, -226 }, 1.0)
      p.say("vossler_escape")
      shot(p, { 110, 60, -170 }, { 176, 30, -262 }, 1.2, 0)
      p.walk("lq12_vossler", 120, -270)
      sound(p, 0x44)
      shake(p, 0.8, 0.5)
      p.setFlag("vossler_gone")
      p.speaker(nil)
      p.say("vossler_gone")
      p.speaker("rui")
      p.say("rui_vossler")
      p.speaker(nil)
      done(p)
    end,
    -- THE FULL TAKEOVER (step 3): the rig's console - a LIGHT POKeMON turns every line gold, the clamps let go
    console = function(p)
      p.speaker(nil)
      if p.flag("takeover") then p.say("console_done"); return end
      p.say("console_look")
      if not p.flag("beat_vossler") then p.say("console_locked"); return end
      local tier, name = p.deepLight()
      if (tier or 0) < 1 then p.say("hub_cold"); return end
      if not p.yesno("console_ask", { mon = name }) then return end
      -- SCENE 11 - THE FULL TAKEOVER: on the console, then wide over the pit as the coils and clamps run gold
      begin(p)
      shot(p, { -30, 50, -220 }, { -80, 24, -290 }, 1.0)
      p.setFlag("takeover")
      sound(p, 0x3CA)
      shake(p, 1.8, 1.0)
      shot(p, { 0, 120, 120 }, { 0, 40, -86 }, 2.8)
      p.say("takeover_done", { mon = name })
      shot(p, { -40, 50, -200 }, { -80, 24, -266 }, 1.2)
      p.speaker("rui")
      p.say("rui_takeover")
      p.speaker(nil)
      done(p)
    end,
    -- THE RIG's foot: a knocked-out REGISTEEL re-clamped (3.7: the rig's guard program fields it ONCE more), or
    -- THE SEALED HEART (7.7): the plan's ritual power standing opens it -> light.sealed_registeel
    rig = function(p)
      p.speaker(nil)
      if p.flag("registeel_ko") and not p.flag("resnag_done") then
        p.say("rig_reclamped")
        if not p.yesno("rig_fight") then return end
        local r = p.trainer("rigguard")
        if r ~= "won" then return end
        p.setFlag("resnag_done")
        if p.flag("shadow.snag_sh36") then p.setFlag("snagged"); p.say("rig_snagged")
        else p.setFlag("gone"); p.say("rig_lost") end
        return
      end
      if not p.flag("snagged") then p.say(p.flag("beat_vossler") and "rig_empty" or "rig_look"); return end
      local h = p.deepHeart()
      if h.state == "unsealed" or p.flag("unsealed") then p.say("heart_open"); return end
      if h.state == "away" then p.say("heart_away"); return end
      if h.multi then p.say("heart_look_multi", { need = h.needR, have = h.haveR })
      else p.say("heart_look", { r = h.haveR, l = h.haveL }) end
      if not h.ok then
        if h.multi then p.say("heart_short_multi", { n = h.needR - h.haveR }) else p.say("heart_short", { r = h.haveR, l = h.haveL }) end
        return
      end
      if not p.yesno("heart_ask") then return end
      -- SCENE 12 - THE SEALED HEART: on REGISTEEL in the cradle as the party's Light pours into its seven lights
      begin(p)
      shot(p, { 30, 70, -170 }, { 0, 40, -86 }, 1.2)
      p.say("heart_ritual")
      local ok = p.deepUnseal()
      sound(p, 0x3CA)
      shake(p, 1.2, 0.8)
      if ok then p.setFlag("unsealed"); p.say("heart_unsealed") else p.say("heart_failed") end
      done(p)
    end,
    -- THE END BEAT: ODELL comes down the service lift - LEVEL FOUR in the logbook; rewards; LQ12 DONE
    talk_odell = function(p)
      p.speaker("odell")
      if p.flag("done") then p.say("odell_after"); return end
      p.say("odell_end")
      p.giveItem(110, 2)  -- NUGGET x2
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(199, 1)  -- METAL COAT
      p.say("odell_reward")
      if not p.flag("snagged") then p.say("odell_no_registeel") end
      p.setFlag("done")
      p.setQuest("done")
      p.speaker(nil)
      p.say("lq12_done")
    end,
  },
}
