# Link Hub accounts (acct1, 2026-12-24)

<!-- cprename1 --> Note: "Colosseum+" below is the internal name; players see it as "Pokemon Colosseum: Heart of Orre" (friends list "game", Discord activity, ModSets notices "HEART OF ORRE"). Wire ids (`colosseum`, `colosseum_plus`) are unchanged.

<!-- acct1 -->
Players without Discord get a **username** on the Link Hub, a **recovery
code** they write down, and (next round) friends and invites by username.
Discord players can tie the same kind of name to their Discord sign-in. One
name table per hub covers both, so no two people ever share a name.

Game-neutral: every game's online menu and the launcher use the same
modules.

| Piece | File |
| --- | --- |
| Name rules (pure) | `src/online/accounts/Names.lua` |
| Recovery code format (pure) | `src/online/accounts/RecoveryCode.lua` |
| PBKDF2-HMAC-SHA256 (pure LuaJIT) | `src/online/accounts/Kdf.lua` |
| Code seal (regenerated code -> other devices) | `src/online/accounts/Seal.lua` |
| Device store (DPAPI on Windows) | `src/online/accounts/AccountStore.lua` |
| Game-side calls | `src/online/accounts/Account.lua` |
| The screen (pad / keyboard / touch) | `src/ui/online/AccountScreen.lua` |
| Hub service | `src/online/hub/AccountHub.lua` (one `install` line in `Hub.lua`, config `accounts` in `Config.lua`) |
| Tests | `tests/online_accounts_test.lua`, `tests/online_accountscreen_test.lua` |

## Usernames

* 3-16 characters: letters, digits, `_`, `-`; starts with a letter; no two
  separators in a row; not ending in one. Shown as typed (`Ash_K`).
* **Unique by skeleton**: lower case, separators dropped, look-alikes folded
  (`0=o`, `1=i=l`, `5=s`, `3=e`, `4=a`, `7=t`, `8=b`, `2=z`, `6=9=g`,
  `rn=m`, `vv=w`). `ASH_K`, `ashk`, `A5HK` and `AsH-k` are one name.
* Reserved names (staff and system words, also as prefixes: `admin...`,
  `official...`, `moderat...`) and a blocked-word list (substring of the
  skeleton); a hub adds its own with `accounts.blockedWords = { ... }`.
* **The hub is the authority.** The game checks a name first only to say
  what is wrong sooner. The hub runs one message at a time and a claim checks
  and takes the name in one step, so two claims at once can't both win
  (race test: three same-skeleton claims in one tick -> exactly one account;
  60 interleaved claims over 20 names -> 20 accounts).
* **Rename** once every `renameDays` (7). The old name stays held for its
  owner for `holdDays` (30), then anyone may take it.
* **Discord**: `acct_claim { discord = <hub session> }` creates the account
  tied to that Discord user; `acct_link_discord` ties an existing one. One
  account per Discord user. Both kinds live in the same name table.

## The recovery code

* 20 symbols in four groups of five (`7KQ2M-...`), from the 31 invite-code
  symbols (no `0 O 1 I L`), 19 random (~94 bits, OS random, no modulo bias)
  plus a check symbol (position-weighted sum mod 31): every single typo and
  every swap of two neighbours is caught before anything is sent.
* Shown once at creation on a "write this down" screen; the player confirms
  by typing its last group.
* **The hub keeps only** `PBKDF2-HMAC-SHA256(code, own random salt,
  100000 iterations)`. Never the code, never in a log.
* **RECOVER** on a new device = name + code -> a new device key; optional
  "sign out every other device".
* **Guessing**: 10 tries per address per 15 minutes; 5 wrong codes lock the
  *name* (whatever address they come from) for 15 minutes, doubling to a day;
  20 slow hashes a second for the whole hub; an unknown name costs the same
  slow hash and gets the same answer as a wrong code (no name probing).
  Lockouts and counters are in memory (a hub restart resets them).
