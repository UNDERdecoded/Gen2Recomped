/*
 * Copyright (c) 2026 Cedric. All rights reserved.
 * Source-available under the Gen2Recomped License (see LICENSE.md).
 *
 * The flat, callback-free face of the Discord Social SDK for the game's
 * LuaJIT FFI (see recomped_discord_shim.h for the contract).
 *
 * Every Social SDK call the game makes is in THIS file, written against the
 * SDK's C header (cdiscord.h, shipped in the SDK download next to
 * discordpp.h). Ownership follows discordpp.h: objects handed to a callback
 * (results, invites, strings) belong to the callback, which drops / frees
 * them; strings returned through Discord_String* are freed with
 * Discord_Free.
 *
 * Nothing here talks to the network itself and nothing is logged: the SDK
 * talks to Discord, the game talks to its own Link Hub.
 */
#include <stdint.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "cdiscord.h"
#include "recomped_discord_shim.h"

/* ------------------------------------------------------------ state */

static Discord_Client g_client;
static int g_inited = 0;
static uint64_t g_app_id = 0;
static const char *g_status = "disconnected";

/* ------------------------------------------------------------ events */

#define Q_CAP 64
#define Q_LEN 1536
static char q_buf[Q_CAP][Q_LEN];
static int q_len[Q_CAP];
static int q_head = 0, q_count = 0;

static void q_push(const char *json)
{
    int n = (int)strlen(json);
    int slot;
    if (n >= Q_LEN) return; /* never happens: every event is small */
    if (q_count == Q_CAP) { /* full: the oldest goes */
        q_head = (q_head + 1) % Q_CAP;
        q_count--;
    }
    slot = (q_head + q_count) % Q_CAP;
    memcpy(q_buf[slot], json, (size_t)n + 1);
    q_len[slot] = n;
    q_count++;
}

/* JSON string body (no quotes), clipped to cap-1 bytes */
static void esc(char *out, size_t cap, const char *s, size_t n)
{
    size_t o = 0, i;
    for (i = 0; i < n && o + 7 < cap; i++) {
        unsigned char c = (unsigned char)s[i];
        if (c == '"' || c == '\\') { out[o++] = '\\'; out[o++] = (char)c; }
        else if (c < 0x20) { o += (size_t)snprintf(out + o, cap - o, "\\u%04x", c); }
        else out[o++] = (char)c;
    }
    out[o] = 0;
}

static Discord_String dstr(const char *s)
{
    Discord_String d;
    d.ptr = (uint8_t *)(s ? s : "");
    d.size = s ? strlen(s) : 0;
    return d;
}

static uint64_t parse_id(const char *s)
{
    return s ? (uint64_t)strtoull(s, NULL, 10) : 0;
}

/* a Discord_ClientResult's error text, then the result dropped */
static int take_result(Discord_ClientResult *r, char *err, size_t cap)
{
    int ok = Discord_ClientResult_Successful(r) ? 1 : 0;
    err[0] = 0;
    if (!ok) {
        Discord_String e;
        Discord_ClientResult_Error(r, &e);
        esc(err, cap, (const char *)e.ptr, e.size);
        Discord_Free(e.ptr);
    }
    Discord_ClientResult_Drop(r);
    return ok;
}

/* ------------------------------------------------------------ invites kept
   until the player answers them */

#define INV_CAP 16
static Discord_ActivityInvite inv_obj[INV_CAP];
static int inv_id[INV_CAP];
static int inv_next = 1;

static int inv_store(Discord_ActivityInvite *invite)
{
    int i, oldest = 0;
    for (i = 0; i < INV_CAP; i++) {
        if (inv_id[i] == 0) break;
        if (inv_id[i] < inv_id[oldest]) oldest = i;
    }
    if (i == INV_CAP) { Discord_ActivityInvite_Drop(&inv_obj[oldest]); i = oldest; }
    inv_obj[i] = *invite; /* the callback owns it: keep it */
    inv_id[i] = inv_next++;
    return inv_id[i];
}

/* ------------------------------------------------------------ callbacks */

static const char *status_name(Discord_Client_Status s)
{
    switch (s) {
    case Discord_Client_Status_Disconnected: return "disconnected";
    case Discord_Client_Status_Connecting: return "connecting";
    case Discord_Client_Status_Connected: return "connected";
    case Discord_Client_Status_Ready: return "ready";
    case Discord_Client_Status_Reconnecting: return "reconnecting";
    case Discord_Client_Status_Disconnecting: return "disconnecting";
    case Discord_Client_Status_HttpWait: return "httpwait";
    default: return "unknown";
    }
}

