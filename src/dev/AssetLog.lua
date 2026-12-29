-- Provenance trace: with POKEPORT_ASSET_LOG=<file> set, every file the game
-- loads while it runs is appended to <file> as one tab-separated line:
--
--   kind  path  realdir  mark  caller  via
--
-- kind     image | imagedata | font | imagefont | font-builtin | audio |
--          sounddata | decoder | read | load | filedata | lines | module |
--          cachefs | io | loadfile
-- path     the path as the game asked for it (cache prefix applied)
-- realdir  love.filesystem.getRealDirectory(path) -- the mount that served it,
--          which is how a file that fell through to another game's cache shows
-- mark     the label set by AssetLog.mark() (a driver names each screen it opens)
-- caller   first stack frame outside this file and Assets.lua, as file:line
-- via      the next two distinct files up the stack
--
-- tools/adventure_red/provenance_audit.lua turns that log into the
-- classification report.  With the flag off nothing in this file runs: main.lua
-- only requires it when the variable is set, and mark()/note() are no-ops.

local AssetLog = {}

local logPath = nil          -- set by install(); nil = inactive
local out = nil
local currentMark = ""
local seen = {}
local realOpen = io.open

local SKIP = { "AssetLog%.lua$", "render/Assets%.lua$", "import/CacheFs%.lua$" }

local function skip(src)
  for _, pat in ipairs(SKIP) do
    if src:find(pat) then return true end
  end
  return false
end

local function trim(src)
  src = src:gsub("^@", ""):gsub("\\", "/")
  return (src:gsub("^.*/gen2recomp%-firered/", ""))
end

