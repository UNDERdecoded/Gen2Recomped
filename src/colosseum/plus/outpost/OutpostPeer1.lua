-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ONLINE-BASES-1 (COLOSSEUM_PLUS.md 43.47): OTHER PLAYERS' OUTPOSTS WHEN YOU PLAY ONLINE TOGETHER - not only through the Link -- obase1
-- Hub's outpost service. While this player is in an online WORLD (a friend's world, the launcher's hub world, the Link Hub's
-- world - co-op, links, following all happen inside one) the players exchange their bases directly:
--   * the world's "obase" service (src/colosseum/online/ObaseService.lua) when the world host has it: each player's own bases
--     go up as OB2 strings (+ the claim's plot size) a few seconds after a change; the road you are on is asked for and the
--     others' bases on it come back (and again whenever one changes or its owner leaves);
--   * else, between CO-OP TEAM mates, the same messages ride the co-op service's team channel (tm_to: any host / hub since
--     online round 11 has it) - nothing new needed on the server.
--   * every base received is CHECKED before it is used (M.sanitize): size, piece count, known piece ids only (a newer
--     client's pieces this one doesn't know are skipped), number ranges; a bad one is dropped.
-- outpost/OutpostVisit merges these with the hub's road list (world players first) and draws them SOLID at their claim spots.
-- Old clients: they never open the service and ignore the team messages (their co-op handlers need a battle id).

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.ON = true
M.SERVICE = "obase"
M.MAX_S = 32000
M.MAX_PIECES = 1500
M.PUT_DELAY = 4      -- s after a base's last change before it goes up
M.PUT_EVERY = 6      -- s between two puts of one base
M.CHECK = 1          -- s between own-base signature checks
M.POCKET_REACH = 260 -- obase2: extra reach for pocket pieces (dy >= 2550: furniture in a room behind a door, which may grow past the plot)
M.version = 0        -- bumps when a road's world bases change (OutpostVisit rebuilds)
M.peers = {}         -- [key] = { id, name, rooms = { [room] = { base, sig } }, via }
M.mine = {}          -- [room] = { sig, changed, sent, sentSig }
M.want = nil         -- the road asked for
M.stats = { puts = 0, got = 0, refused = 0, dels = 0, wants = 0, team = 0 }

local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local function now() return (love and love.timer and love.timer.getTime and love.timer.getTime()) or os.clock() end
M.now = now
local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ outpost peer: %s", s) end) end

function M.enabled()
  if not M.ON then return false end
  local v = os.getenv("POKEPORT_OUTPOST_PEER")
  if v == "0" then return false end
  local ok, so = pcall(function() return require("src.colosseum.plus.outpost.OutpostOnline").loadSocial() end)
  return not (ok and so and so.off)
end

local function CW() local ok, W = pcall(require, "src.colosseum.online.ColoWorld"); return ok and W or nil end
function M.client()
  local W = CW()
  local c = W and W.client()
  if c and c.state == "in" then return c end
  return nil
end

