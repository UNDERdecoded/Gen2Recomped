"""Run a Lua check using the LuaJIT library bundled with the local LOVE install."""
import ctypes
import sys
import json

lua = ctypes.CDLL(r"C:\Program Files\LOVE\lua51.dll")
lua.luaL_newstate.restype = ctypes.c_void_p
lua.luaL_openlibs.argtypes = [ctypes.c_void_p]
lua.luaL_loadfile.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
lua.luaL_loadstring.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
lua.lua_pcall.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int]
lua.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
lua.lua_tolstring.restype = ctypes.c_char_p
lua.lua_close.argtypes = [ctypes.c_void_p]
state = lua.luaL_newstate()
lua.luaL_openlibs(state)
arguments = ','.join('[' + str(i) + ']=' + json.dumps(value) for i, value in enumerate(sys.argv[1:]))
lua.luaL_loadstring(state, ('arg = {' + arguments + '}; package.searchers = package.searchers or package.loaders').encode())
lua.lua_pcall(state, 0, 0, 0)
code = lua.luaL_loadfile(state, sys.argv[1].encode())
if not code:
    code = lua.lua_pcall(state, 0, -1, 0)
if code:
    # -- gen3t1: Lua's print goes through lua51.dll's own C stdout buffer and this
    # print through Python's, so the error used to land in the MIDDLE of the
    # test's output and the run looked like a silent exit after the last line
    # Lua happened to flush.  Take the message, flush Lua's stdout, then say it.
    raw = lua.lua_tolstring(state, -1, None)
    message = raw.decode(errors="replace") if raw else "(non-string error object)"
    lua.luaL_loadstring(state, b"io.stdout:flush()")
    lua.lua_pcall(state, 0, 0, 0)
    print("LUA ERROR: " + message, flush=True)
else:
    lua.luaL_loadstring(state, b"io.stdout:flush()")  # -- gen3t1
    lua.lua_pcall(state, 0, 0, 0)
lua.lua_close(state)
sys.exit(bool(code))
