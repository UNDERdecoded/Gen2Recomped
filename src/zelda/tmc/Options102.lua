-- The file select's OPTIONS screen and what it sets (round 102;
-- src/fileselect.c HandleFileOptions / sub_08050EB8 / sub_08050EF4 /
-- sub_08050FFC / sub_0805103C, fileScreenObjects.c types 18-22).
--
--   R on the list, on a valid file: SFX_TEXTBOX_SELECT, state 3 (OPTIONS):
--     sub_080503A8($E) (its gfx group, BG1 / BG2 updated), the file's
--     msg_speed / brightness remembered, the cursor on row 0.
--   UP / DOWN: row 0 (MESSAGE SPEED) / row 1 (BRIGHTNESS), SFX_TEXTBOX_CHOICE.
--   LEFT / RIGHT: the row's value 0-2, applied at once (LoadOptionsFromSave:
--     gSaveHeader + gUsedPalettes -- the brightness shows while choosing),
--     SFX_TEXTBOX_CHOICE.
--   A / START: changed -> CreateDialogBox(8, 0) + SFX_TEXTBOX_SELECT, the file
--     saved (HandleSave), back to the list; unchanged -> as B.
--   B: the remembered values back, SFX_MENU_CANCEL, back to the list.
--   Objects: type 18 the title plate (frame gUnk_08121D48[3] = $28, sliding
--   to x 96), 19 / 20 the two labels (palette 4 on the cursor's row, else 3),
--   21 / 22 the values (their first frame + the value), all from
--   gUnk_08121D54 (at $A8, $50).
--
-- The values are per file (SaveFile.msg_speed / brightness: the port's file
-- table msgSpeed / brightness, default 1 / 1, FinalizeSave's) and become the
-- game's (gSaveHeader) when that file is the active one.
--   msg_speed: TextDispUpdate adds speeds[msg_speed] frames per letter
--     (message.c, the table read from the ROM: Options102.SPEEDS);
--   brightness: every palette goes through MakeFadeBuff256, which maps each
--     colour component through gUnk_08000F54[brightness]'s R / G / B tables
--     (Options102.BRIGHT). OURS: the port draws through many palettes, so the
--     same per-component tables are applied to the finished picture by a
--     shader (identical for every colour the GBA can show; 1 = unchanged).

local bit = require("bit")
local band, rshift, bor, lshift = bit.band, bit.rshift, bit.bor, bit.lshift

local M = {}

M.SFX_SELECT, M.SFX_CHOICE, M.SFX_CANCEL = 0x6A, 0x69, 0x6C   -- SFX_TEXTBOX_SELECT / _CHOICE, SFX_MENU_CANCEL
M.STATE = 3
M.X, M.Y = 0xA8, 0x50                -- gUnk_08121D54[19..22]
M.FRAMES = { label = { 0x19, 0x1A }, value = { 0x1B, 0x1E } }
M.TITLE_FRAME, M.TITLE_X = 0x28, 96  -- gUnk_08121D48[3], FileScreenObjects_Type18
M.DIALOG = 8
M.SAVE_FRAMES = 30                   -- OURS: the dialog while the file is written

local function RT() return require("src.zelda.tmc.RomTables") end

-- frames a letter waits at msg_speed 0-2
function M.speed(level)
  local ok, t = pcall(function() return RT().t("Options102.SPEEDS") end)
  local v = ok and t and t[(level or 1)] or nil
  return v or ({ [0] = 5, 3, 1 })[level or 1]
end

-- the component tables of a brightness level: { r = {}, g = {}, b = {} } (0-31 -> 0-31)
function M.lut(level)
  local ok, t = pcall(function() return RT().t("Options102.BRIGHT") end)
  if not (ok and t and t[0] ~= nil) then return nil end
  local base = (level or 1) * 96
  local out = { r = {}, g = {}, b = {} }
  for c = 0, 31 do
    out.r[c] = band(t[base + c], 31)
    out.g[c] = band(rshift(t[base + 32 + c], 5), 31)
    out.b[c] = band(rshift(t[base + 64 + c], 10), 31)
  end
  return out
end

-- the file's values (FinalizeSave: 1 and 1)
function M.values(file)
  local ms = tonumber(file and file.msgSpeed) or 1
  local br = tonumber(file and file.brightness) or 1
  return math.max(0, math.min(2, ms)), math.max(0, math.min(2, br))
end

-- ------------------------------------------------------------ the screen
function M.enter(fs)
  local f = fs.files[fs.row + 1]
  fs.opt102 = { col = 0, ms0 = (f and f.msgSpeed), br0 = (f and f.brightness), titleX = -96 }
  fs:sound(M.SFX_SELECT)
  fs:setState("options")
  fs.ppu:loadGfxGroup(0xE)
  for n = 1, 2 do fs.ppu.bg[n].updated = true end
end

local function back(fs)
  fs.opt102 = nil
  fs:setState("list")
end

-- per frame in state "options"
function M.update(fs, input)
  local o = fs.opt102
  local f = fs.files[fs.row + 1]
  if not (o and f) then return back(fs) end
  if o.saving then
    o.saving = o.saving - 1
    if o.saving <= 0 then fs:closeDialog(); back(fs) end
    return
  end
  local col = o.col
  local key = o.col == 0 and "msgSpeed" or "brightness"
  local v = select(o.col + 1, M.values(f))
  local nv = v
  local mode
  if input.pressed("up") then col = 0
  elseif input.pressed("down") then col = 1
  elseif input.pressed("left") then if v > 0 then nv = v - 1 end
  elseif input.pressed("right") then if v < 2 then nv = v + 1 end
  elseif input.pressed("a") or input.pressed("start") then
    local ms, br = M.values(f)
    if ms ~= (tonumber(o.ms0) or 1) or br ~= (tonumber(o.br0) or 1) then mode = 2 else mode = 3 end
  elseif input.pressed("b") then mode = 3 end
  if mode == 2 then
    fs:dialog(M.DIALOG)
    fs:sound(M.SFX_SELECT)
    fs.active = fs.row + 1
    fs:commit()
    o.saving = M.SAVE_FRAMES
  elseif mode == 3 then
    f.msgSpeed, f.brightness = o.ms0, o.br0
    fs:sound(M.SFX_CANCEL)
    back(fs)
  elseif col ~= o.col then
    o.col = col
    fs:sound(M.SFX_CHOICE)
  elseif nv ~= v then
    f[key] = nv
    fs:sound(M.SFX_CHOICE)
  end
end

-- the objects (into the PPU picture, before it renders)
function M.draw(fs)
  local o = fs.opt102
  local f = fs.files[fs.row + 1]
  if fs.state ~= "options" or not (o and f) then return end
  local p = fs.ppu
  local SPRITE = require("src.zelda.tmc.FileSelect").SPRITE
  -- type 18: the title plate slides in (sub_0808EF6C towards x 96, speed $1000)
  o.titleX = math.min(M.TITLE_X, o.titleX + 16)
  p:drawDirect(SPRITE, M.TITLE_FRAME, { x = o.titleX, y = 0, _4 = 0, _6 = 0, _8 = 0 })
  local ms, br = M.values(f)
  for i = 0, 1 do
    local pal = (o.col == i) and 4 or 3
    p:drawDirect(SPRITE, M.FRAMES.label[i + 1], { x = M.X, y = M.Y, _4 = 0, _6 = 0, _8 = bor(lshift(pal, 12), 0x400) })
    p:drawDirect(SPRITE, M.FRAMES.value[i + 1] + (i == 0 and ms or br), { x = M.X, y = M.Y, _4 = 0, _6 = 0, _8 = bor(lshift(3, 12), 0x400) })
  end
end

-- ------------------------------------------------------------ brightness
local SHADER = [[
extern Image lut;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 c = Texel(tex, tc) * color;
  float r = floor(c.r * 31.0 + 0.5);
  float g = floor(c.g * 31.0 + 0.5);
  float b = floor(c.b * 31.0 + 0.5);
  return vec4(Texel(lut, vec2((r + 0.5) / 32.0, 0.5)).r,
              Texel(lut, vec2((g + 0.5) / 32.0, 0.5)).g,
              Texel(lut, vec2((b + 0.5) / 32.0, 0.5)).b, c.a);
}
]]

M._lutImg = {}
local function lutImage(level)
  if M._lutImg[level] ~= nil then return M._lutImg[level] or nil end
  local L = M.lut(level)
  if not L then M._lutImg[level] = false return nil end
  local id = love.image.newImageData(32, 1)
  for c = 0, 31 do id:setPixel(c, 0, L.r[c] / 31, L.g[c] / 31, L.b[c] / 31, 1) end
  local img = love.graphics.newImage(id)
  img:setFilter("nearest", "nearest")
  M._lutImg[level] = img
  return img
end

-- draw `fn` through brightness `level` (1: as is)
function M.withBrightness(level, fn, ...)
  if level == nil or level == 1 or not (love and love.graphics and love.graphics.newShader) then return fn(...) end
  local lut = lutImage(level)
  if not lut then return fn(...) end
  local g = love.graphics
  local target = g.getCanvas()
  local w, h
  if target then w, h = target:getDimensions() else w, h = g.getDimensions() end
  if not (M._canvas and M._cw == w and M._ch == h) then
    M._canvas = g.newCanvas(w, h)
    M._canvas:setFilter("nearest", "nearest")
    M._cw, M._ch = w, h
  end
  if not M._shader then
    local ok, sh = pcall(g.newShader, SHADER)
    M._shader = ok and sh or false
  end
  if not M._shader then return fn(...) end
  g.push("all")
  g.setCanvas(M._canvas)
  g.clear(0, 0, 0, 0)
  g.pop()
  g.push("all")
  g.setCanvas(M._canvas)
  local r = { fn(...) }
  g.pop()
  g.push("all")
  g.setCanvas(target)
  g.origin()
  g.setShader(M._shader)
  M._shader:send("lut", lut)
  g.setColor(1, 1, 1, 1)
  g.setBlendMode("alpha", "premultiplied")
  g.draw(M._canvas, 0, 0)
  g.pop()
  return unpack(r)
end

-- the level the game shows now (gSaveHeader->brightness): the OPTIONS
-- screen's file while it is open, the list's file on the file select
-- (SetActiveSave), else the active save
function M.currentBrightness(game)
  if game.state == "fileselect" and game.files then
    local fs = game.files
    local f = fs.files and fs.files[(fs.row or 0) + 1]
    if fs.state == "options" and f then return select(2, M.values(f)) end
    local a = fs.active and fs.files[fs.active]
    if a then return select(2, M.values(a)) end
    return 1
  end
  local sv = game.saveData
  if sv then return select(2, M.values(sv)) end
  return 1
end

return M
