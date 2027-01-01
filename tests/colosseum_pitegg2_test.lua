-- pitegg2: what a dug-out pit still holds can be taken later (the second egg, when the party was full). Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
love = love or {}
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local TP = require("src.colosseum.plus.puzzle.TypePuzzle")
local c = require("src.colosseum.plus.PlusContent").load({})
local pit; for _, o in ipairs(c.rooms["plus:i1_camp"].obstacles) do if o.id == "pit" then pit = o end end
check(pit and pit.solvedScript == "sq11.egg" and pit.left == "sq11.done", "the pit knows what it holds")
local flags, said = {}, {}
local s = { watcher = { content = c }, store = { flag = function(_, k) return flags[k] end } }
local function press(d) s._afterScript = nil; said = {}; TP.script(s, {}, {}, { kind = "type", def = d, solved = true })({ say = function(k) said[#said + 1] = k end }) end
press(pit); check(s._afterScript == "sq11.egg" and #said == 0, "dug out, egg still there: A takes it")
flags["sq11.done"] = true; press(pit); check(s._afterScript == nil and said[1] == "sq11.pit_done", "taken: the empty pit")
press({ thing = "sand_mound", solvedScript = "x.y", doneLook = "z" }); check(s._afterScript == nil and said[1] == "z", "a puzzle that left nothing: as before")
for id, r in pairs(c.rooms) do for _, o in ipairs(r.obstacles or {}) do if o.solvedScript then check(o.left ~= nil, id .. " " .. o.id .. " says when it is empty") end end end
print(("colosseum_pitegg2: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
