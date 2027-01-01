-- handin1 (user 2027-01-01: "can't give Corra the notebook"): talking to a quest's person hands its things over. Pure, on the repo's own data.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
love = love or {}; love.timer = love.timer or { getTime = os.clock }
local PF = require("src.colosseum.plus.PlusField")
local flags, started = {}, nil
local trig = { id = "x_hand_in", script = "qa.hand_in", when = "held" }
local P = setmetatable({ s = { runner = { start = function(_, name) started = name; return true end } } }, { __index = PF })
P.field = function() return {} end
P.roomSet = function() return { triggers = { { id = "other", script = "qb.look" }, trig } } end
P.content = function() return { quests = { qa = { speakers = { giver = { npc = "anna" } } }, qb = {} }, trainers = {} } end
P.cond = function(_, w) return w == nil or flags[w] or false end
P.speakerOf = function() return nil end
local anna, ben = { id = "anna", talk = "ch.talk_anna" }, { id = "ben", talk = "ch.talk_ben" }
P:startNpc(anna); check(started == "ch.talk_anna", "nothing to hand over: her own talk")
flags.held = true
P:startNpc(anna); check(started == "qa.hand_in", "the thing in the bag: handed over by talking")
P:startNpc(ben); check(started == "ch.talk_ben", "another person: his own talk")
flags.held = nil
P:startNpc(anna); check(started == "ch.talk_anna", "handed over: her own talk again")
-- every hand-in of the game names its person as an npc, and its script leaves at once when there is nothing to give
local dir = "src/colosseum/plus/data/quests/"
for _, q in ipairs({ "sq07", "sq21", "sq30", "sq34", "sq37", "sq39", "sq40" }) do
  local d = dofile(dir .. q .. ".lua")
  local who; for _, sp in pairs(d.speakers or {}) do who = who or sp.npc end
  check(d.scripts and d.scripts.hand_in and who, q .. ": a hand-in with a person")
  local said = 0
  d.scripts.hand_in({ flag = function() return false end, say = function() said = said + 1 end, speaker = function() end, giveItem = function() said = said + 1 end, setFlag = function() said = said + 1 end, setQuest = function() end })
  check(said == 0, q .. ": nothing happens without the things")
end
print(("colosseum_handin1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
