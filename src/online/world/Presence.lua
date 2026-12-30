-- REMOTE PLAYERS ON THE MAP (docs/online-design.md 2.8 "Rendering remote
-- players").  Each world member standing on the map this player is on
-- becomes a GHOST: a real `src.world.NPC` wearing that player's own trainer
-- sheet (the sprite id their save already uses -- the same game family, so
-- the same sheet exists here), walked cell to cell by interpolation.
--
-- WHERE A GHOST LIVES, and why nothing in single-player can tell it is there:
--
--   * in `overworld.entities` ONLY -- the draw list -- never in
--     `overworld.npcs`.  `npcs` is what talking, trainers' sight, scripted
--     movement (localId lookups), seam pooling and captureSave walk, so a
--     ghost is never saved, never scripted, never spotted by a trainer and
--     never answers a map script.  `rebuildEntities` keeps "extras" it does
--     not own in place (a mod's spawns live there the same way), and a map
--     change starts `entities` afresh, after which the next tick puts the
--     ghosts back for the new map.
--   * `passable = true`: Collision.occupied (the player's steps, NPC
--     wandering, seam proxies, sight lines) walks straight through it.
--   * no localId, no script, movementType 0: nothing drives it but this file.
--   * pressing A at one goes through OverworldState.remotePlayerSeam, the one
--     anchored hook in OverworldController:interact, set only while a world
--     is open (src/ui/online/GhostInteract.lua answers it).
--
-- The overhead bubbles (emotes in the game's own art, a chat line for a few
-- seconds) and the name tag are drawn by the ghost's own draw, so they go
-- through whatever transform the renderer draws the sprite in (flat GB/GBA,
-- Gen 4/5 billboards, the free cameras).

local P = require("src.online.world.WorldProtocol")
local Util = require("src.online.net.Util")

local Presence = {}

Presence.ghosts = {}       -- pid -> ghost
Presence.ow = nil
Presence.EMOTE_SECONDS = 2.2
Presence.CHAT_SECONDS = 5
Presence.NAME_RANGE = 4    -- cells: the name tag shows within this of the player
Presence.MAX_QUEUE = 4     -- steps buffered before a ghost snaps
Presence.INDEX = 900       -- synthetic object index base (no real map has 900)

local function now() return Util.time() end

-- ------------------------------------------------------------ local player

-- the cell this player is at, or stepping to (sent as soon as the step
-- starts, so the ghost elsewhere starts walking at once)
function Presence.localPos(game, ow)
  local p = ow and ow.player
  if not (p and ow.map and ow.map.id) then return nil end
  -- a screen that is a room of its own (the link rooms' Union Room / Wi-Fi
  -- Plaza lobbies set `presenceRoom`): everyone on it stands in that room,
  -- whatever map their game is on, so invites between them are "near"
  -- (anywhere on the stack: an invite window or the link screen over it is
  -- still in the room)
  local states = game and game.stack and game.stack.states
  for i = #(states or {}), 1, -1 do
    local st = states[i]
    if type(st) == "table" and type(st.presenceRoom) == "string" then
      return { m = st.presenceRoom, x = 0, y = 0, f = "down", mv = "walk", d = 16 }
    end
  end
  local x, y = p.cellX, p.cellY
  if p.moving and p.targetX and p.targetY then x, y = p.targetX, p.targetY end
  local save = game and game.save
  local mv = "walk"
  if p.surfing then mv = "surf"
  elseif save and save.onBike then mv = "bike"
  elseif p.running then mv = "run" end
  local d = tonumber(p.stepFramesCur) or tonumber(p.stepFrames) or 16
  if not p.moving then d = tonumber(p.stepFrames) or 16 end
  return { m = Presence.wireMap(game, ow), x = math.floor(x or 0), y = math.floor(y or 0), -- onlmods2: "<id>~<sig>" (RoomShare)
           f = P.FACINGS[p.facing] and p.facing or "down", mv = mv,
           d = math.max(1, math.min(64, math.floor(d))) }
end

-- onlmods2: this player's map on the wire: "<id>~<sig>", sig = the map's
-- ground in this version's data (RoomShare), so a sister version (Gold /
-- Crystal, HG / SS, B / W ...) shows us only where its map is the same
function Presence.wireMap(game, ow)
  local id = tostring(ow.map.id)
  local maps = game and game.data and game.data.maps
  local def = (maps and (maps[ow.map.id] or maps[id])) or ow.map
  local ok, m = pcall(function() return require("src.online.world.RoomShare").tag(id, def) end)
  return ok and m or id
end

function Presence.localLook(game, ow)
  local p = ow and ow.player
  local look = {}
  if p then
    look.walk = p.walkId
    look.bike = p.bikeId
    look.surf = p.surfId
  end
  local save = game and game.save
  local g = save and save.player and save.player.gender
  if g == "girl" or g == "boy" then look.gender = g end
  -- the chosen online look, when there is one (src/online/world/Avatar.lua)
  local okA, av = pcall(function() return require("src.online.world.Avatar").wire(game) end)
  if okA and av then look.av = av end
  return P.cleanLook(look)
end

-- ------------------------------------------------------------ ghosts

local function spriteKey(data, look, mv)
  local sprites = (data and data.sprites) or {}
  look = look or {}
  -- a peer that chose a look: its sheet, or this game's closest one
  if look.av then
    local okA, k = pcall(require("src.online.world.Avatar").resolve, data, look, mv)
    if okA and k and sprites[k] then return k end
  end
  local want = (mv == "bike" and look.bike) or (mv == "surf" and look.surf) or look.walk
  if want and sprites[want] then return want end
  if look.walk and sprites[look.walk] then return look.walk end
  -- the sheet is from this player's own game family, so it should exist;
  -- if it does not (a modded sheet), wear this game's own hero
  local ow = package.loaded["src.core.Game"] and package.loaded["src.core.Game"].overworld
  local mine = ow and ow.player and ow.player.walkId
  if mine and sprites[mine] then return mine end
  return want or look.walk or "SPRITE_FALLBACK"
end

local function drawOverhead(ghost, npc, camX, camY)
  local data = Presence.data
  local member = ghost.member
  if not member then return end
  local t = now()
  local sprite = npc.sprite
  local tileH = (sprite and sprite.tileH) or 16
  local cx = (npc.px or 0) + 8 - camX
  local head = (npc.py or 0) - camY + 16 - math.max(tileH, 16) - 4
  if tileH >= 32 then head = (npc.py or 0) - camY - 12 end
  local g = love.graphics
  local emote = member.emote
  if emote and t - emote.at < Presence.EMOTE_SECONDS then
    require("src.online.world.EmoteArt").draw(data, emote.e, cx, head)
    return
  end
  local said = ghost.said
  if said and t - said.at < Presence.CHAT_SECONDS then
    Presence.drawBubbleText(said.text, cx, head)
    return
  end
  local ow = ghost.ow or Presence.ow
  local p = ow and ow.player
  local near = p and math.abs((p.cellX or 0) - (npc.cellX or 0)) + math.abs((p.cellY or 0) - (npc.cellY or 0))
           <= Presence.NAME_RANGE
  if near then
    Presence.drawTag((member.name or "?") .. (member.v and "+" or ""), cx, head, member.busy) -- priv1: + = the Link Hub verified this name
  end
  -- onlinebusy1: a busy player (talking, a scene, a battle, a menu) wears a
  -- small "..." mark over the head, near or far
  if member.busy then Presence.drawBusyMark(cx, near and (head - Presence.tagHeight() - 1) or head) end
  g.setColor(1, 1, 1, 1)
end

-- text in the game's own font when it has one
local function textWidth(text)
  local okF, Font = pcall(require, "src.render.Font")
  if okF and Font and Font.width then
    local ok, w = pcall(Font.width, text)
    if ok and w then return w, Font end
  end
  return love.graphics.getFont():getWidth(text), nil
end

local function textHeight(Font)
  if Font and Font.glyphHeight then
    local ok, h = pcall(Font.glyphHeight)
    if ok and tonumber(h) then return tonumber(h) end
  end
  return love.graphics.getFont():getHeight()
end

local function drawText(Font, text, x, y)
  if Font then
    local ok = pcall(Font.draw, text, math.floor(x), math.floor(y))
    if ok then return end
  end
  love.graphics.setColor(0, 0, 0, 1)
  love.graphics.print(text, math.floor(x), math.floor(y))
end

-- the longest line a head bubble shows; the whole line is in the chat log
Presence.BUBBLE_CHARS = 12

function Presence.drawTag(name, cx, bottom, busy)
  local g = love.graphics
  local w, Font = textWidth(name)
  local h = textHeight(Font) + 2
  local x, y = math.floor(cx - w / 2 - 2), math.floor(bottom - h)
  -- busy (onlinebusy1): a grey tag, its name dimmed
  if busy then g.setColor(0.55, 0.55, 0.55, 0.85) else g.setColor(1, 1, 1, 0.78) end
  g.rectangle("fill", x, y, w + 4, h)
  g.setColor(1, 1, 1, 1)
  drawText(Font, name, x + 2, y + 1)
  if busy then
    g.setColor(0.55, 0.55, 0.55, 0.45)
    g.rectangle("fill", x, y, w + 4, h)
  end
  g.setColor(1, 1, 1, 1)
end

function Presence.tagHeight()
  local _, Font = textWidth("A")
  return textHeight(Font) + 2
end

-- the busy mark: a small grey pill with three dots, bottom at `bottom`
function Presence.drawBusyMark(cx, bottom)
  local g = love.graphics
  local w, h = 13, 6
  local x, y = math.floor(cx - w / 2), math.floor(bottom - h - 1)
  g.setColor(0.25, 0.25, 0.25, 0.9)
  g.rectangle("fill", x - 1, y - 1, w + 2, h + 2, 2, 2)
  g.setColor(0.85, 0.85, 0.85, 1)
  g.rectangle("fill", x, y, w, h, 2, 2)
  g.setColor(0.2, 0.2, 0.2, 1)
  for i = 0, 2 do g.rectangle("fill", x + 2 + i * 4, y + 2, 2, 2) end
  g.setColor(1, 1, 1, 1)
end

function Presence.drawBubbleText(text, cx, bottom)
  local g = love.graphics
  local chars = P.utf8chars(text)
  if #chars > Presence.BUBBLE_CHARS then
    text = table.concat(chars, "", 1, Presence.BUBBLE_CHARS - 2) .. ".."
  end
  local w, Font = textWidth(text)
  local h = textHeight(Font) + 4
  local x, y = math.floor(cx - w / 2 - 3), math.floor(bottom - h - 3)
  g.setColor(1, 1, 1, 1)
  g.rectangle("fill", x, y, w + 6, h, 2, 2)
  g.polygon("fill", cx - 3, y + h - 1, cx + 3, y + h - 1, cx, y + h + 3)
  g.setColor(0, 0, 0, 1)
  g.setLineWidth(1)
  g.rectangle("line", x + 0.5, y + 0.5, w + 5, h - 1, 2, 2)
  g.setColor(1, 1, 1, 1)
  drawText(Font, text, x + 3, y + 2)
  g.setColor(1, 1, 1, 1)
end

local function makeGhost(game, ow, pid, member)
  local NPC = require("src.world.NPC")
  local pos = member.pos
  local key = spriteKey(game.data, member.look, pos.mv)
  local ok, npc = pcall(NPC.new, game.data, ow.map.id, {
    index = Presence.INDEX + pid, sprite = key, x = pos.x, y = pos.y,
    movementType = 0, direction = 1, remotePlayer = true,
  })
  if not ok or not npc then return nil end
  npc.id = "remote_player_" .. tostring(pid)
  Presence.dress(npc, member.look)
  npc.remote = true
  npc.remotePlayer = pid
  npc.passable = true
  npc.frozen = true
  npc.facing = pos.f or "down"
  npc.moving = false
  npc.progress = 0
  local ghost = { pid = pid, npc = npc, member = member, key = key, queue = {},
                  tint = Presence.tintSig(member.look) }
  -- the overhead art rides the sprite's own draw (and so its transform)
  local baseDraw = NPC.draw
  npc.draw = function(self, camX, camY)
    baseDraw(self, camX, camY)
    -- onlmods7: in the flat field view the overhead art waits for the end of the world pass (over the
    -- scenery: a truck / roof / tree in front no longer hides the name tag); other views draw it here
    local q = Presence.overQueue
    if q then q[#q + 1] = { ghost, self, camX, camY } love.graphics.setColor(1, 1, 1, 1) return end
    local okO, err = pcall(drawOverhead, ghost, self, camX, camY)
    if not okO and not Presence.warned then
      Presence.warned = true
      require("src.core.Logger").warn("world: overhead draw failed: %s", tostring(err))
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
  return ghost
end

-- onlmods7: OVERHEAD ART ABOVE THE SCENERY. A ghost's name tag / chat bubble / emote / busy mark rode the
-- sprite's own z-sorted draw, so anything drawn after it -- a taller object event in front (Littleroot's moving
-- truck), the map's top layer (roofs, tree tops) -- covered the tag. Like the cartridge's own overlays (the "!"
-- over a trainer, the name window) they now always draw on top of the field, under the UI: the flat world pass
-- opens the queue (beginOverhead), every ghost draw adds to it, and the end of the pass draws it (flushOverhead).
-- Views that place sprites inside their own transform (tilt billboards, free cameras, pipeline mods) never open
-- it and keep drawing in place. resetOverhead (top of every world pass) drops a queue a failed frame left open.
Presence.overQueue = nil
function Presence.resetOverhead() Presence.overQueue = nil end
function Presence.beginOverhead() Presence.overQueue = {} end
function Presence.flushOverhead()
  local q = Presence.overQueue
  Presence.overQueue = nil
  for _, it in ipairs(q or {}) do
    local okO, err = pcall(drawOverhead, it[1], it[2], it[3], it[4])
    if not okO and not Presence.warned then
      Presence.warned = true
      require("src.core.Logger").warn("world: overhead draw failed: %s", tostring(err))
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  return q and #q or 0
end

local function inList(list, e)
  for _, x in ipairs(list or {}) do if x == e then return true end end
  return false
end

local function removeFrom(list, e)
  if not list then return end
  for i = #list, 1, -1 do if list[i] == e then table.remove(list, i) end end
end

local function dropGhost(ow, pid)
  local g = Presence.ghosts[pid]
  if not g then return end
  Presence.ghosts[pid] = nil
  if ow then
    removeFrom(ow.entities, g.npc)
    removeFrom(ow.npcs, g.npc)   -- never there; belt and braces
  end
end

function Presence.clear(ow)
  ow = ow or Presence.ow
  for pid in pairs(Presence.ghosts) do dropGhost(ow, pid) end
  Presence.ghosts = {}
end

-- MOTION (onlinebusy1, user report "other players' walking looks choppy").
-- A ghost walks cell to cell at the sender's own step length (`d` frames),
-- driven by its own clock, not by packet arrival:
--   * every new cell is queued with a due time DELAY after it arrived (a
--     small playout buffer), and an idle ghost starts walking only then, so
--     the next cell is normally in before the current step ends;
--   * a step that ends with the next cell queued flows straight into it
--     (the leftover time carries over: no stand frame between steps);
--   * the pace adapts: a backlog walks faster; a lost step is bridged by one
--     guessed step (`predict`, below); a gap of more than SNAP cells (a warp,
--     a long loss) snaps;
--   * the walk cycle alternates feet every step (stepFlip), as NPC:update does.
-- Presence.SMOOTH = false restores the round-1 motion (for before / after
-- measurements).
Presence.SMOOTH = true
Presence.DELAY = 0.10        -- seconds of playout buffer
Presence.STRETCH = 1.0       -- the last queued step (1 = none: a gap is bridged by `predict`)
Presence.SNAP = 8            -- cells: further than this jumps
Presence.PREDICT_FRESH = 0.70  -- a packet this recent may be followed by a guessed step
Presence.PREDICT_HOLD = 0.6    -- a guessed step nobody confirms walks back after this

local function stepDuration(g, nextCell)
  local frames = (nextCell and nextCell.d) or 16
  local dur = math.max(2, frames) / 60
  if not Presence.SMOOTH then
    if #g.queue > 0 then dur = dur * 0.6 end
    return dur
  end
  local n = #g.queue           -- cells still waiting after this one
  if n == 0 then
    dur = dur * Presence.STRETCH
  elseif n >= 2 then
    dur = dur * math.max(0.5, 1 - 0.15 * (n - 1))
  end
  return dur
end

-- start the step at the head of the queue (at time `t0`)
local function startStep(g, t0)
  local nextCell = table.remove(g.queue, 1)
  if not nextCell then return end
  local npc = g.npc
  local dx, dy = nextCell.x - npc.cellX, nextCell.y - npc.cellY
  if dx > 0 then npc.facing = "right" elseif dx < 0 then npc.facing = "left"
  elseif dy > 0 then npc.facing = "down" elseif dy < 0 then npc.facing = "up" end
  npc.targetX, npc.targetY = nextCell.x, nextCell.y
  npc.moving = true
  npc.progress = 0
  g.dirs = g.dirs or {}
  table.insert(g.dirs, 1, { (dx > 0 and 1) or (dx < 0 and -1) or 0, (dy > 0 and 1) or (dy < 0 and -1) or 0 })
  g.dirs[3] = nil
  g.stepAt = t0
  g.stepDur = stepDuration(g, nextCell)
end

local function land(g)
  local npc = g.npc
  npc.cellX, npc.cellY = npc.targetX or npc.cellX, npc.targetY or npc.cellY
  npc.px, npc.py = npc.cellX * 16, npc.cellY * 16
  npc.targetX, npc.targetY = nil, nil
  npc.moving = false
  npc.progress = 0
  if Presence.SMOOTH then npc.stepFlip = not npc.stepFlip end
end

local function snap(g, pos)
  local npc = g.npc
  g.queue = {}
  npc.cellX, npc.cellY = pos.x, pos.y
  npc.px, npc.py = pos.x * 16, pos.y * 16
  npc.targetX, npc.targetY = nil, nil
  npc.moving = false
  npc.facing = pos.f or npc.facing
end

-- A PACKET GAP (a lost step on the unreliable channel): a ghost that walked
-- its last two steps the same way and has heard nothing that says "stopped"
-- takes ONE more step that way (`predicted`) instead of standing; the next
-- real cell continues from there, and a guess nobody confirms walks back.
-- Only for a sender seen sending the settle repeat (WorldClient:setPosition),
-- so an older build's stops are never overshot.
local function notePacket(g, pos, t)
  if not (Presence.SMOOTH and pos.s and pos.s ~= g.lastS) then return end
  local lp = g.lastPos
  if g.lastS and lp and lp.x == pos.x and lp.y == pos.y then
    g.sawSettle = true
    g.settled = { x = pos.x, y = pos.y }
  else
    g.settled = nil
  end
  g.lastS, g.lastPos, g.heard, g.lastD = pos.s, { x = pos.x, y = pos.y }, t, pos.d
  g.guess = nil
end

local function predict(g, t)
  local npc = g.npc
  local lp = g.lastPos
  if not (Presence.SMOOTH and g.sawSettle and lp and g.heard and t - g.heard < Presence.PREDICT_FRESH) then return false end
  if g.guess or (g.settled and g.settled.x == npc.cellX and g.settled.y == npc.cellY) then return false end
  if not (lp.x == npc.cellX and lp.y == npc.cellY) then return false end
  local d1, d2 = g.dirs and g.dirs[1], g.dirs and g.dirs[2]
  if not (d1 and d2 and d1[1] == d2[1] and d1[2] == d2[2]) then return false end
  g.queue[1] = { x = npc.cellX + d1[1], y = npc.cellY + d1[2], d = g.lastD, due = t, predicted = true }
  g.guess = { x = npc.cellX, y = npc.cellY, at = t }
  Presence.stats.predicted = Presence.stats.predicted + 1
  return true
end
Presence.stats = { predicted = 0, walkedBack = 0 }

local function steer(g, pos, t)
  notePacket(g, pos, t)
  local npc = g.npc
  local last = g.queue[#g.queue] or (npc.moving and { x = npc.targetX, y = npc.targetY })
                or { x = npc.cellX, y = npc.cellY }
  if pos.x ~= last.x or pos.y ~= last.y then
    local dist = math.abs(pos.x - last.x) + math.abs(pos.y - last.y)
    if Presence.SMOOTH then
      if dist > Presence.SNAP or #g.queue + dist > Presence.SNAP then
        snap(g, pos)
        return
      end
    elseif dist > 3 or #g.queue + dist > Presence.MAX_QUEUE then
      snap(g, pos)
      return
    end
    -- walk the gap one cell at a time: x first, then y
    local due = t + (Presence.SMOOTH and Presence.DELAY or 0)
    local x, y = last.x, last.y
    while x ~= pos.x do
      x = x + (pos.x > x and 1 or -1)
      g.queue[#g.queue + 1] = { x = x, y = y, d = pos.d, due = due }
    end
    while y ~= pos.y do
      y = y + (pos.y > y and 1 or -1)
      g.queue[#g.queue + 1] = { x = x, y = y, d = pos.d, due = due }
    end
  end
  if not npc.moving and #g.queue == 0 then npc.facing = pos.f or npc.facing end
  if not Presence.SMOOTH and not npc.moving and g.queue[1] then startStep(g, t) end
end

local function animate(g, t)
  local npc = g.npc
  if not npc.moving then
    -- a guessed step nobody confirmed: back to the last cell heard
    local gs = g.guess
    if gs and not g.queue[1] and t - gs.at > Presence.PREDICT_HOLD and (npc.cellX ~= gs.x or npc.cellY ~= gs.y) then
      g.queue[1] = { x = gs.x, y = gs.y, d = g.lastD, due = t }
      g.guess = nil
      Presence.stats.walkedBack = Presence.stats.walkedBack + 1
    end
    -- an idle ghost starts once the head cell has waited out the buffer
    local head = g.queue[1]
    if head and t >= (head.due or t) then startStep(g, t) end
    if not npc.moving then return end
  end
  local frac = (t - (g.stepAt or t)) / (g.stepDur or 0.27)
  if frac >= 1 then
    local ended = (g.stepAt or t) + (g.stepDur or 0)
    land(g)
    if g.queue[1] then
      -- straight into the next step; the time past the end carries over
      startStep(g, Presence.SMOOTH and math.max(ended, t - (g.stepDur or 0.27)) or t)
      frac = (t - g.stepAt) / g.stepDur
      if frac >= 1 or not Presence.SMOOTH then return end
    elseif predict(g, t) then
      startStep(g, math.max(ended, t - (g.stepDur or 0.27)))
      frac = (t - g.stepAt) / g.stepDur
      if frac >= 1 then return end
    else
      if g.member and g.member.pos then npc.facing = g.member.pos.f or npc.facing end
      return
    end
  end
  if frac < 0 then frac = 0 end
  local fx, fy = npc.cellX * 16, npc.cellY * 16
  local tx, ty = (npc.targetX or npc.cellX) * 16, (npc.targetY or npc.cellY) * 16
  npc.px = math.floor(fx + (tx - fx) * frac + 0.5)
  npc.py = math.floor(fy + (ty - fy) * frac + 0.5)
  npc.progress = math.floor(frac * 16)
end

local function refreshSprite(game, g, mv)
  local key = spriteKey(game.data, g.member.look, mv)
  local tint = Presence.tintSig(g.member.look)
  if key ~= g.key or tint ~= g.tint then
    local okS, SpriteRenderer = pcall(require, "src.render.SpriteRenderer")
    local def = game.data.sprites and game.data.sprites[key]
    if okS and def then
      g.npc.sprite = SpriteRenderer.new(def, g.npc.id)
      Presence.dress(g.npc, g.member.look)
      g.key = key
      g.tint = tint
    end
  end
end

-- one tick: publish this player, bring the ghosts in line with the roster
function Presence.update(client, game)
  local ow = game and game.overworld
  if ow ~= Presence.ow then
    Presence.clear(Presence.ow)
    Presence.ow = ow
  end
  Presence.data = game and game.data
  if not (ow and ow.map and ow.player and client and client.state == "in") then
    if Presence.ow then Presence.clear(Presence.ow) end
    return
  end
  local t = now()
  -- publish
  local pos = Presence.localPos(game, ow)
  if pos then client:setPosition(pos) end
  local look = Presence.localLook(game, ow)
  local lk = (look.walk or "") .. "|" .. (look.bike or "") .. "|" .. (look.surf or "")
             .. "|" .. require("src.online.world.Avatar").signature(look.av)
  if Presence.lastLook ~= lk then
    if Presence.lastLook ~= nil then client:setLook(look) end
    Presence.lastLook = lk
  end
  -- what was said lately, per speaker, for the bubbles
  for _, e in ipairs(client.log:recent(8, t, Presence.CHAT_SECONDS)) do
    if e.kind == "chat" and e.pid and Presence.ghosts[e.pid] then
      local g = Presence.ghosts[e.pid]
      if not g.said or g.said.seq < e.seq then g.said = { text = e.text, at = e.t or t, seq = e.seq } end
    end
  end
  -- ghosts
  local mapId = Presence.wireMap(game, ow) -- onlmods2: our "<id>~<sig>"
  local same = require("src.online.world.RoomShare").same -- onlmods2: a sister version's player only where its map is ours
  for pid, g in pairs(Presence.ghosts) do
    local m = client.members[pid]
    if not m or not m.pos or not same(m.pos.m, mapId) then dropGhost(ow, pid) end -- onlmods2
  end
  ow.entities = ow.entities or {}
  for pid, m in pairs(client.members) do
    if pid ~= client.you and m.pos and same(m.pos.m, mapId) then -- onlmods2
      local g = Presence.ghosts[pid]
      if not g then
        g = makeGhost(game, ow, pid, m)
        Presence.ghosts[pid] = g
      end
      if g then
        g.member = m
        refreshSprite(game, g, m.pos.mv)
        steer(g, m.pos, t)
        animate(g, t)
        if not inList(ow.entities, g.npc) then table.insert(ow.entities, g.npc) end
      end
    end
  end
  local OW = package.loaded["src.world.OverworldController"]
  if OW then OW.remotePlayerSeam = Presence.seam end
end

-- the ghost at a cell (where it stands, or the cell it is stepping into)
function Presence.ghostAt(cx, cy)
  for pid, g in pairs(Presence.ghosts) do
    local npc = g.npc
    if not npc.hidden and ((npc.cellX == cx and npc.cellY == cy)
       or (npc.targetX == cx and npc.targetY == cy)) then
      return pid, g
    end
  end
  return nil
end

-- OverworldController:interact's remote-player seam: true when it answered
function Presence.seam(ow, fx, fy)
  local pid, g = Presence.ghostAt(fx, fy)
  if not pid then return false end
  local okG, Game = pcall(require, "src.core.Game")
  if not okG then return false end
  -- the ghost turns to face the player, as a person you walk up to would
  local p = ow and ow.player
  if p and not g.npc.moving and g.npc.facePlayer then pcall(g.npc.facePlayer, g.npc, p) end
  local ok, err = pcall(function()
    require("src.ui.online.GhostInteract").open(Game, pid)
  end)
  if not ok then
    require("src.core.Logger").warn("world: interact failed: %s", tostring(err))
    return false
  end
  return true
end

-- the chosen colour on a ghost's sheet (Avatar.dress: an instance copy, no
-- shader, so the Gen 4/5 billboard depth pass is untouched)
function Presence.tintSig(look)
  local Avatar = require("src.online.world.Avatar")
  return Avatar.paintSig(Avatar.tintOf(look))
end

function Presence.dress(npc, look)
  local t = require("src.online.world.Avatar").tintOf(look)
  if not (t and npc and npc.sprite) then return end
  local ok, err = pcall(require("src.online.world.Avatar").dress, npc.sprite, t)
  if not ok and not Presence.warnedTint then
    Presence.warnedTint = true
    require("src.core.Logger").warn("world: tint failed: %s", tostring(err))
  end
end
Presence.refreshGhostSprite = refreshSprite

-- the same ghost for a link room's other player (src/online/LinkRoomPeer.lua):
-- no world, one member; never in Presence.ghosts, so no world seam answers it
function Presence.makeRoomGhost(game, ow, pid, member)
  local g = makeGhost(game, ow, pid, member)
  if g then g.ow = ow end
  return g
end
Presence.steerGhost = steer
Presence.animateGhost = animate

-- leaving the world: everything off the map, the seam unhooked
function Presence.shutdown()
  Presence.clear(Presence.ow)
  Presence.ow = nil
  Presence.lastLook = nil
  local OW = package.loaded["src.world.OverworldController"]
  if OW and OW.remotePlayerSeam == Presence.seam then OW.remotePlayerSeam = nil end
end

return Presence
