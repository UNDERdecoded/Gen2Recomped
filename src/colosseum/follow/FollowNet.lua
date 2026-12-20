-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WALKING POKeMON ONLINE (FOLLOW round 1): THE FOLLOWER IS PART OF THE PLAYER'S PRESENCE in a world / room.
--
-- On the wire: the world protocol keeps a look's `av.s` (Avatar.clean: <= 64 characters of [%w_-:]) and drops any
-- key it does not know - so the follower rides INSIDE that key as one more segment, the way round 2's BOTTOM / SHOES
-- colours and round 9's ":plus" tag do:
--     av.s = "c<row>[:b..][:f..]:k<species>-<bits>[:plus]"     bits: 1 shiny, 2 Shadow, 4 in its ball (hidden)
-- species = the game's own species index (every player's disc numbers them the same). An OLD viewer reads only
-- "^c(%d+)" and its own ":b / :f" parts (ColoLookParts.decodeKey) - the ":k" segment is ignored; ":plus" stays the
-- last segment (ColoPlus9.isPlusMember). A key that would pass 64 characters drops the segment (no follower shown).
-- The look is re-sent (ColoWorld.setLook -> w_look) when the follower changes (lead swap, in / out of its ball),
-- at most every SEND_GAP s.
-- Seen: each member standing in the room (ColoWorld.membersIn) whose ghost (online/ColoPresence) is there gets a
-- follower built from the same disc model with the same generated walk (follow/Follow.build), trailing the ghost's
-- own path (Follow.stepFollower), drawn in the field's 3D pass (Follow.draw3d).

local N = {}
N.SEND_GAP = 1.5
N.MAX_KEY = 64
N.stats = { sent = 0, injected = 0, dropped = 0, ghosts = 0, built = 0 }
N.ghosts = {}        -- pid -> { fo, key }
N.body, N.hidden = nil, false

-- ---- the segment (pure) ---------------------------------------------------------------------------
function N.encode(species, shiny, shadow, hidden)
  species = tonumber(species)
  if not species or species < 1 or species > 2047 then return nil end
  local bits = (shiny and 1 or 0) + (shadow and 2 or 0) + (hidden and 4 or 0)
  return (":k%d-%d"):format(math.floor(species), bits)
end

function N.decode(s)
  if type(s) ~= "string" then return nil end
  local sp, bits = s:match(":k(%d+)%-(%d+)")
  sp, bits = tonumber(sp), tonumber(bits)
  if not (sp and bits) or sp < 1 or sp > 2047 or bits > 7 then return nil end
  return { species = sp, shiny = bits % 2 == 1, shadow = math.floor(bits / 2) % 2 == 1, hidden = math.floor(bits / 4) % 2 == 1 }
end