static void on_status(Discord_Client_Status status, Discord_Client_Error error, int32_t detail, void *ud)
{
    char ev[160];
    (void)ud;
    g_status = status_name(status);
    snprintf(ev, sizeof ev, "{\"ev\":\"status\",\"status\":\"%s\",\"error\":%d,\"detail\":%d}",
             g_status, (int)error, (int)detail);
    q_push(ev);
}

static void on_token(Discord_ClientResult *r, void *ud)
{
    char err[512], ev[700];
    int ok = take_result(r, err, sizeof err);
    (void)ud;
    snprintf(ev, sizeof ev, "{\"ev\":\"token\",\"ok\":%s,\"error\":\"%s\"}", ok ? "true" : "false", err);
    q_push(ev);
    if (ok) Discord_Client_Connect(&g_client);
}

static void on_presence(Discord_ClientResult *r, void *ud)
{
    char err[512], ev[700];
    int ok = take_result(r, err, sizeof err);
    (void)ud;
    snprintf(ev, sizeof ev, "{\"ev\":\"presence\",\"ok\":%s,\"error\":\"%s\"}", ok ? "true" : "false", err);
    q_push(ev);
}

static void on_invite_sent(Discord_ClientResult *r, void *ud)
{
    char err[512], ev[760];
    int ok = take_result(r, err, sizeof err);
    unsigned long long to = (unsigned long long)(uintptr_t)ud;
    snprintf(ev, sizeof ev, "{\"ev\":\"invite_sent\",\"to\":\"%llu\",\"ok\":%s,\"error\":\"%s\"}",
             to, ok ? "true" : "false", err);
    q_push(ev);
}

static void on_invite(Discord_ActivityInvite *invite, void *ud)
{
    char ev[200];
    unsigned long long sender = (unsigned long long)Discord_ActivityInvite_SenderId(invite);
    int id;
    (void)ud;
    id = inv_store(invite);
    snprintf(ev, sizeof ev, "{\"ev\":\"invite\",\"id\":%d,\"sender\":\"%llu\"}", id, sender);
    q_push(ev);
}

static void on_join(Discord_String secret, void *ud)
{
    char s[300], ev[400];
    (void)ud;
    esc(s, sizeof s, (const char *)secret.ptr, secret.size);
    Discord_Free(secret.ptr);
    snprintf(ev, sizeof ev, "{\"ev\":\"join\",\"secret\":\"%s\"}", s);
    q_push(ev);
}

static void on_accepted(Discord_ClientResult *r, Discord_String secret, void *ud)
{
    char err[512], s[300], ev[1000];
    int ok = take_result(r, err, sizeof err);
    (void)ud;
    esc(s, sizeof s, (const char *)secret.ptr, secret.size);
    Discord_Free(secret.ptr);
    snprintf(ev, sizeof ev, "{\"ev\":\"accepted\",\"ok\":%s,\"secret\":\"%s\",\"error\":\"%s\"}",
             ok ? "true" : "false", s, err);
    q_push(ev);
}

static void on_relationship(uint64_t user_id, bool discord_update, void *ud)
{
    char ev[120];
    (void)discord_update; (void)ud;
    snprintf(ev, sizeof ev, "{\"ev\":\"friends\",\"user\":\"%llu\"}", (unsigned long long)user_id);
    q_push(ev);
}

static void on_user_updated(uint64_t user_id, void *ud)
{
    char ev[120];
    (void)ud;
    snprintf(ev, sizeof ev, "{\"ev\":\"user\",\"user\":\"%llu\"}", (unsigned long long)user_id);
    q_push(ev);
}

/* ------------------------------------------------------------ API */

RDS_API int rds_abi(void) { return RDS_ABI; }

RDS_API int rds_init(const char *app_id)
{
    if (g_inited) return 1;
    g_app_id = parse_id(app_id);
    if (g_app_id == 0) return 0;
    memset(inv_id, 0, sizeof inv_id);
    Discord_Client_Init(&g_client);
    Discord_Client_SetApplicationId(&g_client, g_app_id);
    Discord_Client_SetStatusChangedCallback(&g_client, on_status, NULL, NULL);
    Discord_Client_SetActivityInviteCreatedCallback(&g_client, on_invite, NULL, NULL);
    Discord_Client_SetActivityJoinCallback(&g_client, on_join, NULL, NULL);
    Discord_Client_SetRelationshipCreatedCallback(&g_client, on_relationship, NULL, NULL);
    Discord_Client_SetRelationshipDeletedCallback(&g_client, on_relationship, NULL, NULL);
    Discord_Client_SetUserUpdatedCallback(&g_client, on_user_updated, NULL, NULL);
    g_inited = 1;
    return 1;
}

