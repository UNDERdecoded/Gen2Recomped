-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE FRAME-TIME RECORDER (GFX-ANDROID60-1, "-- droid60"): 60 seconds of play written to one small text file, so a
-- slow phone can be understood without being there. Started from OPTIONS > GRAPHICS (RECORD 60 S LOG), the REC button of
-- the PERFORMANCE OVERLAY's FULL page, or F8.
--
-- In the file: the graphics chip and driver, the system's name, the LOVE version, processor count, screen size, the
-- graphics settings, frame times (whole run and per room), the processor time of each pass, draw calls, render scale,
-- memory, and the longest frames. NOT in the file: names, accounts, folders, the date, anything from a save.
--
-- perf/perf_log_<n>.txt in the game's save folder (n = 1 .. KEEP, then round again); perf/last.txt names the newest.
-- On Android that folder is Android/data/<app>/files/save/... ; SHARE LAST LOG hands the text to the system's share
-- sheet, SAVE LOG TO FILES opens the system's own "save to" window.

local R = {}
R.SECONDS, R.DIR, R.KEEP, R.HITCH = 60, "perf", 9, 33.4
R.state = nil
R.message = nil

local function clean(s) return (tostring(s or "?"):gsub("[^%w%p ]", "?"):gsub("[/\\]", "|"):sub(1, 160)) end
R._clean = clean

local function bucket() return { n = 0, ms = {}, upd = 0, drw = 0, shadow = 0, spot = 0, post = 0, build = 0, calls = 0, canv = 0, shsw = 0 } end

function R.active() return R.state ~= nil end
function R.left() local s = R.state; return s and math.max(0, R.SECONDS - s.t) or 0 end

function R.start(info)
  R.state = { t = 0, all = bucket(), rooms = {}, order = {}, hitch = {}, info = info or {}, scale0 = nil, scaleMin = 9, scaleMax = 0, steps = 0,
    luaMax = 0, texMax = 0, gc = 0, first = true }
  R.message = nil
end

local function add(b, ms, f)
  b.n = b.n + 1
  b.ms[b.n] = ms
  b.upd, b.drw = b.upd + (f.upd or 0), b.drw + (f.drw or 0)
  b.shadow, b.spot, b.post, b.build = b.shadow + (f.shadow or 0), b.spot + (f.spot or 0), b.post + (f.post or 0), b.build + (f.build or 0)
  b.calls, b.canv, b.shsw = b.calls + (f.calls or 0), b.canv + (f.canv or 0), b.shsw + (f.shsw or 0)
end

