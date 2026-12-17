-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- DISK HELPERS FOR THE TEXTURE ENHANCER (texture round 2): free space on the
-- drive a folder is on, the drives a player could pick instead (Windows),
-- and a directory listing for REMOVE (so files a crash left out of the index
-- are freed too). Windowless: FFI calls into the OS, no shell, no console.
--
--   Windows: GetDiskFreeSpaceExA, GetLogicalDrives / GetDriveTypeA,
--            FindFirstFileA / FindNextFileA / FindClose.
--   Linux / Android (64-bit): statvfs; listing through opendir / readdir is
--            not portable across libc struct layouts, so folders outside LOVE's
--            save folder fall back to the index (see TexEnhanceStore.removeAll).
--   Anything else: nil ("unknown") - the screen then does not prompt.

local D = {}

local ffiOk, ffi = pcall(require, "ffi")
local win = ffiOk and ffi.os == "Windows"
local declared = false

local function declare()
  if declared or not ffiOk then return end
  declared = true
  if win then
    pcall(ffi.cdef, [[
      int GetDiskFreeSpaceExA(const char *dir, uint64_t *freeToCaller, uint64_t *total, uint64_t *totalFree);
      uint32_t GetLogicalDrives(void);
      uint32_t GetDriveTypeA(const char *root);
      typedef struct { uint32_t lo, hi; } TEX_FILETIME;
      typedef struct {
        uint32_t attrs; TEX_FILETIME c, a, w; uint32_t sizeHi, sizeLo, r0, r1;
        char name[260]; char alt[14];
      } TEX_FIND_DATAA;
      void *FindFirstFileA(const char *pattern, TEX_FIND_DATAA *data);
      int FindNextFileA(void *h, TEX_FIND_DATAA *data);
      int FindClose(void *h);
    ]])
  elseif ffi.os == "Linux" and ffi.abi("64bit") then
    pcall(ffi.cdef, [[
      typedef struct {
        unsigned long f_bsize, f_frsize;
        uint64_t f_blocks, f_bfree, f_bavail, f_files, f_ffree, f_favail;
        unsigned long f_fsid, f_flag, f_namemax;
        int spare[6];
      } TEX_STATVFS;
      int statvfs(const char *path, TEX_STATVFS *buf);
    ]])
  end
end

-- free bytes for this program on the drive holding `path` (an existing folder
-- or one of its parents), or nil when it cannot be told
function D.free(path)
  if not ffiOk or type(path) ~= "string" or path == "" then return nil end
  declare()
  local p = path:gsub("\\", "/")
  -- walk up to a folder that exists (the store folder may not exist yet)
  for _ = 1, 64 do
    if win then
      local q = p:gsub("/", "\\")
      if not q:find("\\$") then q = q .. "\\" end
      local fr = ffi.new("uint64_t[1]")
      local ok, r = pcall(ffi.C.GetDiskFreeSpaceExA, q, fr, nil, nil)
      if ok and r ~= 0 then return tonumber(fr[0]) end
    elseif ffi.os == "Linux" and ffi.abi("64bit") then
      local buf = ffi.new("TEX_STATVFS")
      local ok, r = pcall(ffi.C.statvfs, p, buf)
      if ok and r == 0 then return tonumber(buf.f_bavail) * tonumber(buf.f_frsize) end
    else
      return nil
    end
    local parent = p:match("^(.*)/[^/]+/?$")
    if not parent or parent == "" or parent == p then break end
    p = parent
  end
  return nil
end

-- Windows: the fixed / removable drives with their free bytes, most free first
function D.drives()
  if not win then return {} end
  declare()
  local ok, mask = pcall(ffi.C.GetLogicalDrives)
  if not ok then return {} end
  mask = tonumber(mask)
  local out = {}
  for i = 0, 25 do
    if math.floor(mask / 2 ^ i) % 2 == 1 then
      local root = string.char(65 + i) .. ":\\"
      local okT, t = pcall(ffi.C.GetDriveTypeA, root)
      t = okT and tonumber(t) or 0
      -- 2 removable, 3 fixed (network / CD / RAM disks are not offered)
      if t == 2 or t == 3 then
        local fr = D.free(root)
        if fr then out[#out + 1] = { root = string.char(65 + i) .. ":", free = fr, removable = t == 2 } end
      end
    end
  end
  table.sort(out, function(a, b) return a.free > b.free end)
  return out
end

-- the names in a real folder (files and folders, no "." / ".."), or nil
function D.list(dir)
  if not ffiOk or type(dir) ~= "string" then return nil end
  declare()
  if win then
    local data = ffi.new("TEX_FIND_DATAA")
    local pat = (dir:gsub("/", "\\"):gsub("\\$", "")) .. "\\*"
    local ok, h = pcall(ffi.C.FindFirstFileA, pat, data)
    if not ok or h == nil or ffi.cast("intptr_t", h) == -1 then return nil end
    local out = {}
    for _ = 1, 200000 do
      local n = ffi.string(data.name)
      if n ~= "." and n ~= ".." then out[#out + 1] = { name = n, dir = math.floor(data.attrs / 16) % 2 == 1 } end
      if ffi.C.FindNextFileA(h, data) == 0 then break end
    end
    ffi.C.FindClose(h)
    return out
  end
  return nil
end

-- "12.3 GB" / "850 MB"
function D.text(bytes)
  if not bytes then return "?" end
  if bytes >= 1024 ^ 3 then return ("%.1f GB"):format(bytes / 1024 ^ 3) end
  return ("%d MB"):format(math.floor(bytes / 1048576 + 0.5))
end

-- does a store of `need` bytes fit on the drive holding `path`, with a margin?
-- returns ok, free (nil = unknown: treated as fitting)
D.MARGIN = 2 * 1024 ^ 3 -- keep 2 GB free for the system / the game
function D.fits(path, need)
  local fr = D.free(path)
  if not fr then return true, nil end
  return fr - (need or 0) >= D.MARGIN, fr
end

return D
