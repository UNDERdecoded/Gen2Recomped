-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHAT A COLOSSEUM / HEART OF ORRE QUIT LETS GO OF (CPLUS-QUITMEM-1). -- cpqmem1
--
-- Quitting back to the launcher left the whole game behind in memory: a
-- HEART OF ORRE session (its field, rooms, sounds, textures: ~95 MB of Lua
-- heap and ~70 MB of textures) stayed reachable after every quit, and the
-- first session of a run stayed for good. A reference walk of the live app
-- (kit launcher/quit1 app_m1) named the holders:
--   * render/gfx/Gfx.host - the last runtime host (its online object keeps
--     the last field), reached through Gfx's love.graphics wraps;
--   * field/QuitFlush56.host - the same host;
--   * module fields that keep "the running session" (M.session, M._inst2,
--     M.active ...) in the + modules, set at install and never cleared;
--   * light/LightQuests' DayCareRules.canDeposit wrap, made once, which
--     kept the FIRST session as an upvalue (fixed there).
-- release() runs at the end of a quit: from the + session's own quit
-- (PlusBoot S:quit: the session, its field, store, runner) and from the
-- runtime host's quit (ColosseumRuntime Host:quit: the host, its online
-- object and that object's last field). It clears every module-level
-- reference to those objects in the Colosseum / online modules (the module
-- table's own fields and one table level below them, weak-keyed caches
-- whose key is one of them included) and drops Gfx.host / QuitFlush56.host.
-- Nothing a running game needs is touched: only references to objects of
-- the game that just quit. Switch: M.ON (env CPQMEM1=0 turns it off).

local M = {}
M.ON = os.getenv("CPQMEM1") ~= "0"
M.PREFIXES = { "src.colosseum.", "src.ui.colosseum.", "src.online." }
M.SUB_CAP = 20000 -- entries looked at per sub-table (big data tables are never per-session holders)
M.CUR_KEYS = { "cur", "current" } -- module records of "the live field / scene" (all start nil): one holding a quit game's object goes whole (ColoRun.cur = { f, shop } kept shop.f)
M.stats = { releases = 0, cleared = 0, last = {} }

local function add(dead, v)
  if type(v) == "table" or type(v) == "userdata" or type(v) == "function" then dead[v] = true end
end

