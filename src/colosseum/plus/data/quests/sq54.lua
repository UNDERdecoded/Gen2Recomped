-- COLOSSEUM+ POSTGAME round 6: side quest SQ54 "Orre Survey" (COLOSSEUM_PLUS.md 4 SQ54, 3.5 E16) - the open-ended survey
-- after E16's first rank: the SURVEY BOARD by LINDE in Phenac (overlays/M1_out_e16; its SURVEY CLERK, A) takes the reports (every task met
-- and not yet entered), shows each region's tasks with their progress, and the day's three DAILY sites (a site visited
-- on its day pays a daily report - quests/e16.lua's site scripts). RANKS 2-5 (SURVEYOR, SENIOR SURVEYOR, CARTOGRAPHER,
-- ORRE SAGE) - points plus the doc's milestones (POKeMON purified, LIGHT / RADIANT reached, quests done, species
-- seen) - each with a ribbon for the lead POKeMON; RANK 3 gives the SURVEY LENS (a + key item, row 0x7E74 by
-- plus/legends/LegendKeys' pattern: owned = sq54.key; umbral/E16Survey's extra shiny roll for + wild POKeMON and
-- day-care eggs). The book is quests/e16.lua's `survey` (p.surveyBook()).
local GATE = { flag = "e16.rank1" }
local REWARDS = { [2] = { 25, 2 }, [3] = { 19, 2 }, [4] = { 68, 3 }, [5] = { 1, 1 } } -- MAX REVIVE x2, FULL RESTORE x2, RARE CANDY x3, MASTER BALL
local RIBBONS = { [2] = "SURVEYOR RIBBON", [3] = "LENS RIBBON", [4] = "CARTOGRAPHER RIBBON", [5] = "ORRE SAGE RIBBON" }
local TOWNS = { "phenac", "pyrite", "agate", "stand", "under", "mtbattle", "mesa", "realgam" }
local WILDS = { "saltwind", "caldera", "highmesa", "frontier" }
local function siteName(book, id)
  local kind, town = id:match("^(%a+)_(.+)$")
  return ((book.names or {})[town] or "") .. (kind == "photo" and " PANORAMA" or " BENCHMARK")
end
local function report(p, book)
  local ev = p.surveyEval()
  local n = 0
  for _, t in ipairs(book.tasks or {}) do
    local r = ev.tasks[t.id]
    if r and r.met and not r.reported then
      p.setFlag("rep_" .. t.id)
      n = n + 1
      if n <= 4 then p.say("rep_" .. (t.kind == "count" and ("count_" .. t.what) or t.kind), { region = (book.names or {})[t.region or ""] or "", need = r.need, pts = t.points,
        site = t.kind == "site" and siteName(book, t.id) or "" }) end
    end
  end
  if n > 4 then p.say("rep_more", { n = n - 4 }) end
  if n == 0 then p.say("rep_none") end
  return p.surveyEval()
end
local function regionTasks(p, book, r)
  local ev = p.surveyEval()
  local name = r and ((book.names or {})[r] or r) or ""
  for _, t in ipairs(book.tasks or {}) do
    if t.region == r then
      local e = ev.tasks[t.id] or { have = 0, need = 1 }
      local st = e.reported and "state_rep" or (e.met and "state_met" or "state_open")
      p.say("task_" .. (t.kind == "site" and t.site or (t.kind == "count" and ("count_" .. t.what) or t.kind)), { region = name, have = e.have, need = e.need, pts = t.points,
        state = st == "state_rep" and "REPORTED" or (st == "state_met" and "READY TO REPORT" or "OPEN") })
    end
  end
end
return {
  kind = "quest",
  id = "sq54",
  title = "Orre Survey",
  type = "side",
  chapter = "E16",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_out", x = -62, z = 152, label = "sq54.where" },
  giver = "linde",
  flags = { "asked", "rank2", "rank3", "rank4", "rank5", "key", "done" },
  speakers = { linde = { name = "linde_name", npc = "e16_linde" }, clerk = { name = "clerk_name", npc = "e16_clerk" } },
  legendKey = { item = "survey_lens", row = 0x7E74, quest = "sq54", keep = {} },
  steps = {
    { id = "rank2", text = "step_rank2", flag = "rank2", where = { room = "M1_out", x = -62, z = 152 } },
    { id = "rank3", text = "step_rank3", flag = "rank3", where = { room = "M1_out", x = -62, z = 152 } },
    { id = "rank4", text = "step_rank4", flag = "rank4", where = { room = "M1_out", x = -62, z = 152 } },
    { id = "rank5", text = "step_rank5", flag = "rank5", where = { room = "M1_out", x = -62, z = 152 } },
  },
  scripts = {
    board = function(p)
      p.speaker("clerk")
      if not p.flag("e16.rank1") then p.say(p.flag("e16.asked") and "board_wait" or "board_closed"); return end
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active"); p.say("board_intro") end
      local book = p.surveyBook()
      local c = p.ask("board_menu", { "opt_report", "opt_tasks", "opt_today", "opt_leave" })
      if c == 1 then
        local ev = report(p, book)
        for i = 2, #(book.ranks or {}) do
          if not p.flag("rank" .. i) then
            local ok = p.surveyRankOk(nil, ev, i)
            if not ok then
              local rk = book.ranks[i]
              p.say("next_rank", { n = ev.points, need = rk.points })
              for k, v in pairs(rk.counts or {}) do p.say("need_" .. k, { have = ev.counts[k] or 0, need = v }) end
              break
            end
            p.setFlag("rank" .. i)
            p.say("rank_up_" .. i)
            local who = p.surveyRibbon and p.surveyRibbon(RIBBONS[i])
            p.say(who and "ribbon_got" or "ribbon_none", { mon = who or "", ribbon = RIBBONS[i] })
            local rw = REWARDS[i]
            if rw then p.giveItem(rw[1], rw[2]) end
            if i == 3 then p.setFlag("key"); p.say("lens_got") end
            if i == #book.ranks then p.setFlag("done"); p.setQuest("done") end
          end
        end
        p.say("points_now", { n = ev.points })
      elseif c == 2 then
        local w = p.ask("board_which", { "opt_towns", "opt_wilds", "opt_miles", "opt_leave" })
        if w == 3 then regionTasks(p, book, nil); return end
        local list = (w == 1) and TOWNS or ((w == 2) and WILDS or nil)
        if not list then return end
        local opts = {}
        for i, r in ipairs(list) do opts[i] = "opt_r_" .. r end
        opts[#opts + 1] = "opt_leave"
        local k = p.ask("board_region", opts)
        if list[k] then regionTasks(p, book, list[k]) end
      elseif c == 3 then
        local d = p.surveyDaily()
        p.say("today", { a = d[1] and siteName(book, d[1]) or "", b = d[2] and siteName(book, d[2]) or "", c = d[3] and siteName(book, d[3]) or "" })
      end
    end,
  },
}
