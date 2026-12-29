-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A ROOM'S SCENE CHAIN, KEPT WHOLE (cpcoopscene2; user reports 2026-12-28: a player stuck for good in Pyrite's
-- windmill GEAR watch, and M2_out's scientist scene not playing for him - both players on OLD saves, the stuck one's
-- save made on an older build right after the Duking scene).
--
-- WHAT A ROOM'S MAIN LOOP IS: many rooms poll an ELSE-IF CHAIN of one-shot story gates every frame (M2_out fn 6:
--   if !2475 .. elif !1019 .. elif !2521 [if prevRoom == 28: Rui's talk, set 2521] elif !1027 [Wes in a box: the
--   scientist, set 1027] elif !1028 .. elif !1033 [if 1031 & !1032 & 2743: THE GEAR WATCH (fn 30: 2744, back to the
--   windmill)] ...). Only the FIRST gate still open runs - so one missed early scene blocks every later one for good.
-- HOW A SCENE GETS MISSED IN THE PORT (none of this is co-op: each save's story is its own):
--   * an ENTRY scene gated on native 94 (the room the player came from) is armed only on the frame after that warp -
--     a save is written on every room entry (FieldScripts:afterLoad), BEFORE the room's main runs; a CONTINUE of that
--     save had no "came from" (94 answered 0) and the scene could never fire again: M2_out after the Duking scene
--     (M2_building_4F fn 4: 2570, 2522, then native 95 to M2_out) - no Rui talk (2521), so no scientist (1027) either.
--   * a MID-SCENE ROOM CHANGE (native 95 into a room's scene-only point, Warp24's "past the list" entry) hands the
--     scene's rest to the target room's chain: the windmill's GEAR scene sets 2743 and warps to M2_out, whose chain
--     must reach the !1033 branch - with 2521 / 1027 open it never does: Wes stays hidden, the camera on the windmill,
--     no input, forever (the user's stuck watch).
-- THE FIX (every room, from the room's own script bytes; no game data here):
--   1. EntryKeep (field/Field22): a save remembers the room it was entered from (and the entry); a continue restores
--      them, so native 94 / 180 answer as on the frame the save was made.
--   2. CHAIN KEEP (M.onRoomLoad, before the room's setup): arriving at a scene-only point (Warp24's origin, or a
--      continue saved there), when a later branch of a chain holds a mid-scene continuation (a call to a function
--      that changes rooms) whose own flag tests all pass, every EARLIER open one-shot gate of that chain that only
--      talks (no battle, gift, mart, room change) is FINISHED (its flag set: nothing given, nothing repeated) - the
--      continuation runs.
--   3. MISSED ENTRY (M.onRoomLoad): the chain's first open branch waits for "came from room X", X's own script holds
--      the warp into this room and every flag that warp's function sets before it is set (it did happen), yet the
--      gate is still open: the player came from X and the scene was missed - native 94 answers X for this load, so
--      the scene plays (once: its gate closes).
-- Each repair: one log line (room, rule, flags) in M.log and the Logger, M.stats; the save keeps it on the next room
-- entry save (FieldScripts:afterLoad) - SceneRepair2 makes the backup + marker of the save file. Idempotent: a chain
-- in order changes nothing.

local SC = require("src.colosseum.ScriptCode")

local M = {}
M.ON = true
M.N = { FLAG_TEST = 81, FLAG_SET = 78, PREV_ROOM = 94, ENTRY = 180, HIDE = 50, ROOM = 95, WARP = 125 }
-- natives a branch may NOT hold to be finished without playing it (battles, gifts, marts, money, room changes)
M.UNSAFE = { [102] = true, [103] = true, [152] = true, [119] = true, [219] = true, [186] = true, [25] = true, [83] = true,
  [95] = true, [125] = true, [246] = true, [132] = true, [133] = true }
M.DOOR_R = 3   -- a continue saved within this of a door's arrival spot (x, z) was saved on that arrival
M.ORIGIN_R = 1 -- a continue saved within this of x, z = 0, 0 (Warp24's scene-only "past the list" point) = an origin arrival
M.stats = { rooms = 0, finished = 0, entries = 0 }
M.log = {}
M.cache = {}

local function say(fmt, ...)
  local ok, s = pcall(string.format, fmt, ...)
  s = ok and s or fmt
  M.log[#M.log + 1] = s
  pcall(function() require("src.core.Logger").info("scene chain: %s", s) end)
end

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return 0 end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return b and a * 256 + b or 0 end
local function s32(v) return v >= 2147483648 and v - 4294967296 or v end

-- the instructions of fn, decoded: { at, op, v (constant), n (native argument count), a (jump target), f (called fn) }
function M.decode(s, h, fn)
  local ins = SC.instructions(s, h, fn)
  local out = {}
  for i, I in ipairs(ins) do
    local p, op = I.at, I.op
    local d = { at = p, op = op }
    if op == 0x08 then
      local t = s:byte(p + 2)
      d.v = t == 2 and s32(u32(s, p + 2)) or (t == 3 and "f" or u32(s, p + 2))
    elseif op == 0x25 then d.n = u16(s, p + 3)
    elseif op == 0x06 or op == 0x07 then d.a = u32(s, p + 1)
    elseif op == 0x04 then d.f = u32(s, p + 1)
    end
    out[i] = d
  end
  return out
end

-- the native at index i (op 0x25) with constant arguments: id, { args }
local function native(L, i)
  local I = L[i]
  if not (I and I.op == 0x25) then return nil end
  local args = {}
  for k = 1, I.n do
    local J = L[i - I.n + k - 1]
    if not (J and J.op == 0x08) then args[k] = nil else args[k] = J.v end
  end
  return args[1], args
end
M.native = native

local function indexOfAt(L)
  local ix = {}
  for i, I in ipairs(L) do ix[I.at] = i end
  return ix
end

-- the natives and functions used by fn (and the functions it calls, one level): { natives = set, calls = set }
local function usesOf(s, h, fn, depth, seen)
  seen = seen or {}
  local u = { natives = {}, calls = {} }
  if seen[fn] then return u end
  seen[fn] = true
  local L = M.decode(s, h, fn)
  for i, I in ipairs(L) do
    if I.op == 0x25 then local id = native(L, i); if id then u.natives[id] = true end
    elseif I.op == 0x04 and I.f then
      u.calls[I.f] = true
      if (depth or 0) < 2 then
        local sub = usesOf(s, h, I.f, (depth or 0) + 1, seen)
        for k in pairs(sub.natives) do u.natives[k] = true end
      end
    end
  end
  return u
end
M.usesOf = usesOf

-- PURE: every else-if chain of one-shot flag gates in a script.
-- -> { chains = { { fn, stop, gates = { { flag, neg, at, to, entry = { kind = 94|180, value }, conts = { { fn, tests } },
--      natives = set } } } }, warps = { { fn, rid, entry, pre = { flags set before } } } }
function M.analyze(s)
  local h = SC.parse(s)
  if not h then return nil end
  local out = { chains = {}, warps = {}, count = h.count }
  local uses = {}
  local function use(fn) if not uses[fn] then uses[fn] = usesOf(s, h, fn, 0, {}) end return uses[fn] end
  for fn = 0, h.count - 1 do
    local okD, L = pcall(M.decode, s, h, fn)
    if okD and #L > 0 then
      local ix = indexOfAt(L)
      -- warps: native 95 / 125 with constant room, and the flags set before it in the same function
      local pre = {}
      for i, I in ipairs(L) do
        if I.op == 0x25 then
          local id, a = native(L, i)
          if id == M.N.FLAG_SET and type(a[2]) == "number" then pre[#pre + 1] = a[2]
          elseif (id == M.N.ROOM or id == M.N.WARP) and type(a[2]) == "number" then
            local p = {}
            for k, v in ipairs(pre) do p[k] = v end
            out.warps[#out.warps + 1] = { fn = fn, native = id, rid = a[2], entry = a[3], pre = p }
          end
        end
      end
      -- gates: 81(D) [not] jf T, where the instruction before T is a jump to the chain's end
      local byStop = {}
      for i, I in ipairs(L) do
        local id, a = native(L, i)
        if id == M.N.FLAG_TEST and type(a[2]) == "number" then
          local j, neg = i + 1, false
          if L[j] and L[j].op == 0x11 then neg = true; j = j + 1 end
          local J = L[j]
          if J and J.op == 0x07 and J.a then
            local ti = ix[J.a]
            local before = ti and L[ti - 1]
            if before and before.op == 0x06 and before.a and before.a > J.a then
              local stop = before.a
              byStop[stop] = byStop[stop] or {}
              local g = { flag = a[2], neg = neg, at = I.at, to = J.a, fn = fn }
              byStop[stop][#byStop[stop] + 1] = g
            end
          end
        end
      end
      for stop, gates in pairs(byStop) do
        if #gates >= 2 then
          table.sort(gates, function(x, y) return x.at < y.at end)
          -- keep only gates that follow each other (each gate starts where the last one's branch ended)
          local chain = { fn = fn, stop = stop, gates = {} }
          for gi, g in ipairs(gates) do
            local gi0 = ix[g.at]
            local gEnd = ix[g.to] or #L + 1
            g.natives, g.conts, g.entry = {}, {}, nil
            -- what the branch does: natives, an entry test (94 / 180 == X), calls to room-changing functions
            local tests = {}
            for k = gi0 + 1, gEnd - 1 do
              local K = L[k]
              if K.op == 0x25 then
                local nid, na = native(L, k)
                if nid then g.natives[nid] = true end
                if (nid == M.N.PREV_ROOM or nid == M.N.ENTRY) and L[k + 1] and L[k + 1].op == 0x08 and L[k + 2] and L[k + 2].op == 0x1D then
                  g.entry = g.entry or { kind = nid, value = L[k + 1].v }
                end
                if nid == M.N.FLAG_TEST and type(na[2]) == "number" then
                  local q, nneg = k + 1, false
                  if L[q] and L[q].op == 0x11 then nneg = true; q = q + 1 end
                  if L[q] and L[q].op == 0x07 and L[q].a then tests[#tests + 1] = { flag = na[2], neg = nneg, upto = L[q].a } end
                end
              elseif K.op == 0x04 and K.f then
                local u = use(K.f)
                for nn in pairs(u.natives) do g.natives[nn] = true end
                if u.natives[M.N.ROOM] or u.natives[M.N.WARP] then
                  local dom = {}
                  for _, t in ipairs(tests) do if t.upto > K.at then dom[#dom + 1] = { flag = t.flag, neg = t.neg } end end
                  g.conts[#g.conts + 1] = { fn = K.f, tests = dom }
                end
              end
            end
            local talkOnly = true
            for nn in pairs(g.natives) do if M.UNSAFE[nn] then talkOnly = false end end
            g.talkOnly = talkOnly
            chain.gates[#chain.gates + 1] = g
          end
          out.chains[#out.chains + 1] = chain
        end
      end
    end
  end
  table.sort(out.chains, function(x, y) return x.fn < y.fn or (x.fn == y.fn and x.stop < y.stop) end)
  return out
end

local function test(flags, id) local ok, v = pcall(flags.test, flags, id); return ok and v and true or false end
local function open(flags, g) return g.neg and not test(flags, g.flag) or (not g.neg and test(flags, g.flag)) end

-- the first gate of a chain that runs under these flags (its index), or nil
function M.selected(chain, flags)
  for i, g in ipairs(chain.gates) do if open(flags, g) then return i, g end end
  return nil
end

-- PURE over an analysis + flags: { { rule = "KEEP", chain, finish = { flags } } / { rule = "ENTRY", value } }
-- origin = arrived at a scene-only point; sources(value) -> list of { pre = flags } (that room's warps into this one)
function M.plan(an, flags, opts)
  opts = opts or {}
  local out = {}
  for _, chain in ipairs(an and an.chains or {}) do
    local si, sg = M.selected(chain, flags)
    if si then
      local done = false
      if opts.origin then
        -- a later branch holds a continuation whose tests pass: finish the open talk-only gates before it
        for ci = si + 1, #chain.gates do
          local cg = chain.gates[ci]
          if open(flags, cg) and #cg.conts > 0 then
            local ready
            for _, c in ipairs(cg.conts) do
              local all = true
              for _, t in ipairs(c.tests) do if test(flags, t.flag) == t.neg then all = false end end
              if all and #c.tests > 0 then ready = c end
            end
            if ready then
              local fin, ok = {}, true
              for k = si, ci - 1 do
                local g = chain.gates[k]
                if open(flags, g) then
                  if not (g.neg and g.talkOnly) then ok = false; break end
                  fin[#fin + 1] = g.flag
                end
              end
              if ok and #fin > 0 then out[#out + 1] = { rule = "KEEP", fn = chain.fn, cont = ready.fn, finish = fin }; done = true end
              break
            end
          end
        end
      end
      if not done and sg.entry and sg.entry.kind == M.N.PREV_ROOM and opts.prev ~= sg.entry.value and opts.sources then
        for _, src in ipairs(opts.sources(sg.entry.value) or {}) do
          local all = #src.pre > 0 or src.door == true
          for _, fl in ipairs(src.pre) do if not test(flags, fl) then all = false end end
          if all then out[#out + 1] = { rule = "ENTRY", fn = chain.fn, gate = sg.flag, value = sg.entry.value }; break end
        end
      end
    end
  end
  return out
end

-- the analysis of a room's script (cached by archive)
function M.of(f, rec)
  if not (rec and rec.field and rec.field.script) then return nil end
  local key = rec.archive or rec.name
  if M.cache[key] ~= nil then return M.cache[key] or nil end
  local okR, bytes = pcall(function() return f.cache:read(rec.field.script) end)
  local an = okR and bytes and select(2, pcall(M.analyze, bytes)) or nil
  M.cache[key] = type(an) == "table" and an or false
  return M.cache[key] or nil
end

local function roomOfRid(f, rid)
  for _, rec in ipairs(f.rooms or {}) do
    if rec.field and rec.field.rid == rid and rec.name == rec.archive then return rec end
  end
  return nil
end

-- Field22's continue (the saved spot is about to be used): EntryKeep - the saved "came from" room / entry back;
-- a save made at the scene-only origin point counts as an origin arrival (a mid-scene warp's save)
function M.onContinue(f, at)
  if not (M.ON and f and type(at) == "table") then return end
  if type(at.prev) == "number" then f.prevRid = at.prev end
  if type(at.entry) == "number" then f.entryIx = at.entry end
  local x, z = tonumber(at.x), tonumber(at.z)
  if x and z and math.abs(x) < M.ORIGIN_R and math.abs(z) < M.ORIGIN_R then f._cs2origin = true end
  f._cs2cont = at -- the spot of this continue (an old save without "prev": SceneChain2 ENTRY's door evidence)
  M.stats.continues = (M.stats.continues or 0) + 1
end

-- FieldScripts:loadRoom, after the VM is made and before the setup runs
function M.onRoomLoad(scripts, rec)
  if not M.ON then return nil end
  local f = scripts and scripts.f
  local flags = scripts and scripts.flags
  if not (f and flags and rec and rec.field) then return nil end
  local origin = f._warp24origin or f._cs2origin
  f._cs2origin = nil
  local cont = f._cs2cont
  f._cs2cont = nil
  f._cs2atOrigin = origin and true or nil -- SceneWatch2 times a stall only after such an arrival
  local an = M.of(f, rec)
  if not an or #an.chains == 0 then return nil end
  M.stats.rooms = M.stats.rooms + 1
  local rid = rec.field.rid
  local plan = M.plan(an, flags, {
    origin = origin, prev = f.prevRid,
    sources = function(x)
      local src = roomOfRid(f, x)
      local san = src and M.of(f, src)
      local list = {}
      for _, w in ipairs(san and san.warps or {}) do if w.rid == rid then list[#list + 1] = w end end
      -- an OLD save (no "came from" kept) continued on the arrival spot of X's door into this room: it came from X
      local at = cont
      if at and src and not at.prev then
        for _, l in ipairs(src.field and src.field.links or {}) do
          local e = l.k == "warp" and l.to == rec.archive and rec.field.entries and rec.field.entries[l.e or 0]
          if e and math.abs((tonumber(at.x) or 1e9) - (e[1] or 0)) < M.DOOR_R and math.abs((tonumber(at.z) or 1e9) - (e[3] or 0)) < M.DOOR_R then
            list[#list + 1] = { door = true, pre = {} }
          end
        end
      end
      return list
    end,
  })
  for _, p in ipairs(plan) do
    if p.rule == "KEEP" then
      for _, fl in ipairs(p.finish) do flags:set(fl, 1) end
      M.stats.finished = M.stats.finished + 1
      say("%s KEEP fn %d: open gates %s finished so the scene's rest (fn %d) runs", tostring(rec.archive), p.fn, table.concat(p.finish, " "), p.cont)
    elseif p.rule == "ENTRY" then
      f.prevRid = p.value
      M.stats.entries = M.stats.entries + 1
      say("%s ENTRY fn %d: gate %d waits for room %d, its warp here happened: the scene plays", tostring(rec.archive), p.fn, p.gate, p.value)
    end
  end
  if #plan > 0 then pcall(function() require("src.colosseum.field.SceneRepair2").backup() end) end
  return plan
end

return M
