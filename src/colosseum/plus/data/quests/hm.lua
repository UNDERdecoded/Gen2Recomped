-- COLOSSEUM+ round 7: the HM TUTOR (any gym lobby): re-teaches every HM the player owns, as often as
-- wanted (16.6). Field-move prompts themselves are built in code (hm/HmObstacles), not here.
return {
  kind = "quest",
  id = "hm",
  title = "ORRE GYM CIRCUIT: field moves",
  placeholder = true,
  speakers = { tutor = { name = "tutor_name" } },
  scripts = {
    tutor = function(p)
      p.speaker("tutor")
      local ids = { "rock_smash", "strength", "flash", "surf", "rock_climb", "defog", "dive", "fly" }
      local keys = { "rock_smash_name", "strength_name", "flash_name", "surf_name", "rock_climb_name", "defog_name", "dive_name", "fly_name" }
      local owned, opts = {}, {}
      for i, id in ipairs(ids) do
        if p.hasHm(id) then owned[#owned + 1] = id; opts[#opts + 1] = keys[i] end
      end
      p.say("tutor_hello")
      if #owned == 0 then p.say("tutor_none"); return end
      opts[#opts + 1] = "cancel"
      local k = p.ask("tutor_which", opts)
      if owned[k] then p.teachHm(owned[k]) end
      p.say("tutor_bye")
    end,
  },
}
