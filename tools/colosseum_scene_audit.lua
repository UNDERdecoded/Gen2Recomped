-- cpcoopscene2: SCENE AUDIT over every room script in a Colosseum cache + the COLOSSEUM+ (Heart of Orre) scene code.
-- Run (reads the cache at run time; nothing from the disc is written into the repo):
--   python tools/run_lua_check.py tools/colosseum_scene_audit.lua <cache root .../colosseum> <out.txt> [<plus file list>]
-- <plus file list>: a text file of repo-relative .lua paths (one per line) to scan for online / shared-state reads.
-- Flags per room (field/SceneChain2's analysis of the room's script):
--   CHAIN        an else-if chain of one-shot gates polled by the room (one missed early gate blocks every later one)
--   ENTRY94/180  a chain gate whose scene runs only when the room was entered from room X / by entry X (armed only on
--                the arrival frame: lost by a continue before EntryKeep; a missed one now replays via SceneChain2 ENTRY)
--   CONT         a chain branch that continues a scene in ANOTHER room's flow (calls a room-changing function) behind
--                earlier gates: "blocked" lists the earlier one-shot gates; talk-only ones are finished by KEEP
--   ORIGINWARP   a native 95 into a room's scene-only point (an entry past the target's list: Warp24's origin)
--   ONLINE       (+ code) a scene / quest file reading presence, the world, the co-op state or a remote player
package.path = "./?.lua;" .. package.path
local C = require("src.colosseum.field.SceneChain2")
local root, outPath, plusList = arg[1], arg[2], arg[3]
assert(root and outPath, "usage: colosseum_scene_audit.lua <cache root> <out.txt> [plus list]")
local idx = dofile(root .. "/data/generated/colosseum_index.lua")
local rooms = idx.rooms or idx
local byRid, entries = {}, {}
for _, r in ipairs(rooms) do
  if r.field and r.field.rid and r.name == r.archive then byRid[r.field.rid] = r; entries[r.field.rid] = #(r.field.entries or {}) end
end
local out, counts = {}, { rooms = 0, scripts = 0, chains = 0, entry = 0, cont = 0, blocked = 0, keepable = 0, originWarps = 0, online = 0 }
local function w(s) out[#out + 1] = s end
local function readAll(p) local fh = io.open(p, "rb"); if not fh then return nil end local s = fh:read("*a"); fh:close(); return s end
for _, r in ipairs(rooms) do
  counts.rooms = counts.rooms + 1
  local path = r.field and r.field.script
  local s = path and readAll(root .. "/" .. path)
  if s and r.name == r.archive then
    counts.scripts = counts.scripts + 1
    local okA, an = pcall(C.analyze, s)
    if okA and an then
      local lines = {}
      for _, ch in ipairs(an.chains) do
        counts.chains = counts.chains + 1
        local open = {}
        for gi, g in ipairs(ch.gates) do
          if g.entry then
            counts.entry = counts.entry + 1
            local src = g.entry.kind == 94 and byRid[g.entry.value]
            -- the source room's scripted warps into this room (the flags they set first): SceneChain2 ENTRY's evidence
            local how = "door / EntryKeep only"
            local ss = src and src.field and src.field.script and readAll(root .. "/" .. src.field.script)
            local okS, san = pcall(function() return ss and C.analyze(ss) end)
            for _, wp in ipairs(okS and san and san.warps or {}) do
              if wp.rid == r.field.rid then how = ("scripted warp fn %d after %s: ENTRY replays a missed one"):format(wp.fn, #wp.pre > 0 and table.concat(wp.pre, ",") or "-") end
            end
            lines[#lines + 1] = ("  ENTRY%d fn %d gate %s%d: runs only when %s %s (%s)"):format(g.entry.kind, ch.fn, g.neg and "!" or "", g.flag,
              g.entry.kind == 94 and "came from" or "entered by entry", g.entry.kind == 94 and (src and src.name or tostring(g.entry.value)) or tostring(g.entry.value), how)
          end
          for _, c in ipairs(g.conts) do
            counts.cont = counts.cont + 1
            local ts = {}
            for _, t in ipairs(c.tests) do ts[#ts + 1] = (t.neg and "!" or "") .. t.flag end
            local blk, safe = {}, true
            for k = 1, gi - 1 do
              local e = ch.gates[k]
              if e.neg then blk[#blk + 1] = e.flag .. (e.talkOnly and "" or "*"); if not e.talkOnly then safe = false end end
            end
            if #blk > 0 then counts.blocked = counts.blocked + 1; if safe then counts.keepable = counts.keepable + 1 end end
            lines[#lines + 1] = ("  CONT fn %d gate %s%d -> fn %d [%s]%s"):format(ch.fn, g.neg and "!" or "", g.flag, c.fn, table.concat(ts, ","),
              #blk > 0 and (" blocked by open " .. table.concat(blk, " ") .. (safe and " (KEEP finishes them)" or " (* = not talk-only: watchdog release)")) or "")
          end
        end
      end
      for _, wp in ipairs(an.warps) do
        local n = entries[wp.rid]
        if wp.native == 95 and n and type(wp.entry) == "number" and wp.entry >= n then
          counts.originWarps = counts.originWarps + 1
          lines[#lines + 1] = ("  ORIGINWARP fn %d -> %s (entry %d of %d) after setting %s"):format(wp.fn, byRid[wp.rid] and byRid[wp.rid].name or tostring(wp.rid),
            wp.entry, n, #wp.pre > 0 and table.concat(wp.pre, ",") or "-")
        end
      end
      if #lines > 0 then w(("%s (chains %d)"):format(r.name, #an.chains)); for _, l in ipairs(lines) do w(l) end end
    end
  end
end
if plusList then
  w("COLOSSEUM+ code (online / shared-state reads):")
  local PAT = { "ColoPresence", "ColoWorld", "ColoOnline", "CoopService", "CoopTeam", "ghosts", "ColoCoop", "isIn%(", "peers", "remote" }
  for p in io.lines(plusList) do
    local s = readAll(p)
    if s then
      local hit = {}
      for _, k in ipairs(PAT) do if s:find(k) then hit[#hit + 1] = (k:gsub("%%", "")) end end
      if #hit > 0 then counts.online = counts.online + 1; w(("  ONLINE %s: %s"):format(p, table.concat(hit, " "))) end
    end
  end
end
local fh = assert(io.open(outPath, "wb"))
fh:write(table.concat(out, "\n") .. "\n")
fh:close()
print(("audit: rooms %d scripts %d chains %d entry-gates %d continuations %d blocked %d keepable %d origin-warps %d plus-online %d"):format(
  counts.rooms, counts.scripts, counts.chains, counts.entry, counts.cont, counts.blocked, counts.keepable, counts.originWarps, counts.online))