-- the objects of a quitting game: host and / or + session (either may be nil)
function M.deadSet(host, session)
  local dead = {}
  if type(session) == "table" then
    add(dead, session)
    for _, k in ipairs({ "field", "store", "runner", "saveRules", "editor", "watcher" }) do add(dead, rawget(session, k)) end
    local pf = rawget(session, "field")
    if type(pf) == "table" and type(pf.field) == "function" then
      local ok, f = pcall(pf.field, pf)
      if ok then add(dead, f) end
    end
  end
  if type(host) == "table" then
    add(dead, host)
    add(dead, rawget(host, "game"))
    add(dead, rawget(host, "plus"))
    local co = rawget(host, "_coloOnline")
    if type(co) == "table" then add(dead, co); add(dead, rawget(co, "lastField")) end
  end
  -- the fields' room records (per-room module states keep { rec = ..., parts = ... })
  local fields = {}
  for o in pairs(dead) do if type(o) == "table" and rawget(o, "rec") ~= nil and rawget(o, "events") ~= nil then fields[#fields + 1] = o end end
  for _, f in ipairs(fields) do add(dead, rawget(f, "rec")) end
  return dead
end

-- queued jobs of the quitting game (GfxHeight's map queue: { owner = <field> }) dropped
function M.purgeQueues(dead, loaded)
  loaded = loaded or package.loaded
  local n = 0
  local GH = loaded["src.colosseum.render.gfx.GfxHeight"]
  if type(GH) == "table" and type(GH.queue) == "table" then
    local keep = {}
    for _, q in ipairs(GH.queue) do
      if type(q) == "table" and dead[q.owner] then
        n = n + 1
        for _, t in ipairs({ GH.maps, GH.dmaps, GH.smaps }) do if type(t) == "table" and t[q.img] == "pending" then t[q.img] = nil end end
      else keep[#keep + 1] = q end
    end
    if n > 0 then GH.queue = keep end
  end
  -- GfxMapCache's pending loads call back into those jobs; its poll() runs only in a Colosseum frame
  local MC = loaded["src.colosseum.render.gfx.GfxMapCache"]
  if type(MC) == "table" and type(MC.forgetLoads) == "function" and next(dead) ~= nil then
    local okF, nf = pcall(MC.forgetLoads)
    if okF and type(nf) == "number" then n = n + nf end
  end
  return n
end

local function wanted(name)
  if type(name) ~= "string" then return false end
  for _, p in ipairs(M.PREFIXES) do if name:sub(1, #p) == p then return true end end
  return false
end

local function weakKeys(t)
  local mt = getmetatable(t)
  local m = type(mt) == "table" and rawget(mt, "__mode")
  return type(m) == "string" and m:find("k") ~= nil
end

-- clears module-level references to `dead` objects; returns the number cleared (pure but for package.loaded / loaded)
function M.clear(dead, loaded)
  loaded = loaded or package.loaded
  local n, names = 0, {}
  local function note(s) n = n + 1; if #names < 40 then names[#names + 1] = s end end
  for name, mod in pairs(loaded) do
    if wanted(name) and type(mod) == "table" and not dead[mod] then
      local hits, subs = nil, nil
      for k, v in pairs(mod) do
        if dead[v] then hits = hits or {}; hits[#hits + 1] = k
        elseif type(v) == "table" and v ~= mod and v ~= loaded then subs = subs or {}; subs[#subs + 1] = v end
      end
      for _, k in ipairs(hits or {}) do rawset(mod, k, nil); note(name .. "." .. tostring(k)) end
      for _, t in ipairs(subs or {}) do
        local wk = weakKeys(t)
        local hk, c = nil, 0
        for k, v in pairs(t) do
          c = c + 1
          if c > M.SUB_CAP then break end
          if dead[v] or (wk and dead[k]) then hk = hk or {}; hk[#hk + 1] = k end
        end
        local whole = nil
        if hk then for _, ck in ipairs(M.CUR_KEYS) do if rawget(mod, ck) == t then whole = ck end end end
        if whole then
          rawset(mod, whole, nil); note(name .. "." .. whole) -- "the live one" records (nil when no game runs): dropped whole
        else
          for _, k in ipairs(hk or {}) do rawset(t, k, nil); note(name .. ".<sub>." .. tostring(k)) end
        end
      end
    end
  end
  return n, names
end

-- the quitting game's objects let go; host / session as the caller has them
function M.release(host, session)
  if not M.ON then return 0 end
  local dead = M.deadSet(host, session)
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  if type(Gfx) == "table" and host ~= nil and rawget(Gfx, "host") == host then Gfx.host = nil; Gfx.options = nil end
  local QF = package.loaded["src.colosseum.field.QuitFlush56"]
  if type(QF) == "table" and host ~= nil and rawget(QF, "host") == host then QF.host = nil end
  local ok, n, names = pcall(M.clear, dead)
  if not ok then M.stats.lastErr = tostring(n); n, names = 0, {} end
  local okQ, nq = pcall(M.purgeQueues, dead)
  if okQ and nq > 0 then n = n + nq; names[#names + 1] = "GfxHeight queue / map-cache loads x" .. nq elseif not okQ then M.stats.lastErr = tostring(nq) end
  M.stats.releases = M.stats.releases + 1
  M.stats.cleared = M.stats.cleared + n
  M.stats.last = names
  pcall(function() require("src.core.Logger").info("cpqmem1: quit released %d module reference(s)%s", n, #names > 0 and (": " .. table.concat(names, ", ", 1, math.min(#names, 12))) or "") end)
  return n
end

return M
