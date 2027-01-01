-- upd2: Android's update download in the background (src/update/Check.lua + GameActivity.startDownload). Pure, with a stand-in phone.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local files, chans, calls = {}, {}, {}
local function chan(name)
  chans[name] = chans[name] or { q = {} }
  local c = chans[name]
  c.push = function(self, v) self.q[#self.q + 1] = v end
  c.pop = function(self) return table.remove(self.q, 1) end
  c.clear = function(self) self.q = {} end
  return c
end
local mode = "new"
love = { thread = { getChannel = chan, newThread = function() return { start = function() end, getError = function() end, isRunning = function() return true end } end },
  timer = { getTime = os.clock, sleep = function() end },
  filesystem = { getSaveDirectory = function() return "/save" end, getInfo = function(p) return files[p] and { type = "file", size = files[p] } end,
    remove = function(p) files[p] = nil; return true end, read = function() end, write = function() return true end, createDirectory = function() return true end,
    mount = function() return true end, unmount = function() return true end, isFused = function() return true end },
  system = { getOS = function() return "Android" end, httpDownload = function(url, dest, ua)
    calls[#calls + 1] = { url = url, dest = dest, ua = ua }
    if dest:sub(1, 3) == "bg:" then return mode == "new" end
    files[dest:gsub("^/save/", "")] = 100; return true
  end } }
local Check = require("src.update.Check")
local function up(f, name) for i = 1, 60 do local k, v = debug.getupvalue(f, i); if not k then return end; if k == name then return v, i end end end
local drain = up(Check.state, "drain")
check(type(drain) == "function", "Check.state drains")
local serve = up(drain, "serviceBridgeRequests")
local function status() local c = up(serve, "cache"); return c end
local req, res = chan("update_bridge_req"), chan("update_bridge_res")
local function ask(seq) req:push({ seq = seq, url = "https://x/y.love", dest = "updates/y.love.part", big = true, version = "0.9.9", size = 200 }) end
-- a new app
ask(1); serve()
check(#calls == 1 and calls[1].dest == "bg:/save/updates/y.love.part", "starts in the background at once")
check(#res.q == 0 and status().status == "downloading" and not status().still, "no answer yet, the banner says downloading")
files["updates/y.love.part.part"] = 50; serve(); check(math.abs(status().progress - 0.25) < 1e-6, "progress from the growing file")
files["updates/y.love.part.part"] = 400; serve(); check(status().progress <= 0.999, "never 100 % before it is done")
files["updates/y.love.part.part"] = nil; files["updates/y.love.part"] = 200; serve()
check(#res.q == 1 and res.q[1].ok == true and res.q[1].seq == 1, "done: the worker is told"); res:pop(); serve(); check(#res.q == 0 and #calls == 1, "told once")
-- it fails
files = {}; ask(2); serve(); files["updates/y.love.part.failed"] = 0; serve()
check(#res.q == 1 and res.q[1].ok == false and not files["updates/y.love.part.failed"], "a failure is told and cleaned up"); res:pop()
-- an old app
mode = "old"; files = {}; calls = {}; ask(3); serve()
check(#res.q == 0 and status().still == true, "an old app: one frame first, with the note that the picture stands still")
serve(); check(#res.q == 1 and res.q[1].ok == true and calls[#calls].dest == "/save/updates/y.love.part", "then the old way"); res:pop()
-- small files are fetched directly as before
mode = "new"; calls = {}; req:push({ seq = 4, url = "https://x/a.json", dest = "a.tmp" }); serve()
check(#calls == 1 and calls[1].dest == "/save/a.tmp" and #res.q == 1, "a small file: as before")
print(("update_background: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
