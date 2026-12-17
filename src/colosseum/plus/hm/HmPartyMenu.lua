-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8 (user feedback 2026-12-16): FIELD MOVES FROM THE POKeMON MENU, as in the other
-- games. In a + run, picking a party POKeMON that knows field moves (FLY, SURF, FLASH, ROCK SMASH,
-- STRENGTH, DIVE, DEFOG, ROCK CLIMB - the HM list's moves) shows them as extra rows ABOVE the game's
-- own action window (SUMMARY / SWITCH / ITEM / CANCEL): a second copy of the same window (window 0x6B,
-- the game's sprites), its rows labelled with the move names; the cursor starts on the first field move.
-- Choosing one closes the menu and uses the move from where Wes stands:
--   FLY          outdoors only (hm/HmFly.outdoors: disc *_out rooms, road segments, + rooms with
--                `outdoors = true`); indoors the game's message box says it can't be used here
--   SURF / ROCK SMASH / STRENGTH / DIVE   the obstacle in front of Wes (or under him: DIVE), else "can't"
--   FLASH        a dark room not lit yet, else "can't"
--   DEFOG / ROCK CLIMB   not built yet: "can't"
-- Everything is wrapped from here over field/FieldBag + FieldPartyActions (no shared-file edit); outside a
-- + run nothing changes.

local M = {}
M.stats = { shown = 0, used = 0, refused = 0 }

local function session()
  local ok, Boot = pcall(require, "src.colosseum.plus.PlusBoot")
  return ok and Boot.active or nil
end

-- pure: the field moves member knows, in HM (badge) order: { hm defs }
function M.movesOf(hms, member)
  local out = {}
  for _, h in ipairs(hms or {}) do
    for _, mv in ipairs(member and member.moves or {}) do
      local id = type(mv) == "table" and mv.id or mv
      if id == h.move then out[#out + 1] = h; break end
    end
  end
  return out
end

-- the title text of an HM
local function title(s, h)
  local ok, HO = pcall(require, "src.colosseum.plus.hm.HmObstacles")
  if ok then return HO.hmTitleOf(s.watcher.content, h) end
  return h.id:upper()
end

-- use field move h of member (the menu already closed)
function M.use(s, f, h, member)
  M.stats.used = M.stats.used + 1
  local HO = require("src.colosseum.plus.hm.HmObstacles")
  local can = function(key, v)
    M.stats.refused = M.stats.refused + 1
    s.runner:start("hm.menu_cant", { interactive = true, fn = function(p) p.say(key or "hm.cant_here", v) end })
  end
  if h.id == "fly" then
    local Fly = require("src.colosseum.plus.hm.HmFly")
    if not Fly.outdoors(f.rec) then return can("hm.cant_here") end
    return Fly.trigger(s, { fromMenu = true })
  end
  if h.id == "flash" then
    local st = HO.state
    if st and st.f == f and st.dark and not st.dark.lit then HO.offerFlash(s, f, st); return true end
    return can("hm.cant_here")
  end
  if h.id == "surf" or h.id == "rock_smash" or h.id == "strength" or h.id == "dive" then
    local Surf = require("src.colosseum.plus.hm.HmSurf")
    local st = HO.state
    local want = { surf = "water", rock_smash = "crack", strength = "boulder", dive = "deep" }
    if st and st.f == f then
      if h.id == "dive" and Surf.surfing(f) and Surf.deepAt(Surf.waterDefs(st), f.player.x, f.player.z) then return HO.pressA(s) end
      local o = HO.facing(st, f.player)
      if o and o.kind == want[h.id] and not (h.id == "surf" and Surf.surfing(f)) then return HO.pressA(s) end
    end
    return can("hm.cant_here")
  end
  return can("hm.cant_here")
end

function M.install()
  if M.installed then return true end
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  local okP, PA = pcall(require, "src.colosseum.field.FieldPartyActions")
  if not (okB and okP and type(B) == "table" and B.keypressed and B.draw) then return false end
  M.installed = true
  local oKey, oDraw = B.keypressed, B.draw
  local A = { ["return"] = true, space = true, z = true, kpenter = true }
  local Bk = { escape = true, backspace = true, x = true }

  -- the field moves of the action window's member (nil outside a + run)
  local function fieldMoves(self, u)
    local s = session()
    if not (s and u and u.kind == "partyAction") then return nil end
    local party = self:party()
    local m = party[u.mon]
    local list = M.movesOf(s.watcher.content.hms, m)
    if #list == 0 then return nil end
    return list, s, m
  end

  function B:keypressed(key)
    local u = self.ui
    local before = u and u.kind
    if u and u.kind == "partyAction" and u.plusMoves then
      local list = u.plusMoves
      if require("src.colosseum.front.PlusMenu12").moveKey(self, u, key, list) then return true end -- front r12: field moves + the game's rows as one list (keys, W / S, pad), wrap, move sound
      if u.fm then
        if Bk[key] then u.fm = nil; return oKey(self, key) end
        if A[key] then
          local h, s = list[u.fm], session()
          local party = self:party()
          local m = party[u.mon]
          self:close()
          if s then pcall(M.use, s, self.f, h, m) end
          return true
        end
        return true
      end
    end
    local r = oKey(self, key)
    local nu = self.ui
    -- the action window just opened: the member's field moves above it, the cursor on the first
    if nu and nu.kind == "partyAction" and before ~= "partyAction" and not nu.plusMoves then
      local list = fieldMoves(self, nu)
      if list then nu.plusMoves, nu.fm = list, 1; M.stats.shown = M.stats.shown + 1 end
    end
    return r
  end

  function B:draw(L)
    local u = self.ui
    if not (u and u.kind == "partyAction" and u.plusMoves) then return oDraw(self, L) end
    local keepSel = u.sel
    if u.fm then u.sel = -1 end -- the game's rows: no highlight while a field move is chosen
    local r = oDraw(self, L)
    u.sel = keepSel
    local W = require("src.colosseum.field.GameWindows").get(self.f)
    local ui = require("src.colosseum.field.GameUi").get(self.f)
    if not (W and ui and W:window(PA.ACTION)) then return r end
    local rows = PA.actionRows(W)
    if #rows == 0 then return r end
    if require("src.colosseum.front.PlusMenu10").fieldMoves(W, ui, L, u, function(h) return title(session(), h) end, PA) then return r end -- front r10: the field moves' own window, the game's 3-row party window art sized to its rows
    local top, bot = rows[1].e.y, rows[#rows].e.y + rows[#rows].e.h
    local n = math.min(#rows, #u.plusMoves)
    -- the second window: the same window drawn higher (its own frame), only n rows labelled
    local step = (rows[2] and (rows[2].e.y - rows[1].e.y)) or rows[1].e.h
    local dy = (bot - top) + step * 0.6
    local s = session()
    ui:begin(L)
    W:drawWindow(ui, PA.ACTION, { win = { x = 0, hx = 0, y = -dy, hy = 0, r = 255, g = 255, b = 255, a = 255 }, els = {}, skip = {} })
    local th = ui:lineHeight(1)
    local K = require("src.colosseum.field.FieldSkin")
    for k = 1, #rows do
      local e = rows[k].e
      local h = u.plusMoves[k]
      local x, y = e.x, e.y - dy -- (the action window's rows are drawn at their own x / y: FieldPartyActions)
      local label = h and title(s, h) or ""
      ui:text(1, label, x, y + (e.h - th) / 2, { color = (h and k == u.fm) and PA.GOLD or PA.WHITE, shadow = PA.SHADOW })
      if h and k == u.fm then K.hand(ui, x - 14, y + e.h / 2, 0.42) end
    end
    ui:finish()
    return r
  end
  return true
end

return M
