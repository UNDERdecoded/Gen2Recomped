# Discord: user setup

Gen2Recomped's Discord features, what each needs, and how to set them up.
Nothing here is required to play online: private lobbies (HOST WITH
FRIENDS / JOIN FRIEND, LINK > HOST / JOIN, direct and short codes) work
without Discord and without any server.

| Feature | Works on | Needs |
|---|---|---|
| **Sign in with Discord** (name + picture top right of the launcher) | PC (Windows / macOS / Linux) and Android | Developer Portal: Public Client + loopback redirects (below). No server. |
| Sign in through a Link Hub (links the account to that hub's world identity; iOS / consoles; Android's fallback) | everywhere the hub is reachable | the hub's Discord service + the client secret in the hub's environment |
| **Friends list, Discord invites, Join buttons, SDK Rich Presence** | PC | Discord's Social SDK library in the save folder (below); no compiling |
| Rich Presence through the Discord app (no SDK) | PC with the Discord app running | nothing (src/core/DiscordPresence.lua, already in the game) |
| **Invite links** `recomped://join/...` | everywhere | nothing: the link carries the private lobby's own code |
| https invite pages `https://<hub>/i/...` | any browser | a Link Hub with the Discord service and a public https address |
| Discord bot `/invite`, `/join` | Discord | a Link Hub with the Discord service, the app's public key, the bot token (once) |
| **Discord invites on Xbox** (and any device without the SDK): device-code sign-in, invite popups, INVITE A FRIEND (section 3c) | Xbox UWP, phones, PCs signed in through a hub | a Link Hub with the Discord service + client secret; the bot token in the hub's environment for DMs to players not in the game |

Application ID: `1541283827459170324` (public; it is in the game).
**Secrets** (the client secret, the bot token) are never in the game or the
repository; they are environment variables on the hub's server only.

---

## 1. Developer Portal (https://discord.com/developers/applications, your app)

### OAuth2

1. **Public Client: ON.** (OAuth2 page.) This is what lets the game sign in
   with PKCE and no client secret, so sign-in works for everyone, also when
   the official server is down or unused.