local function callerOf(level)
  local first, via, files = nil, {}, {}
  local lvl = level
  while true do
    local info = debug.getinfo(lvl, "Sl")
    if not info then break end
    lvl = lvl + 1
    if info.what ~= "C" and info.short_src and not skip(info.source or "") then
      local src = trim(info.short_src)
      if not first then
        first = src .. ":" .. (info.currentline or 0)
        files[src] = true
      elseif not files[src] and #via < 2 then
        files[src] = true
        via[#via + 1] = src
      end
      if first and #via >= 2 then break end
    end
    if lvl > level + 40 then break end
  end
  return first or "?", table.concat(via, ",")
end

local function realDir(path)
  local fs = love and love.filesystem
  if not (fs and fs.getRealDirectory) then return "" end
  local ok, dir = pcall(fs.getRealDirectory, path)
  if ok and dir then return (tostring(dir):gsub("\\", "/")) end
  return "-"
end

local function record(kind, path, real, level)
  if not out or type(path) ~= "string" then return end
  local caller, via = callerOf(level or 4)
  local key = kind .. "\0" .. path .. "\0" .. currentMark .. "\0" .. caller:gsub(":%d+$", "")
  if seen[key] then return end
  seen[key] = true
  out:write(table.concat({ kind, path, real or realDir(path), currentMark, caller, via }, "\t"), "\n")
  out:flush()
end

function AssetLog.active() return out ~= nil end

function AssetLog.mark(label)
  if not out then return end
  currentMark = tostring(label)
  out:write("#MARK\t", currentMark, "\n")
  out:flush()
end

-- a caller that knows better than the stack (e.g. a generated blob handed to
-- a loader as bytes) can name the source itself
function AssetLog.note(kind, path, real)
  record(kind, path, real, 3)
end

local function fileName(arg)
  if type(arg) == "string" then return arg end
  if type(arg) == "userdata" and arg.getFilename then
    local ok, name = pcall(arg.getFilename, arg)
    if ok then return name end
  end
  return nil
end

local function wrap(tbl, name, kind, pathOf)
  local original = tbl and tbl[name]
  if type(original) ~= "function" then return end
  tbl[name] = function(...)
    local path = pathOf and pathOf(...) or fileName((...))
    if path then record(kind, path, nil, 3) end
    return original(...)
  end
end

local ASSET_EXT = { png = 1, jpg = 1, jpeg = 1, webp = 1, ogg = 1, wav = 1, mp3 = 1,
  flac = 1, ttf = 1, otf = 1, fnt = 1, lua = 1, json = 1, bin = 1, txt = 1, dat = 1,
  tga = 1, bmp = 1, gba = 1, sav = 1, glb = 1, obj = 1, mtl = 1 }

function AssetLog.install()
  if out then return end
  local p = os.getenv("POKEPORT_ASSET_LOG")
  if not p or p == "" then return end
  logPath = p
  out = assert(realOpen(logPath, "ab"))
  out:write("#RUN\t", os.date("%Y-%m-%d %H:%M:%S"), "\t", tostring(os.getenv("POKEPORT_VERSION")), "\n")

  local g, img, snd, aud, fs = love.graphics, love.image, love.sound, love.audio, love.filesystem
  wrap(g, "newImage", "image")
  wrap(img, "newImageData", "imagedata")
  wrap(img, "newCompressedData", "imagedata")
  wrap(g, "newImageFont", "imagefont")
  wrap(aud, "newSource", "audio")
  wrap(snd, "newSoundData", "sounddata")
  wrap(snd, "newDecoder", "decoder")
  wrap(fs, "read", "read")
  wrap(fs, "load", "load")
  wrap(fs, "newFileData", "filedata")
  wrap(fs, "lines", "lines")
  wrap(fs, "newFile", "read", function(path, mode)
    if mode == "r" and type(path) == "string" then return path end
  end)

  -- love.graphics.newFont(size) with no file is LOVE's bundled Vera Sans
  local newFont = g.newFont
  g.newFont = function(a, ...)
    if type(a) == "string" or (type(a) == "userdata" and fileName(a)) then
      record("font", fileName(a), nil, 3)
    else
      local hasFile = type(a) == "number" and type((...)) == "string"
      if hasFile then
        record("font", (...), nil, 3)
      else
        record("font-builtin", "love:Vera-Sans", "-", 3)
      end
    end
    return newFont(a, ...)
  end

  -- require() of a data module goes through LOVE's C searcher, which never
  -- touches the Lua-visible love.filesystem, so wrap the searchers too
  local searchers = package.loaders or package.searchers
  if searchers then
    for i, searcher in ipairs(searchers) do
      searchers[i] = function(name)
        local result = searcher(name)
        -- code is not art: only data modules (data.generated.*, mod data) are traced
        if type(result) == "function" and not name:find("^src%.")
            and not name:find("^tests?%.") and not name:find("^tools%.") then
          local rel = name:gsub("%.", "/")
          for _, cand in ipairs({ rel .. ".lua", rel .. "/init.lua" }) do
            if fs.getInfo(cand) then record("module", cand, nil, 3) break end
          end
        end
        return result
      end
    end
  end

  -- reads that bypass love.filesystem: loadfile (POKEPORT_DATA_DIR datasets)
  -- and io.open in read mode on an asset-looking name (portable cache root)
  local realLoadfile = loadfile
  loadfile = function(path, ...)
    if type(path) == "string" then record("loadfile", path, "-", 3) end
    return realLoadfile(path, ...)
  end
  io.open = function(path, mode, ...)
    if type(path) == "string" and (mode == nil or mode:find("r", 1, true))
        and path ~= logPath then
      local ext = path:match("%.([%w]+)$")
      if ext and ASSET_EXT[ext:lower()] then record("io", path, "-", 3) end
    end
    return realOpen(path, mode, ...)
  end

  -- CacheFs.read is how Adventure Red reads data/generated/*.lua; with a
  -- portable cache root it goes through io.open above, otherwise through
  -- love.filesystem.read, so the logical path is worth its own line
  local okCfs, CacheFs = pcall(require, "src.import.CacheFs")
  if okCfs and type(CacheFs) == "table" and CacheFs.read then
    local original = CacheFs.read
    CacheFs.read = function(rel)
      record("cachefs", (CacheFs.prefix or "") .. tostring(rel), nil, 3)
      return original(rel)
    end
  end
end

return AssetLog
