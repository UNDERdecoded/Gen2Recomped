-- The launcher manga volume's printed art.  The top section is
-- pure Lua (label + text); the canvas composer below needs LÖVE.
local Art = {}

-- THE BOOK'S TAG IS "VOLUME n, CHAPTER m".  A volume is a whole saga -- Volume 1 the Kanto Saga (29 chapters), Volume 2 the
-- Orange Archipelago Saga (25) -- and the chapter is the one the save has reached.  { flag, text key of the ROM's own chapter
-- card, the Pokemon on the first page }: the flag is the one that chapter's opening scene sets (read out of the card's own
-- script and checked against a save from every chapter).  Chapters 10 and 23 have no card with a flag, so
-- theirs is the first one of their first scene; the ROM numbers its Bike Contest card 8 like the one before, the ninth here.
Art.SAGAS = {
  { chapters = {
    { 0x021, "TEXT_80341D" }, { 0x02A, "TEXT_80AB43" }, { 0x040, "TEXT_142819A", "kangaskhan" }, { 0x042, "TEXT_814B51", "pikachu" },
    { 0x056, "TEXT_1421C22", "onix" }, { 0x065, "TEXT_1704468", "clefairy" }, { 0x06A, "TEXT_81F66F", "starmie" },
    { 0x098, "TEXT_8279FA", "electabuzz" }, { 0x09A, "TEXT_829313", "poliwrath" }, { 0x0C3, "TEXT_831C88", "gastly" },
    { 0x097, "TEXT_143EFF0", "wartortle" }, { 0x0FB, "TEXT_14310DD", "eevee" }, { 0x112, "TEXT_843211", "mew" },
    { 0x11A, "TEXT_8474CC", "ninetales" }, { 0x121, "TEXT_1431EF3", "vaporeon" }, { 0x126, "TEXT_14322B6", "vileplume" },
    { 0x15E, "TEXT_1441C78", "magmar" }, { 0x163, "TEXT_85BA61", "gyarados" }, { 0x167, "TEXT_85D0D2", "articuno" },
    { 0x174, "TEXT_85F1E3", "arcanine" }, { 0x1A8, "TEXT_869A48", "venusaur" }, { 0x1A9, "TEXT_1704538", "mr_mime" },
    { 0x1AE, "TEXT_144FD14", "porygon" }, { 0x1BA, "TEXT_1499A7E", "raichu" }, { 0x1E4, "TEXT_145924C", "zapdos" },
    { 0x1FF, "TEXT_8838BA", "mewtwo" }, { 0x213, "TEXT_885FA4", "pikachu" }, { 0x10D8, "TEXT_88F8DA", "nidoqueen" },
    { 0x22C, "TEXT_88EF7C", "dragonite" } } },
  -- no flag: that chapter has no card to read one from, so the book stays on the one before until the next begins
  { chapters = {
    { 0x282, "TEXT_8CA290" }, { 0x28D, "TEXT_8D6D6B" }, {}, { 0x2A3, "TEXT_8AEAB5" }, { 0x2C4, "TEXT_8F121A" },
    { 0x2DA, "TEXT_8F7E9B", "drowzee" }, {}, {}, { 0x311, "TEXT_14E1D3E" }, { 0x347, "TEXT_1529CA4" }, { 0x363, "TEXT_152F010" },
    { 0x36D, "TEXT_153346E", "snorlax" }, { 0x39B, "TEXT_1543810" }, { 0x3A9, "TEXT_155792B" }, { 0x3BE, "TEXT_16AFD65" },
    { 0x3E3, "TEXT_16BAC4E" }, { 0x3F8, "TEXT_16BF6E8" }, { 0x405, "TEXT_16C3E93" }, { 0x1018, "TEXT_16C8F99" },
    { 0x1030, "TEXT_16D9141" }, { 0x103D, "TEXT_16E0B71" }, {}, { 0x103E, "TEXT_16EB3EB" }, { 0x1089, "TEXT_16F40D2" } } },
}
-- label -> { badge, line (the volume), chapter (the line under it), textKey, star }.  "1".."29" are Volume 1's chapters,
-- "2-1".."2-24" Volume 2's.
Art.VOLUMES = {
  ["0"]    = { badge = "1", line = "VOLUME 1", chapter = "OPENING" },
  prologue = { badge = "1", line = "VOLUME 1", chapter = "PROLOGUE", textKey = "TEXT_8028F4", pattern = "Prologue%s+(.-)%s*$" },
}
for v, saga in ipairs(Art.SAGAS) do
  for n, c in ipairs(saga.chapters) do
    Art.VOLUMES[(v == 1 and "" or v .. "-") .. n] = { badge = tostring(v), line = "VOLUME " .. v, chapter = "CHAPTER " .. n,
                                                      textKey = c[2], star = c[3] }
  end
