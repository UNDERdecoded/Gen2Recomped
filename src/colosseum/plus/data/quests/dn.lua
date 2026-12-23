-- COLOSSEUM+ DAYNIGHT round 1 (COLOSSEUM_PLUS.md 44): the NIGHT people's scripts and DN1 "Starlight Survey" (side, night only).
-- LIO, a stargazer who sets up his telescope on PHENAC's canal after dark, charts the STAR SHARDS that fall on the desert: they
-- glint only at night beside three road stops (R1's relay hut, R2's wash camp, R3's train wreck). Wes brings back all three.
-- The people / pieces / triggers are written into the rooms by daynight/DayNight.apply from daynight/DayData (never into
-- another author's room file). Every script opens with its own flag guard (the prompt registry reads it, _uxhint_msg).
local STARDUST, STAR_PIECE, MOON_STONE = 108, 109, 94 -- (the disc's item rows by number)
local function shardsFound(p)
  local n = 0
  for _, id in ipairs({ "r1", "r2", "r3" }) do if p.flag("shard_" .. id) then n = n + 1 end end
  return n
end
-- the sky's phase as daynight/DayNight.tick publishes it (+ var "dn.night"; scripts have no require)
local function night(p) return p.var("night") == true end
return {
  kind = "quest",
  id = "dn",
  title = "Starlight Survey",
  type = "side",
  chapter = "I2",
  martApi = true, -- p.mart for the NIGHT MARKET (assets/Buildings)
  offer = { visited = "plus:phenac_canal" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:phenac_canal", x = -54, z = 64, label = "dn.where" },
  giver = "lio",
  flags = { "asked", "shard_r1", "shard_r2", "shard_r3", "shards_all", "done" },
  speakers = {
    lio = { name = "lio_name", npc = "dn_lio" }, vesna = { name = "vesna_name", npc = "dn_vesna" }, odo = { name = "odo_name", npc = "dn_odo" },
    maren = { name = "maren_name", npc = "dn_maren" }, wick = { name = "wick_name", npc = "dn_wick" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:phenac_canal", x = -54, z = 64 } },
    { id = "shards", text = "step_shards", flag = "shards_all", where = { room = "plus:road_r1", x = 468, z = 8960 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:phenac_canal", x = -54, z = 64 } },
  },
  scripts = {
    -- a town shop after hours: the board on the counter
    shop_closed = function(p) p.say("closed_board") end,
    -- PYRITE's NIGHT MARKET (20:30 - 05:00)
    talk_vesna = function(p)
      p.speaker("vesna")
      p.say("vesna_hi")
      if p.mart then p.mart(5) end
      p.say("vesna_bye")
    end,
    -- LIO and DN1
    talk_lio = function(p)
      p.speaker("lio")
      if p.flag("done") then p.say("lio_after"); return end
      if p.flag("asked") then
        local n = shardsFound(p)
        if n >= 3 then
          p.say("lio_all")
          p.giveItem(MOON_STONE, 1); p.giveItem(STAR_PIECE, 1)
          p.setFlag("done"); p.setQuest("done")
          return
        end
        p.say("lio_wait", { n = 3 - n })
        return
      end
      p.say("lio_ask")
      if not p.yesno("lio_yesno") then p.say("lio_no"); return end
      p.setFlag("asked"); p.setQuest("active")
      p.say("lio_go")
    end,
    -- a STAR SHARD at night (the trigger's id names the road)
    shard = function(p, arg)
      local sid = arg and arg.trigger and tostring(arg.trigger):match("^dn_shard_t_(%w+)$")
      if not sid or p.flag("shard_" .. sid) or not p.flag("asked") then return end
      if not night(p) then return end
      p.speaker(nil)
      p.say("shard_found")
      p.setFlag("shard_" .. sid)
      p.giveItem(STARDUST, 1)
      local n = shardsFound(p)
      if n >= 3 then p.setFlag("shards_all"); p.say("shard_all") else p.say("shard_more", { n = 3 - n }) end
    end,
    -- the other night people (lines and hints)
    talk_odo = function(p)
      p.speaker("odo")
      p.say(p.flag("road_r2.block_cleared") and "odo_roamers" or "odo_quiet")
    end,
    talk_maren = function(p) p.speaker("maren"); p.say("maren_night") end,
    talk_wick = function(p) p.speaker("wick"); p.say("wick_raids") end,
  },
}