-- one frame: dt (s), f = { room, kind, upd, drw, shadow, spot, post, build (ms), calls, canv, shsw, scale, w, h, lua, tex (MB), shaders }
-- true when the run is complete
function R.frame(dt, f)
  local s = R.state
  if not s then return false end
  if s.first then s.first = false; s.lastScale = f.scale; s.lastShaders = f.shaders; s.lastLua = f.lua; return false end
  s.t = s.t + dt
  local ms = dt * 1000
  add(s.all, ms, f)
  local key = clean(f.room or f.kind or "menu")
  local b = s.rooms[key]
  if not b then b = bucket(); s.rooms[key] = b; s.order[#s.order + 1] = key end
  add(b, ms, f)
  if f.scale then
    if f.scale ~= s.lastScale then s.steps = s.steps + 1 end
    s.scaleMin, s.scaleMax = math.min(s.scaleMin, f.scale), math.max(s.scaleMax, f.scale)
  end
  if (f.lua or 0) < (s.lastLua or 0) - 0.25 then s.gc = s.gc + 1 end
  s.luaMax, s.texMax = math.max(s.luaMax, f.lua or 0), math.max(s.texMax, f.tex or 0)
  if ms >= R.HITCH then
    local why = {}
    if (f.shaders or 0) > (s.lastShaders or 0) then why[#why + 1] = "shader built" end
    if key ~= s.lastKey then why[#why + 1] = "room / screen change" end
    if f.scale ~= s.lastScale then why[#why + 1] = "render scale step" end
    if (f.build or 0) > 4 then why[#why + 1] = "surface maps" end
    if (f.lua or 0) < (s.lastLua or 0) - 1 then why[#why + 1] = "memory clean-up" end
    s.hitch[#s.hitch + 1] = { ms = ms, t = s.t, room = key, upd = f.upd or 0, drw = f.drw or 0, why = table.concat(why, ", ") }
  end
  s.lastKey, s.lastScale, s.lastShaders, s.lastLua = key, f.scale, f.shaders, f.lua
  return s.t >= R.SECONDS
end

local function pct(sorted, q) return sorted[math.max(1, math.min(#sorted, math.ceil(#sorted * q)))] or 0 end
function R.line(name, b, cap)
  local l = {}
  for i = 1, b.n do l[i] = b.ms[i] end
  table.sort(l)
  local sum, over = 0, 0
  for _, v in ipairs(l) do sum = sum + v; if v > cap * 1.15 then over = over + 1 end end
  local n = math.max(1, b.n)
  return ("%-26s %5d frames  %5.1f fps | ms med %5.1f p95 %5.1f p99 %5.1f max %6.1f | late %3.0f%% | cpu: update %5.2f draw %5.2f (shadow %.2f spot %.2f post %.2f maps %.2f) | draws %4.0f targets %3.0f shaders %3.0f"):format(
    name, b.n, sum > 0 and 1000 * b.n / sum or 0, pct(l, 0.5), pct(l, 0.95), pct(l, 0.99), l[#l] or 0, 100 * over / n,
    b.upd / n, b.drw / n, b.shadow / n, b.spot / n, b.post / n, b.build / n, b.calls / n, b.canv / n, b.shsw / n), sum / n
end

function R.report(s)
  local i = s.info
  local cap = 1000 / ((i.cap or 60) > 0 and i.cap or 60)
  local out = { "FRAME LOG v1 (no personal data)", "" }
  local function p(k, v) out[#out + 1] = ("%-10s %s"):format(k, clean(v)) end
  p("gpu", i.gpu); p("driver", i.driver); p("system", i.os); p("engine", i.engine); p("cpu", i.cpu); p("screen", i.screen); p("3D size", i.size)
  p("game", i.game)
  out[#out + 1] = "settings   " .. tostring(i.settings or ""):gsub("[/\\]", "|")
  out[#out + 1] = ("scale      %d%% - %d%% (%d steps%s)"):format(math.floor(math.min(s.scaleMin, s.scaleMax) * 100 + 0.5), math.floor(s.scaleMax * 100 + 0.5),
    s.steps, i.auto and ", AUTO on" or ", AUTO off")
  out[#out + 1] = ("memory     lua %.0f MB, textures %.0f MB (highest); clean-ups seen %d"):format(s.luaMax, s.texMax, s.gc)
  out[#out + 1] = ""
  out[#out + 1] = (R.line("ALL", s.all, cap))
  out[#out + 1] = ""
  out[#out + 1] = "SLOWEST PLACES FIRST"
  local rows = {}
  for _, k in ipairs(s.order) do local t, m = R.line(k, s.rooms[k], cap); rows[#rows + 1] = { t, m, k } end
  table.sort(rows, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[3] < b[3] end)
  for k = 1, math.min(#rows, 25) do out[#out + 1] = rows[k][1] end
  out[#out + 1] = ""
  out[#out + 1] = ("LONG FRAMES (%.0f ms or more): %d"):format(R.HITCH, #s.hitch)
  table.sort(s.hitch, function(a, b) return a.ms > b.ms end)
  for k = 1, math.min(#s.hitch, 25) do
    local h = s.hitch[k]
    out[#out + 1] = ("%6.0f ms at %4.1f s  %-26s update %.0f draw %.0f  %s"):format(h.ms, h.t, h.room, h.upd, h.drw, h.why)
  end
  out[#out + 1] = ""
  out[#out + 1] = "FRAMES BY LENGTH"
  local edges, cnt = { 9, 12, 15, 17.5, 20, 25, 34, 50, 100 }, {}
  for _, v in ipairs(s.all.ms) do local e = 10; for q, x in ipairs(edges) do if v <= x then e = q; break end end; cnt[e] = (cnt[e] or 0) + 1 end
  local t = {}
  for q = 1, 10 do t[#t + 1] = (q <= 9 and ("<=%g ms: %d"):format(edges[q], cnt[q] or 0)) or (">100 ms: %d"):format(cnt[q] or 0) end
  out[#out + 1] = table.concat(t, "  ")
  return table.concat(out, "\n") .. "\n"
end

local function fs() return R.fs or (love and love.filesystem) end

-- ends the run and writes the file: ok, name / reason
function R.finish()
  local s = R.state
  R.state = nil
  if not s or s.all.n < 2 then return false, "nothing recorded" end
  local f = fs()
  local n = 0
  pcall(function() n = tonumber((f.read(R.DIR .. "/last.txt") or ""):match("(%d+)")) or 0 end)
  n = n % R.KEEP + 1
  local name = ("%s/perf_log_%d.txt"):format(R.DIR, n)
  local ok, e = pcall(function()
    f.createDirectory(R.DIR)
    local w, why = f.write(name, R.report(s))
    if not w then error(tostring(why), 0) end
    f.write(R.DIR .. "/last.txt", tostring(n))
  end)
  R.message = ok and ("LOG SAVED: " .. name) or "THE LOG COULD NOT BE WRITTEN"
  R.messageT = 6
  return ok, ok and name or e
end

function R.last()
  local f = fs()
  local ok, text, name = pcall(function()
    local n = tonumber((f.read(R.DIR .. "/last.txt") or ""):match("(%d+)"))
    if not n then return nil end
    local nm = ("%s/perf_log_%d.txt"):format(R.DIR, n)
    return f.read(nm), nm
  end)
  if ok and type(text) == "string" then return text, name end
  return nil
end

-- the system's share sheet; without one (a computer) the text goes to the clipboard. Returns the line to show.
function R.share(sys)
  sys = sys or (love and love.system) or {}
  local text, name = R.last()
  if not text then return "No log yet: use RECORD 60 S LOG first." end
  if type(sys.shareText) == "function" then
    local ok, shown = pcall(sys.shareText, text, "Frame log")
    if ok and shown ~= false then return "Choose where to send the log." end
  end
  if type(sys.setClipboardText) == "function" and pcall(sys.setClipboardText, text) then return "Copied to the clipboard (" .. name .. ")." end
  return "Saved as " .. name .. " in the game's save folder."
end

-- Android: the system's "save to" window (Downloads, Drive ...); elsewhere says where the file is
function R.export(sys)
  sys = sys or (love and love.system) or {}
  local text, name = R.last()
  if not text then return "No log yet: use RECORD 60 S LOG first." end
  if type(sys.createFile) == "function" then
    local f = fs()
    local ok, shown = pcall(function() return f.write("pending_export.sav", text) and sys.createFile("frame_log.txt", f.getSaveDirectory()) end)
    if ok and shown then return "Pick where to save frame_log.txt." end
  end
  return "Saved as " .. name .. " in the game's save folder."
end

return R