RDS_API void rds_shutdown(void)
{
    int i;
    if (!g_inited) return;
    for (i = 0; i < INV_CAP; i++) {
        if (inv_id[i]) { Discord_ActivityInvite_Drop(&inv_obj[i]); inv_id[i] = 0; }
    }
    Discord_Client_Disconnect(&g_client);
    Discord_Client_Drop(&g_client);
    g_inited = 0;
    g_status = "disconnected";
}

RDS_API void rds_update_token(const char *access_token)
{
    if (!g_inited || !access_token) return;
    Discord_Client_UpdateToken(&g_client, Discord_AuthorizationTokenType_Bearer, dstr(access_token),
                               on_token, NULL, NULL);
}

RDS_API void rds_connect(void) { if (g_inited) Discord_Client_Connect(&g_client); }
RDS_API void rds_disconnect(void) { if (g_inited) Discord_Client_Disconnect(&g_client); }
RDS_API void rds_run_callbacks(void) { if (g_inited) Discord_RunCallbacks(); }

RDS_API int rds_status(char *buf, int cap)
{
    int n = (int)strlen(g_status);
    if (!buf || cap <= n) return -(n + 1);
    memcpy(buf, g_status, (size_t)n + 1);
    return n;
}

RDS_API int rds_poll_event(char *buf, int cap)
{
    int n;
    if (q_count == 0) return 0;
    n = q_len[q_head];
    if (!buf || cap <= n) return -(n + 1);
    memcpy(buf, q_buf[q_head], (size_t)n + 1);
    q_head = (q_head + 1) % Q_CAP;
    q_count--;
    return n;
}

/* a growable text buffer for the friends list */
typedef struct { char *p; size_t len, cap; } Text;

static void t_put(Text *t, const char *s)
{
    size_t n = strlen(s);
    if (t->len + n + 1 > t->cap) {
        size_t c = t->cap ? t->cap * 2 : 4096;
        char *np;
        while (c < t->len + n + 1) c *= 2;
        np = (char *)realloc(t->p, c);
        if (!np) return;
        t->p = np;
        t->cap = c;
    }
    memcpy(t->p + t->len, s, n + 1);
    t->len += n;
}

static void t_str(Text *t, const char *key, Discord_String s, int first)
{
    char e[400], line[460];
    esc(e, sizeof e, (const char *)s.ptr, s.size);
    snprintf(line, sizeof line, "%s\"%s\":\"%s\"", first ? "" : ",", key, e);
    t_put(t, line);
}

static const char *presence_name(Discord_StatusType s)
{
    switch (s) {
    case Discord_StatusType_Online: return "online";
    case Discord_StatusType_Offline: return "offline";
    case Discord_StatusType_Idle: return "idle";
    case Discord_StatusType_Dnd: return "dnd";
    case Discord_StatusType_Invisible: return "invisible";
    case Discord_StatusType_Streaming: return "streaming";
    default: return "unknown";
    }
}

RDS_API int rds_friends_json(char *buf, int cap)
{
    Discord_RelationshipHandleSpan span;
    Text t = { 0, 0, 0 };
    size_t i;
    int first = 1, n;
    if (!g_inited) { if (buf && cap > 2) { memcpy(buf, "[]", 3); } return 2; }
    Discord_Client_GetRelationships(&g_client, &span);
    t_put(&t, "[");
    for (i = 0; i < span.size; i++) {
        Discord_RelationshipHandle *rel = &span.ptr[i];
        Discord_UserHandle user;
        if (Discord_RelationshipHandle_DiscordRelationshipType(rel) == Discord_RelationshipType_Friend
            && Discord_RelationshipHandle_User(rel, &user)) {
            char head[80];
            Discord_String s;
            Discord_Activity act;
            snprintf(head, sizeof head, "%s{\"id\":\"%llu\"", first ? "" : ",",
                     (unsigned long long)Discord_RelationshipHandle_Id(rel));
            t_put(&t, head);
            first = 0;
            Discord_UserHandle_DisplayName(&user, &s); t_str(&t, "name", s, 0); Discord_Free(s.ptr);
            Discord_UserHandle_Username(&user, &s); t_str(&t, "username", s, 0); Discord_Free(s.ptr);
            snprintf(head, sizeof head, ",\"status\":\"%s\"", presence_name(Discord_UserHandle_Status(&user)));
            t_put(&t, head);
            if (Discord_UserHandle_GameActivity(&user, &act)) {
                uint64_t app = 0;
                if (Discord_Activity_ApplicationId(&act, &app)) {
                    snprintf(head, sizeof head, ",\"app\":\"%llu\"", (unsigned long long)app);
                    t_put(&t, head);
                }
                if (Discord_Activity_Details(&act, &s)) { t_str(&t, "details", s, 0); Discord_Free(s.ptr); }
                if (Discord_Activity_State(&act, &s)) { t_str(&t, "state", s, 0); Discord_Free(s.ptr); }
                Discord_Activity_Drop(&act);
            }
            t_put(&t, "}");
            Discord_UserHandle_Drop(&user);
        }
        Discord_RelationshipHandle_Drop(rel);
    }
    Discord_Free(span.ptr);
    t_put(&t, "]");
    if (!t.p) return 0;
    n = (int)t.len;
    if (!buf || cap <= n) { free(t.p); return -(n + 1); }
    memcpy(buf, t.p, (size_t)n + 1);
    free(t.p);
    return n;
}

