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
M.PREFIXES = { "src.colosseum.", "src.ui.colosseum.", "src.online.", "src.xd." } -- cpqmem1 (round 2): + XD's modules (XdRun._app / ._field, XdPost2._s, Xd22Pose.field kept the last XD session until the next XD launch)
M.SUB_CAP = 20000 -- entries looked at per sub-table (big data tables are never per-session holders)
M.CUR_KEYS = { "cur", "current", "_s" } -- cpqmem1 (round 2): "_s" = XdPost2's last stepped XD scene (nil until a step; its .cut / .last20 kept the field) -- module records of "the live field / scene" (all start nil): one holding a quit game's object goes whole (ColoRun.cur = { f, shop } kept shop.f)
-- a module `state` whose .f is the quit field is that field's per-room record (WildField / HmDoor / HmObstacles ... start
-- nil; theirs keep the field's models, props, NPC lists): dropped whole - but for the few that start as a table:
M.STATE_KEEP = { ["src.colosseum.plus.assets.Buildings"] = true, ["src.colosseum.plus.assets.PiecesField"] = true,
  ["src.colosseum.plus.desert.SandDrift1"] = true, ["src.colosseum.plus.assets.Catalog"] = true, ["src.colosseum.plus.PlusModelImport"] = true }
M.CUR_KEEP = { ["src.xd.XdState"] = true } -- cpqmem1 (round 2): XdState.current is the player's XD story state (only its entries that hold a quit object go)
M.STATE_RESET = { ["src.colosseum.plus.legends.CanopyFade"] = function() return { f = nil, eye = nil, targets = {} } end }
M.stats = { releases = 0, cleared = 0, last = {} }

local function add(dead, v)
  if type(v) == "table" or type(v) == "userdata" or type(v) == "function" then dead[v] = true end
end

-- the objects of a quitting game: host and / or + session (either may be nil)
M.GAME_KEYS = { "screen", "next", "field", "f", "app", "scene", "game", "run" } -- cpqmem1 (round 2)
function M.deadSet(host, session, game)
  local dead = {}
  -- cpqmem1 (round 2): the quit game itself (Host:quit clears host.game first: an XD app was never in the set) and its
  -- screens / scenes / fields a few levels down (XdApp -> screen -> f)
  local mods = nil
  local function addGame(o, depth)
    if type(o) ~= "table" or dead[o] or depth > 3 then return end
    if not mods then mods = {}; for _, m in pairs(package.loaded) do if type(m) == "table" then mods[m] = true end end end
    if mods[o] then return end -- a module table kept on a game object is never "the quit game"
    dead[o] = true
    for _, k in ipairs(M.GAME_KEYS) do local v = rawget(o, k); if type(v) == "table" then addGame(v, depth + 1) end end
  end
  if type(game) == "table" then addGame(game, 0) end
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
  for _, f in ipairs(fields) do
    for _, k in ipairs({ "rec", "events", "scripts", "npcs", "props", "models" }) do add(dead, rawget(f, k)) end -- (HmObstacles.state.npcsRef = f.npcs, HmDoor.state.P = f.props)
  end
  return dead
end

-- does fn (through its upvalues, `depth` closures deep, and their tables' own fields) reach a dead object?
function M.reaches(fn, dead, depth, seen)
  seen = seen or {}
  if type(fn) ~= "function" or seen[fn] or (depth or 0) < 0 then return false end
  seen[fn] = true
  local i = 1
  while true do
    local nm, v = debug.getupvalue(fn, i)
    if not nm then break end
    if dead[v] then return true end
    if type(v) == "table" and not seen[v] then
      seen[v] = true
      for _, x in pairs(v) do if dead[x] then return true end end
    elseif type(v) == "function" and M.reaches(v, dead, (depth or 0) - 1, seen) then return true end
    i = i + 1
  end
  return false
end

-- function slots set per game run (all nil when no game runs): cleared when they reach the quit game
M.FN_SLOTS = {
  { "src.colosseum.field.SaveRules43", "_rawSave" },   -- the first field's shop save (a test hook): kept its scripts -> field
  { "src.colosseum.online.ColoDirect", "handler" },    -- ColoOnline's startLink for the host's online object (nil = "Nothing to run the link.")
  { "src.colosseum.online.ColoWorld", "linkHandler" }, -- ColoOnline's onLinkEvent (nil: no trades / battles taken)
}
function M.clearFnSlots(dead, loaded)
  loaded = loaded or package.loaded
  local n = 0
  for _, s in ipairs(M.FN_SLOTS) do
    local mod = loaded[s[1]]
    local fn = type(mod) == "table" and rawget(mod, s[2])
    if type(fn) == "function" and M.reaches(fn, dead, 2) then rawset(mod, s[2], nil); n = n + 1 end
  end
  return n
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
  -- WinAnim7's window trackers (their close "ghost" redraws keep the quit field's text box / events): a quit game's windows
  local A7 = loaded["src.colosseum.front.WinAnim7"]
  if type(A7) == "table" and type(A7.st) == "table" and next(A7.st) ~= nil and next(dead) ~= nil then
    for _ in pairs(A7.st) do n = n + 1 end
    A7.st = {}
    A7.ghosting = nil
  end
  -- GfxMapCache's pending loads call back into those jobs; its poll() runs only in a Colosseum frame
  local MC = loaded["src.colosseum.render.gfx.GfxMapCache"]
  if type(MC) == "table" and type(MC.forgetLoads) == "function" and next(dead) ~= nil then
    local okF, nf = pcall(MC.forgetLoads)
    if okF and type(nf) == "number" then n = n + nf end
  end
  return n