2. **Redirects**, add all of these exactly:
   ```
   http://127.0.0.1:53134/discord/callback
   http://127.0.0.1:53135/discord/callback
   http://127.0.0.1:53136/discord/callback
   discord-1541283827459170324:/authorize/callback     (Android: opens the app itself, DiscordReturnActivity)
   ```
   (the game listens on the first free one of these ports for the browser's
   return; `src/online/discord/Auth.lua`, `Auth.PORTS`). **Android uses the
   same three** (adl1): the game opens the browser, the player approves, the
   browser's return is answered at once by a listener thread on the phone's
   own 127.0.0.1 port (adl2: `LoopbackListen.lua` / `loopback_worker.lua`;
   it keeps running while the game's main loop is paused in the background),
   and the sign-in finishes as soon as the player switches back to the game.
   If the browser still says it can't reach 127.0.0.1, copy its address bar
   and pick **PASTE BROWSER ADDRESS** in the Discord button's menu: the
   address holds `?code=...&state=...`, which finishes the same sign-in. HTTPS goes through the APK's
   `GameActivity.httpRequest`; no hub and no secret. (An APK without that
   bridge, or no free port, falls back to hub sign-in.)
3. **Later**, when a hub with the Discord service runs (optional; not added
   yet while the server is down): also add
   `https://<your hub's domain>/auth/discord/callback`.
   Note: with Public Client on, Discord still accepts the client secret from
   the hub, so both ways work at once.

Scopes the game asks for: `identify`; with the Social SDK installed also
`openid sdk.social_layer_presence` (Discord's default presence scopes).
Nothing else (no email, no servers, no messages).

### Discord Social SDK

1. In the app's **Discord Social SDK** section, complete the getting-started
   form so the SDK (and the `sdk.social_layer_presence` scope) is enabled
   for the app.
2. Download the **Social SDK** package there (for each OS you build for).

### Rich Presence art

**Rich Presence > Art Assets**: upload one image with the key `logo`
(the game sets `large_image = "logo"`). Use your own original artwork.

### Bot (optional)

1. **Bot** page: create the bot user. Copy its **token** once (it goes into
   the hub's environment, never into a file in the repo).
2. **General Information**: copy the **Public Key** (hex) into the hub's
   config `discord.publicKey`.
3. **Interactions Endpoint URL**: `https://<your hub's domain>/discord/interactions`
   (save it after the hub is running: Discord sends a signed test request).
4. Invite the bot to your server with the `applications.commands` scope.

---

## 2. Friends and invites on PC: the Social SDK file

Packaged builds made with the SDK at hand (section 2b) already carry it:
players copy nothing. For a build without it (or running from source), the
game never downloads anything; a player who wants friends and Discord
invites puts **Discord's library** (from the Social SDK download,
tested with **1.11.25943**) in **one folder**. The game binds the SDK's C
API (`cdiscord.h`) straight from LuaJIT (`src/online/discord/SdkFfi.lua`):
nothing to compile.

| OS | file (from the SDK zip) | where it is in the zip |
|---|---|---|
| Windows (x64) | `discord_partner_sdk.dll` | `bin/release/` (`bin/release/arm64/` for Windows on ARM) |
| macOS | `libdiscord_partner_sdk.dylib` | `lib/release/` |
| Linux | `libdiscord_partner_sdk.so` | `lib/release/` |

The folder, first found wins:

1. `$POKEPORT_DISCORD_SDK_DIR` (if set; handy for testing straight from
   the unzipped SDK, e.g. `.../discord_social_sdk/bin/release`)
2. `<save folder>/discord_social_sdk/` (the launcher's Online Hub >
   DISCORD page has an **OPEN THE SAVE FOLDER** button that creates it;
   Windows: `%APPDATA%\LOVE\<identity>\discord_social_sdk`)
3. `discord_social_sdk/` next to the game
4. next to the game itself (beside the .exe; in a packaged build also the
   AppImage's `discord_social_sdk/` and the .app's `Contents/Frameworks/`)

Never commit the SDK to the repository (public): Discord's terms allow
shipping it only inside the game's packages (section 2b).

Optional: `tools/discord-shim/` is a small C layer with the same job; if
its library (`recomped_discord_shim.dll` / `.dylib` / `.so`) sits beside
Discord's, it is used instead of the direct binding (for a platform where
LuaJIT's FFI can't be used).

When the SDK connects, it registers the game's launch command with Discord
(Windows: under the current user's registry, `discord-1541283827459170324`)
so Discord's "Join" can start the game.

Then: sign in (top right of the launcher). If you signed in before the
files were there, sign out and in again (the SDK scope is only asked for
when the SDK is installed). The launcher's DISCORD page and the game's
LINK > DISCORD then list your friends (playing this game first) with
**INVITE TO WORLD** / **INVITE TO BATTLE**, and incoming invites with
**ACCEPT**. Discord's own "Join" button works too, and the game registers
its launch command so Discord can start it for a join.

Without the files the friends/invite parts hide themselves; sign-in,
the name and picture, and links still work.

---

## 2b. Shipping the SDK with the game (packaged builds)

Release builds can carry Discord's library beside the game, so players copy
nothing. `scripts/build.sh` (`ship_discord_sdk`) takes it at BUILD time from:

1. `$DISCORD_SOCIAL_SDK_DIR` if set (an unzipped SDK: `bin/release`,
   `lib/release`, or the vendor layout below), else
2. `vendor/discord_social_sdk/<platform>/` in the repo folder. This folder is
   **git-ignored on purpose** (`.gitignore`, "discord1"): fill it once by hand
   from your SDK download and every local build ships Discord, nothing to set.

```
vendor/discord_social_sdk/
  windows-x64/discord_partner_sdk.dll     <- SDK bin/release/
  linux-x64/libdiscord_partner_sdk.so     <- SDK lib/release/
  macos/libdiscord_partner_sdk.dylib      <- SDK lib/release/ (universal)
  License-Notices.txt                     <- SDK root (shipped as discord_social_sdk_notices.txt)
```

No krisp files: they are Discord's voice add-on, loaded only for voice, which
the game does not use (the Windows DLL imports only Windows system DLLs).

| Build | Ships | Where |
|---|---|---|
| Windows x64 zip (and the MSIX made from it) | `discord_partner_sdk.dll` | beside `Gen2Recomped.exe` |
| macOS .app | `libdiscord_partner_sdk.dylib` | `Contents/Frameworks/` (signed by `codesign --deep` with the app) |
| Linux x86_64 AppImage | `libdiscord_partner_sdk.so` | `$APPDIR/discord_social_sdk/` |
| Linux arm64 AppImage | nothing | the SDK has no linux-arm64 library (1.11): sign-in only |
| Windows arm64 | not built today | the SDK has `bin/release/arm64/`; add it if an arm64 build appears |
| Android / iOS | nothing | the SDK's `.aar` / `.xcframework` need Java / Swift-side setup the game's loader does not do; Android signs in directly (loopback), iOS through a hub; both use links |
| Xbox / PS5 / Switch | nothing | no Social SDK for these here; links only |

A build without the library still runs: it prints a note and that build has
Discord sign-in but no friends/invites.

**GitHub Actions** (`.github/workflows/release.yml`: the macOS, Windows and
Linux jobs; the MSIX is made from the Windows build). GitHub can only use
files that are in the repo or downloadable, and Discord's download needs a
login, so CI takes the SDK from one of two places, in this order:

*A. A private GitHub repository (preferred).* One time:

1. On GitHub, create a new repository, e.g. `discord-sdk-vendor`, and make it
   **Private**. (Any name works; see step 5.)
2. Upload exactly these 5 files from your local `vendor/discord_social_sdk/`
   folder, keeping the folders (Add file > Upload files, drag the folders in):
   ```
   windows-x64/discord_partner_sdk.dll
   linux-x64/libdiscord_partner_sdk.so
   macos/libdiscord_partner_sdk.dylib
   License-Notices.txt
   VERSION
   ```
   (All three libraries must be there: CI checks for them.)
3. Create a token that can only read that one repo: GitHub > your picture >
   Settings > Developer settings > Personal access tokens > **Fine-grained
   tokens** > Generate new token. Repository access: **Only select
   repositories** > the private repo. Permissions > Repository permissions >
   **Contents: Read-only** (leave everything else at "No access"; Metadata
   read-only is added automatically). Pick an expiry and generate; copy it.
4. In THIS repo (`Gen2Recomped`): Settings > Secrets and variables > Actions >
   **Secrets** > New repository secret: name `DISCORD_SDK_REPO_TOKEN`, value =
   the token.
5. Only if your private repo is not `UNDERdecoded/discord-sdk-vendor`: same
   page > **Variables** > New repository variable: name `DISCORD_SDK_REPO`,
   value = `owner/name` of the private repo.

The next release run checks it out (without keeping the token), moves the
files out of the workspace, and every desktop build ships the library. When
the token expires, CI warns and ships without it until you renew the secret.
When you update the SDK, replace the files in the private repo.

*B. A private download link (fallback).* Put a zip somewhere a plain HTTPS GET
can fetch (a private bucket with a long, unguessable link): Discord's own
`DiscordSocialSdk-<version>.zip` unchanged, or a zip of the vendor layout
above. Add the secret `DISCORD_SOCIAL_SDK_URL` = that link. Used only when A
gave nothing.

With neither, the "Discord Social SDK" steps post a notice and the release
builds ship Discord sign-in without friends/invites.

**Licence (Discord Social SDK Terms, effective March 17 2025, section 2):**
2.a grants "a limited, non-exclusive, non-transferable, non-assignable,
revocable license to use the Discord Social SDK ... and to distribute the
Discord Social SDK as integrated into your Application", not sublicensable;
2.b forbids to "modify, create derivative works, copy, reproduce,
redistribute, rent, lease, sell, or syndicate access to the Discord Social
SDK". So the library may ship **inside the game's packages**, but must not be
offered on its own -- which is what committing it to this **public**
repository would do. Keep it in the git-ignored folder / private storage.
Also from the terms: Discord may review the integration before it launches to
users ("Integration Requirements"), the integration must not be
offered to players under 13 ("Age Requirement"), and the open-source notices in
`License-Notices.txt` travel with the library (the build copies them).

### In-app updates: the library inside the update package (upd2)

The launcher's UPDATE replaces only the game files, never what sits beside the
executable, so a player who updated in-app used to have the new Discord code
and no library. Now the release's payload job also makes one payload per
desktop platform, `Gen2Recomped-<v>-payload-<platform>.love` (windows-x64,
linux-x64, macos): the shared game files plus `native/` (the library, its
notices and `native-manifest.json` with each file's sha256), made by
`scripts/pack_payload_variants.py` from the same SDK source as the builds and
listed in `sha256sums.txt`. The updater downloads its own platform's payload
(the shared `Gen2Recomped-<v>.love` stays the payload everywhere else),
verifies it, and extracts `native/` into `<save folder>/native/<v>/`, checking
every file against the manifest (`src/update/Native.lua`); `SocialSdk` looks
there first for that version. An install that an older launcher updated with
the shared payload fetches its platform payload once on its next update check
and takes the library from it. A fresh full install downloads nothing.

The SDK is never a release asset of its own: it only travels inside the
game's own update package, as the terms require ("as integrated into your
Application"). The variants are `.love` files named `-payload-`, so
RecompLauncher (which installs the `.zip` / `.AppImage` named for the
player's system) never takes one for the build. With no SDK source in CI
there are no variants and updates are sign-in only, as before. Android
updates install the whole APK; iOS, the consoles and Linux arm64 have no
Social SDK build.
## 3. Private lobbies and invites

An invite always carries the code the host is actually using:

* a game hosting with LINK > HOST (a direct code, or a short code): that code
* a world (LINK > WORLDS > HOST): the world code
* the launcher's own Link Hub (HOST WITH FRIENDS): the hub's share code
* the official server's world: its world code

The Discord join secret is `join:<m|w|t|h>:<CODE>[@<game>]`; accepting it
runs the same path as pasting the code: in a game, LINK's join / the world
join; in the launcher, a game pick and then LauncherHub's pending join, or
JOIN FRIEND for a hub code. No official server is involved.

**Phones and Xbox** (no SDK): LINK > DISCORD > SHARE A LINK (or the
launcher's DISCORD page) copies / shares a message with the code and
`recomped://join/<kind>/<CODE>?game=<id>`, plus the hub's https page when
a hub with the Discord service is known. The friend pastes the whole
message in the launcher's JOIN FRIEND (the code is read out of the link),
types the code in a game's LINK > JOIN, or opens the link.

Opening `recomped://` links needs the OS to know the scheme:

* Windows (by hand, per user): save as `recomped.reg` with your paths and
  double-click it:
  ```
  Windows Registry Editor Version 5.00
  [HKEY_CURRENT_USER\Software\Classes\recomped]
  @="URL:Gen2Recomped"
  "URL Protocol"=""
  [HKEY_CURRENT_USER\Software\Classes\recomped\shell\open\command]
  @="\"C:\\Path\\To\\Gen2Recomped.exe\" \"%1\""
  ```
  The game reads a `recomped://` argument at start and takes the invite.
* Android / iOS / Xbox packages: the scheme is **not registered yet** (needs
  an intent filter / URL type and the native bridge to hand the URL to Lua).
  Until then the link's page and the code paste are the way in.

---

## 3b. In the games: LINK > DISCORD and the invite popup

Every game has a DISCORD entry: Gen 1-5 in the LINK menu, Colosseum and
Colosseum+ in their LINK menu (L), XD in START (before EXIT). It shows the
same pages, drawn with that game's own font, windows, cursor and sounds
<!-- cprename1 --> (Colosseum+ is shown to players as "Pokemon Colosseum: Heart of Orre"; Discord's activity reads "Pokemon Colosseum: Heart of Orre - <place>"):

* your Discord name (and picture where the game's screen has room);
* FRIENDS: who is online, away, offline, and which game they are in;
  per friend JOIN (when they are in a world / battle with room: Discord
  asks them, their game shows "<name> asks to join" with LET THEM IN) and
  INVITE TO MY WORLD / INVITE TO A BATTLE;
* INVITES: ACCEPT / DECLINE (or LET THEM IN for a join request);
* SHARE A LINK (copy / the phone's share sheet);
* POPUPS: invite popups ON/OFF, "came online" popups (OFF by default),
  quiet during link battles (ON);
* SIGN IN when signed out; without Discord's library a note says friends
  and invites need it (sign-in and links still work).

THE POPUP: when a friend invites you (or asks to join), a panel slides in
from the top right over whatever is on screen -- launcher, field, battle,
cutscene -- with a soft chime at your SFX volume, for about 6 seconds.
HOLD the button it shows to accept (pad: SELECT / VIEW; keyboard: F3; touch:
tap the popup). Holding still passes the button to the game as usual; only
a full 0.8 s hold accepts. Several popups stack (three at a time). While a
link code is on screen the popup moves to the bottom right.

## 3c. Xbox (UWP): Discord invites through the Link Hub (xbi1)

Discord's Social SDK can't run in the Xbox UWP build (on Xbox it needs the
GDK and Discord's middleware approval), so the Xbox does everything through
the Link Hub (`src/online/hub/DiscordInvites.lua`, game side
`src/online/discord/HubInvites.lua`):

* **Linking (a device code).** LINK > DISCORD > SIGN IN on the Xbox shows
  `On a phone or PC open https://<hub>/link and type KQ7M-X2PD` (also on the
  launcher's DISCORD card and chip). The page sends the phone to Discord's own
  consent page; the Xbox finishes by itself (the hub's client secret, the
  Xbox's PKCE verifier). The console's browser is still one press away (OPEN
  THE PAGE AGAIN). Every device gets its own hub session for the same Discord
  account, so a PC and an Xbox can both be linked.
* **Receiving.** While the game runs it asks the hub's inbox every 6 s. An
  invite pops up exactly like an SDK one (HOLD VIEW / F3 / tap) and is in
  DISCORD > INVITES; accepting joins through the same path as any Discord
  join (ColoOnline:enterCode / OnlineWorld, the host's relay room included).
  The sender gets "is joining" / "declined". Invites to yourself are refused
  by the hub and dropped by the game.
* **Sending.** DISCORD > INVITE A FRIEND lists recent players (people you
  invited or who invited you) and TYPE A NAME OR ID (a Discord username
  linked on that hub, or any Discord user ID). The hub never sees a Discord
  friends list (that needs the SDK or a scope Discord does not hand out).
  Someone in the game gets the popup; someone not in the game gets a **DM
  from the hub's bot** with the code, the hub's https page and the
  `recomped://` link, and the invite waits 15 minutes in their game. If
  Discord refuses the DM (the person shares no server with the bot, or blocks
  server DMs) the sender is told so.
* **PC friends with the SDK.** A PC signed in through the hub (or that chose
  LINK TO THE HUB) asks the hub once a minute which of its SDK friends are
  linked there; an SDK invite to such a friend is also copied to the hub, so
  their Xbox sees it. A device that has the SDK running drops the copy (no
  double popup).

Hub side: nothing more than section 4 plus, for DMs, the bot token as an
environment variable of the running hub (`POKEPORT_DISCORD_BOT_TOKEN`, not
only for registering commands) and the bot invited to the server the
players share (Discord only lets a bot DM someone it shares a server with).
`discord.invites = false` turns the routing off, `discord.dmInvites = false`
only the DMs. The UWP package already has `internetClient`,
`internetClientServer` and `privateNetworkClientServer`
(`ports/uwp/Package.appxmanifest.in`), enough for the hub's TCP port and
the relay; no manifest change.

## 3d. Friends on phones, and SEARCH on the game's keyboard (dinv1)

Discord gives a game the friends list only through the Social SDK, and this
game ships that library for PC (Windows / macOS / Linux) only. A phone, or
an Xbox, signed in through the Link Hub therefore had only "players you
invited / who invited you", plus a letter-by-letter name picker.

* **FRIENDS ON MY PHONE** (PC: DISCORD > POPUPS, off by default; the PC must
  also be linked to the hub: DISCORD > LINK TO THE HUB). When on, the PC
  sends its friends' Discord ids + names (nothing else) to the player's own
  record on the Link Hub (`discord_friends_sync`), when the list changes and
  at most every 10 minutes. The player's phone / Xbox, signed in as the same
  Discord user, sees them in DISCORD > FRIENDS (in the game now first, then
  friends, then recent players). No other account can read the list; it
  expires after 30 days; turning the setting off wipes it at once, and
  UNLINK forgets it with the account.
* **SEARCH** heads both friends lists (PC and phone). It opens the running
  game's own naming keyboard -- the cartridge's (Red / Crystal grid,
  Emerald / FireRed pages, Platinum, Black), Colosseum's name entry, XD's
  name entry -- with the pad, touch, or a PC keyboard. A space types `_`;
  letters are matched in lower case. The list is filtered; on a phone, a
  name nobody in the list has is looked up on the Link Hub (a linked
  username, or the start of one: 3+ letters, one match), then that person's
  INVITE page opens.

## 4. The Link Hub (optional; the official server or your own)

Turn the service on in the hub's config (`hub_config.lua`):

```lua
discord = {
  enabled = true,
  publicUrl = "https://hub.example.org",  -- your domain, TLS by a proxy
  httpPort = 7800,                         -- the proxy forwards to this
  httpBind = "127.0.0.1",
  publicKey = "<the app's public key, hex>", -- only for the bot
  bot = true,                                -- only for the bot
  invites = true,     -- (default) route invites for Xbox / SDK-less devices (3c)
  dmInvites = true,   -- (default) the bot DMs invites to players not in the game
}
```

Environment variables of the hub's process (never in the config file):

| Variable | For |
|---|---|
| `POKEPORT_DISCORD_CLIENT_SECRET` | hub sign-in (OAuth2 > Client Secret). Without it hub sign-in is off; pages and bot still work. |
| `POKEPORT_DISCORD_BOT_TOKEN` | `--discord-register-commands` (once), and (xbi1) the bot's invite DMs to players not in the game: then it must be in the running hub's environment too |

systemd: add to `/etc/systemd/system/linkhub.service` under `[Service]`:

```
EnvironmentFile=/etc/linkhub/discord.env
```

with `/etc/linkhub/discord.env` (owner root, mode 600):

```
POKEPORT_DISCORD_CLIENT_SECRET=...
```

then `systemctl daemon-reload && systemctl restart linkhub`.

The Discord service only exists in hubs built with
`src/online/hub/DiscordHub.lua`: an older hub never answers `discord_*`
messages. The game then pings the hub and says which it is (adl1): "Can't
reach the Link Hub", "Your Link Hub doesn't support Discord sign-in yet:
update the hub" (its `hub_ping` lists no `discord` service: older code, or
`discord.enabled` off), "Discord isn't turned on in this Link Hub", "...
Discord sign-in isn't set up (no client secret or publicUrl)", or "didn't
answer in time". Each one is a popup and a `discord:` line in log.txt.

TLS: Discord sends browsers and interactions to **https** only. Put a proxy
in front, e.g. Caddy (automatic certificates):

```
hub.example.org {
  reverse_proxy 127.0.0.1:7800
}
```

The hub needs `curl` (outgoing calls to Discord, run in the background so
the hub loop never waits) and, for the bot, `openssl` 3 (Ed25519 checks).
Both are standard on Ubuntu.

Register the bot's commands once:

```
POKEPORT_DISCORD_BOT_TOKEN=... love tools/online-hub --discord-register-commands --config /etc/linkhub/hub_config.lua
```

What the hub stores (`<dataDir>/discord/links.json`): per linked account the
Discord id, username, display name, avatar hash, the per-hub player id, and
hashed session tokens; a refresh token only for accounts that asked for the
Social SDK scope. UNLINK (in the game or launcher) deletes the record and
revokes the token. Avatars are cached in `<dataDir>/discord/avatars/`.
Nothing is logged except "an account was linked / unlinked".

---

## 5. Privacy

* The game talks only to Discord (sign-in, the SDK) and, when the player
  chooses hub sign-in or uses hub pages, to their own Link Hub.
* Friends' names and statuses come from the player's own Discord session
  and are shown only on their own screen; they are never sent to a hub or
  another player -- unless the player turns on POPUPS > FRIENDS ON MY PHONE
  on their PC (off by default, see 3d). Invites go through Discord to the
  one friend picked.
* What another player learns from an invite is the code it carries (the
  same as sharing the code by hand).
* Sign-in data lives in the save folder (`discord/session.json`,
  `discord/avatar.png`). SIGN OUT forgets it; UNLINK DISCORD also revokes the
  game's access at Discord (and makes a linking hub forget the account).

---

## 6. Testing

Offline (no server, no SDK, no Discord):

```
python tools/run_lua_check.py tests/discord_client_test.lua   # PKCE, links, tokens, both sign-ins, SDK loader + fake shim
python tools/run_lua_check.py tests/discord_hub_test.lua      # hub endpoints, invite pages, bot (+ a real openssl Ed25519 check)
love tools/online-hub --selftest                               # the same hub checks inside the hub
```

End to end, once the portal is set up:

1. **Sign-in (no server):** launcher top right > SIGN IN > SIGN IN WITH
   DISCORD; approve in the browser; the chip shows your picture and name.
2. **Social SDK:** put the library in the folder (section 2), sign out and
   in again; Online Hub > DISCORD lists friends. Have a friend do the same.
3. **Invite (private lobby):** in a game, LINK > DISCORD > FRIENDS > a friend
   > INVITE TO BATTLE (hosts with LINK > HOST and sends the code); the friend
   accepts in Discord or in their DISCORD > INVITES; they join your lobby.
4. **Hub (optional):** start the hub with the env var, open
   `https://<hub>/healthz` (ok), `https://<hub>/i/battle/ABCD-EFGH` (a page),
   sign in from a phone (hub sign-in), `/join code:<a code>` in Discord.
