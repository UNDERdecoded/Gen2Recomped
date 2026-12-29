import ctypes
import sys
from pathlib import Path

lua = ctypes.WinDLL('C:/Program Files/LOVE/lua51.dll')
lua.luaL_newstate.restype = ctypes.c_void_p
lua.luaL_openlibs.argtypes = [ctypes.c_void_p]
lua.luaL_loadfile.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
lua.lua_pcall.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int]
lua.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
lua.lua_tolstring.restype = ctypes.c_char_p
state = lua.luaL_newstate()
lua.luaL_openlibs(state)
# script arguments: expose them as the `arg` table, like the stock lua executable
lua.luaL_loadstring.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
extra = sys.argv[2:]
if extra:
    def quote(a):
        # a Lua long string cannot be broken by a quote or a backslash
        return '[==[' + a + ']==]'
    literal = '{' + ','.join('[%d]=%s' % (i + 1, quote(a)) for i, a in enumerate(extra)) + '}'
    lua.luaL_loadstring(state, ('arg=' + literal).encode())
    lua.lua_pcall(state, 0, 0, 0)
status = lua.luaL_loadfile(state, str(Path(sys.argv[1])).encode())
if status == 0:
    status = lua.lua_pcall(state, 0, -1, 0)
if status:
    print(lua.lua_tolstring(state, -1, None).decode(errors='replace'))
sys.exit(status)