end

-- THE FIRST PAGE, one scene per volume, each from that part of the story on
-- the cartridge (ROM order: prologue card 0x8028F4, chapter 1 card 0x80341D,
-- chapter 2 card 0x80AB43; portrait choices from tools/adventure_red/
-- scan_portraits.py).  `line` is the ROM text the speech box prints.
Art.PAGES = {
  ["0"]    = { scene = "deoxys",    line = "TEXT_802820" },  -- the Wicked Woman takes Deoxys
  -- the boy meets Poliwag (ROM 0x803540, just after the prologue card)
  prologue = { scene = "poliwag",   line = "TEXT_803540", box = 3 },
  ["1"]    = { scene = "rain",      line = "TEXT_80A623" },  -- the Phantom Pokemon gets away
  ["2"]    = { scene = "bulbasaur", line = "TEXT_80C328" },  -- Oak's Bulbasaur runs off
}

-- A ROM dialogue line as the page prints it: colour/control codes and the
-- "Speaker: " tag dropped, line breaks (\n, scroll \v, page \f) as spaces.
-- box: only that text box of a multi-box line (boxes split on \f).  nil when
-- the import has no such text.
function Art.romLine(texts, key, box)
  local raw = type(texts) == "table" and texts[key]
  if type(raw) ~= "string" then return nil end
  if box then
    local n, found = 0, nil
    for part in (raw .. "\f"):gmatch("(.-)\f") do
      n = n + 1
      if n == box then found = part break end
    end
    if not found then return nil end
    raw = found
  end
  local s = raw:gsub("[\1\2\3].", "")
  s = s:gsub("^[^:\n]-:%s+", "", 1)
  s = s:gsub("[\n\v\f]", " "):gsub("%s+", " ")
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- AdventureRedStoryPhase's order, applied read-only: the launcher must never
-- rewrite a save just to label a book.
local RANK = { opening_confrontation = 1, prologue_ten_years_ago = 2,
               chapter1_phantom_pokemon = 3, chapter2_missing_pokemon = 4 }
local LABEL = { opening_confrontation = "0", prologue_ten_years_ago = "prologue",
                chapter1_phantom_pokemon = "1", chapter2_missing_pokemon = "2" }

-- the phase Phase.resolve would settle on (same flags and legacy var), or
-- "opening_confrontation" for a fresh/unknown save; nil for no save
function Art.phaseOfSave(save)
  if type(save) ~= "table" then return nil end
  local best
  local function offer(p)
    if p and RANK[p] and (not best or RANK[p] > RANK[best]) then best = p end
  end
  local flags = save.flags or {}
  if flags.FLAG_G3_002A then offer("chapter2_missing_pokemon") end
  if flags.FLAG_G3_0021 then offer("chapter1_phantom_pokemon") end
  offer(save.adventureRed and save.adventureRed.storyPhase)
  if not best and save.gen3Vars and save.gen3Vars[0x4054] == 0x17F then
    offer("prologue_ten_years_ago")
  end
  return best or "opening_confrontation"
end

