-- IS THIS PLAYER BUSY? (online-busy round 1, user bug: "if another player is
-- talking to an NPC or in a cutscene, I can still talk to them and it pulls up
-- the chat / trade / battle menu").
--
-- Every client tells the world when its player is not free to be talked to:
-- a talk / text box, a script or cutscene, a battle, any menu screen, a shop
-- or PC, a door / warp transition. It rides the w_look `busy` field the host
-- already used for trade / battle sessions (WorldClient:setBusy), so an old
-- host ignores it and an old client already shows it.
--
--   WorldBusy.gameBusy(game)          -> busy, why   the 2D games (Gen 1-5)
--   WorldBusy.feed(client, busy, now) -> sent?       debounce + send changes
--   WorldBusy.step(client, game)                     OnlineWorld.tick's line
--
-- The Colosseum runtime has its own predicate (src/colosseum/online/ColoBusy)
-- and feeds the same debouncer.
--
-- DEBOUNCE: going busy is reported after ON_DELAY of being busy, going free
-- after OFF_DELAY of being free -- a one-frame gap between two text boxes, or
-- a door's fade into the next room's arrival script, does not flicker.

local Util = require("src.online.net.Util")

local WorldBusy = {}

WorldBusy.ON_DELAY = 0.08
WorldBusy.OFF_DELAY = 0.35
WorldBusy.stats = { sent = 0, on = 0, off = 0 }

-- the line shown instead of the menu
function WorldBusy.line(name)
  return ("%s is busy right now."):format(tostring(name or "?"))
end

-- debounce `busy` (raw, this frame) and send the settled value on change
function WorldBusy.feed(client, busy, now)
  if not client then return false end
  busy = busy and true or false
  now = now or (client.now and client:now()) or Util.time()
  local d = client._busyDeb
  if not d then
    d = { raw = busy, since = now }
    client._busyDeb = d
  end
  if d.raw ~= busy then d.raw, d.since = busy, now end
  local settled = client.busyWant
  if settled == nil then settled = false end
  if busy ~= settled then
    local wait = busy and WorldBusy.ON_DELAY or WorldBusy.OFF_DELAY
    if now - d.since >= wait then
      local sent = client.setBusy and client:setBusy(busy)
      if sent then
        WorldBusy.stats.sent = WorldBusy.stats.sent + 1
        if busy then WorldBusy.stats.on = WorldBusy.stats.on + 1 else WorldBusy.stats.off = WorldBusy.stats.off + 1 end
      end
      return sent and true or false
    end
  elseif client.state == "in" and (client.busySent or false) ~= settled and client.setBusy then
    -- (a rejoin cleared what the host knows: say it again)
    return client:setBusy(settled) and true or false
  end
  return false
end

-- the 2D games: free = the field is the top screen (or a link room lobby that
-- takes invites), no script runs, no warp transition, the player is there
function WorldBusy.gameBusy(game)
  local ow = game and game.overworld
  if not (ow and ow.map and ow.player) then return true, "no field" end
  local stack = game.stack
  local top = stack and stack.top and stack:top()
  if top and top.acceptsInvites then return false, "lobby" end
  if top ~= ow then
    return true, (type(top) == "table" and (top.kind or top.name or top.isWorldUi and "world ui")) or "screen"
  end
  if ow.transitioning then return true, "transition" end
  local runner = ow.runner
  if runner and runner.isRunning then
    local ok, running = pcall(runner.isRunning, runner)
    if ok and running then return true, "script" end
  end
  -- a hook for game-specific holds (a mod, a port's own cutscene player)
  for _, fn in ipairs(WorldBusy.extra) do
    local ok, b, why = pcall(fn, game, ow)
    if ok and b then return true, why or "extra" end
  end
  return false, nil
end
WorldBusy.extra = {}

-- once a tick from OnlineWorld.tick
function WorldBusy.step(client, game)
  if not (client and client.state == "in") then return end
  local busy, why = WorldBusy.gameBusy(game)
  WorldBusy.lastWhy = why
  WorldBusy.feed(client, busy)
end

return WorldBusy
