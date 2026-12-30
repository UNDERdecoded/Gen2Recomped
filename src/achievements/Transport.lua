-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: the three local connections RL_SESSION can name (ach1).
--
--   \\.\pipe\RecompLauncher-<session>   Windows named pipe (byte mode)
--   /path/to/socket                     Linux / macOS unix socket
--   tcp:<port>:<key>                    Android: 127.0.0.1 only, the key is
--                                       the first line
--
-- Anything else is refused, so the variable can never point the game at
-- another machine. Every call returns at once. A connection is
--   write(str) -> bytes taken (0 = full) | nil (gone)
--   read(max)  -> bytes ("" = nothing)  | nil (gone)
--   close()

local Transport = {}

function Transport.parse(session)
  if type(session) ~= "string" or #session > 400 or session:find("[%c]") then return nil end
  if session:match("^\\\\%.\\pipe\\RecompLauncher%-[%w%-_]+$") then return "pipe", session end
  local port, key = session:match("^tcp:(%d+):([%w%-_%.=%+/]+)$")
  if port then
    port = tonumber(port)
    if port < 1 or port > 65535 then return nil end
    return "tcp", port, key
  end
  if session:sub(1, 1) == "/" and #session < 100 then return "unix", session end
  return nil
end

-- each C declaration on its own: another module may already have made it
local function cdefs(ffi, list)
  for _, d in ipairs(list) do pcall(ffi.cdef, d) end
end

------------------------------------------------------------------ Windows

local win
local function winApi()
  if win ~= nil then return win end
  win = false
  local ok, ffi = pcall(require, "ffi")
  if not ok or ffi.os ~= "Windows" then return win end
  cdefs(ffi, {
    "void* CreateFileA(const char*, uint32_t, uint32_t, void*, uint32_t, uint32_t, void*);",
    "int SetNamedPipeHandleState(void*, uint32_t*, uint32_t*, uint32_t*);",
    "int PeekNamedPipe(void*, void*, uint32_t, uint32_t*, uint32_t*, uint32_t*);",
    "int ReadFile(void*, void*, uint32_t, uint32_t*, void*);",
    "int WriteFile(void*, const void*, uint32_t, uint32_t*, void*);",
    "int CloseHandle(void*);",
  })
  local okL, k = pcall(ffi.load, "kernel32")
  if okL then win = { ffi = ffi, k = k } end
  return win
end

local Pipe = {}
Pipe.__index = Pipe

function Pipe:avail()
  local n = self.ffi.new("uint32_t[1]")
  if self.k.PeekNamedPipe(self.h, nil, 0, nil, n, nil) == 0 then return nil end
  return tonumber(n[0])
end

function Pipe:read(max)
  local have = self:avail()
  if not have then return nil end
  if have == 0 then return "" end
  local want = math.min(have, max)
  local buf, n = self.ffi.new("uint8_t[?]", want), self.ffi.new("uint32_t[1]")
  if self.k.ReadFile(self.h, buf, want, n, nil) == 0 then return self:avail() and "" or nil end
  return self.ffi.string(buf, n[0])
end

