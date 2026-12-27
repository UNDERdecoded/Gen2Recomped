-- Shared drawing and input for the world screens (WorldMenu, ChatOverlay,
-- GhostInteract), on WS2's CodeStyle: the running game's own font and
-- window frame, on the UI surface the game uses (160x144 / 240x160 /
-- 256x192).

local CodeStyle = require("src.ui.online.CodeStyle")

local WorldUi = {}

function WorldUi.style(game)
  return CodeStyle.new(CodeStyle.defaultKind(game))
end

function WorldUi.surface()
  return CodeStyle.surface()
end

function WorldUi.sound(game, name)
  local ok, Sound = pcall(require, "src.core.Sound")
  if ok and Sound and Sound.play and game and game.data then pcall(Sound.play, game.data, name or "Select") end
end

-- up/down over n rows (skipping disabled ones); returns the new index
function WorldUi.nav(game, index, rows)
  local input = game and game.input
  if not input then return index end
  local n = #rows
  if n == 0 then return index end
  local step = input:wasPressed("down") and 1 or (input:wasPressed("up") and -1 or 0)
  if step == 0 then return index end
  local i = index
  for _ = 1, n do
    i = (i - 1 + step) % n + 1
    if not rows[i].disabled then break end
  end
  if i ~= index then WorldUi.sound(game, "Select") end
  return i
end

-- onlmods5: cut to w pixels with ".." (on a UTF-8 character boundary)
function WorldUi.cut(st, s, w)
  s = tostring(s or "")
  if st:width(s) <= w then return s end
  local out = ""
  for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    if st:width(out .. ch .. "..") > w then break end
    out = out .. ch
  end
  return out .. ".."
end

-- onlmods5: a label + right-hand value in `avail` pixels: the value gets the room the label leaves (at
-- least half), shortened the place way first (PlaceNames.shorten), then cut; the label is cut last
function WorldUi.fitRow(st, label, value, avail)
  label = tostring(label or "")
  if value == nil then return WorldUi.cut(st, label, avail), nil end
  local v = tostring(value)
  local gap = 8
  local vmax = math.max(math.floor(avail * 0.5), avail - st:width(label) - gap)
  if st:width(v) > vmax then
    local okP, sv = pcall(function()
      return require("src.online.PlaceNames").shorten(v, function(s) return st:width(s) <= vmax end)
    end)
    v = (okP and sv) or WorldUi.cut(st, v, vmax)
  end
  return WorldUi.cut(st, label, avail - st:width(v) - gap), v
end

-- a framed list: title on top, one row per line, cursor on `index`.
-- rows = { { label = "TRADE", value = "8" (right-aligned), disabled = bool } }
function WorldUi.drawList(st, x, y, w, rows, index, title, opts)
  opts = opts or {}
  local lh = st:lineHeight()
  local rowH = opts.rowH or (lh + 2)
  local first = opts.first or 1
  local visible = opts.visible or #rows
  local h = (title and (lh + 4) or 0) + math.min(#rows, visible) * rowH + 10
  st:box(x, y, w, h)
  local ty = y + 6
  local C = CodeStyle.colors
  if title then
    st:text(title, x + 8, ty)
    ty = ty + lh + 4
  end
  -- the cursor is drawn, not typed: not every cartridge font has a ">"
  local indent = 14
  for i = first, math.min(#rows, first + visible - 1) do
    local r = rows[i]
    local color = r.disabled and C.dim or nil
    if i == index then
      local cy = ty + math.floor(lh / 2)
      st:setColor(color or C.ink)
      love.graphics.polygon("fill", x + 5, cy - 3, x + 5, cy + 3, x + 9, cy)
      love.graphics.setColor(1, 1, 1, 1)
    end
    -- onlmods5: a long value ("AZALEA TOWN - POKEMON CENTER") is shortened to the room the label leaves
    -- (WorldUi.fitRow / PlaceNames.shorten), never drawn over the label or past the frame
    local label, v = WorldUi.fitRow(st, r.label, r.value, w - indent - 8)
    st:text(label, x + indent, ty, color)
    if v then
      st:text(v, x + w - 8 - st:width(v), ty, r.valueColor or color)
    end
    ty = ty + rowH
  end
  return h
end

-- the wrapped lines of `text` in a frame `w` wide (shared by drawText / textHeight)
local function wrapLines(st, w, text) -- onlmods6
  local lines = {}
  for para in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do
    for _, l in ipairs(st:wrap(para, w - 16)) do lines[#lines + 1] = l end
    if para == "" then lines[#lines + 1] = "" end
  end
  return lines
end

-- onlmods6: the height drawText will use, so a caller can place a long message inside the screen
-- (GhostInteract's SEED CODE refusal ran off the bottom of a Game Boy screen)
-- onlmods6: the cartridge look draws its frame in whole 8 px tiles (CodeStyle:box snaps), so text 6 px in
-- touched the top border tile and the last line sat on the bottom one: keep a full tile clear there
local function pads(st, y)
  if st.kind == "game" then
    local top = math.floor((y or 0) / 8) * 8 -- where the snapped frame starts
    return top + 8 - (y or 0), 16
  end
  return 6, 12
end

function WorldUi.textHeight(st, w, text)
  local _, extra = pads(st, 0)
  return #wrapLines(st, w, text) * (st:lineHeight() + 1) + extra
end

-- wrapped lines in a frame; returns the frame height
function WorldUi.drawText(st, x, y, w, text, color)
  local lh = st:lineHeight()
  local lines = wrapLines(st, w, text) -- onlmods6
  local top, extra = pads(st, y) -- onlmods6
  local h = #lines * (lh + 1) + extra
  st:box(x, y, w, h)
  for i, l in ipairs(lines) do st:text(l, x + 8, y + top + (i - 1) * (lh + 1), color) end
  return h
end

-- a map's display name for the player list
function WorldUi.mapName(game, mapId)
  if mapId == require("src.online.world.WorldProtocol").HIDDEN_MAP then return "HIDDEN" end -- onlmods5: SHOW MY LOCATION off
  do local okR, RS = pcall(require, "src.online.world.RoomShare"); if okR then mapId = RS.base(mapId) end end -- onlmods2: "<id>~<sig>" -> the map id
  local def = game and game.data and game.data.maps and mapId and game.data.maps[mapId]
  local name = def and (def.displayName or def.name or def.label)
  -- onlplaces1: the place as the game names it (src/online/PlaceNames.cartridge: map sign / town map), never the map id
  do local okP, n = pcall(function() return require("src.online.PlaceNames").cartridge(game, mapId) end); if okP and type(n) == "string" then name = n:upper() end end -- onlplaces1
  if type(name) ~= "string" or name == "" then name = tostring(mapId or "?") end
  if #name > 40 then name = name:sub(1, 40) end -- onlmods5: was 14 ("AZALEA TOWN - " lost its building); drawList fits it to the row (fitRow)
  return name
end

return WorldUi
