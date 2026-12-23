-- COLOSSEUM+ LEGENDS round 30: FIELD RESEARCH (post-game; COLOSSEUM_PLUS.md 19.42l; the idea list the user approved). PROF. HALDANE's
-- research camp on CINDERSTEP's T1 (rooms/cinderstep.lua): the RESEARCH BOARD (today's three daily tasks + the long-form ones -
-- plus/research/Research, rotating by DAYNIGHT's game day), the DOWSING MCHN on the first visit, rewards claimed here (BP into
-- the Hall's points, items, LEADS), and a lead spent on an encounter with today's RARE RESEARCH POKeMON (encounters/research.lua).
local OPEN = { credits = true }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function today(p)
  local t = p.researchToday and p.researchToday() or {}
  local d = {}
  for _, x in ipairs(t) do if x.kind == "daily" then d[#d + 1] = x end end
  return d, t
end
local function line(x) return ("%s  %d/%d%s"):format(x.text, x.n or 0, x.need or 0, x.claimed and "  (done)" or (x.done and "  (reward waiting)" or "")) end
return {
  kind = "quest",
  id = "research",
  title = "Field Research",
  type = "side",
  chapter = "E12",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:cinderstep", x = -42, z = 108, label = "research.where" },
  giver = "prof",
  flags = { "asked", "dowser", "camp", "first_lead", "done" },
  speakers = { prof = { name = "prof_name", npc = "rs_prof" }, aide = { name = "aide_name", npc = "rs_aide" }, rui = { name = "rui_name" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:cinderstep", x = -42, z = 108 } },
    { id = "lead", text = "step_lead", flag = "first_lead", where = { room = "plus:cinderstep", x = -42, z = 108 } },
  },
  scripts = {
    -- walking up to the camp the first time: the scene
    camp_in = function(p)
      if p.flag("camp") then return end
      p.setFlag("camp")
      scene(p, nil, {
        { on = { "rs_tent", "rs_prof" }, frame = "wide", from = 0, elev = 34, secs = 1.6, say = "camp_1" },
        { on = { "rs_scope", "rs_board" }, frame = "wide", from = -24, elev = 30, secs = 1.6, say = "camp_2" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_camp", who = "rui" },
      }, { title = "research.scene_camp" })
    end,
    talk_prof = function(p)
      p.speaker("prof")
      if not p.flag("asked") then
        p.say("prof_1"); p.say("prof_2"); p.say("prof_3")
        p.setFlag("asked"); p.setQuest("active")
      end
      if not p.flag("dowser") then
        p.say("prof_dowser"); p.setFlag("dowser")
        p.speaker(nil); p.say("got_dowser"); p.speaker("prof"); p.say("prof_dowser_2")
      end
      -- the rewards waiting
      local waiting = p.researchClaimable and p.researchClaimable() or {}
      if #waiting > 0 then p.say("prof_rewards", { n = #waiting }) end
      for _, w in ipairs(waiting) do
        local r = p.researchClaim(w.id)
        if r then
          p.speaker("prof"); p.say("prof_reward", { task = w.text })
          if r.bp then p.speaker(nil); p.say("got_bp", { bp = r.bp }) end
          if r.item then p.giveItem(r.item, r.n or 1) end
          if r.lead then p.speaker(nil); p.say("got_lead", { n = r.lead }) end
        end
      end
      -- a lead: today's rare one
      local leads = p.researchLeads and p.researchLeads() or 0
      if leads > 0 then
        p.speaker("prof"); p.say("prof_lead", { n = leads })
        if p.yesno("prof_lead_ask") then
          local tbl = p.researchUseLead()
          if tbl then
            p.say("prof_lead_go"); p.speaker(nil); p.say("lead_rustle")
            local r = p.wild(tbl)
            p.setFlag("first_lead"); p.setFlag("done"); p.setQuest("done")
            p.speaker("prof")
            if r == "caught" then p.say("prof_lead_caught") else p.say("prof_lead_gone") end
          end
          return
        end
      end
      -- today's tasks
      local d = today(p)
      p.speaker("prof")
      p.say("prof_today", { a = d[1] and line(d[1]) or "-", b = d[2] and line(d[2]) or "-", c = d[3] and line(d[3]) or "-" })
      p.say("prof_bye")
    end,
    board = function(p)
      if p.researchBoard and p.researchBoard() then return end -- legends31: the RESEARCH BOARD panel (the lines below: the fallback)
      local d, all = today(p)
      p.speaker(nil)
      p.say("board_today", { a = d[1] and line(d[1]) or "-", b = d[2] and line(d[2]) or "-", c = d[3] and line(d[3]) or "-" })
      local long = {}
      for _, x in ipairs(all) do if x.kind == "long" then long[#long + 1] = x end end
      p.say("board_long1", { a = long[1] and line(long[1]) or "-", b = long[2] and line(long[2]) or "-", c = long[3] and line(long[3]) or "-" })
      p.say("board_long2", { a = long[4] and line(long[4]) or "-", b = long[5] and line(long[5]) or "-", c = long[6] and line(long[6]) or "-" })
    end,
    talk_aide = function(p)
      p.speaker("aide")
      if p.flag("dowser") then p.say("aide_dowse") else p.say("aide_1") end
    end,
    scope = function(p) p.speaker(nil); p.say("scope_look") end,
  },
}