* **SHOW RECOVERY CODE** (LINK SETTINGS > LINK HUB ACCOUNT on any signed-in
  device): each device keeps the code in its protected store (created there,
  or typed there at RECOVER). Shown behind a confirm ("anyone with this code
  can take your name") with HIDE / SHOW; never drawn while hidden.
* **REGENERATE** needs a signed-in device. The hub makes the new code, keeps
  its hash, and keeps a **seal**: the new code encrypted with a key derived
  from the old code (`PBKDF2(old, "acct-seal:"..id, 20000)`, HMAC keystream,
  16-byte HMAC tag). It forgets both codes. Every other signed-in device
  opens the seal at its next sign-in (a chain of up to 8 seals, so a device
  away through several regenerations catches up). Someone with the hub's
  files has neither code, so the seals tell them nothing. A device that lost
  its code can still regenerate (device key only); the others are then told
  "changed on another device".

## Device keys and the local store

* A device key is 32 random bytes; the hub keeps only `SHA-256("acct-device:"
  .. key)`, at most `maxDevices` (12) per account (the oldest drops).
* `accounts/account.dat` in the save folder: id, name, key, code, code
  generation. On Windows it is DPAPI-protected (`CryptProtectData`, this
  Windows user only; copied elsewhere it reads as signed out); on Android /
  iOS the save folder is app-private. `AccountStore.redact` hides keys and
  codes in any text; nothing in the account modules logs them; the code is
  never drawn on screen unless the player chose SHOW.
* Transport: the hub's TCP line port (as Discord sessions today). The hub's
  port is plain TCP; a TLS front (stunnel / Caddy layer4) is the operator's
  option, documented as a gap.

## Messages (hub TCP port, one answer each; `acct_error { reason, text }`)

| Message | Answer |
| --- | --- |
| `acct_info` | `acct_info { rules }` |
| `acct_check { name }` | `acct_name { name, free, reason?, text? }` |
| `acct_claim { name, label?, discord? }` | `acct_created { account, key, recovery, gen }` |
| `acct_signin { account, key, gen }` | `acct_ok { account, gen, seals? }` |
| `acct_recover { name, code, revokeOthers?, label? }` | `acct_created { account, key, gen }` |
| `acct_regen { account, key, old? }` | `acct_code { recovery, gen }` |
| `acct_revoke { account, key }` | `acct_ok` (other devices signed out) |
| `acct_rename { account, key, name }` | `acct_ok` |
| `acct_link_discord { account, key, discord }` | `acct_ok` |
| `acct_signout { account, key }` | `acct_ok` |

An older hub answers `hub_error`: the game says "This Link Hub is too old for
accounts".

## Hub config (`accounts`, defaults)

`enabled = true, maxAccounts = 200000, claimsPerHour = 5, recoverPerWindow =
10, recoverWindow = 900, failsBeforeLock = 5, lockSeconds = 900,
lockMaxSeconds = 86400, renameDays = 7, holdDays = 30, maxDevices = 12,
saveSeconds = 5`, optional `blockedWords`. Stored at
`<dataDir>/accounts/accounts.json` (atomic write).

## Redeploy (the user's VPS, update_vps.ps1)

New: `src/online/hub/AccountHub.lua`, `src/online/accounts/Kdf.lua`,
`Names.lua`, `RecoveryCode.lua`, `Seal.lua`. Changed: `src/online/hub/Hub.lua`
(one install line), `src/online/hub/Config.lua` (the `accounts` defaults).
Restart the service. No secrets or environment variables needed.

<!-- acct2 -->
## Friends, invites, block and report (acct2)

No Discord needed: everything goes by Link Hub name, signed with the
device key.

| Piece | File |
| --- | --- |
| Hub service (part of AccountHub: one fallback line in `AccountHub.message`) | `src/online/hub/AccountFriends.lua` |
| Game side (poll, presence, invites into Discord's INVITES list) | `src/online/accounts/Friends.lua` (ticked from `HubInvites.tick`) |
| The FRIENDS screen (pad / keyboard / touch) | `src/ui/online/FriendsScreen.lua` (built on AccountScreen) |
| Colosseum / Colosseum+ / XD windows | `src/ui/online/colosseum/ColoAccount.lua` (LINK > LINK HUB NAME / FRIENDS, OPTIONS > ONLINE > LINK HUB ACCOUNT) |
| Launcher ONLINE HUB page | `src/ui/online/AccountOverlay.lua` (LINK HUB NAME / FRIENDS buttons in `LauncherHubScreen`) |
| Hub `--selftest` section | `tools/online-hub/selftest_accounts.lua` |
| Tests | `tests/online_friends_test.lua` |

Where the screens are:

* **LINK HUB ACCOUNT > FRIENDS** (every game's LINK SETTINGS; in Colosseum,
  Colosseum+ and XD also LINK > LINK HUB NAME and LINK > FRIENDS; the
  launcher's ONLINE HUB page has LINK HUB NAME and FRIENDS buttons).
* **DISCORD > LINK HUB NAME** opens the same account screen;
  **LINK MY DISCORD** there ties the name to a Discord sign-in made through
  the hub (`acct_link_discord`; shown on surfaces 180 px tall or more).

What it does:

* **Friends**: ADD FRIEND by name (case / look-alikes folded, as names are);
  the other player ACCEPTs / DECLINEs (or BLOCKs); asking someone who already
  asked you makes you friends at once; REMOVE; CANCEL a request you sent.
* **The list** shows each friend ONLINE / OFFLINE, the game they are in, the
  world / place (a game may name it: `Friends.setWorld`), and JOINABLE when
  they have something open to join. Polled every 10 s (30 s after a failure).
* **Invites** (to friends only): WORLD, BATTLE, TRADE (the direct link
  session), BASE (the world your base is in). Like Discord's INVITE, it opens
  the session first when nothing is open and sends when the code is ready.
  An invite lands in the friend's INVITES list (the Discord menu's, with the
  popup) for 15 minutes; ACCEPT joins, DECLINE tells the sender.
* **Block**: ends the friendship, drops requests and waiting invites both
  ways; the blocked player can't request, invite or see you. The hub answers
  their requests / invites as if they worked ("sent" / "stored") so a block
  is never revealed. Unblock from FRIENDS > BLOCKED.
* **Report**: SPAM / ABUSE / CHEATING / BAD NAME / OTHER (+ optional text,
  cleaned, 200 chars) to `store.reports` in `accounts.json` (newest 500) for
  the hub owner.

Limits (hub, per account): 20 friend requests an hour, 15 invites per 10
minutes and one per friend every 20 s, 5 reports an hour, 200 friends, 50
waiting requests (more are dropped quietly), 500 blocks, 20 inbox items.
A wrong / missing device key gets `signin`, and 30 of those a minute per
address get `slow`.

Privacy: online state, game and world go to **mutual friends only**; the
inbox never shows account ids; presence and invites live in hub memory (a
restart drops them; friends, requests, blocks and reports are saved).
Nothing logs keys or codes (the client's log lines pass through
`AccountStore.redact`).

| Message | Answer |
| --- | --- |
| `acct_friends { after?, presence? = {game, world, joinable} }` | `acct_friends { list = [{name, state, online, game, world, joinable}], blocked, inbox, cursor }` |
| `acct_friend_add { name }` | `acct_ok { state = "sent" or "friend" }` |
| `acct_friend_answer { name, accept }` | `acct_ok` |
| `acct_friend_remove { name }` | `acct_ok` |
| `acct_block { name, on }` | `acct_ok` |
| `acct_report { name, reason, text? }` | `acct_ok` |
| `acct_invite { name, secret, purpose? }` | `acct_invite_ok { delivery = "online" or "stored" }` |
| `acct_invite_answer { id, accept }` | `acct_ok` |

(every one also carries `account` and `key`).

### Redeploy for acct2 (cumulative with acct1's list above)

New: `src/online/hub/AccountFriends.lua`, `tools/online-hub/selftest_accounts.lua`.
Changed: `src/online/hub/AccountHub.lua` (one fallback line),
`tools/online-hub/selftest.lua` (runs the accounts section). The hub also
needs `src/online/discord/InviteLink.lua` (already deployed for Discord
invites). Restart the service; `--selftest` now covers accounts.

<!-- priv1 -->
## Privacy, groups and channels (priv1)

The user's request: join each other; set a game PRIVATE / FRIENDS / PUBLIC;
a private mode in the official world (see only friends, or only your group,
and their bases); TEAM / WORLD chat and more.

| Piece | File |
| --- | --- |
| Hub: view modes, MY GAME, groups, world tickets, PUBLIC list (AccountHub asks it first: one line; one install line) | `src/online/hub/AccountSocial.lua` |
| World: who sees whom, chat channels (game-neutral, any WorldHost) | `src/online/world/WorldVis.lua` (8 tagged lines in `WorldHost.lua`, `publicMember.v` in `WorldProtocol.lua`) |
| Game side (rides acct2's poll; Friends.lua: 2 lines) | `src/online/accounts/Social.lua` |
| FRIENDS > PRIVACY & GROUP, PUBLIC GAMES, JOIN | `src/ui/online/PrivacyMenus.lua` (installed by `FriendsScreen`) |
| Channel picker | `Chat.channel / cycle / sayOn` in `src/online/world/Chat.lua`; `ChatOverlay` (every game's world chat), `ColoScreens` chat + QUICK CHAT (Colosseum, Colosseum+, XD) |
| Bases / co-op follow the same rule | `ObaseService.lua` (`visible`, `onVisibility`), `CoopService.lua` (invites) |
| Tests | `tests/online_privacy_test.lua` |

**VIEW MODE** (FRIENDS > PRIVACY & GROUP; saved on the hub, so it follows the
account): EVERYONE / FRIENDS ONLY / GROUP ONLY. It is **symmetric**: two
players see each other in the Link Hub's worlds only when *both* modes allow
it, and a block (either way) always hides. So someone you can't see can't
see you. A player without a Link Hub name (no ticket) counts as EVERYONE and
is invisible to and from anyone in a private mode.

**Enforced by the hub's world, not the client.** The hub hands every signed-in
device a short-lived **world ticket** with its friends poll (`social.ticket`,
120 s, renewed every poll: `handle.secret`). The secret never leaves the
device: the hub's world sends each new connection its own challenge
(`w_info.chal`) and the game answers `w_hello { tk = handle, tkp =
HMAC-SHA256(secret, "priv1-world:" .. chal) }`; a world that sends no
challenge (anyone else's) gets nothing, and a proof made for another world's
challenge can't be replayed at the hub. The hub's world
trades it for the account in memory (WorldVis) and shows the **account name
with a verified mark** (`publicMember.v`; chat lines show `Name+`). The world
keeps a `seen` set per member and never sends `w_join`, `w_pos`, `w_look`,
`w_chat`, `w_emote` or `w_left` about a player that member can't see; invites
and whispers to them answer "not here" (same as someone who left); the welcome
roster is filtered. When friends, blocks, groups or modes change on the hub
(its change counter), the world re-checks every pair within half a second:
newly visible players arrive (`w_join quiet`), hidden ones leave (`w_left
reason="hidden"`, no "left" line). One member per account (a replayed ticket
replaces the old record). Player-hosted worlds have no ticket check: there the
host's world settings rule, and only TEAM / whisper channels exist.

**GROUP**: create (3-20 letters, filtered), the leader invites friends only
(group invites show in FRIENDS as GROUP INVITE rows, 15 minutes), leave (the
longest-standing member leads next), the leader removes members; 12 at most,
one group per account. GROUP ONLY shows only your group - and only their
Colosseum+ **bases**: the obase service sends a base only to members who can
see its owner, and sends / withdraws bases when a pair changes.

**MY GAME** (who may JOIN what you have open): PRIVATE (invite only) / FRIENDS
CAN JOIN / PUBLIC (LISTED). The poll's presence carries the open session's
invite secret; the hub keeps it only when not PRIVATE, gives it to mutual
friends as `join` (FRIENDS shows "(JOIN)" and a JOIN choice) and, when
PUBLIC, lists it in FRIENDS > PUBLIC GAMES (blocks either way hide it).

**CHANNELS**: WORLD (everyone you see), TEAM (your co-op team), GROUP, FRIENDS
(mutual friends in the world), WHISPER (replies to the last player who
whispered you). Pick with left / right / SELECT in the chat window (keyboard:
TAB; touch: the on-screen pad), or QUICK CHAT > CHANNEL in Colosseum / XD.
Lines carry coloured tags (`[TEAM]`, `[GROUP]`, ...). The host's rate limit and
chat filter run before routing; only the channels the host offers
(`w_info.world.chans`) are shown, so an older host gets WORLD only.

Privacy: no message to another player ever carries an account id (names only);
tickets and keys are never logged; settings and groups are in `accounts.json`,
tickets / group invites / open-game secrets in hub memory only.

| Message (+ account, key) | Answer |
| --- | --- |
| `acct_friends { ..., presence = {..., secret?} }` | acct2's answer + `social { view, access, ticket, group?, invites }`; friends' entries `access`, `join?` |
| `acct_social_set { view?, access? }` | `acct_ok { view, access }` |
| `acct_group_create { name }` / `acct_group_invite { name }` / `acct_group_kick { name }` | `acct_ok` |
| `acct_group_answer { id, accept }` / `acct_group_leave` | `acct_ok` |
| `acct_games` | `acct_games { list = [{ name, game, world, join }] }` |

### Redeploy for priv1 (cumulative with acct1 + acct2)

New: `src/online/hub/AccountSocial.lua`, `src/online/world/WorldVis.lua`.
Changed: `src/online/hub/AccountHub.lua` (2 lines), `src/online/world/WorldHost.lua`,
`src/online/world/WorldProtocol.lua`, `src/online/world/Chat.lua`,
`src/colosseum/online/ObaseService.lua`, `src/colosseum/online/CoopService.lua`
(the hub's world registers both). Restart the service. Older games still join
(no ticket = unverified, EVERYONE).

<!-- priv2 -->
### Player-hosted worlds, co-op lists, GROUP chat across worlds (priv2)

| Piece | File |
| --- | --- |
| Who may join a player's own world (MY GAME at admission) | `src/online/world/WorldGate.lua` (attached by `OnlineWorld.hostWorld`, one line; `WorldHost`: 4 tagged lines) |
| The host's check at the hub | `acct_world_verify` in `src/online/hub/AccountSocial.lua` |
| Co-op team lists per viewer | `CoopService.lua` (`state(viewer)`, `onVisibility`) |
| GROUP chat across worlds and games | `AccountSocial` (`groupLine`, `acct_group_say`, the poll's `gchat`), `WorldVis:groupDeliver`, `Social` (`sayGroup`, `takeGroupLines`), `WorldClient` (`channels`, `say`, `pullGroup`) |
| Hub `--selftest` section | `tools/online-hub/selftest_privacy.lua` (run by `selftest.lua`) |
| Tests | `tests/online_privacy2_test.lua` |

**MY GAME is enforced by the host's own world.** Each connection to a
player-hosted world gets its own challenge plus the host's Link Hub name
(`w_info.chal`, `w_info.gate`). The joining game answers with its world
ticket's handle and `HMAC(secret, "priv2-host:<host name>:<chal>")`, so the
secret never leaves the joiner. The proof is tied to that one host: it can't be
replayed at the hub's worlds or at anyone else's world. The host passes it to
the hub over its own signed account connection (`acct_world_verify`). The hub
checks the proof against the name of the account asking, and answers with the
joiner's name and whether they are a friend, a group mate, invited, or blocked
on either side. It never sends an account id. Then:

* **PUBLIC**: anyone can join. A verified joiner blocked on either side is
  turned away.
* **FRIENDS CAN JOIN**: verified mutual friends, group mates, friends invited
  through the hub (FRIENDS > INVITE; an invite counts for 30 minutes), or
  anyone with the **guest code**.
* **PRIVATE**: friends invited through the hub, or the guest code.

A joiner without a Link Hub name gets in only to a PUBLIC world, or with the
guest code. Friends type `<world code>+<guest code>`. The host reads the code
from `OnlineWorld.guestCode()`; it is a new random code for each world. If the
hub can't be reached, a PUBLIC world still lets everyone in. The other
settings let in only guest-code holders and give the others a "try again"
message. Every other refusal uses the same words, so a block can't be told
apart from any other no. A host without a Link Hub name keeps the old
behaviour: the world's code is the key. Admitted verified joiners show their
account name with the verified mark.

**Co-op team lists** (`tm_state`) are now built for each member. Teams led by
someone you can't see are left out, and so are members you can't see. Your own
team's leader always shows. If two teammates stop seeing each other (a block, a
mode change), the one who isn't leading leaves the team, and the message reads
like any other change.

**GROUP chat across worlds.** A GROUP line said in one hub world reaches the
group in every other world on that hub at once (`w_chat { pid = 0, gn }`).
Group members in another game, or in a player-hosted world, get it with their
next friends poll (`social.gchat`, lines after the cursor in
`presence.gchat`; the first poll sends only the newest number, so old lines
aren't replayed). They can talk back with `acct_group_say`: in a world whose
host doesn't route GROUP, the chat window offers GROUP, and those lines go
through the hub. Lines are filtered, rate-limited (8 every 10 s), and never
reach someone blocked on either side. Your own lines don't come back to you.
Each line shows once (the game skips a copy it has already shown). The hub
keeps the last 50 lines for each group, in memory only.

| Message (+ account, key) | Answer |
| --- | --- |
| `acct_world_verify { tk, chal, tkp }` (the host asks) | `acct_world_who { ok, name?, friend?, group?, invited?, blocked? }` |
| `acct_group_say { text }` | `acct_ok { n }` |
| `acct_friends { presence = { ..., gchat? } }` | `social.gchat = { n, lines = [{ n, name, text }] }` |

### Redeploy for priv2 (cumulative: acct1 + acct2 + priv1 + priv2)

Hub files to copy with `update_vps.ps1`:

* New: `src/online/hub/AccountHub.lua`, `src/online/hub/AccountFriends.lua`,
  `src/online/hub/AccountSocial.lua`, `src/online/accounts/Kdf.lua`,
  `Names.lua`, `RecoveryCode.lua`, `Seal.lua`,
  `src/online/world/WorldVis.lua`, `tools/online-hub/selftest_accounts.lua`,
  `tools/online-hub/selftest_privacy.lua`.
* Changed: `src/online/hub/Hub.lua`, `src/online/hub/Config.lua`,
  `src/online/world/WorldHost.lua`, `src/online/world/WorldProtocol.lua`,
  `src/online/world/Chat.lua`, `src/colosseum/online/ObaseService.lua`,
  `src/colosseum/online/CoopService.lua`, `tools/online-hub/selftest.lua`.
* Already deployed: `src/online/discord/InviteLink.lua`.

`WorldGate.lua` (new), `WorldClient.lua`, `OnlineWorld.lua` and
`src/online/accounts/Social.lua` are game side and ship with the game. The hub
loads `WorldHost`, which needs `WorldGate` only when a player hosts, so copying
`WorldGate.lua` to the hub too is harmless. Restart the service, then run
`--selftest`, which now has a privacy section.

<!-- priv3 -->
### Guest codes, FRIENDS across worlds, address-bound hub-world proofs (priv3)

| Piece | File |
| --- | --- |
| GUEST CODE row (host: show + NEW CODE) and GUEST CODE field (joiner) | `src/ui/online/WorldMenu.lua` (every game's WORLDS screen), `src/ui/online/colosseum/ColoScreens.lua` (Colosseum, Colosseum+, XD; the pad code keyboard has a `+` key: `ColoPadKeys.lua`) |
| Row value, NEW CODE, `<world code>+<guest code>` | `WorldGate.label / splitCode`, `OnlineWorld.guestLabel / newGuestCode`, `ColoWorld.guestLabel / newGuestCode` |
| MY GAME for Colosseum / Colosseum+ / XD hosts | `ColoWorld.hostWorld` now attaches `WorldGate` (as `OnlineWorld.hostWorld` does); `ColoWorld.joinWorld` sends the guest code |
| FRIENDS chat across worlds and games | `AccountSocial` (`friendLine`, `acct_friends_say`, the poll's `fchat`), `WorldVis:friendDeliver`, `Social` (`sayFriends`, `takeFriendLines`), `WorldClient` (`channels`, `say`, `pullGroup`) |
| Hub-world proofs bound to the dialled address | `AccountSocial.proof / resolveTicket / worldAddrs`, `WorldVis` (`w_info.bind = 3`), `WorldClient.ticketProof` |
| Tests | `tests/online_privacy3_test.lua`; multi-process run: kit `scratch_claude/priv3` |

**GUEST CODE.** In a world you host, WORLDS (or Colosseum's / XD's LINK
menu) shows a GUEST CODE row: the six-symbol code when MY GAME is PRIVATE or
FRIENDS CAN JOIN and you have a Link Hub name, otherwise why none is needed
(`OFF (PUBLIC)`, `OFF (NO HUB NAME)`). NEW CODE (Colosseum: A on the row)
makes another one; the old code stops letting new players in (players already
inside stay). Guest codes use the world codes' 31 symbols (no 0, O, 1, I, L),
so the code keyboards type them. To join with one: WORLDS > JOIN A WORLD >
GUEST CODE (pad, keys or touch), then ENTER A CODE; in Colosseum / XD type
`<world code>+<guest code>` in ENTER A CODE (the pad keyboard has `+`).
Colosseum, Colosseum+ and XD hosts now enforce MY GAME too (before priv3 only
the other games' worlds did).

**FRIENDS across worlds.** A FRIENDS line said in a hub world reaches your
mutual friends in every other hub world at once (`w_chat { pid = 0, fn }`),
and friends in another game or a player-hosted world with their next poll
(`social.fchat`, after `presence.fchat`; the first poll sends only the newest
number). In a world whose host doesn't route FRIENDS, the chat window offers
FRIENDS while you're signed in, and the line goes through the hub
(`acct_friends_say`). A friend hears it only when you two may see each other
(view modes, symmetric; blocks either way). Filtered, rate-limited (8 every
10 s), your own lines don't come back, each line shows once. The hub keeps the
last 200 lines in memory only. TEAM stays inside its world: a co-op team only
exists in one world, and leaving the world leaves the team.

**Address-bound hub-world proofs.** A hub world now sends `w_info.bind = 3`.
The game then answers with `HMAC(secret, "priv3-world:<ip:port it dialled>:<chal>")`
and gives no hub ticket at all when it doesn't know the address it dialled
(a relayed connection: it joins unverified). The hub world accepts only proofs
bound to its own addresses (the LAN and public endpoints in its world code,
plus config `accounts.worldAddrs = { "ip:port", ... }` for a proxy or NAT
forward); unbound priv1 proofs are refused. So a hostile host that poses as a
hub world gets a proof bound to *its own* address, which the real hub world
turns down. Player-hosted worlds keep priv2's host-name binding.

**The remaining gap (needs TLS).** Someone who can intercept traffic to the
hub's real address (on the network path, or by DNS / routing tricks) still
sees the same address the game dialled and could relay. Player-hosted
worlds' proofs are bound to the host's name, not its address, so a hostile
host could still relay a friend's host-bound proof into *that host's* world.
Both need a TLS (or DTLS) channel binding; until then, the hub's TCP port and
the worlds' UDP ports should be treated as unauthenticated transport.

| Message (+ account, key) | Answer |
| --- | --- |
| `acct_friends_say { text }` | `acct_ok { n }` |
| `acct_friends { presence = { ..., fchat? } }` | `social.fchat = { n, lines = [{ n, name, text }] }` |
| hub world `w_info { chal, bind = 3 }` | `w_hello { tk, tkp }` with the address-bound proof |

### Redeploy for priv3 (cumulative: acct1 + acct2 + priv1 + priv2 + priv3)

Hub files to copy with `update_vps.ps1`:

* New: `src/online/hub/AccountHub.lua`, `src/online/hub/AccountFriends.lua`,
  `src/online/hub/AccountSocial.lua`, `src/online/accounts/Kdf.lua`,
  `Names.lua`, `RecoveryCode.lua`, `Seal.lua`,
  `src/online/world/WorldVis.lua`, `src/online/world/WorldGate.lua`,
  `tools/online-hub/selftest_accounts.lua`, `tools/online-hub/selftest_privacy.lua`.
* Changed: `src/online/hub/Hub.lua`, `src/online/hub/Config.lua`,
  `src/online/world/WorldHost.lua`, `src/online/world/WorldProtocol.lua`,
  `src/online/world/Chat.lua`, `src/colosseum/online/ObaseService.lua`,
  `src/colosseum/online/CoopService.lua`, `tools/online-hub/selftest.lua`.
* Already deployed: `src/online/discord/InviteLink.lua`.

priv3 changed hub-side `AccountSocial.lua`, `WorldVis.lua`, `Config.lua`
and `WorldGate.lua`. If the VPS sits behind a NAT or proxy whose address
isn't in the world code, list it in `accounts.worldAddrs`. Restart, then run
`--selftest`. Games older than priv3 still join the hub's worlds, but
unverified (EVERYONE) until they update; priv3 games joining an old hub
send priv1 proofs (the old hub sends no `bind`).

## Next

* A TLS front for the hub's TCP port.
* priv1 left: done in priv2 (per-viewer co-op lists, cross-world GROUP chat,
  a hub `--selftest` section).
* priv3 did: the GUEST CODE row and field, FRIENDS across worlds, a multi-process
  run with two hub worlds, address-bound hub-world proofs (the TLS gap above
  remains). Not built: TEAM across worlds (teams live in one world).
* (priv2's list, for the record) priv2 left: a GUEST CODE row in the host's world menu and a field for typing
  one when joining (today: `OnlineWorld.guestCode()` and `<code>+<guest>`);
  a hub world inside the multi-process run (it needs game data); TEAM / FRIENDS
  channels across worlds; a known limit: a world that sends a challenge
  without `gate` gets a hub-world proof, so a hostile host that sits in the
  middle could forward it to the hub's world. That's channel binding, which
  needs TLS or a signed world address.
