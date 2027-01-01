-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE BATTLE WINDOWS FROM fight_common (round 5).
--
-- XD's battle HUD pictures are fight_common's GTX textures (the import keeps
-- them as read: XdUiImport, xd_ui4.lua's fight_common; XdGtx decodes them):
--   uv_btl_panel_00 / _02 / _04  an HP box (220 x 74): the box (1, 1, 218, 50)
--       and its lower strip (1, 53, 177, 19); grey, magenta and purple
--   uv_btl_panel_01  the pieces (244 x 58): the HP gauge (2, 2, 152, 10), the
--       EXP gauge (24, 15, 130, 6), the party balls (2 + 16k, 26, 14, 14), the
--       gauge colours (68 / 77 / 86 / 95, 23, 8, 8), "SNAG" (2, 41, 56, 16)
--   uv_btl_panel_03  two speech-bubble outlines (2, 2, 224, 56) / (2, 61, 224, 63)
--   uv_icn_type_big_00 / _small_00  the type labels, two columns of nine rows
-- The pieces' rectangles are the pictures' own opaque islands (read from the
-- pixels at run time would cost; they are listed here as measured on the
-- textures). The LAYOUT - where each window sits, which colour is whose - is
-- RECONSTRUCTED (start.dol's battle window code is not read yet): the player's
-- box at the lower right (grey), the foe's at the upper left (magenta; purple for
-- a Shadow POKeMON), the line in a bubble across the bottom, the commands and
-- the move list (each move with its type label and PP) above it at the left.

local H = {}

H.ARCHIVE = "fight_common"
H.TEX = { box = "uv_btl_panel_00", boxFoe = "uv_btl_panel_02", boxShadow = "uv_btl_panel_04", parts = "uv_btl_panel_01",
  bubble = "uv_btl_panel_03", typeBig = "uv_icn_type_big_00", typeSmall = "uv_icn_type_small_00" }
H.PIECE = {
  box = { 1, 1, 218, 50 }, strip = { 1, 53, 177, 19 },
  hp = { 2, 2, 152, 10 }, exp = { 24, 15, 130, 6 }, ball = { 2, 26, 14, 14 }, snag = { 2, 41, 56, 16 },
  green = { 77, 23, 8, 8 }, yellow = { 86, 23, 8, 8 }, red = { 95, 23, 8, 8 },
  bubble = { 2, 2, 224, 56 }, bubble2 = { 2, 61, 224, 63 },
}
-- the type labels' cells (row, column) by the game's type number (Gen 3 order), as the
-- labels read on uv_icn_type_big_00 (RECONSTRUCTED: the code's own index table is not read)
H.TYPE_CELL = { [0] = { 6, 0 }, [1] = { 4, 0 }, [2] = { 8, 0 }, [3] = { 7, 1 }, [4] = { 2, 0 }, [5] = { 2, 1 }, [6] = { 7, 0 },
  [7] = { 1, 1 }, [8] = { 3, 1 }, [9] = { 8, 1 }, [10] = { 3, 0 }, [11] = { 1, 0 }, [12] = { 0, 0 }, [13] = { 4, 1 },
  [14] = { 0, 1 }, [15] = { 6, 1 }, [16] = { 5, 1 }, [17] = { 5, 0 } }
H.BASE_W, H.BASE_H = 640, 480
-- the commands in the order the battle takes them (Battle19: FIGHT, the bag, the party, CALL)
H.COMMANDS = { "FIGHT", "ITEM", "POKéMON", "CALL" } -- xd12: the game's spelling (its frame)
-- xd12: places on the game's 640 x 480 frame (Dolphin, kit xd12 dolphin/shots/c1-c4; RECONSTRUCTED from the frames)
H.MSGBOX22 = true -- xd20 (r22 menus): Xd22MsgBox draws the line's box and words
H.GAME = { k = 0.92, mine = { 48, 53 }, foe = { 387, 53 }, turn = { 261, 56, 119, 32 }, line = { 40, 364, 233, 85 },
  name = { 33, 324, 367, 33 }, grid = { 40, 367, 373, 70 }, pp = { 420, 367, 194, 70 } }

-- the textures (once per battle object)
function H.load(me)
  if me._xdHud ~= nil then return me._xdHud or nil end
  local f = me.f
  local okU, ui = pcall(f.cache.loadLua, f.cache, require("src.xd.XdUiImport").PATH)
  local files = okU and type(ui) == "table" and ui[H.ARCHIVE]
  if not files then me._xdHud = false; return nil end
  local t = {}
  for k, name in pairs(H.TEX) do
    local s = files[name] and f.cache:read(files[name])
    if s then
      local ok, img = pcall(function()
        local rgba, w, h = require("src.xd.XdGtx").decode(s)
        if not rgba then return nil end
        local im = love.graphics.newImage(love.image.newImageData(w, h, "rgba8", rgba))
        im:setFilter("linear", "linear")
        return im
      end)
      if ok and img then t[k] = img end
    end
  end
  if not (t.box and t.parts and t.bubble) then me._xdHud = false; return nil end
  t.quads = {}
  me._xdHud = t
  return t
end

local function quad(t, img, key, p)
  local id = key .. tostring(img)
  if not t.quads[id] then t.quads[id] = love.graphics.newQuad(p[1], p[2], p[3], p[4], img:getDimensions()) end
  return t.quads[id]
end

local function font(me, size)
  me._fonts = me._fonts or {}
  size = math.max(8, math.floor(size))
  if not me._fonts[size] then me._fonts[size] = love.graphics.newFont(size) end
  return me._fonts[size]
end

-- a picture piece stretched as nine slices (corners kept) into x, y, w, h
local function nine(t, img, key, p, x, y, w, h, c, s)
  local g = love.graphics
  local cx = math.min(c, p[3] / 2 - 1)
  local cy = math.min(c, p[4] / 2 - 1)
  local sx = { 0, cx, p[3] - cx }
  local sw = { cx, p[3] - 2 * cx, cx }
  local sy = { 0, cy, p[4] - cy }
  local sh = { cy, p[4] - 2 * cy, cy }
  local dw = { cx * s, w - 2 * cx * s, cx * s }
  local dh = { cy * s, h - 2 * cy * s, cy * s }
  local dx = { x, x + cx * s, x + w - cx * s }
  local dy = { y, y + cy * s, y + h - cy * s }
  for j = 1, 3 do
    for i = 1, 3 do
      local q = quad(t, img, ("%s%d%d"):format(key, i, j), { p[1] + sx[i], p[2] + sy[j], sw[i], sh[j] })
      g.draw(img, q, dx[i], dy[j], 0, dw[i] / sw[i], dh[j] / sh[j])
    end
  end
end

local function gauge(t, x, y, s, r)
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  g.draw(t.parts, quad(t, t.parts, "hp", H.PIECE.hp), x, y, 0, s, s)
  -- the fill: the gauge's bar part (from its 22nd pixel: after the "HP" letters), in the gauge colour
  local fill = r > 0.5 and H.PIECE.green or (r > 0.2 and H.PIECE.yellow or H.PIECE.red)
  local bx, bw = x + 23 * s, (152 - 26) * s * math.max(0, math.min(1, r))
  if bw > 0 then g.draw(t.parts, quad(t, t.parts, "fill" .. fill[1], { fill[1] + 2, fill[2] + 2, 4, 4 }), bx, y + 3 * s, 0, bw / 4, 4 * s / 4) end
end

local function hpBox(me, t, m, x, y, s, foe)
  local g = love.graphics
  local img = foe and (m.shadowId and t.boxShadow or t.boxFoe) or t.box
  img = img or t.box
  g.setColor(1, 1, 1, 1)
  g.draw(img, quad(t, img, "box", H.PIECE.box), x, y, 0, s, s)
  if not foe and not H.GAME then g.draw(img, quad(t, img, "strip", H.PIECE.strip), x, y + 52 * s, 0, s, s) end -- xd13: no strip under the game's box
  g.setFont(font(me, 15 * s))
  g.setColor(1, 1, 1, 1)
  g.print(tostring(m.name), x + 14 * s, y + 6 * s)
  g.printf("Lv" .. tostring(m.level), x, y + 6 * s, 170 * s, "right")
  local shown = m.shown or m.disp or m.hp -- xd40b12: the HP the last "hp" event left, not the after-turn HP (Xd26Hud.box)
  gauge(t, x + 14 * s, y + 30 * s, s, shown / math.max(1, m.max))
  do -- xd8: the face in the circle (a stencil of the circle)
    local fimg = m.species and H.face(me, m.species, m) -- xd38m: + the member (XD001's dark face)
    if fimg then
      local cx, cy, r = x + H.FACE.cx * s, y + H.FACE.cy * s, H.FACE.r * s
      local okS = pcall(function() g.stencil(function() g.circle("fill", cx, cy, r) end, "replace", 1); g.setStencilTest("greater", 0) end)
      local fw, fh = fimg:getDimensions()
      local side = math.min(fw, fh) -- the GTX holds two faces stacked (w x 2w): the top one
      if fw == fh and side >= 84 then side = side / 2 end -- xd11: a square sheet of four faces: the first
      me._fq8 = me._fq8 or {}
      local low = m.shiny == true and fw < fh and fh >= 2 * side -- xdrun4: a shiny POKeMON's face = the lower one of the stacked pair (Dolphin: shiny EEVEE's yellow face; Colosseum's rule, Shiny1Look.lowerFace)
      local q = me._fq8[low and (tostring(fimg) .. "s") or fimg] or love.graphics.newQuad(0, low and side or 0, side, side, fw, fh)
      me._fq8[low and (tostring(fimg) .. "s") or fimg] = q
      local k = 2 * r / side
      g.setColor(1, 1, 1, 1)
      g.draw(fimg, q, cx - side * k / 2, cy - side * k / 2, 0, k, k)
      if okS then g.setStencilTest() end
    end
  end
  if not foe and H.GAME then -- xd13: the numbers inside the box under the bar (the game's frame), the status tag beside them
    g.setFont(font(me, 14 * s))
    g.printf(("%d / %d"):format(math.floor(shown + 0.5), m.max), x + 14 * s, y + 34 * s, 110 * s, "center")
    if m.status and m.status ~= "" then
      g.setColor(0.55, 0.2, 0.7, 1); g.rectangle("fill", x + 132 * s, y + 37 * s, 34 * s, 11 * s, 5 * s, 5 * s)
      g.setColor(1, 1, 1, 1); g.setFont(font(me, 10 * s)); g.printf(tostring(m.status):upper(), x + 132 * s, y + 37 * s, 34 * s, "center")
    end
  elseif not foe then
    g.setFont(font(me, 13 * s))
    g.printf(("%d/%d"):format(math.floor(shown + 0.5), m.max), x, y + 54 * s, 168 * s, "right")
  elseif m.shadowId and t.parts then
    g.draw(t.parts, quad(t, t.parts, "snag", H.PIECE.snag), x + 160 * s, y + 52 * s, 0, s * 0.8, s * 0.8)
  end
end

local function typeIcon(t, typ, x, y, s)
  local cell = H.TYPE_CELL[typ or -1]
  if not (cell and t.typeBig) then return end
  local p = { 3 + cell[2] * 75, 2 + cell[1] * 20, 72, 18 }
  love.graphics.draw(t.typeBig, quad(t, t.typeBig, "type" .. typ, p), x, y, 0, s, s)
end

-- draw the HUD; false when fight_common's pictures are not in the cache
-- xd8: the HUD's words in the game's font (start.dol's bitmap fonts: Xd7Ui) - LOVE's print /
-- printf are routed to it while the HUD draws (size = the font set for the call)
function H.withDiscFont(me, fn, ...)
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, me.f)
  if not (okU and ui) then return fn(...) end
  local g = love.graphics
  local oP, oPf = g.print, g.printf
  local function size() return g.getFont():getHeight() * 0.95 end
  local function one(text, x, y, align, w)
    local px = size()
    local id = px >= 17 and 0 or 1
    local sc = px / (id == 0 and 22 or 18)
    local tw = ui.g:textWidth(id, text) * sc
    local xx = x
    if align == "right" and w then xx = x + w - tw elseif align == "center" and w then xx = x + (w - tw) / 2 end
    local r, gg, b, a = g.getColor()
    ui.g:text(id, text, xx, y, { scale = sc, color = { r, gg, b, a } })
  end
  g.print = function(text, x, y) for i, l in ipairs((function() local t = {} for ln in (tostring(text) .. "\n"):gmatch("(.-)\n") do t[#t + 1] = ln end return t end)()) do one(l, x, y + (i - 1) * size() * 1.15) end end
  g.printf = function(text, x, y, w, align)
    local lines = {}
    local id = size() >= 17 and 0 or 1
    local sc = size() / (id == 0 and 22 or 18)
    for para in (tostring(text) .. "\n"):gmatch("(.-)\n") do
      local ws = ui.g:wrap(id, para, (w or 1e9) / sc)
      if #ws == 0 then lines[#lines + 1] = "" end
      for _, l in ipairs(ws) do lines[#lines + 1] = l end
    end
    for i, l in ipairs(lines) do one(l, x, y + (i - 1) * size() * 1.15, align, w) end
  end
  local ok, r = pcall(fn, ...)
  g.print, g.printf = oP, oPf
  if not ok then error(r, 0) end
  return r
end

-- xd8: the POKeMON's face in the HP box's circle (poke_face.fsys's faceNNN, NNN = the species'
-- index - RECONSTRUCTED pairing, checked on the screen)
function H.face(me, sp, m)
  me._faces8 = me._faces8 or {}
  local dark = m and require("src.xd.Xd28Dark").darkFace(m) -- xd38m: an unpurified Shadow LUGIA = poke_face's face249dark (cache 28+)
  local key = dark and ("d" .. tostring(sp)) or sp
  if me._faces8[key] ~= nil then return me._faces8[key] or (dark and H.face(me, sp)) or nil end
  local d8 = require("src.xd.Xd8Import").load(me.f.cache)
  local rel = d8 and (dark and d8.facesDark and d8.facesDark[sp] or (not dark and d8.faces and d8.faces[sp]))
  local s = rel and me.f.cache:read(rel)
  local ok, rgba, w, h = false, nil, nil, nil
  if s then ok, rgba, w, h = pcall(require("src.xd.XdGtx").decode, s) end
  if not (ok and rgba) then me._faces8[key] = false; return dark and H.face(me, sp) or nil end
  local img = love.graphics.newImage(love.image.newImageData(w, h, "rgba8", rgba))
  img:setFilter("linear", "linear")
  me._faces8[key] = img
  return img
end
H.FACE = { cx = 196, cy = 26, r = 21 } -- the circle on the box (RECONSTRUCTED from the picture)

function H.draw(me, L)
  return H.withDiscFont(me, H.drawIn, me, L)
end

function H.drawIn(me, L)
  local t = H.load(me)
  if not t then return false end
  local g = love.graphics
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / H.BASE_W, vh / H.BASE_H)
  local ox, oy = vx + (vw - H.BASE_W * s) / 2, vy + (vh - H.BASE_H * s) / 2
  do local okB1, dB1 = pcall(require("src.xd.XdBag1").draw, me, L); if okB1 and dB1 then return true end end -- xdbag1: the ITEM command opens the field's bag screen (XdBag1), the battle's windows off while it is up
  do local okP2, dP2 = pcall(require("src.xd.XdParty2").draw, me, L); if okP2 and dP2 then return true end end -- xdbag2: the POKeMON command / the KO pick open the field's party screen (XdParty2), the battle's windows off while it is up
  if me.srHud == false then goto boxes23 end -- xd20 (r23 story): the Shadow spot scene's HUD off (0x801A274C .. 0x801A2678): no boxes / balls / turn
  do local okX, dX = pcall(require("src.xd.Xd26Hud").draw, me, ox, oy, s); if okX and dX then goto boxes23 end; if not okX then require("src.xd.Xd26Hud").stats.err = tostring(dX) end end -- xd20 (r26 menus): the HP boxes 0x37 / 0x38, the ball rows 0x42 / 0x44, the turn box 0xB5 from their elements (Xd26Hud)
  for i, m in ipairs(me.b.sides[2].active) do
    local a = me.actors[m]
    if a and not a.hidden then hpBox(me, t, m, ox + (H.GAME.foe[1] + (i - 1) * 0) * s, oy + (H.GAME.foe[2] + (i - 1) * 76) * s, s * H.GAME.k, true) end -- xd12: the foe's box at the top right (the game's frame)
  end
  for i, m in ipairs(me.b.sides[1].active) do
    local a = me.actors[m]
    if a and not a.hidden then hpBox(me, t, m, ox + H.GAME.mine[1] * s, oy + (H.GAME.mine[2] + (i - 1) * 76) * s, s * H.GAME.k, false) end -- xd12: the player's at the top left
  end
  for side = 1, 2 do -- xd13: the party balls row over each side's box (a ball per member, dark when fainted, empty slots to six)
    local party = me.b.sides[side].party or {}
    local bx0 = ox + (side == 1 and H.GAME.mine[1] or H.GAME.foe[1]) * s + 4 * s
    local by0 = oy + (H.GAME.mine[2] - 12) * s
    for k = 1, 6 do
      local mm = party[k]
      local cx = bx0 + (k - 1) * 11 * s + 5 * s
      if mm then
        g.setColor(mm.hp and mm.hp > 0 and 0.9 or 0.3, mm.hp and mm.hp > 0 and 0.15 or 0.3, mm.hp and mm.hp > 0 and 0.15 or 0.3, 1); g.circle("fill", cx, by0, 4.5 * s)
        g.setColor(1, 1, 1, 1); g.rectangle("fill", cx - 4.5 * s, by0, 9 * s, 0.8 * s)
      else
        g.setColor(0.15, 0.15, 0.15, 1); g.circle("line", cx, by0, 4.5 * s)
      end
    end
  end
  g.setColor(1, 1, 1, 1)
  do -- xd12: the turn box between them (the game's frame: "Turn" and the turn's number)
    local tx, ty, tw, th = ox + H.GAME.turn[1] * s, oy + H.GAME.turn[2] * s, H.GAME.turn[3] * s, H.GAME.turn[4] * s
    g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", tx, ty, tw, th, th / 2, th / 2)
    g.setColor(0.05, 0.05, 0.05, 1); g.rectangle("fill", tx + tw - 42 * s, ty + 5 * s, 34 * s, th - 10 * s, 5 * s, 5 * s)
    g.setColor(1, 1, 1, 1); g.setFont(font(me, 16 * s))
    g.print("Turn", tx + 14 * s, ty + 6 * s)
    g.printf(tostring(math.max(1, me.b.turn or 1)), tx + tw - 42 * s, ty + 6 * s, 34 * s, "center")
  end
  ::boxes23:: -- xd20 (r23 story)
  if me.srHud == false and not (me.msg and me.msg.text and me.msg.text ~= "") then return true end -- xd20 (r23 story): the look itself: no empty message box
  if (me.sim47 or me.xd50chain) and not (me.msg and me.msg.text and me.msg.text ~= "") then return true end -- xd50m: no empty box (the "|" capsule bottom-left in the sim's first frames, r47; the EXP bar's gaps - Dolphin s50c / l49c f172 show none)
  if me.noEmptyLine and not (me.phase == "command" and me.cmd) and not (me.msg and me.msg.text and me.msg.text ~= "") then return true end -- battleui1: another game's battle in XD's screen (src/battle/BattleStyle3D.lua) has frames with no line
  -- the line: the first bubble, nine-sliced - xd12: at the lower left, as wide as its text (the game's frame)
  local bx, by, bw, bh = ox + H.GAME.line[1] * s, oy + H.GAME.line[2] * s, H.GAME.line[3] * s, H.GAME.line[4] * s
  do
    local msg0 = me.msg and me.msg.text
    if msg0 then
      g.setFont(font(me, 18 * s))
      local wmax = 0
      for ln in (msg0 .. "\n"):gmatch("(.-)\n") do wmax = math.max(wmax, g.getFont():getWidth(ln)) end
      bw = math.max(150 * s, math.min(560 * s, wmax + 48 * s))
    end
  end
  local cmdUp = me.phase == "command" and me.cmd and true or false -- xd12: the game hides the line while its command windows are up
  if not cmdUp then local okH, hid = pcall(function() return require("src.xd.Xd40Cam").msgHidden23(me) end); if okH and hid then cmdUp = true end end -- xd40b23: the "used" line's window closes with the move's animation
  if not cmdUp then local okC, hc = pcall(function() return require("src.xd.Xd40Text").hidden27(me) end); if okC and hc then cmdUp = true end end -- xd40b27: a timed line's window closes when its event ends (CLOSE27)
  local drawn22 = false
  if not cmdUp and me.msg and me.msg.talk39 then local okT, dT = pcall(require("src.xd.Xd39Krane").drawTalk, me, ox, oy, s); drawn22 = okT and dT or false end -- xd39o: KRANE's window-2 line (20485) in the talk box
  if not cmdUp and H.MSGBOX22 and not drawn22 then -- xd20 (r22 menus): the message box in ONE measure (disc font widths = the drawing), 2-line pages, clipped (Xd22MsgBox)
    local okU, ui = pcall(require("src.xd.Xd7Ui").get, me.f)
    local m = me.msg
    if okU and ui then
      local n
      if m and m.text and not m.full and not m.whole26 then n = math.floor((m.t or 0) * (require("src.colosseum.battle.BattleApp").TYPE_SPEED or 50)) end -- xd40b26: whole26 = XD's battle line printed whole (Xd40Text)
      local okB = pcall(require("src.xd.Xd22MsgBox").draw, ui, m and m.text or "", n, ox, oy, s, { arrow = m and m.arrow41 or nil }) -- xd41m: a waiting page's arrow
      drawn22 = okB
    end
  end
  if not cmdUp and not drawn22 then
    g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", bx, by, bw, bh, 10 * s, 10 * s) -- xd12: the game's grey rim and dark body
    g.setColor(0.07, 0.07, 0.07, 0.95); g.rectangle("fill", bx + 6 * s, by + 6 * s, bw - 12 * s, bh - 12 * s, 8 * s, 8 * s)
  end
  g.setColor(1, 1, 1, 1)
  local msg = me.msg
  if msg and msg.text and not cmdUp and not drawn22 then
    local n = math.floor((msg.t or 0) * (require("src.colosseum.battle.BattleApp").TYPE_SPEED or 50))
    if msg.whole26 then n = #msg.text end -- xd40b26: printed whole (Xd40Text)
    local text = msg.full and msg.text or msg.text:sub(1, n)
    do -- xd6: whole UTF-8 characters only (a cut e of POKeMON broke the draw)
      local okU, U8 = pcall(require, "utf8")
      if not msg.full and okU and U8 then local cut = U8.offset(msg.text, n + 1); text = cut and msg.text:sub(1, cut - 1) or msg.text end
    end
    g.setColor(1, 1, 1, 1); g.setFont(font(me, 18 * s))
    g.printf(text, bx + 22 * s, by + 16 * s, bw - 44 * s, "left")
  end
  -- the commands / the moves in the second bubble above the line
  local c = me.phase == "command" and me.cmd
  if c and c.stage == "btarget" and package.loaded["src.xd.XdBag1"] and package.loaded["src.xd.XdBag1"].ON then g.setColor(1, 1, 1, 1); return true end -- xdbag2: the ball's foe pick = the boxes with the chosen foe's outlined (Xd48Hud.targetOf), no list
  if c and (c.stage == "bag" or c.stage == "btarget") then -- xd7: the ITEMS page (Battle19's bag stage: balls / medicine, counts)
    local list = c.stage == "btarget" and (c.bagItems or {}) or (c.items or {})
    local sel = c.stage == "btarget" and (c.bagSel or 1) or c.sel
    local sh = me.f and me.f.scripts and me.f.scripts.shop
    local rows = math.max(1, #list)
    local cw, ch = 300 * s, 30 * s
    local px, py = ox + 16 * s, by - rows * ch - 34 * s
    local pw, ph = cw + 24 * s, rows * ch + 22 * s
    g.setColor(0.03, 0.04, 0.08, 0.82)
    g.rectangle("fill", px + 4 * s, py + 4 * s, pw - 8 * s, ph - 8 * s, 16 * s)
    g.setColor(1, 1, 1, 1)
    nine(t, t.bubble, "bub2", H.PIECE.bubble2, px, py, pw, ph, 22, s)
    g.setFont(font(me, 16 * s))
    for i, id in ipairs(list) do
      local x, y = px + 12 * s, py + 11 * s + (i - 1) * ch
      if i == sel then g.setColor(0.85, 0.2, 0.25, 0.9); g.rectangle("fill", x, y, cw, ch - 4 * s, 8 * s) end
      g.setColor(1, 1, 1, 1)
      g.print(sh and sh.itemName and sh:itemName(id) or ("ITEM " .. id), x + 12 * s, y + 4 * s)
      g.printf("x" .. tostring(sh and sh.st and sh.st.bag[id] or 0), x, y + 4 * s, cw - 12 * s, "right")
    end
    if #list == 0 then g.print("-", px + 24 * s, py + 15 * s) end
    g.setColor(1, 1, 1, 1)
    return true
  end
  if c then
    local moves = c.stage == "move" or c.stage == "target"
    local items = moves and c.mon.moves or H.COMMANDS
    if not moves then -- xd13: the 4th command: CALL for a Shadow POKeMON, GIVE IN otherwise (the tutorial frame shows GIVE IN; RECONSTRUCTED rule)
      items = { H.COMMANDS[1], H.COMMANDS[2], H.COMMANDS[3], (c.mon and c.mon.shadowId) and "CALL" or "GIVE IN" }
      do local okC, l21 = pcall(function() local row = me.xdBattle or (me.battle and me.battle.xdBattle); return require("src.xd.Xd21Battle").labels(me.f, row and row.kind, true, items) end); if okC and l21 then items = l21 end end -- xd20 (r21 menus): window 0x3A's rule READ (Xd21Battle; +0x16 RECONSTRUCTED as set)
    end
    do local okX, dX = pcall(require("src.xd.Xd24Battle").draw, me, c, ox, oy, s, { labels = items, moveName = me.ctx and me.ctx.moveName, typeIcon = function(typ, x, y, sc) typeIcon(t, typ, x, y, sc) end, moveType = function(id) local mv = me.d and me.d.battle and me.d.battle.moves and me.d.battle.moves[id]; return mv and mv.type end }); if okX and dX then pcall(require("src.xd.Xd48Hud").dim, me, ox, oy, s) --[[ xd48m: dimmed while the target is picked (Dolphin d395) ]] if c.note then g.setColor(1, 0.85, 0.3, 1); g.printf(c.note, bx + 22 * s, by + 52 * s, bw - 44 * s, "left") end; g.setColor(1, 1, 1, 1); return true end end -- xd20 (r24 menus): windows 0x3A / 0x39 from their own elements (Xd24Battle)
    local cw, ch = (H.GAME.grid[3] - 24) / 2 * s, (H.GAME.grid[4] - 18) / 2 * s -- xd12: the game's grid under the name bar
    local px, py = ox + H.GAME.grid[1] * s, oy + H.GAME.grid[2] * s
    local pw, ph = H.GAME.grid[3] * s, H.GAME.grid[4] * s
    do -- xd12: the name bar above (the POKeMON choosing), the PP / type window at the right on the moves
      local nx, ny, nw, nh = ox + H.GAME.name[1] * s, oy + H.GAME.name[2] * s, H.GAME.name[3] * s, H.GAME.name[4] * s
      g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", nx, ny, nw, nh, nh / 2, nh / 2)
      g.setColor(0.07, 0.07, 0.07, 1); g.rectangle("fill", nx + 5 * s, ny + 4 * s, nw - 10 * s, nh - 8 * s, (nh - 8 * s) / 2, (nh - 8 * s) / 2)
      g.setColor(1, 1, 1, 1); g.setFont(font(me, 17 * s)); g.print(tostring(c.mon and c.mon.name or ""), nx + 20 * s, ny + 7 * s)
      if moves then
        local it = c.mon.moves[c.stage == "target" and c.move or c.sel]
        local qx, qy, qw, qh = ox + H.GAME.pp[1] * s, oy + H.GAME.pp[2] * s, H.GAME.pp[3] * s, H.GAME.pp[4] * s
        g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", qx, qy, qw, qh, 10 * s, 10 * s)
        g.setColor(0.07, 0.07, 0.07, 1); g.rectangle("fill", qx + 6 * s, qy + 6 * s, qw - 12 * s, qh - 12 * s, 8 * s, 8 * s)
        if it then
          g.setColor(1, 1, 1, 1); g.setFont(font(me, 16 * s))
          g.print("PP", qx + 16 * s, qy + 12 * s); g.printf(("%d/ %d"):format(it.pp, it.max or it.pp), qx, qy + 12 * s, qw - 16 * s, "right")
          g.print("Move Type", qx + 16 * s, qy + 38 * s)
          local mv = me.d and me.d.battle and me.d.battle.moves and me.d.battle.moves[it.id]
          typeIcon(t, mv and mv.type, qx + qw - 86 * s, qy + 40 * s, s * 0.95)
        end
      end
    end
    g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", px, py, pw, ph, 10 * s, 10 * s) -- xd12: the game's grey rim and dark body
    g.setColor(0.07, 0.07, 0.07, 0.95); g.rectangle("fill", px + 6 * s, py + 6 * s, pw - 12 * s, ph - 12 * s, 8 * s, 8 * s)
    g.setColor(1, 1, 1, 1)
    g.setFont(font(me, 16 * s))
    for i, it in ipairs(items) do
      local x = px + 10 * s + ((i - 1) % 2) * cw
      local y = py + 9 * s + math.floor((i - 1) / 2) * ch
      local sel = (c.stage == "target" and c.move or c.sel) == i
      if sel then -- xd12: the game's outline capsule and red dot cursor
        g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s); g.rectangle("line", x, y, cw - 6 * s, ch - 4 * s, (ch - 4 * s) / 2, (ch - 4 * s) / 2); g.setLineWidth(1)
        local okU, ui = pcall(require("src.xd.Xd7Ui").get, me.f)
        if okU and ui then pcall(require("src.xd.Xd10Menu").cursor, ui, x + 3 * s, y + 3 * s, ch - 10 * s) end
      end
      g.setColor(1, 1, 1, 1)
      if moves then
        local mv = me.d and me.d.battle and me.d.battle.moves and me.d.battle.moves[it.id]
        g.print(me.ctx.moveName(it.id) or "?", x + 26 * s, y + 4 * s) -- xd12: the names only (the type and PP in the window at the right, as the game)
      else
        g.print(it, x + 26 * s, y + (ch - 4 * s - g.getFont():getHeight()) / 2)
      end
    end
    if c.note then g.setColor(1, 0.85, 0.3, 1); g.printf(c.note, bx + 22 * s, by + 52 * s, bw - 44 * s, "left") end
  end
  g.setColor(1, 1, 1, 1)
  return true
end

return H