RDS_API int rds_set_activity(const char *details, const char *state,
                             const char *party_id, int party_size, int party_max,
                             const char *join_secret,
                             const char *large_image, const char *large_text,
                             long long start_unix)
{
    Discord_Activity a;
    Discord_ActivityParty party;
    Discord_ActivitySecrets secrets;
    Discord_ActivityAssets assets;
    Discord_ActivityTimestamps ts;
    Discord_String s1, s2, s3, s4;
    int hasParty = party_id && party_id[0] && party_max > 0;
    int hasSecret = join_secret && join_secret[0];
    if (!g_inited) return 0;
    Discord_Activity_Init(&a);
    Discord_Activity_SetType(&a, Discord_ActivityTypes_Playing);
    /* upd4: invites / joins need supported platforms (Discord, "Managing Game Invites") */
    Discord_Activity_SetSupportedPlatforms(&a, Discord_ActivityGamePlatforms_Desktop);
    if (details && details[0]) { s1 = dstr(details); Discord_Activity_SetDetails(&a, &s1); }
    if (state && state[0]) { s2 = dstr(state); Discord_Activity_SetState(&a, &s2); }
    if (hasParty) {
        Discord_ActivityParty_Init(&party);
        Discord_ActivityParty_SetId(&party, dstr(party_id));
        Discord_ActivityParty_SetCurrentSize(&party, party_size);
        Discord_ActivityParty_SetMaxSize(&party, party_max);
        Discord_ActivityParty_SetPrivacy(&party, Discord_ActivityPartyPrivacy_Private);
        Discord_Activity_SetParty(&a, &party);
    }
    if (hasSecret) {
        Discord_ActivitySecrets_Init(&secrets);
        Discord_ActivitySecrets_SetJoin(&secrets, dstr(join_secret));
        Discord_Activity_SetSecrets(&a, &secrets);
    }
    if ((large_image && large_image[0]) || (large_text && large_text[0])) {
        Discord_ActivityAssets_Init(&assets);
        if (large_image && large_image[0]) { s3 = dstr(large_image); Discord_ActivityAssets_SetLargeImage(&assets, &s3); }
        if (large_text && large_text[0]) { s4 = dstr(large_text); Discord_ActivityAssets_SetLargeText(&assets, &s4); }
        Discord_Activity_SetAssets(&a, &assets);
        Discord_ActivityAssets_Drop(&assets);
    }
    if (start_unix > 0) {
        Discord_ActivityTimestamps_Init(&ts);
        Discord_ActivityTimestamps_SetStart(&ts, (uint64_t)start_unix * 1000u);
        Discord_Activity_SetTimestamps(&a, &ts);
        Discord_ActivityTimestamps_Drop(&ts);
    }
    Discord_Client_UpdateRichPresence(&g_client, &a, on_presence, NULL, NULL);
    if (hasParty) Discord_ActivityParty_Drop(&party);
    if (hasSecret) Discord_ActivitySecrets_Drop(&secrets);
    Discord_Activity_Drop(&a);
    return 1;
}

RDS_API void rds_clear_activity(void)
{
    if (g_inited) Discord_Client_ClearRichPresence(&g_client);
}

RDS_API int rds_send_invite(const char *user_id, const char *content)
{
    uint64_t to = parse_id(user_id);
    if (!g_inited || to == 0) return 0;
    Discord_Client_SendActivityInvite(&g_client, to, dstr(content ? content : ""), on_invite_sent,
                                      NULL, (void *)(uintptr_t)to);
    return 1;
}

RDS_API int rds_accept_invite(int invite_id)
{
    int i;
    if (!g_inited) return 0;
    for (i = 0; i < INV_CAP; i++) {
        if (inv_id[i] == invite_id && invite_id != 0) {
            Discord_Client_AcceptActivityInvite(&g_client, &inv_obj[i], on_accepted, NULL, NULL);
            Discord_ActivityInvite_Drop(&inv_obj[i]);
            inv_id[i] = 0;
            return 1;
        }
    }
    return 0;
}

RDS_API int rds_register_launch_command(const char *command)
{
    if (!g_inited || !command || !command[0]) return 0;
    return Discord_Client_RegisterLaunchCommand(&g_client, g_app_id, dstr(command)) ? 1 : 0;
}