end

-- cpqmem1 (round 2): the textures a quit game left SENT to the next-gen surface shaders. GfxSurface's per-part send
-- cache (shader -> uniform -> last value) and the shaders themselves (LOVE keeps a sent texture alive) held the last
-- room's textures and height maps after a Colosseum / XD quit (+16 MB: a 2048 map) until the next game drew. Every
-- frame starts with raw sends that clear a shader's entry and send its values again, so a 1x1 texture sent in their
-- place now costs a running game nothing. Then the height maps (GfxHeight.releaseAll; rebuilt / reloaded from the
-- disk map cache on the next launch). Host quits only (the + session's own quit leaves them to it).
M.GPU_ON = os.getenv("CPQMEM1") ~= "0"
function M.blank()
  if M._blank ~= nil then return M._blank or nil end
  local ok, img = pcall(function()
    local d = love.image.newImageData(1, 1)
    d:setPixel(0, 0, 1, 1, 1, 1)
    return love.graphics.newImage(d)
  end)
  M._blank = ok and img or false
  return M._blank or nil
end
-- 1x1 stand-ins tried in turn (a colour image; depth textures for depth / shadow samplers)
function M.blanks()
  if M._blanks then return M._blanks end
  local list = {}
  local b = M.blank()
  if b then list[#list + 1] = b end
  pcall(function()
    local d = love.graphics.newCanvas(1, 1, { format = "depth16", readable = true })
    local okC = pcall(d.setDepthSampleMode, d, "lequal")
    if okC then list[#list + 1] = d end
    local d2 = love.graphics.newCanvas(1, 1, { format = "depth16", readable = true })
    list[#list + 1] = d2
  end)
  M._blanks = list
  return list
end
M.VARIANT_TEX = { "ngShadowMap", "ngSpotMap", "ngWaterDepth", "ngProbe", "ngSurfMap" } -- also sent outside Gfx's per-frame wrapper (GfxLook7 / GfxSurface)
function M.upvalue(fn, name)
  for i = 1, 255 do
    local nm, v = debug.getupvalue(fn, i)
    if not nm then return nil end
    if nm == name then return v end
  end
end
function M.textureUniforms(src)
  local out, seen = {}, {}
  src = "\n" .. src
  for kind, name in src:gmatch("[%s;]uniform%s+(%w+)%s+([%w_]+)") do
    if (kind == "Image" or kind:find("^sampler") or kind == "DepthImage" or kind == "ArrayImage" or kind == "CubeImage") and not seen[name] then
      seen[name] = true; out[#out + 1] = name
    end
  end
  for kind, name in src:gmatch("[%s;]extern%s+(%w+)%s+([%w_]+)") do
    if (kind == "Image" or kind:find("^sampler")) and not seen[name] then seen[name] = true; out[#out + 1] = name end
  end
  return out
end
function M.releaseGpu(loaded)
  loaded = loaded or package.loaded
  local n = 0
  local Surf = loaded["src.colosseum.render.gfx.GfxSurface"]
  local sc = type(Surf) == "table" and rawget(Surf, "sendCache")
  if type(sc) == "table" then
    local shaders = {}
    for sh in pairs(sc) do shaders[#shaders + 1] = sh end
    for _, sh in ipairs(shaders) do
      local c = sc[sh]
      if type(c) == "table" then
        for name, v in pairs(c) do
          if type(v) == "userdata" then
            local okT, isTex = pcall(function() return v:typeOf("Texture") end)
            if okT and isTex then
              n = n + 1
              local okK, tt = pcall(function() return v:getTextureType() end)
              local b = okK and tt == "2d" and M.blank() or nil
              if b then pcall(sh.send, sh, name, b) end
            end
          end
        end
      end
      sc[sh] = nil
    end
  end
  -- the scene variants (Gfx._hasU: shader -> the uniform names its frames sent) and the post passes (GfxPost's shader
  -- cache; texture names read from their GfxShaders source) kept the last frame's shadow map / water depth / probe /
  -- post canvases (depth, scene, bloom, TAA history ...: ~45 MB at 720p after a Colosseum quit). Both send every
  -- texture again in every frame / pass that uses it.
  local function unsend(sh, name)
    if type(name) ~= "string" then return end
    local okH, has = pcall(sh.hasUniform, sh, name)
    if not (okH and has) then return end
    for _, b in ipairs(M.blanks()) do if pcall(sh.send, sh, name, b) then n = n + 1; return end end
  end
  local Gfx = loaded["src.colosseum.render.gfx.Gfx"]
  local hu = type(Gfx) == "table" and rawget(Gfx, "_hasU")
  if type(hu) == "table" then
    for sh, names in pairs(hu) do
      if type(sh) == "userdata" and type(names) == "table" then
        for name, present in pairs(names) do if present then unsend(sh, name) end end
        for _, name in ipairs(M.VARIANT_TEX) do if names[name] == nil then unsend(sh, name) end end
      end
    end
  end
  local GP = loaded["src.colosseum.render.gfx.GfxPost"]
  local postShaders = type(GP) == "table" and type(GP.shader) == "function" and M.upvalue(GP.shader, "shaders")
  local Sh = loaded["src.colosseum.render.gfx.GfxShaders"]
  if type(postShaders) == "table" then
    for name, sh in pairs(postShaders) do
      local srcText = type(Sh) == "table" and rawget(Sh, name)
      if type(sh) == "userdata" and type(srcText) == "string" then
        for _, u in ipairs(M.textureUniforms(srcText)) do unsend(sh, u) end
      end
    end
  end
  local H = loaded["src.colosseum.render.gfx.GfxHeight"]
  if type(H) == "table" and type(H.releaseAll) == "function" then
    local okH = pcall(H.releaseAll)
    if okH then n = n + 1 end
  end
  return n
end

local function wanted(name)
  if type(name) ~= "string" then return false end
  for _, p in ipairs(M.PREFIXES) do if name:sub(1, #p) == p then return true end end
  return false
end

-- cpqmem1 (round 2): the quit session's content catalog (PlusContent loads one per session: rooms, props, ocean tops,
-- ~78 MB of Lua) stayed until the next launch through "last applied" markers (GemCrafts / GemCrafts2 / LegendGems /
-- LegendKeys ._content: re-applied when the content differs) and PlusStage.content. Only those keys, only that object.
M.CONTENT_KEYS = { "_content", "content", "_applied" } -- (_applied: LegendKeys)
function M.clearContent(session, loaded)
  loaded = loaded or package.loaded
  local w = type(session) == "table" and rawget(session, "watcher")
  local c = type(w) == "table" and rawget(w, "content")
  if type(c) ~= "table" then return 0 end
  local n = 0
  for name, mod in pairs(loaded) do
    if wanted(name) and type(mod) == "table" then
      for _, k in ipairs(M.CONTENT_KEYS) do if rawget(mod, k) == c then rawset(mod, k, nil); n = n + 1 end end
    end
  end
  return n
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
        if hk then for _, ck in ipairs(M.CUR_KEYS) do if rawget(mod, ck) == t and not M.CUR_KEEP[name] then whole = ck end end end -- cpqmem1 (round 2): CUR_KEEP
        if hk and not whole and rawget(mod, "state") == t and dead[rawget(t, "f")] then
          local reset = M.STATE_RESET[name]
          if reset then rawset(mod, "state", reset()); note(name .. ".state (reset)"); hk = nil
          elseif not M.STATE_KEEP[name] then whole = "state" end
        end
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
function M.release(host, session, game)
  if not M.ON then return 0 end
  local dead = M.deadSet(host, session, game) -- cpqmem1 (round 2): + the game Host:quit had
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  if type(Gfx) == "table" and host ~= nil and rawget(Gfx, "host") == host then Gfx.host = nil; Gfx.options = nil end
  local QF = package.loaded["src.colosseum.field.QuitFlush56"]
  if type(QF) == "table" and host ~= nil and rawget(QF, "host") == host then QF.host = nil end
  local ok, n, names = pcall(M.clear, dead)
  if not ok then M.stats.lastErr = tostring(n); n, names = 0, {} end
  local okS, ns = pcall(M.clearFnSlots, dead)
  if okS and ns > 0 then n = n + ns; names[#names + 1] = "fn slots x" .. ns elseif not okS then M.stats.lastErr = tostring(ns) end
  local okC, nc = pcall(M.clearContent, session) -- cpqmem1 (round 2)
  if okC and nc > 0 then n = n + nc; names[#names + 1] = "session content x" .. nc elseif not okC then M.stats.lastErr = tostring(nc) end
  local okQ, nq = pcall(M.purgeQueues, dead)
  if okQ and nq > 0 then n = n + nq; names[#names + 1] = "GfxHeight queue / map-cache loads x" .. nq elseif not okQ then M.stats.lastErr = tostring(nq) end
  if host ~= nil and session == nil and M.GPU_ON then -- cpqmem1 (round 2): the host's own quit (HEART OF ORRE's has no game left by then): sent textures + height maps
    local okG, ng = pcall(M.releaseGpu)
    if okG and ng > 0 then n = n + ng; names[#names + 1] = "sent textures / height maps x" .. ng elseif not okG then M.stats.lastErr = tostring(ng) end
  end
  M.stats.releases = M.stats.releases + 1
  M.stats.cleared = M.stats.cleared + n
  M.stats.last = names
  pcall(function() require("src.core.Logger").info("cpqmem1: quit released %d module reference(s)%s", n, #names > 0 and (": " .. table.concat(names, ", ", 1, math.min(#names, 12))) or "") end)
  return n
end

return M
