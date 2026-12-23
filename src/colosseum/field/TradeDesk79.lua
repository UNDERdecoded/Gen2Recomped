-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- story79: PHENAC'S GBA TRADE DESK -> THE PORT'S ONLINE TRADE; NATIVE 128 (THE PLACE A MENU FLOOR RETURNS TO).
--
-- FROM CODE (start.dol USA, M1_pc_B1 fn 7 at 0x41D-0x4EE):
--   * TRADE (after 15251 and YES) runs   L0 = native 92 ()          this floor (0x800FF56C)
--                                        L1 = native 94 ()          the floor Wes came from (0x8011394C)
--                                        native 128 (L0, L1, 1)
--                                        L2 = native 235 (0)        the save; 1 when saved
--                                        L2 == 1 -> native 198 ()   the trade scene (scene 0x394, floor 916)
--     So 92 / 94 / 128 are NOT a walk to a trade room (round 78's guess): native 128 = 0x801141D8 stores the
--     three values in the transition record 0x80408378 (+0x3C floor, +0x40 floor come from, +0x44 entry as a
--     byte) and clears +0x51 (native 161's pending byte): the place a menu floor (the trade scene, the PC's
--     menu - the common script's function 13 runs 128 then 98) hands back to when it ends. Wes stays in the
--     desk's room; the script goes on after 198 with its goodbye (15256).
--   * native 198 (0x80032564) polls the GBA link in its state 0; with no GBA it shows 17480 and leaves
--     (0x80032078) - field/Link78.tradeScene keeps that offline.
-- PORT:
--   * native 128 keeps the three values on the field (f.ret128) - the port's menus are overlays over the room,
--     so nothing reads them back (the game's return reloads the same room at entry 1: not done, the overlay
--     never left it).
--   * native 198 with a LINK PARTNER CONNECTED (the port's own online link in place of the GBA cable): the
--     Colosseum online layer is up (ColoOnline.current), online is allowed (CO:blocked() nil), no link is open,
--     and Wes is in a world with at least one other player (ColoWorld client "in"). Then the desk opens a
--     TRADE window over the field: the other players by name (+ CANCEL); a pick sends the world's trade invite
--     (CO:invite(pid, name, "trade")) and the port's trade windows (ColoLinkScreens.trade / the disc's trade
--     scene ColoTradeScene) run it as the LINK menu's trade does. The script thread waits until every online
--     window is closed and no link is open, then goes on (its goodbye). One partner only: the invite goes out
--     at once (no pick window). No partner / online off / a link already open: the disc's offline line.
-- RECONSTRUCTED: "a link partner is connected" = a world with another player (the GameCube's GBA cable has no
-- port equivalent); the pick window; the wait (all online windows closed).

local M = {}

M.ON = true
M.WAIT_CAP = 900 -- seconds the desk's thread waits for the online trade before going on
M.stats = { record = 0, online = 0, offline = 0, picks = 0, invites = 0, done = 0 }

local function CO() local ok, C = pcall(require, "src.colosseum.online.ColoOnline"); return ok and C and C.current or nil end
local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end

-- native 128 (floor, from, entry): the transition record's return place
function M.record(f, a)
  local function num(v) return type(v) == "number" and v or tonumber(v) or 0 end
  if f then f.ret128 = { floor = num(a and a[2]), from = num(a and a[3]), entry = num(a and a[4]) % 256 } end
  M.stats.record = M.stats.record + 1
  return 0
end

-- the other players of the world Wes is in: { { pid, name } ... } (sorted by pid), or nil + why
function M.partners(co)
  co = co or CO()
  if not co then return nil, "offline" end
  local okB, blocked = pcall(co.blocked, co)
  if okB and blocked then return nil, "blocked" end
  if co.link then return nil, "busy" end
  local okW, CW = pcall(co.world, co)
  local c = okW and CW and CW.client and CW.client() or nil
  if not (c and c.state == "in" and type(c.members) == "table") then return nil, "no world" end
  local out = {}
  for pid, m in pairs(c.members) do
    if pid ~= c.you then out[#out + 1] = { pid = pid, name = tostring(type(m) == "table" and m.name or pid) } end
  end
  table.sort(out, function(x, y) return tostring(x.pid) < tostring(y.pid) end)
  if #out == 0 then return nil, "alone" end
  return out
end

-- every online window closed and no link: the desk's wait is over
function M.idle(co)
  return co.link == nil and co.waiting == nil and co.linkScreen == nil and #(co.stack or {}) == 0
end

-- the pick window (ColoScreens' list look: rows of names + CANCEL)
function M.pickScreen(list, onPick)
  local U = require("src.ui.online.colosseum.ColoUi")
  local S = require("src.ui.online.colosseum.ColoScreens")
  local self = { kind = "desk79", modal = true, t0 = now(), sel = 1 }
  local function rows()
    local out = {}
    for _, p in ipairs(list) do
      out[#out + 1] = { label = p.name, act = function(co) co:pop(self); onPick(co, p) end }
    end
    out[#out + 1] = { label = "CANCEL", act = function(co) co:pop(self) end }
    return out
  end
  self.rows = rows
  function self.button(_, co, b) S.listButton(self, co, b, rows()) end
  function self.tap(_, co, x, y)
    for _, r in ipairs(self.rects or {}) do
      if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
        if self.sel == r.i then S.listButton(self, co, "a", rows()) else self.sel = r.i end
        return true
      end
    end
    return false
  end
  function self.draw(_, co, ctx)
    local x0, y0, x1 = U.space(ctx)
    local w = math.min(420, x1 - x0 - 40)
    self.rects = U.list(ctx, (640 - w) / 2, math.max(y0 + 20, 60), w, "TRADE", rows(), self.sel, now() - self.t0, { visible = 8 })
  end
  return self
end

-- the desk's native 198 with a partner: true when the online trade took over (done() is called once it ends)
function M.open(f, done)
  if not M.ON then return false end
  local co = CO()
  local list = co and M.partners(co)
  if not list then M.stats.offline = M.stats.offline + 1; return false end
  M.stats.online = M.stats.online + 1
  local job = { f = f, done = done, t0 = now(), seen = false }
  M.job = job
  local function invite(c, p)
    M.stats.invites = M.stats.invites + 1
    local ok = c:invite(p.pid, p.name, "trade")
    if not ok then c:say("The trade invite could not be sent.") end
  end
  if #list == 1 then invite(co, list[1])
  else co:push(M.pickScreen(list, function(c, p) M.stats.picks = M.stats.picks + 1; invite(c, p) end)) end
  M.hook(co)
  return true
end

-- one check a frame (ColoOnline's postUpdate, wrapped on the instance once)
function M.tick(co)
  local job = M.job
  if not job then return end
  local idle = M.idle(co)
  -- a frame with every window closed (the pick cancelled, the invite turned down and its line read, the trade over)
  if idle or now() - job.t0 > M.WAIT_CAP then
    M.job = nil
    M.stats.done = M.stats.done + 1
    pcall(job.done)
  end
end

function M.hook(co)
  if co._desk79 then return end
  co._desk79 = true
  local orig = co.postUpdate
  co.postUpdate = function(self, dt)
    local r = orig(self, dt)
    pcall(M.tick, self)
    return r
  end
end

return M
