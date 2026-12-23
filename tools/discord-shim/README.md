# Discord Social SDK shim

`recomped_discord_shim` is a small C library between the game (LuaJIT FFI,
`src/online/discord/SocialSdk.lua`) and Discord's **Social SDK** (a C++
library with a C API, `cdiscord.h`). It turns the SDK's callbacks into a
queue of JSON events the game pops once a frame, so Lua is never called
back from C++. The contract is `recomped_discord_shim.h` (ABI 1); the game
refuses a shim with another ABI.

The game does **not** need this shim: it binds the SDK's C API directly
(`src/online/discord/SdkFfi.lua`). The shim is an alternative for platforms
where that is not possible. The game does **not** ship the SDK or this shim. A player (or a packager)
builds the shim against their own copy of the SDK and puts both libraries
in one folder: see `docs/discord-setup.md`, "Friends and invites on PC".

## Build

You need the Social SDK download from the Discord Developer Portal (it
contains `include/cdiscord.h` and the `discord_partner_sdk` library) and a
C compiler for your OS (64-bit, like LÖVE).

CMake (any OS):

```
cmake -S tools/discord-shim -B build-shim -DDISCORD_SDK=C:/path/to/discord_social_sdk
cmake --build build-shim --config Release
```

Or one line:

```
:: Windows, "x64 Native Tools Command Prompt for VS"
cl /LD /O2 /I %SDK%\include tools\discord-shim\recomped_discord_shim.c %SDK%\lib\release\discord_partner_sdk.lib /Fe:recomped_discord_shim.dll

# Linux
gcc -shared -fPIC -O2 -I$SDK/include tools/discord-shim/recomped_discord_shim.c \
    -L$SDK/lib/release -ldiscord_partner_sdk -Wl,-rpath,'$ORIGIN' -o librecomped_discord_shim.so

# macOS
clang -dynamiclib -O2 -I$SDK/include tools/discord-shim/recomped_discord_shim.c \
    -L$SDK/lib/release -ldiscord_partner_sdk -Wl,-rpath,@loader_path -o librecomped_discord_shim.dylib
```

(If your SDK version keeps its libraries elsewhere, e.g. `lib/` or
`bin/release/`, point `-L` / CMake there.)

## Notes

* Every SDK call is in `recomped_discord_shim.c`. It was written against
  the Social SDK's documented C API (the one `discordpp.h` wraps) without a
  copy of the SDK at hand, so a newer SDK that renamed a function shows up
  as a compile error in this one file; fix the name there. Ownership follows
  `discordpp.h`: objects handed to a callback are dropped by it, strings
  are freed with `Discord_Free`.
* Nothing here logs, and the shim never touches the network itself.
* Test without the SDK: `python tools/run_lua_check.py tests/discord_client_test.lua`
  checks the FFI declarations against `recomped_discord_shim.h` and drives
  the Lua side with a fake library.