-- put the segment into a key (before a trailing ":plus"); seg nil removes it; nil when it would not fit
function N.inject(s, seg)
  if type(s) ~= "string" then return s end
  s = s:gsub(":k%d+%-%d+", "")
  if not seg then return s end
  local tail = ""
  local okP, P9 = pcall(require, "src.colosseum.online.ColoPlus9")
  local tag = okP and P9.LOOK_TAG or ":plus"
  if s:sub(-#tag) == tag then s, tail = s:sub(1, -#tag - 1), tag end
  local out = s .. seg .. tail
  if #out > N.MAX_KEY then N.stats.dropped = N.stats.dropped + 1; return s .. tail end
  return out
end

-- the player's own follower (Follow.tick tells us)
function N.mine(body) if body ~= N.body then N.body = body; N.dirty = true end end
function N.mineHidden(h) h = h == true; if h ~= N.hidden then N.hidden = h; N.dirty = true end end
function N.segment()
  local b = N.body
  if not b then return nil end
  return N.encode(b.species, b.shiny, b.shadow, N.hidden)
end

-- ---- install: the look carries the segment -----------------------------------------------------------
function N.install()
  if N.installed then return end
  local okL, L = pcall(require, "src.colosseum.online.ColoLook")
  if not (okL and L and L.wire) then return end
  N.installed = true
  local oWire = L.wire
  L.wire = function(...)
    local look = oWire(...)
    if type(look) == "table" and type(look.av) == "table" and type(look.av.s) == "string" then
      local ok, s2 = pcall(N.inject, look.av.s, N.segment())
      if ok and s2 then look.av.s = s2; N.stats.injected = N.stats.injected + 1 end
    end
    return look
  end
end

-- the look went stale: re-send it (rate limited) while in a world
function N.push(dt)
  N.wait = (N.wait or 0) - (dt or 0)
  if not N.dirty or N.wait > 0 then return end
  local CW = package.loaded["src.colosseum.online.ColoWorld"]
  local c = CW and CW.client and CW.client()
  if not (c and c.state == "in") then N.dirty = false; return end
  local okL, L = pcall(require, "src.colosseum.online.ColoLook")
  if not okL then return end
  local ok = pcall(function() CW.setLook(L.wire()) end)
  if ok then N.stats.sent = N.stats.sent + 1 end
  N.dirty, N.wait = false, N.SEND_GAP
end

-- ---- other players' followers ---------------------------------------------------------------------------
function N.tick(f, dt)
  local F = require("src.colosseum.follow.Follow")
  pcall(N.push, dt)
  local CW = package.loaded["src.colosseum.online.ColoWorld"]
  local Pr = package.loaded["src.colosseum.online.ColoPresence"]
  local c = CW and CW.client and CW.client()
  if not (c and c.state == "in" and Pr and f and f.player) or F.optionValue() == "off" then N.ghosts = {}; return end
  local okR, room = pcall(function() return require("src.colosseum.online.ColoPos").roomOf(f) end)
  local members = (okR and room) and CW.membersIn(room) or {}
  local ghosts = Pr.ghosts(f)
  if N.models ~= f.models then N.ghosts, N.models = {}, f.models end
  local seen = {}
  for pid, m in pairs(members) do
    local av = type(m.look) == "table" and m.look.av
    local seg = type(av) == "table" and N.decode(av.s) or nil
    local gh = ghosts[pid]
    if seg and gh and gh.actor then
      seen[pid] = true
      local key = ("%d:%s:%s"):format(seg.species, seg.shiny and "s" or "-", seg.shadow and "d" or "-")
      local e = N.ghosts[pid]
      if not e or e.key ~= key then
        e = { key = key, fo = { trail = {} } }
        N.ghosts[pid] = e
        e.fake = { species = seg.species, pid = 0, shiny = seg.shiny, shadow = seg.shadow and 1 or nil, name = "" }
      end
      if not e.fo.body and e.fake then
        -- FOLLOW r2: the model loads in the background (follow/FollowLoad), built once it is in
        local Load = require("src.colosseum.follow.FollowLoad")
        local okR, rec = pcall(F.recFor, f, e.fake)
        if okR and rec and not Load.ready(f, rec) and not F.SYNC_LOAD then Load.request(f, rec)
        else
          local okB, body = pcall(F.build, f, e.fake)
          e.fo.body = okB and body or nil
          e.fake = nil
          N.stats.built = N.stats.built + 1
        end
      end
      local fo = e.fo
      local a = gh.actor
      fo.visible = not seg.hidden and fo.body ~= nil
      if fo.visible then
        local lsp = 0
        if e.lx then lsp = math.sqrt((a.x - e.lx) ^ 2 + (a.z - e.lz) ^ 2) / math.max(1e-3, dt) end
        e.lx, e.lz = a.x, a.z
        local gap = F.gapFor(fo.body, false)
        local moved = F.stepFollower(f, fo, a.x, a.y, a.z, a.facing, gap, dt, lsp)
        fo.appear = math.min(1, (fo.appear or 0) + dt / 0.3)
        F.animate(fo, dt, moved)
      else
        fo.x = nil
        fo.trail = {}
      end
    end
  end
  for pid in pairs(N.ghosts) do if not seen[pid] then N.ghosts[pid] = nil end end
  local n = 0
  for _ in pairs(N.ghosts) do n = n + 1 end
  N.stats.ghosts = n
end

function N.draw3d(f, vp, view, opts)
  local F = require("src.colosseum.follow.Follow")
  for _, e in pairs(N.ghosts) do
    if e.fo.visible and e.fo.body then
      local ok = pcall(F.drawFollower, f, e.fo, vp, view, opts)
      if ok then F.stats.ghostDraws = F.stats.ghostDraws + 1 end
    end
  end
end

return N
