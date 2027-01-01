-- xbsave1: saves are written on a system that lacks some Win32 calls (Xbox / UWP). Real files in a temp folder of this run.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local root = (os.getenv("XB_TMP") or "D:/ClaudeTmp") .. "/xbsave1_" .. os.time()
os.execute('mkdir "' .. root:gsub("/", "\\") .. '" 2>NUL')
local function read(p) local h = io.open(p, "rb"); if not h then return nil end local s = h:read("*a"); h:close(); return s end
local function write(p, s) local h = io.open(p, "wb"); if h then h:write(s); h:close() end end
local function fresh(missing)
  package.loaded["src.colosseum.field.SafeWrite55"] = nil
  local M = require("src.colosseum.field.SafeWrite55"); M._missing = missing; M.DURABLE = false; return M
end
local A, B = "return { a = 1 }", "return { a = 2, b = 'x' }"
for _, c in ipairs({ { "all calls", nil }, { "no GetFileAttributesW", { GetFileAttributesW = true } }, { "no MoveFileExW", { MoveFileExW = true } }, { "none at all", { MultiByteToWideChar = true, CreateFileW = true } } }) do
  local M = fresh(c[2]); local f = root .. "/colosseum_save.lua"; os.remove(f)
  local ok, e = M.put(root, "colosseum_save.lua", A); check(ok and read(f) == A, c[1] .. ": a first save " .. tostring(e))
  ok, e = M.put(root, "colosseum_save.lua", B); check(ok and read(f) == B, c[1] .. ": a second save " .. tostring(e))
  check(M.exists(f) and not M.exists(f .. "x"), c[1] .. ": exists")
  check(not read(f .. ".tmp55") and not read(f .. ".bak55"), c[1] .. ": nothing left behind")
  ok = M.put(root, "colosseum_save.lua", A, { forceBak = true }); check(ok and read(f) == A, c[1] .. ": the .bak way")
end
-- renames refused as well: LOVE's own calls
love = love or {}
love.filesystem = { getSaveDirectory = function() return root end, write = function(p, s) write(root .. "/" .. p, s); return true end, read = function(p) return read(root .. "/" .. p) end,
  getInfo = function(p) return read(root .. "/" .. p) and { type = "file", modtime = 5 } end, remove = function(p) return os.remove(root .. "/" .. p) end }
local M = fresh({ CreateFileW = true }); local rn = os.rename; os.rename = function() return nil, "denied" end
local f = root .. "/colosseum_save.lua"; write(f, A)
local ok, e = M.put(root, "colosseum_save.lua", B); check(ok and read(f) == B and M.stats.loveWrites == 1, "no renames: still saved " .. tostring(e))
check(not read(f .. ".bak55"), "its safety copy is gone again")
love.filesystem.write = function(p, s) write(root .. "/" .. p, p:find("bak55") and s or s:sub(1, 5)); return true end
love.filesystem.getInfo = function(p) return read(root .. "/" .. p) and {} end
ok = M.put(root, "colosseum_save.lua", A); check(not ok and read(f .. ".bak55") == B, "a cut write: reported, the copy is kept")
os.rename = rn
-- a complete newer save that was waiting
M = fresh(nil); write(f, A); write(f .. ".tmp55", B); os.remove(f .. ".bak55")
M.recoverDir(root, { "colosseum_save.lua", "colosseum_save.lua.tmp55" }, {}, false, function() return true end); check(read(f) == B and not read(f .. ".tmp55"), "the newer save is taken")
write(f, A); write(f .. ".tmp55", B)
M.recoverDir(root, { "colosseum_save.lua", "colosseum_save.lua.tmp55" }, {}, false, function() return false end); check(read(f) == A, "an older leftover is not")
write(f, A); write(f .. ".tmp55", "return { a =")
M.recoverDir(root, { "colosseum_save.lua", "colosseum_save.lua.tmp55" }, {}, false, function() return true end); check(read(f) == A, "a broken one is not")
for _, s in ipairs({ "", ".tmp55", ".bak55" }) do os.remove(f .. s) end; os.execute('rmdir "' .. root:gsub("/", "\\") .. '" 2>NUL')
print(("colosseum_xbsave1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
