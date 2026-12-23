/*
 * Copyright (c) 2026 Cedric. All rights reserved.
 * Source-available under the Gen2Recomped License (see LICENSE.md).
 *
 * THE GAME'S VIEW OF THE DISCORD SOCIAL SDK.
 *
 * The Social SDK is a C++ library with a C API (cdiscord.h) full of
 * callbacks, opaque handles and string structs. LuaJIT's FFI can call C, but
 * callbacks from a C++ library into Lua are fragile, so this small shim sits
 * in between and offers the game a flat, callback-free API:
 *
 *   - every call takes and returns plain C types (char*, int, long long);
 *   - everything the SDK reports later (status changes, invites, "join"
 *     clicks, results) is queued here as one JSON line per event and the
 *     game pops them with rds_poll_event() once a frame, right after
 *     rds_run_callbacks();
 *   - lists (friends) come back as one JSON array.
 *
 * The game's FFI declarations (src/online/discord/SocialSdk.lua) must match
 * this file exactly. RDS_ABI changes whenever they would not.
 *
 * Build: tools/discord-shim/README.md (CMake or one compiler line per OS).
 */
#ifndef RECOMPED_DISCORD_SHIM_H
#define RECOMPED_DISCORD_SHIM_H

#ifdef _WIN32
#  define RDS_API __declspec(dllexport)
#else
#  define RDS_API __attribute__((visibility("default")))
#endif

#define RDS_ABI 1

#ifdef __cplusplus
extern "C" {
#endif

RDS_API int  rds_abi(void);
/* create the SDK client for this application id (decimal string); 1 = ok */
RDS_API int  rds_init(const char *app_id);
RDS_API void rds_shutdown(void);
/* hand the SDK a Discord OAuth2 access token (Bearer); connects when the
   SDK accepts it (event {"ev":"token","ok":true|false,"error":"..."}) */
RDS_API void rds_update_token(const char *access_token);
RDS_API void rds_connect(void);
RDS_API void rds_disconnect(void);
/* Discord_RunCallbacks(): call once a frame; callbacks only queue events */
RDS_API void rds_run_callbacks(void);
/* "disconnected" | "connecting" | "connected" | "ready" | "reconnecting" |
   "disconnecting" | "httpwait" | "unknown" (copied into buf) */
RDS_API int  rds_status(char *buf, int cap);
/* pop one queued event (JSON object) into buf: its length, 0 when the queue
   is empty, -n when buf is too small (n bytes needed; the event stays) */
RDS_API int  rds_poll_event(char *buf, int cap);
/* the player's Discord friends as a JSON array:
   [{"id":"<snowflake>","name":"<display name>","username":"..",
     "status":"online|idle|dnd|offline|invisible|streaming|unknown",
     "app":"<application id of their game activity, or empty>",
     "details":"<their activity details>","state":"<activity state>"}]
   returns length, or -n when buf is too small */
RDS_API int  rds_friends_json(char *buf, int cap);
/* rich presence: empty strings / 0 mean "not set" */
RDS_API int  rds_set_activity(const char *details, const char *state,
                              const char *party_id, int party_size, int party_max,
                              const char *join_secret,
                              const char *large_image, const char *large_text,
                              long long start_unix);
RDS_API void rds_clear_activity(void);
/* a Discord game invite to one friend (needs a join secret in the activity);
   result: {"ev":"invite_sent","to":"<id>","ok":..,"error":".."} */
RDS_API int  rds_send_invite(const char *user_id, const char *content);
/* accept the invite queued as {"ev":"invite","id":N,...};
   result: {"ev":"accepted","ok":..,"secret":"<join secret>"} */
RDS_API int  rds_accept_invite(int invite_id);
/* the command line Discord runs to start the game for a join */
RDS_API int  rds_register_launch_command(const char *command);

#ifdef __cplusplus
}
#endif

#endif