function Art.labelForSave(save)
  local flags = type(save) == "table" and save.flags or {}
  for v = #Art.SAGAS, 1, -1 do   -- the furthest chapter begun
    local chapters = Art.SAGAS[v].chapters
    for n = #chapters, 1, -1 do
      local f = chapters[n][1]
      if f and flags[("FLAG_G3_%04X"):format(f)] then return (v == 1 and "" or v .. "-") .. n end
    end
  end
  return LABEL[Art.phaseOfSave(save) or ""] or "0"
end

function Art.subtitle(label, texts)
  local v = Art.VOLUMES[label]
  if not (v and v.textKey and type(texts) == "table") then return "" end
  local raw = texts[v.textKey]
  if type(raw) ~= "string" then return "" end
  if v.pattern then return ((raw:match(v.pattern) or ""):gsub("^%s+", "")) end
  -- a card is "End of X Chapter / Chapter n - Y"; one chapter only has the "End of" half
  local title = raw:match("Chapter %d+ %- *([^\n\f]+)") or raw:match("End of (.-) Chapter") or ""
  return (title:gsub("%s+$", ""):gsub(" Chapter$", ""))
end


-- ---------------------------------------------------------------------------
-- LÖVE section: the printed jacket.  Everything printed comes from the
-- user's imported ROM (RomExtractorGen3:extractAdventureRedTitle and the
-- existing stages); the game font is drawn with a two-tone glyph blitter
-- because the launcher runs before the game's Font module is loaded.
local Geo = require("src.ui.AdventureRedVolumeGeometry")

local RED   = { 158 / 255, 9 / 255, 9 / 255 }
local CREAM = { 238 / 255, 232 / 255, 219 / 255 }
local INK   = { 24 / 255, 18 / 255, 18 / 255 }
local GOLD  = { 1, 214 / 255, 64 / 255 }
local WHITE = { 1, 1, 1 }