-- ---- the check on everything received (pure: tests) ---------------------------------------------------------------------------
local function num(v, lo, hi) v = tonumber(v); if not v or v ~= v or v == math.huge or v == -math.huge then return nil end; if lo and (v < lo or v > hi) then return nil end; return v end
function M.cleanPlot(p) p = num(p); if not p then return (D.RULES and D.RULES.plot) or 96 end; return max(16, min(320, floor(p))) end
function M.sanitize(base, plot)
  if type(base) ~= "table" or type(base.pieces) ~= "table" then return nil, "shape" end
  local cx, cz = num(base.x, -100000, 100000), num(base.z, -100000, 100000)
  if not (cx and cz) then return nil, "centre" end
  if #base.pieces > M.MAX_PIECES then return nil, "pieces" end
  local P = M.cleanPlot(plot or base.plot)
  local reach = P + 64
  local out = { room = type(base.room) == "string" and base.room:sub(1, 40) or nil, x = cx, z = cz, plot = P, pieces = {}, v2 = base.v2, peer = true }
  local skipped = 0
  for _, p in ipairs(base.pieces) do
    local ok = type(p) == "table" and type(p.b) == "string" and #p.b <= 48 and D.BUILD[p.b] ~= nil
    local x, z = ok and num(p.x), ok and num(p.z)
    local rch = (ok and num(p.dy) and num(p.dy) >= 2550) and reach + M.POCKET_REACH or reach -- obase2: furniture at the back of a grown room (tier III: ~235 u behind its door) stands past the plot
    if ok and x and z and abs(x - cx) <= rch and abs(z - cz) <= rch then
      local q = { n = #out.pieces + 1, b = p.b, x = x, z = z }
      q.r = p.r ~= nil and floor(num(p.r, 0, 3) or 0) or nil
      q.dy = p.dy ~= nil and num(p.dy, -400, 4000) or nil -- (BUILD-14: interiors are a pocket storey at dy >= 2600)
      q.y = p.y ~= nil and num(p.y, -200, 400) or nil
      if p.seatY ~= nil and not q.dy then q.seatY = num(p.seatY, -200, 400) end -- obuild3: a snapped kit piece's level
      for _, k in ipairs({ "rx", "ry", "rz" }) do if p[k] ~= nil then local v = num(p[k], -3600, 3600); q[k] = v and v % 360 or nil end end
      for _, k in ipairs({ "sx", "sy", "sz" }) do if p[k] ~= nil then q[k] = num(p[k], 0.05, 10) end end
      if type(p.mat) == "string" and #p.mat <= 24 then q.mat = p.mat end
      if type(p.col) == "string" and #p.col <= 24 then q.col = p.col elseif type(p.col) == "number" then q.col = num(p.col) end
      q.mx = p.mx and true or nil
      if D.BUILD[p.b].statue and num(p.sp, 1, 999) then q.sp = floor(num(p.sp, 1, 999)); q.sh = p.sh and true or nil end -- cpstat2: a statue's species index + purified flag
      if p.dk == "w" or p.dk == "o" then q.dk = p.dk end -- (BUILD-14: a door's kind, warp / open)
      if type(p.uid) == "string" and #p.uid <= 24 then q.uid = p.uid elseif type(p.uid) == "number" then q.uid = num(p.uid) end
      out.pieces[#out.pieces + 1] = q
    else
      skipped = skipped + 1
    end
  end
  out.skipped = skipped
  return out
end

-- an OB2 string + plot -> a checked base | nil
function M.decode(s, plot)
  if type(s) ~= "string" or #s > M.MAX_S or s:sub(1, 4) ~= "OB2|" then return nil, "string" end
  local ok, base = pcall(function() return require("src.colosseum.plus.outpost.OutpostNet").decode2(s) end)
  if not (ok and base) then return nil, "decode" end
  return M.sanitize(base, plot)
end

-- ---- received bases ------------------------------------------------------------------------------------------------------------
local function hidden(id)
  local ok, so = pcall(function() return require("src.colosseum.plus.outpost.OutpostOnline").loadSocial() end)
  return ok and so and so.hidden and so.hidden[id]
end
-- BUILD-14's seam for a base's interiors: M.int14 = { encode = function(base) -> string | nil, decode = function(s, base) ->
-- table | nil (checks its own caps) }; the string rides beside the OB2 string as `i14` (<= MAX_I14) and lands on base.int14
M.int14 = nil
M.MAX_I14 = 16000
-- obase2: the seam carries the base's DUG LAND (base.dig, OutpostEdit: "i:j" -> basement level -4..-1), so a visited base's
-- basement stands in a real pit instead of buried under the land: "D1|i:j=L,i:j=L..." (at most MAX_DIG cells, sorted)
M.MAX_DIG = 400
function M.digEncode(base)
  if not (base and type(base.dig) == "table") then return nil end
  local t = {}
  for k, v in pairs(base.dig) do if type(k) == "string" and k:match("^%-?%d+:%-?%d+$") and tonumber(v) then t[#t + 1] = k .. "=" .. floor(tonumber(v)) end end
  if #t == 0 or #t > M.MAX_DIG then return nil end
  table.sort(t)
  return "D1|" .. table.concat(t, ",")
end
function M.digDecode(s, base)
  if type(s) ~= "string" or s:sub(1, 3) ~= "D1|" or #s > M.MAX_I14 then return nil end
  local dig, n = {}, 0
  for i, j, v in s:sub(4):gmatch("(%-?%d+):(%-?%d+)=(%-?%d+)") do
    v = tonumber(v)
    if #i <= 4 and #j <= 4 and v and v >= -4 and v <= -1 then dig[i .. ":" .. j] = v; n = n + 1 end
    if n >= M.MAX_DIG then break end
  end
  if n == 0 then return nil end
  if base then base.dig = dig end
  return { dig = n }
end
M.int14 = { encode = M.digEncode, decode = M.digDecode } -- obase2 (BUILD-14 never used the seam: pockets ride in OB2 as dy)
function M.take(key, id, name, room, s, plot, sig, via, i14)
  room = type(room) == "string" and room:match("^[%w_:]+$") and room:sub(1, 40) or nil
  if not room then M.stats.refused = M.stats.refused + 1; return false end
  local base, why = M.decode(s, plot)
  if not base then M.stats.refused = M.stats.refused + 1; log("refused a base from " .. tostring(name) .. ": " .. tostring(why)); return false end
  base.room = room
  if type(i14) == "string" and #i14 <= M.MAX_I14 and M.int14 and M.int14.decode then
    local okI, t = pcall(M.int14.decode, i14, base)
    if okI and type(t) == "table" then base.int14 = t end
  end
  local pe = M.peers[key] or { rooms = {} }
  pe.id = id
  pe.name = (tostring(name or "TRAINER"):upper():gsub("[^%w _%-]", "")):sub(1, 12)
  if pe.name == "" then pe.name = "TRAINER" end
  pe.via = via
  M.peers[key] = pe
  pe.rooms[room] = { base = base, sig = tostring(sig or ""):sub(1, 48), t = now() }
  M.stats.got = M.stats.got + 1
  M.version = M.version + 1
  return true
end
function M.gone(key, room)
  local pe = M.peers[key]
  if not pe then return end
  if room then pe.rooms[room] = nil else M.peers[key] = nil end
  M.version = M.version + 1
end

-- the world players' bases on `room`: { { id, name, base, fr, peer = true } }
function M.roadBases(room)
  local out = {}
  if not M.enabled() then return out end
  local On = package.loaded["src.colosseum.plus.outpost.OutpostOnline"]
  local keys = {}
  for k in pairs(M.peers) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  for _, k in ipairs(keys) do
    local pe = M.peers[k]
    local r = pe.rooms[room]
    if r and not hidden(pe.id) then
      out[#out + 1] = { id = pe.id, name = pe.name, base = r.base, fr = On and On.isFriend(pe.id) or false, peer = true }
    end
  end
  return out
end

-- the world players first, then the hub's (a hub entry with the same name and claim centre as a world one is the same base)
function M.merge(peerList, hubList)
  local out, seen = {}, {}
  for _, e in ipairs(peerList or {}) do
    out[#out + 1] = e
    seen[tostring(e.name) .. "@" .. tostring(e.base.x) .. "," .. tostring(e.base.z)] = true
  end
  for _, e in ipairs(hubList or {}) do
    if not seen[tostring(e.name) .. "@" .. tostring(e.base and e.base.x) .. "," .. tostring(e.base and e.base.z)] then out[#out + 1] = e end
  end
  return out
end

-- ---- own bases out -------------------------------------------------------------------------------------------------------------
function M.sig(base)
  local sx = 0
  for _, p in ipairs(base.pieces or {}) do sx = sx + (p.x or 0) * 3 + (p.z or 0) * 7 + (p.dy or 0) * 11 + (p.ry or (p.r or 0) * 90) + (p.sx or 1) + (p.sy or 1) * 2 + #tostring(p.col or "") + #tostring(p.mat or "") + #tostring(p.b or "") + ((not p.dy and p.seatY) or 0) * 13 end -- obuild3: + seatY (a levelled building goes up again)
  local i14 = ""
  if (base.int14 or base.dig) and M.int14 and M.int14.encode then local okI, i = pcall(M.int14.encode, base); if okI and type(i) == "string" then local h = 0; for k = 1, #i do h = (h * 31 + i:byte(k)) % 1000003 end; i14 = #i .. "/" .. h end end -- obase2: or base.dig; every byte (one cell's level is one byte)
  return #(base.pieces or {}) .. ":" .. floor(sx * 100) .. ":" .. tostring(base.x) .. "," .. tostring(base.z) .. ":" .. tostring(base.plot or "") .. ":" .. i14
end

local function ownBases()
  local ok, o = pcall(function() return require("src.colosseum.plus.outpost.Outpost").state() end)
  return ok and o and o.bases or nil
end

-- one message for one own base -> { type = "ob_put", room, s, plot, sig } | nil
function M.putMsg(room, base)
  local Net = require("src.colosseum.plus.outpost.OutpostNet")
  local s = Net.encode2(room, base)
  if not s then return nil end
  local msg = { type = "ob_put", room = room, s = s, plot = base.plot, sig = M.sig(base) }
  if M.int14 and M.int14.encode and (base.int14 or base.dig) then -- obase2: or base.dig
    local okI, i = pcall(M.int14.encode, base)
    if okI and type(i) == "string" and #i <= M.MAX_I14 then msg.i14 = i end
  end
  return msg
end

-- ---- the link: the world service, or the co-op team ---------------------------------------------------------------------------
M.ch, M.chFor = nil, nil
local function teamMod() return package.loaded["src.colosseum.online.ColoCoop11"] end
function M.mates()
  local CC = teamMod()
  local T = CC and CC.team
  if not T then return {} end
  local ok, list = pcall(T.mates, T)
  if not (ok and type(list) == "table") then return {} end
  local out = {}
  for _, m in ipairs(list) do local pid = type(m) == "table" and (m.pid or m[1]) or m; if tonumber(pid) then out[#out + 1] = tonumber(pid) end end
  return out
end
local function teamSend(pid, m)
  local CC = teamMod()
  if CC and CC.team then M.stats.team = M.stats.team + 1; return CC.team:sendTo(pid, m) end
  return false
end

-- the co-op team's messages: CC.onMsg wrapped once (types ob1_*; everything else passes on untouched)
function M.hookTeam()
  local CC = teamMod()
  if not CC or CC._obase1 then return end
  CC._obase1 = true
  local o = CC.onMsg
  CC.onMsg = function(co, from, m)
    if type(m) == "table" and type(m.type) == "string" and m.type:sub(1, 4) == "ob1_" then
      local okT, e = pcall(M.teamMsg, from, m)
      if not okT then log("team msg: " .. tostring(e)) end
      return
    end
    return o(co, from, m)
  end
end
M.mateWant = {} -- [pid] = room
function M.teamMsg(from, m)
  local c = M.client()
  local name = c and c.nameOf and c:nameOf(from) or "TRAINER"
  local key = "t" .. tostring(from)
  if m.type == "ob1_put" then
    M.take(key, "pn:" .. tostring(name):upper():sub(1, 12), name, m.room, m.s, m.plot, m.sig, "team", m.i14)
  elseif m.type == "ob1_del" then
    M.gone(key, type(m.room) == "string" and m.room or nil)
  elseif m.type == "ob1_want" then
    M.mateWant[from] = type(m.room) == "string" and m.room:sub(1, 40) or nil
    local bases = ownBases()
    local b = M.mateWant[from] and bases and bases[M.mateWant[from]]
    if b and #(b.pieces or {}) > 0 then
      local msg = M.putMsg(M.mateWant[from], b)
      if msg then msg.type = "ob1_put"; teamSend(from, msg) end
    end
  end
end

function M.service(c)
  if not (c and c.hasService and c:hasService(M.SERVICE)) then return nil end
  if M.ch and M.chFor == c and not M.ch.closed then return M.ch end
  if M.chFor == c and M.ch and M.ch.closed then return nil end -- (closed by the host: not reopened every frame)
  M.chFor = c
  M.ch = c:openService(M.SERVICE, function(ch, why) if not ch then M.chWhy = tostring(why or "closed") end end)
  M.sentWant, M.mine = false, {}
  return M.ch
end

local function pollService(ch)
  for _, msg in ipairs(ch:poll() or {}) do
    if type(msg) == "table" then
      if msg.type == "ob_hi" then M.you = tonumber(msg.you)
      elseif msg.type == "ob_base" then
        local from = tonumber(msg.from)
        if from then
          local id = type(msg.id) == "string" and msg.id ~= "" and ("pw:" .. msg.id:gsub("[^%w]", ""):sub(1, 16)) or ("pn:" .. tostring(msg.name or "?"):upper():sub(1, 12))
          M.take("w" .. from, id, msg.name, msg.room, msg.s, msg.plot, msg.sig, "world", msg.i14)
        end
      elseif msg.type == "ob_gone" then
        local from = tonumber(msg.from)
        if from then M.gone("w" .. from, type(msg.room) == "string" and msg.room or nil) end
      end
    end
  end
end

-- per frame (OutpostVisit.tick's "-- obase1" line): room = the buildable road Wes is on (nil = none)
function M.tick(dt, room)
  if not M.enabled() then if next(M.peers) then M.peers = {}; M.version = M.version + 1 end; return end
  local c = M.client()
  if not c then
    if next(M.peers) then M.peers = {}; M.version = M.version + 1 end
    M.ch, M.chFor, M.mine, M.mateWant = nil, nil, {}, {}
    return
  end
  M.hookTeam()
  local ch = M.service(c)
  if ch then pollService(ch) end
  -- the road asked for (again when the team changes: a new mate has not heard it)
  local ms = table.concat(M.mates(), ",")
  if ms ~= M.mateSig then M.mateSig = ms; M.sentWant = false end
  if M.want ~= room or not M.sentWant then
    M.want, M.sentWant = room, true
    M.stats.wants = M.stats.wants + 1
    if ch then ch:send({ type = "ob_want", room = room }) end
    for _, pid in ipairs(M.mates()) do teamSend(pid, { type = "ob1_want", room = room }) end
  end
  -- a team mate who left the team: its bases go
  if not ch then
    local live = {}
    for _, pid in ipairs(M.mates()) do live["t" .. pid] = true end
    for k in pairs(M.peers) do if k:sub(1, 1) == "t" and not live[k] then M.gone(k) end end
  end
  -- own bases: a changed one goes up PUT_DELAY s after its last change (at most every PUT_EVERY s); one put per tick
  M.checkT = (M.checkT or 0) + (dt or 0)
  if M.checkT < M.CHECK then return end
  M.checkT = 0
  local bases = ownBases() or {}
  local t = now()
  for r, m in pairs(M.mine) do
    if not (bases[r] and #(bases[r].pieces or {}) > 0) and m.sentSig then
      m.sentSig = nil
      M.stats.dels = M.stats.dels + 1
      if ch then ch:send({ type = "ob_del", room = r }) end
      for _, pid in ipairs(M.mates()) do if M.mateWant[pid] == r then teamSend(pid, { type = "ob1_del", room = r }) end end
    end
  end
  for r, b in pairs(bases) do
    if type(r) == "string" and type(b) == "table" and #(b.pieces or {}) > 0 then
      local m = M.mine[r] or {}
      M.mine[r] = m
      local sg = M.sig(b)
      if m.sig ~= sg then m.sig = sg; m.changed = t; if not m.sentSig then m.changed = t - M.PUT_DELAY end end -- (a base never sent goes at once)
      if m.sentSig ~= sg and t - (m.changed or 0) >= M.PUT_DELAY and t - (m.sent or -1e9) >= M.PUT_EVERY then
        local msg = M.putMsg(r, b)
        m.sent = t
        if msg then
          m.sentSig = sg
          M.stats.puts = M.stats.puts + 1
          if ch then ch:send(msg) end
          for _, pid in ipairs(M.mates()) do
            if M.mateWant[pid] == r then local tm = {}; for k, v in pairs(msg) do tm[k] = v end; tm.type = "ob1_put"; teamSend(pid, tm) end
          end
        else
          m.sentSig = sg; m.why = "encode"
        end
        break
      end
    end
  end
end

return M
