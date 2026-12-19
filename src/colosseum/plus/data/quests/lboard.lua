-- COLOSSEUM+ LIGHT round 3: THE ELDERS' BOARD - its LIGHT REQUESTS (COLOSSEUM_PLUS.md 4 "the purification-request board", 7.3
-- "board requests and Light quests: 300-1,000 Glow each"). A board on Agate's village road (overlays/M3_out_i4.lua) the elders
-- pin requests to once the Light is found (light.unlocked). Each request is taken at the board, done in the world, and
-- handed in at the board: the Glow goes to the party through LightField.award (p.lightAward). A request comes back two
-- hours of play after it was handed in (the board's own clock, the + slot's play time), so the board keeps giving.
--   R1 BLESS A NEWBORN (DELLA): bring a LIGHT POKeMON and an EGG together to the board -> 500 Glow;
--   R2 WALK THE OLD PATH (SEFA): reach the RELIC CIRCLE with a LIGHT POKeMON leading the party -> 400 Glow;
--   R3 A CALM HEART (MAUDE): purify a Shadow POKeMON while a LIGHT POKeMON travels with you -> 800 Glow.
local AGAIN = 7200 -- seconds of play before a handed-in request is pinned up again
local REQ = {
  { id = "r1", glow = 500 }, { id = "r2", glow = 400 }, { id = "r3", glow = 800 },
}
local function avail(p, r)
  local at = p.var(r.id .. "_at")
  return not at or (p.lightPlayTime() - at) >= AGAIN
end
local function ready(p, id)
  if id == "r1" then return p.lightCount(1) > 0 and p.lightEggs() > 0 end
  if id == "r2" then return p.flag("r2_walked") end
  if id == "r3" then
    if p.lightCount(1) == 0 then return false end
    local base = p.var("r3_base") or ""
    local seen = {}
    for id2 in tostring(base):gmatch("[^,]+") do seen[id2] = true end
    for id2 in tostring(p.lightPurifiedIds()):gmatch("[^,]+") do if not seen[id2] then return true end end
    return false
  end
  return false
end
return {
  kind = "quest",
  id = "lboard",
  title = "Light Requests",
  type = "board",
  chapter = "I4",
  offer = { flag = "light.unlocked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_out", x = -142, z = 136, label = "lboard.where" },
  flags = { "seen", "r1_once", "r2_once", "r3_once", "r1_on", "r2_on", "r3_on", "r2_walked" },
  steps = {
    { id = "read", text = "step_read", flag = "seen", where = { room = "M3_out", x = -142, z = 136 } },
    { id = "r1", text = "step_r1", flag = "r1_once", where = { room = "M3_out", x = -142, z = 136 } },
    { id = "r2", text = "step_r2", flag = "r2_once", where = { room = "plus:relic_circle", x = 0, z = 160 } },
    { id = "r3", text = "step_r3", flag = "r3_once", where = { room = "M3_shrine_1F", x = 0, z = 0 } },
  },
  scripts = {
    board = function(p)
      p.speaker(nil)
      if not p.lightUnlocked() then p.say("board_bare"); return end
      if not p.flag("seen") then p.setFlag("seen"); p.setQuest("active"); p.say("board_first") end
      -- hand in what is done
      for _, r in ipairs(REQ) do
        if p.flag(r.id .. "_on") and ready(p, r.id) then
          p.say(r.id .. "_done")
          p.lightAward(r.glow, "board " .. r.id)
          p.setFlag(r.id .. "_on", false); p.setFlag(r.id .. "_once")
          if r.id == "r2" then p.setFlag("r2_walked", false) end
          p.setVar(r.id .. "_at", p.lightPlayTime())
        end
      end
      -- the requests pinned up now
      local labels, ids = {}, {}
      for _, r in ipairs(REQ) do
        if not p.flag(r.id .. "_on") and avail(p, r) then labels[#labels + 1] = r.id:upper() .. " " .. ({ r1 = "BLESS A NEWBORN", r2 = "WALK THE OLD PATH", r3 = "A CALM HEART" })[r.id]; ids[#ids + 1] = r.id end
      end
      local on = {}
      for _, r in ipairs(REQ) do if p.flag(r.id .. "_on") then on[#on + 1] = r.id end end
      if #ids == 0 then p.say(#on > 0 and "board_busy" or "board_empty"); return end
      labels[#labels + 1] = "LEAVE IT"
      local i = p.choose("board_pick", labels)
      local id = ids[i or 0]
      if not id then p.say("board_leave"); return end
      p.say(id .. "_text")
      if not p.yesno("board_take") then p.say("board_leave"); return end
      p.setFlag(id .. "_on")
      if id == "r3" then p.setVar("r3_base", p.lightPurifiedIds()) end
      if id == "r2" then p.setFlag("r2_walked", false) end
      p.say("board_taken")
    end,
    -- R2: the RELIC CIRCLE's entry while the request is taken (overlay trigger in rooms/relic_circle.lua)
    circle = function(p)
      if not p.flag("r2_on") or p.flag("r2_walked") then return end
      if p.lightLead() >= 1 then
        p.setFlag("r2_walked")
        p.speaker(nil); p.say("r2_walked_line")
      end
    end,
  },
}