Art.PIECES = {
  title = "assets/generated/adventure_red/title.png",
  mew = "assets/generated/battle/front/mew.png",
  portrait = "assets/generated/adventure_red/portraits/portrait_003.png",
  glyphs = "assets/generated/fonts/gen3_normal.png",
  font = "data/generated/font.lua",
  texts = "data/generated/text.lua",
}
-- the other volumes' page art; optional, so an import without one still
-- builds the book (that volume's page falls back to the rain page)
Art.PAGE_PIECES = {
  deoxys = "assets/generated/battle/front/deoxys.png",
  poliwag = "assets/generated/battle/front/poliwag.png",
  -- kid Red (ten-years-ago overworld sheet, expanded graphics row 127; the
  -- ROM has no portrait of him).
  kidRed = "assets/generated/adventure_red/red_child.png",
  bulbasaur = "assets/generated/battle/front/bulbasaur.png",
  portraitStartled = "assets/generated/adventure_red/portraits/portrait_002.png",
}

-- read(rel) for one game's cache, whatever the launcher's current prefix
function Art.cacheReader(version)
  local CacheFs = require("src.import.CacheFs")
  local prefix = require("src.core.GameVersion").cachePrefix(version)
  return function(rel)
    local saved = CacheFs.prefix
    CacheFs.prefix = prefix
    local ok, data = pcall(CacheFs.read, rel)
    CacheFs.prefix = saved
    return ok and data or nil
  end
end

local function luaTable(src)
  if not src then return nil end
  local fn = (loadstring or load)(src)
  if not fn then return nil end
  local ok, t = pcall(fn)
  return ok and type(t) == "table" and t or nil
end

local function image(bytes, name)
  local img = love.graphics.newImage(love.filesystem.newFileData(bytes, name))
  img:setFilter("nearest", "nearest")
  return img
end

-- pieces table, or nil + the list of cache paths that are missing.
-- checkOnly: verify presence and parse, but create no GPU images.
function Art.loadPieces(read, checkOnly)
  local raw, missing = {}, {}
  for _, k in ipairs({ "title", "mew", "portrait", "glyphs", "font", "texts" }) do
    raw[k] = read(Art.PIECES[k])
    if not raw[k] then missing[#missing + 1] = Art.PIECES[k] end
  end
  if #missing > 0 then return nil, missing end
  local font, texts = luaTable(raw.font), luaTable(raw.texts)
  if not (font and font.pages and font.pages.normal and texts) then
    return nil, { Art.PIECES.font }
  end
  if checkOnly then return {}, {} end
  local pieces = {
    title = image(raw.title, "title.png"), mew = image(raw.mew, "mew.png"),
    portrait = image(raw.portrait, "portrait.png"), glyphs = image(raw.glyphs, "glyphs.png"),
    font = font, texts = texts, read = read,
  }
  for k, rel in pairs(Art.PAGE_PIECES) do
    local bytes = read(rel)
    if not bytes and love.filesystem and love.filesystem.read then
      local ok, b = pcall(love.filesystem.read, rel)   -- beside the game
      bytes = ok and b or nil
    end
    if bytes then pieces[k] = image(bytes, k .. ".png") end
  end
  return pieces, {}
end

-- UTF-8 text -> glyph codes via the ROM charmap (longest sequence first);
-- anything the font lacks becomes code 0 (a space), never an error
function Art.encode(fontData, text)
  local map, maxLen = fontData._seq, fontData._seqMax
  if not map then
    map, maxLen = {}, 1
    for _, e in ipairs(fontData.charmap or {}) do
      if map[e.seq] == nil then map[e.seq] = e.code end
      if #e.seq > maxLen then maxLen = #e.seq end
    end
    fontData._seq, fontData._seqMax = map, maxLen
  end
  local codes, i = {}, 1
  while i <= #text do
    local code, len
    for n = math.min(maxLen, #text - i + 1), 1, -1 do
      local c = map[text:sub(i, i + n - 1)]
      if c then code, len = c, n break end
    end
    if code then
      codes[#codes + 1] = code; i = i + len
    else
      codes[#codes + 1] = 0
      local b = text:byte(i)
      i = i + ((b >= 240 and 4) or (b >= 224 and 3) or (b >= 192 and 2) or 1)
    end
  end
  return codes
end

function Art.measure(fontData, codes)
  local w, page = 0, fontData.pages.normal
  for _, c in ipairs(codes) do w = w + (page.widths[c + 1] or page.glyphWidth) end
  return w
end

local recolor
local function recolorShader()
  recolor = recolor or love.graphics.newShader([[
    extern vec3 u_ink; extern vec3 u_shadow; extern float u_shadowOn;
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
      vec4 p = Texel(t, uv);
      if (p.a < 0.5) return vec4(0.0);
      float ink = step(p.r, 0.5);
      return vec4(mix(u_shadow, u_ink, ink), mix(u_shadowOn, 1.0, ink));
    }]])
  return recolor
end

-- print with the game's font, integer-scaled; align "left"|"center"
local function text(p, s, x, y, scale, ink, align, shadow)
  local page = p.font.pages.normal
  local codes = Art.encode(p.font, s)
  local w = Art.measure(p.font, codes) * scale
  if align == "center" then x = x - w / 2 end
  local sh = recolorShader()
  love.graphics.setShader(sh)
  sh:send("u_ink", ink)
  sh:send("u_shadow", shadow or ink)
  sh:send("u_shadowOn", 1)   -- shadow pixels print too: a bolder stroke
  local iw, ih = p.glyphs:getDimensions()
  p._quad = p._quad or love.graphics.newQuad(0, 0, 8, 8, iw, ih)
  love.graphics.setColor(1, 1, 1, 1)
  for _, c in ipairs(codes) do
    local gw = page.widths[c + 1] or page.glyphWidth
    p._quad:setViewport((c % page.glyphsPerRow) * page.glyphWidth,
      math.floor(c / page.glyphsPerRow) * page.glyphHeight, page.glyphWidth, page.glyphHeight)
    love.graphics.draw(p.glyphs, p._quad, math.floor(x), math.floor(y), 0, scale, scale)
    x = x + gw * scale
  end
  love.graphics.setShader()
  return w
end

local function col(c, a) love.graphics.setColor(c[1], c[2], c[3], a or 1) end

local function front(p, label)
  local v, sub = Art.VOLUMES[label], Art.subtitle(label, p.texts)
  local c = love.graphics.newCanvas(480, 720)
  love.graphics.setCanvas(c)
  love.graphics.clear(CREAM[1], CREAM[2], CREAM[3], 1)
  col(RED); love.graphics.rectangle("fill", 0, 0, 480, 118)
  text(p, "POKéMON", 22, 8, 2, WHITE)
  text(p, "ADVENTURES", 22, 34, 4, GOLD)
  text(p, "RED CHAPTER", 22, 88, 2, WHITE)
  col(WHITE); love.graphics.circle("fill", 418, 58, 46)
  text(p, v.badge, 418, 58 - 7 * 5, 5, RED, "center")
  col(WHITE)
  love.graphics.draw(p.title, 0, 142, 0, 2, 2)
  col(INK); love.graphics.rectangle("fill", 0, 138, 480, 4)
  love.graphics.rectangle("fill", 0, 462, 480, 4)
  text(p, v.line, 240, 478, 3, INK, "center")
  text(p, v.chapter, 240, 528, 5, RED, "center")
  if sub ~= "" then
    col(INK); love.graphics.rectangle("fill", 70, 618, 340, 3)
    local scale = Art.measure(p.font, Art.encode(p.font, sub)) * 3 <= 450 and 3 or 2
    text(p, sub, 240, 640, scale, INK, "center")
  end
  love.graphics.setCanvas()
  return c
end

local silhouette
local function back(p)
  local c = love.graphics.newCanvas(480, 720)
  love.graphics.setCanvas(c)
  love.graphics.clear(RED[1], RED[2], RED[3], 1)
  silhouette = silhouette or love.graphics.newShader([[
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
      return Texel(t, uv).a > 0.0 ? vec4(1.0) : vec4(0.0); }]])
  local mw, mh = p.mew:getDimensions()
  local s = math.max(1, math.floor(math.min(300 / mw, 300 / mh)))
  love.graphics.setShader(silhouette)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(p.mew, (480 - mw * s) / 2, 260 - mh * s / 2, 0, s, s)
  love.graphics.setShader()
  text(p, "POKéMON ADVENTURES", 240, 600, 3, WHITE, "center")
  text(p, "RED CHAPTER", 240, 650, 3, GOLD, "center")
  love.graphics.setCanvas()
  return c
end

-- the panel (24,24 392x446) and the speech box (24,494 392x162) every
-- volume's first page shares; only what is inside the panel changes
local PANEL_X, PANEL_Y, PANEL_W, PANEL_H = 24, 24, 392, 446

-- word-wrapped, centred speech in the box: scale 3 when it fits in three
-- lines, else scale 2
local function speech(p, s)
  local function wrap(scale)
    local lines, cur = {}, ""
    for word in s:gmatch("%S+") do
      local try = cur == "" and word or (cur .. " " .. word)
      if Art.measure(p.font, Art.encode(p.font, try)) * scale > 360 and cur ~= "" then
        lines[#lines + 1] = cur; cur = word
      else
        cur = try
      end
    end
    if cur ~= "" then lines[#lines + 1] = cur end
    return lines
  end
  local scale, lines = 3, wrap(3)
  if #lines > 3 then scale, lines = 2, wrap(2) end
  local lh = 16 * scale + 4
  local y = 494 + (162 - #lines * lh) / 2
  for i, l in ipairs(lines) do text(p, l, 220, y + (i - 1) * lh, scale, INK, "center") end
end

-- manga focus lines from a point, clipped to the panel by the caller
local function focusLines(cx, cy, n, c, a)
  col(c, a); love.graphics.setLineWidth(3)
  for i = 0, n - 1 do
    local t = i / n * 2 * math.pi + (i % 3) * 0.02
    love.graphics.line(cx + math.cos(t) * 150, cy + math.sin(t) * 150,
                       cx + math.cos(t) * 420, cy + math.sin(t) * 420)
  end
end

local SCENES = {}

function SCENES.rain(p)
  col({ 22 / 255, 34 / 255, 66 / 255 }); love.graphics.rectangle("fill", PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
  col({ 120 / 255, 150 / 255, 220 / 255 }); love.graphics.setLineWidth(2)
  for i = 0, 45 do
    local x, y = 30 + (i * 37) % 370, 34 + (i * 53) % 400
    love.graphics.line(x, y, x - 10, y + 28)
  end
  col(WHITE); love.graphics.draw(p.portrait, 60, 146, 0, 4, 4)
end

function SCENES.deoxys(p)
  col({ 18 / 255, 8 / 255, 22 / 255 }); love.graphics.rectangle("fill", PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
  focusLines(220, 247, 60, { 150 / 255, 20 / 255, 30 / 255 }, 0.8)
  col(WHITE); love.graphics.draw(p.deoxys, 60, 87, 0, 5, 5)
end

function SCENES.poliwag(p)
  -- a pond edge: sky, water with ripples, a grass bank in front
  col({ 214 / 255, 236 / 255, 248 / 255 }); love.graphics.rectangle("fill", PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
  col({ 96 / 255, 160 / 255, 216 / 255 }); love.graphics.rectangle("fill", PANEL_X, 150, PANEL_W, 230)
  col(WHITE, 0.7); love.graphics.setLineWidth(3)
  for i = 0, 7 do
    local y = 170 + i * 26
    love.graphics.line(40 + (i * 53) % 150, y, 80 + (i * 53) % 150, y)
    love.graphics.line(250 + (i * 31) % 120, y + 12, 290 + (i * 31) % 120, y + 12)
  end
  col({ 120 / 255, 184 / 255, 88 / 255 }); love.graphics.rectangle("fill", PANEL_X, 370, PANEL_W, 100)
  col({ 72 / 255, 132 / 255, 56 / 255 }); love.graphics.setLineWidth(3)
  for i = 0, 24 do
    local x = 30 + (i * 41) % 380
    love.graphics.line(x, 372, x - 5, 352); love.graphics.line(x + 6, 372, x + 9, 356)
  end
  col(WHITE)
  love.graphics.draw(p.poliwag, 214, 150, 0, 3, 3)
  -- the side-facing picture (third of nine 16x32 frames), turned to face
  -- Poliwag, standing on the bank
  p._kidQuad = p._kidQuad or love.graphics.newQuad(0, 64, 16, 32, p.kidRed:getDimensions())
  love.graphics.draw(p.kidRed, p._kidQuad, 40 + 16 * 9, 170, 0, -9, 9)
end

function SCENES.bulbasaur(p)
  col({ 200 / 255, 232 / 255, 176 / 255 }); love.graphics.rectangle("fill", PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
  col({ 92 / 255, 150 / 255, 72 / 255 }); love.graphics.setLineWidth(3)
  for i = 0, 40 do
    local x, y = 30 + (i * 47) % 380, 250 + (i * 29) % 210
    love.graphics.line(x, y, x - 6, y - 22)
    love.graphics.line(x + 6, y, x + 10, y - 16)
  end
  col(INK, 0.55); love.graphics.setLineWidth(2)
  for i = 0, 5 do   -- speed streaks trailing the runaway
    local len = 40 + (i * 37) % 60
    love.graphics.line(222 - len, 70 + i * 24, 222 - (i % 2) * 12, 70 + i * 24)
  end
  col(WHITE); love.graphics.draw(p.bulbasaur, 220, 40, 0, 3, 3)
  love.graphics.draw(p.portraitStartled, 30, 230, 0, 3, 3)
end

-- a chapter without a drawn scene of its own: its Pokemon in the panel, its title in the box
function SCENES.star(p, img)
  col({ 252 / 255, 236 / 255, 190 / 255 }); love.graphics.rectangle("fill", PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
  focusLines(220, 247, 60, { 200 / 255, 60 / 255, 40 / 255 }, 0.75)
  local w, h = img:getDimensions()
  local s = math.max(1, math.floor(360 / math.max(w, h)))
  col(WHITE); love.graphics.draw(img, 220 - w * s / 2, 247 - h * s / 2, 0, s, s)
end

local function starImage(p, v)
  if not p.read then return nil end
  local bytes = p.read(("assets/generated/battle/front/%s.png"):format(v.star or "pikachu"))
  return bytes and image(bytes, "star.png") or nil
end

local function firstPage(p, label)
  local v = Art.VOLUMES[label]
  local star = not Art.PAGES[label] and v and starImage(p, v) or nil
  local page = Art.PAGES[label] or star and { scene = "star" } or Art.PAGES["1"]
  local scene = page.scene
  -- an import without this page's sprite keeps the rain page
  if (scene == "deoxys" and not p.deoxys)
     or (scene == "poliwag" and not (p.poliwag and p.kidRed))
     or (scene == "bulbasaur" and not (p.bulbasaur and p.portraitStartled)) then
    page, scene = Art.PAGES["1"], "rain"
  end
  local c = love.graphics.newCanvas(440, 680)
  love.graphics.setCanvas(c)
  love.graphics.clear(245 / 255, 243 / 255, 238 / 255, 1)
  love.graphics.setScissor(PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
  SCENES[scene](p, star)
  love.graphics.setScissor()
  col(INK); love.graphics.setLineWidth(4)
  love.graphics.rectangle("line", PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
  col(WHITE); love.graphics.rectangle("fill", 24, 494, 392, 162)
  col(INK); love.graphics.rectangle("line", 24, 494, 392, 162)
  if scene == "rain" then
    -- the approved Vol. 1 page, unchanged
    text(p, "Tsk!", 220, 512, 4, INK, "center")
    text(p, "Where did it go!?", 220, 588, 3, INK, "center")
  elseif scene == "star" then
    local sub = Art.subtitle(label, p.texts)
    speech(p, sub ~= "" and sub or v.chapter)
  else
    speech(p, Art.romLine(p.texts, page.line, page.box) or "")
  end
  love.graphics.setCanvas()
  return c
end

-- { jacket = Canvas (back|spine|front, volume_geometry layout),
--   front = Canvas (480x720, also the flat fallback), firstPage = Canvas }
function Art.compose(p, label)
  love.graphics.push("all")
  -- offscreen: no inherited scissor/transform from the launcher
  love.graphics.setScissor()
  love.graphics.origin()
  local fr, bk = front(p, label), back(p)
  local L = Geo.jacketLayout(Geo.PARAMS, 480)
  local j = love.graphics.newCanvas(L.width, L.height)
  love.graphics.setCanvas(j)
  love.graphics.clear(RED[1], RED[2], RED[3], 1)
  col(WHITE)
  love.graphics.draw(bk, L.back[1], 0, 0, (L.back[2] - L.back[1]) / 480, L.height / 720)
  love.graphics.draw(fr, L.front[1], 0, 0, (L.front[2] - L.front[1]) / 480, L.height / 720)
  local s0, s1 = L.spineFace[1], L.spineFace[2]
  local sc = (s0 + s1) / 2
  text(p, Art.VOLUMES[label].badge, sc, 18, 5, WHITE, "center")
  col(GOLD); love.graphics.rectangle("fill", s0 + 6, 104, s1 - s0 - 12, 3)
  love.graphics.push()
  love.graphics.translate(sc + 15, 130)
  love.graphics.rotate(math.pi / 2)                 -- reads top-to-bottom
  text(p, "POKéMON ADVENTURES  ·  RED CHAPTER", 0, 0, 2, WHITE)
  love.graphics.pop()
  love.graphics.setCanvas()
  local fp = firstPage(p, label)
  love.graphics.pop()
  j:setFilter("linear", "linear"); fr:setFilter("linear", "linear"); fp:setFilter("linear", "linear")
  return { jacket = j, front = fr, firstPage = fp }
end

return Art