function Pipe:write(s)
  local n = self.ffi.new("uint32_t[1]")
  if self.k.WriteFile(self.h, s, #s, n, nil) == 0 then return self:avail() and 0 or nil end
  return tonumber(n[0])
end

function Pipe:close()
  if self.h then self.k.CloseHandle(self.h); self.h = nil end
end

local function openPipe(name)
  local w = winApi()
  if not w then return nil end
  -- GENERIC_READ | GENERIC_WRITE, no sharing, OPEN_EXISTING; SECURITY_SQOS_PRESENT
  -- (anonymous): whoever made the pipe cannot act as this user through it
  local h = w.k.CreateFileA(name, 0xC0000000, 0, nil, 3, 0x00100000, nil)
  if h == nil or w.ffi.cast("intptr_t", h) == -1 then return nil end
  local mode = w.ffi.new("uint32_t[1]", 1) -- PIPE_READMODE_BYTE | PIPE_NOWAIT: a full pipe answers 0 at once
  if w.k.SetNamedPipeHandleState(h, mode, nil, nil) == 0 then w.k.CloseHandle(h); return nil end
  return setmetatable({ ffi = w.ffi, k = w.k, h = h }, Pipe)
end

------------------------------------------------------------------ unix

local Unix = {}
Unix.__index = Unix

local function sockaddr(ffi, path)
  local mac = ffi.os == "OSX" or ffi.os == "BSD"
  local len = 2 + #path + 1
  local a = ffi.new("uint8_t[?]", 110)
  if mac then a[0], a[1] = len, 1 else ffi.cast("uint16_t*", a)[0] = 1 end -- AF_UNIX
  ffi.copy(a + 2, path)
  return a, len
end
Transport._sockaddr = sockaddr

local function openUnix(path)
  local ok, ffi = pcall(require, "ffi")
  if not ok or ffi.os == "Windows" then return nil end
  cdefs(ffi, {
    "int socket(int, int, int);", "int connect(int, const void*, unsigned int);",
    "int fcntl(int, int, ...);", "int close(int);",
    "intptr_t send(int, const void*, size_t, int);", "intptr_t recv(int, void*, size_t, int);",
    "int setsockopt(int, int, int, const void*, unsigned int);",
  })
  local mac = ffi.os == "OSX"
  local C = ffi.C
  local fd = C.socket(1, 1, 0)
  if fd < 0 then return nil end
  local one = ffi.new("int[1]", 1)
  if mac then C.setsockopt(fd, 0xffff, 0x1022, one, 4) end -- SO_NOSIGPIPE
  -- O_NONBLOCK before connect: a launcher with a full backlog is "not there yet"
  C.fcntl(fd, 4, ffi.cast("int", mac and 0x4 or 0x800))
  local addr, len = sockaddr(ffi, path)
  if C.connect(fd, addr, len) ~= 0 then C.close(fd); return nil end
  return setmetatable({ ffi = ffi, fd = fd, again = mac and 35 or 11, flags = mac and 0 or 0x4000 }, Unix)
end

function Unix:read(max)
  local buf = self.ffi.new("uint8_t[?]", max)
  local n = tonumber(self.ffi.C.recv(self.fd, buf, max, 0))
  if n > 0 then return self.ffi.string(buf, n) end
  if n < 0 and (self.ffi.errno() == self.again or self.ffi.errno() == 4) then return "" end
  return nil
end

function Unix:write(s)
  local n = tonumber(self.ffi.C.send(self.fd, s, #s, self.flags)) -- MSG_NOSIGNAL on Linux
  if n >= 0 then return n end
  if self.ffi.errno() == self.again or self.ffi.errno() == 4 then return 0 end
  return nil
end

function Unix:close() if self.fd then self.ffi.C.close(self.fd); self.fd = nil end end

------------------------------------------------------------------ tcp, this device only

local Tcp = {}
Tcp.__index = Tcp

local function openTcp(port, key)
  local ok, socket = pcall(require, "socket")
  if not ok or type(socket) ~= "table" or not socket.tcp then return nil end
  local s = socket.tcp()
  if not s then return nil end
  s:settimeout(0)
  local okC, err = s:connect("127.0.0.1", port)
  if not okC and err ~= "timeout" and err ~= "Operation already in progress" then s:close(); return nil end
  return setmetatable({ s = s, socket = socket, ready = okC == 1, greet = key .. "\n", since = socket.gettime() }, Tcp)
end

function Tcp:settle()
  if not self.ready then
    local _, w = self.socket.select(nil, { self.s }, 0)
    if not (w and w[1]) then return self.socket.gettime() - self.since < 5 and "wait" or nil end
    if not self.s:getpeername() then return nil end
    self.ready = true
  end
  if self.greet then
    local n = self:raw(self.greet)
    if n == nil then return nil end
    self.greet = self.greet:sub(n + 1)
    if self.greet ~= "" then return "wait" end
    self.greet = nil
  end
  return "ok"
end

function Tcp:raw(s)
  local last, err, part = self.s:send(s)
  if last then return last end
  if err == "timeout" then return part or 0 end
  return nil
end

function Tcp:write(s)
  local st = self:settle()
  if st == nil then return nil end
  if st == "wait" then return 0 end
  return self:raw(s)
end

function Tcp:read(max)
  if not self.ready then return self:settle() and "" or nil end
  local data, err, part = self.s:receive(math.min(max, 8192))
  if data then return data end
  if err == "timeout" then return part or "" end
  if part and part ~= "" then return part end
  return nil
end

function Tcp:close() if self.s then self.s:close(); self.s = nil end end

------------------------------------------------------------------

-- the session string this launch was given, or nil
function Transport.session()
  local v = os.getenv("RL_SESSION")
  if v and v ~= "" then return v end
  return nil
end

-- session -> open() for Channel, or nil when the string is not one of the three
function Transport.opener(session)
  local kind, a, b = Transport.parse(session)
  if kind == "pipe" then return function() return openPipe(a) end end
  if kind == "unix" then return function() return openUnix(a) end end
  if kind == "tcp" then return function() return openTcp(a, b) end end
  return nil
end

return Transport
