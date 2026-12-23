-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE DISCORD SOCIAL SDK THROUGH ITS C API, DIRECTLY FROM LUAJIT (no shim to
-- build). Declarations copied by hand from the SDK's cdiscord.h (1.11.x) --
-- only the calls the game makes; no SDK file is in this repository.
--
-- Presents the same flat rds_* functions as tools/discord-shim (SocialSdk
-- uses whichever is there, the shim first): the SDK's callbacks run inside
-- Discord_RunCallbacks() on the game's thread and only queue JSON events,
-- which rds_poll_event() hands out, so the rest of the game never sees a
-- callback. Every function that can enter a callback has the JIT turned off
-- (a LuaJIT callback entered from compiled code is not allowed).
--
--   local lib, why = SdkFfi.open(sdkLibraryPath)

local Json = require("src.link.Json")

local F = {}

F.CDEF = [[
typedef void (*Discord_FreeFn)(void* ptr);
typedef struct Discord_String { uint8_t* ptr; size_t size; } Discord_String;
typedef struct Discord_Client { void* opaque; } Discord_Client;
typedef struct Discord_ClientResult { void* opaque; } Discord_ClientResult;
typedef struct Discord_Activity { void* opaque; } Discord_Activity;
typedef struct Discord_ActivityParty { void* opaque; } Discord_ActivityParty;
typedef struct Discord_ActivitySecrets { void* opaque; } Discord_ActivitySecrets;
typedef struct Discord_ActivityAssets { void* opaque; } Discord_ActivityAssets;
typedef struct Discord_ActivityTimestamps { void* opaque; } Discord_ActivityTimestamps;
typedef struct Discord_ActivityInvite { void* opaque; } Discord_ActivityInvite;
typedef struct Discord_RelationshipHandle { void* opaque; } Discord_RelationshipHandle;
typedef struct Discord_UserHandle { void* opaque; } Discord_UserHandle;
typedef struct Discord_RelationshipHandleSpan { Discord_RelationshipHandle* ptr; size_t size; } Discord_RelationshipHandleSpan;

typedef void (*Discord_Client_OnStatusChanged)(int status, int error, int32_t errorDetail, void* userData);
typedef void (*Discord_Client_ResultCallback)(Discord_ClientResult* result, void* userData);
typedef void (*Discord_Client_AcceptActivityInviteCallback)(Discord_ClientResult* result, JOIN_SECRET_ARG, void* userData);
typedef void (*Discord_Client_ActivityInviteCallback)(Discord_ActivityInvite* invite, void* userData);
typedef void (*Discord_Client_ActivityJoinCallback)(JOIN_SECRET_ARG, void* userData);
typedef void (*Discord_Client_RelationshipCallback)(uint64_t userId, bool isDiscordRelationshipUpdate, void* userData);
typedef void (*Discord_Client_UserUpdatedCallback)(uint64_t userId, void* userData);

void Discord_Free(void* ptr);
void Discord_RunCallbacks();
void Discord_Client_Init(Discord_Client* self);
void Discord_Client_Drop(Discord_Client* self);
void Discord_Client_SetApplicationId(Discord_Client* self, uint64_t applicationId);
void Discord_Client_Connect(Discord_Client* self);
void Discord_Client_Disconnect(Discord_Client* self);
int  Discord_Client_GetStatus(Discord_Client* self);
void Discord_Client_GetDefaultPresenceScopes(Discord_String* returnValue);
void Discord_Client_SetStatusChangedCallback(Discord_Client* self, Discord_Client_OnStatusChanged cb, Discord_FreeFn f, void* ud);
void Discord_Client_UpdateToken(Discord_Client* self, int tokenType, Discord_String token, Discord_Client_ResultCallback cb, Discord_FreeFn f, void* ud);
void Discord_Client_SetActivityInviteCreatedCallback(Discord_Client* self, Discord_Client_ActivityInviteCallback cb, Discord_FreeFn f, void* ud);
void Discord_Client_SetActivityJoinCallback(Discord_Client* self, Discord_Client_ActivityJoinCallback cb, Discord_FreeFn f, void* ud);
void Discord_Client_SetRelationshipCreatedCallback(Discord_Client* self, Discord_Client_RelationshipCallback cb, Discord_FreeFn f, void* ud);
void Discord_Client_SetRelationshipDeletedCallback(Discord_Client* self, Discord_Client_RelationshipCallback cb, Discord_FreeFn f, void* ud);
void Discord_Client_SetUserUpdatedCallback(Discord_Client* self, Discord_Client_UserUpdatedCallback cb, Discord_FreeFn f, void* ud);
bool Discord_ClientResult_Successful(Discord_ClientResult* self);
void Discord_ClientResult_Error(Discord_ClientResult* self, Discord_String* returnValue);
void Discord_ClientResult_Drop(Discord_ClientResult* self);
void Discord_Activity_Init(Discord_Activity* self);
void Discord_Activity_Drop(Discord_Activity* self);
void Discord_Activity_SetType(Discord_Activity* self, int value);
void Discord_Activity_SetSupportedPlatforms(Discord_Activity* self, int value);
int  Discord_Activity_SupportedPlatforms(Discord_Activity* self);
void Discord_Activity_SetState(Discord_Activity* self, Discord_String* value);
void Discord_Activity_SetDetails(Discord_Activity* self, Discord_String* value);
void Discord_Activity_SetParty(Discord_Activity* self, Discord_ActivityParty* value);
void Discord_Activity_SetSecrets(Discord_Activity* self, Discord_ActivitySecrets* value);
void Discord_Activity_SetAssets(Discord_Activity* self, Discord_ActivityAssets* value);
void Discord_Activity_SetTimestamps(Discord_Activity* self, Discord_ActivityTimestamps* value);
bool Discord_Activity_State(Discord_Activity* self, Discord_String* returnValue);
bool Discord_Activity_Details(Discord_Activity* self, Discord_String* returnValue);
bool Discord_Activity_ApplicationId(Discord_Activity* self, uint64_t* returnValue);
void Discord_ActivityParty_Init(Discord_ActivityParty* self);
void Discord_ActivityParty_Drop(Discord_ActivityParty* self);
void Discord_ActivityParty_SetId(Discord_ActivityParty* self, Discord_String value);
void Discord_ActivityParty_SetCurrentSize(Discord_ActivityParty* self, int32_t value);
void Discord_ActivityParty_SetMaxSize(Discord_ActivityParty* self, int32_t value);
void Discord_ActivityParty_SetPrivacy(Discord_ActivityParty* self, int value);
void Discord_ActivitySecrets_Init(Discord_ActivitySecrets* self);
void Discord_ActivitySecrets_Drop(Discord_ActivitySecrets* self);
void Discord_ActivitySecrets_SetJoin(Discord_ActivitySecrets* self, Discord_String value);
void Discord_ActivityAssets_Init(Discord_ActivityAssets* self);
void Discord_ActivityAssets_Drop(Discord_ActivityAssets* self);
void Discord_ActivityAssets_SetLargeImage(Discord_ActivityAssets* self, Discord_String* value);
void Discord_ActivityAssets_SetLargeText(Discord_ActivityAssets* self, Discord_String* value);
void Discord_ActivityTimestamps_Init(Discord_ActivityTimestamps* self);
void Discord_ActivityTimestamps_Drop(Discord_ActivityTimestamps* self);
void Discord_ActivityTimestamps_SetStart(Discord_ActivityTimestamps* self, uint64_t value);
void Discord_Client_UpdateRichPresence(Discord_Client* self, Discord_Activity* activity, Discord_Client_ResultCallback cb, Discord_FreeFn f, void* ud);
void Discord_Client_ClearRichPresence(Discord_Client* self);
void Discord_Client_SendActivityInvite(Discord_Client* self, uint64_t userId, Discord_String content, Discord_Client_ResultCallback cb, Discord_FreeFn f, void* ud);
void Discord_Client_AcceptActivityInvite(Discord_Client* self, Discord_ActivityInvite* invite, Discord_Client_AcceptActivityInviteCallback cb, Discord_FreeFn f, void* ud);
uint64_t Discord_ActivityInvite_SenderId(Discord_ActivityInvite* self);
int Discord_ActivityInvite_Type(Discord_ActivityInvite* self);
void Discord_ActivityInvite_PartyId(Discord_ActivityInvite* self, Discord_String* returnValue);
void Discord_Client_SendActivityJoinRequest(Discord_Client* self, uint64_t userId, Discord_Client_ResultCallback cb, Discord_FreeFn f, void* ud);
void Discord_Client_SendActivityJoinRequestReply(Discord_Client* self, Discord_ActivityInvite* invite, Discord_Client_ResultCallback cb, Discord_FreeFn f, void* ud);
bool Discord_Activity_Party(Discord_Activity* self, Discord_ActivityParty* returnValue);
int32_t Discord_ActivityParty_CurrentSize(Discord_ActivityParty* self);
int32_t Discord_ActivityParty_MaxSize(Discord_ActivityParty* self);
void Discord_ActivityInvite_Drop(Discord_ActivityInvite* self);
void Discord_ActivityInvite_Clone(Discord_ActivityInvite* self, const Discord_ActivityInvite* arg0);
uint64_t Discord_ActivityInvite_ChannelId(Discord_ActivityInvite* self);
uint64_t Discord_ActivityInvite_MessageId(Discord_ActivityInvite* self);
uint64_t Discord_ActivityInvite_ApplicationId(Discord_ActivityInvite* self);
bool Discord_ActivityInvite_IsValid(Discord_ActivityInvite* self);
bool Discord_Client_RegisterLaunchCommand(Discord_Client* self, uint64_t applicationId, Discord_String command);
void Discord_Client_GetRelationships(Discord_Client* self, Discord_RelationshipHandleSpan* returnValue);
uint64_t Discord_RelationshipHandle_Id(Discord_RelationshipHandle* self);
int Discord_RelationshipHandle_DiscordRelationshipType(Discord_RelationshipHandle* self);
bool Discord_RelationshipHandle_User(Discord_RelationshipHandle* self, Discord_UserHandle* returnValue);
void Discord_RelationshipHandle_Drop(Discord_RelationshipHandle* self);
void Discord_UserHandle_DisplayName(Discord_UserHandle* self, Discord_String* returnValue);
void Discord_UserHandle_Username(Discord_UserHandle* self, Discord_String* returnValue);
int Discord_UserHandle_Status(Discord_UserHandle* self);
bool Discord_UserHandle_GameActivity(Discord_UserHandle* self, Discord_Activity* returnValue);
void Discord_UserHandle_Drop(Discord_UserHandle* self);
]]

-- cdiscord.h enum values (1.11)
local STATUS = { [0] = "disconnected", "connecting", "connected", "ready", "reconnecting", "disconnecting", "httpwait" }
local PRESENCE = { [0] = "online", "offline", "blocked", "idle", "dnd", "invisible", "streaming", "unknown" }
local TOKEN_BEARER, ACTIVITY_PLAYING, PARTY_PRIVATE, REL_FRIEND = 1, 0, 0, 1
-- upd4: Discord_ActivityGamePlatforms (cdiscord.h 1.11): Desktop = 1, Xbox = 2,
-- Samsung = 4, IOS = 8, Android = 16, Embedded = 32, PS4 = 64, PS5 = 128.
-- Discord's "Managing Game Invites": an activity can only be invited to /
-- joined when it has a party, a join secret AND supported platforms. We never
-- set the platforms, and a friend's ACCEPT answered 404. Desktop only: the
-- phones join through recomped:// / web links, not Discord's Join.
F.PLATFORMS_DESKTOP = 1

-- uint64 cdata -> decimal string (no 64-bit Lua numbers)
local function u64s(v) return (tostring(v):gsub("ULL$", ""):gsub("LL$", "")) end

function F.open(path)
  local okF, ffi = pcall(require, "ffi")
  if not okF then return nil, "no FFI" end
  -- LuaJIT callbacks can't take a struct BY VALUE, and two callbacks get a
  -- Discord_String {ptr, size} that way. The ABIs say where it lands:
  -- Windows x64 passes a 16-byte struct as a pointer to a copy; System V
  -- x64 / arm64 (Linux, macOS) pass it in two registers = two arguments.
  local arg = ffi.os == "Windows" and "Discord_String* joinSecret"
              or "uint8_t* joinSecretPtr, size_t joinSecretSize"
  F.SECRET_BY_POINTER = ffi.os == "Windows"
  local okC, errC = pcall(ffi.cdef, (F.CDEF:gsub("JOIN_SECRET_ARG", arg)))
  if not okC and not tostring(errC):find("redefin") then return nil, "FFI declarations: " .. tostring(errC) end
  local okL, C = pcall(ffi.load, path)
  if not okL then return nil, "can't load the Social SDK: " .. tostring(C) end
  -- the API this file needs is there? (an older/newer SDK says so here)
  for _, name in ipairs({ "Discord_Client_Init", "Discord_Client_UpdateRichPresence", "Discord_Client_GetRelationships",
                          "Discord_Client_SendActivityInvite", "Discord_Client_AcceptActivityInvite" }) do
    local okS = pcall(function() return C[name] end)
    if not okS then return nil, "this Social SDK has no " .. name end
  end

  local queue, invites, nextInvite = {}, {}, 1
  local client, appId, status = nil, nil, "disconnected"
  local cbs = {} -- keeps every callback alive
  F.lastError = nil

  local function push(t)
    local ok, s = pcall(Json.encode, t)
    if ok then queue[#queue + 1] = s end
    while #queue > 64 do table.remove(queue, 1) end
  end
  local function dstr(s)
    s = s or ""
    local d = ffi.new("Discord_String")
    d.ptr = ffi.cast("uint8_t*", s)
    d.size = #s
    return d, s -- (s anchors the bytes for the call)
  end
  local function take(ds)
    local s = ds.ptr ~= nil and ffi.string(ds.ptr, ds.size) or ""
    if ds.ptr ~= nil then C.Discord_Free(ds.ptr) end
    return s
  end
  -- the join secret a callback was handed (see the ABI note above); the
  -- callback owns it and frees it
  local function secretArg(a1, a2)
    if F.SECRET_BY_POINTER then
      local s = a1.ptr ~= nil and ffi.string(a1.ptr, a1.size) or ""
      if a1.ptr ~= nil then C.Discord_Free(a1.ptr) end
      return s
    end
    local s = a1 ~= nil and ffi.string(a1, a2) or ""
    if a1 ~= nil then C.Discord_Free(a1) end
    return s
  end
  local function result(r)
    local ok = C.Discord_ClientResult_Successful(r)
    local err = ""
    if not ok then
      local e = ffi.new("Discord_String")
      C.Discord_ClientResult_Error(r, e)
      err = take(e)
    end
    C.Discord_ClientResult_Drop(r)
    return ok, err
  end
  local function cb(ctype, fn)
    local okc, c = pcall(ffi.cast, ctype, fn)
    if not okc then error(ctype .. ": " .. tostring(c), 0) end
    cbs[#cbs + 1] = c
    return c
  end

  local lib = { ffi = ffi, C = C, direct = true }
  local onToken, onPresence, onSent, onAccepted

  function lib.rds_abi() return 1 end

  function lib.rds_init(id)
    if client then return 1 end
    appId = ffi.new("uint64_t", 0)
    for d in tostring(id):gmatch("%d") do appId = appId * 10 + tonumber(d) end
    client = ffi.new("Discord_Client")
    C.Discord_Client_Init(client)
    C.Discord_Client_SetApplicationId(client, appId)
    C.Discord_Client_SetStatusChangedCallback(client, cb("Discord_Client_OnStatusChanged", function(st, err, detail)
      status = STATUS[tonumber(st)] or "unknown"
      push({ ev = "status", status = status, error = tonumber(err), detail = tonumber(detail) })
    end), nil, nil)
    C.Discord_Client_SetActivityInviteCreatedCallback(client, cb("Discord_Client_ActivityInviteCallback", function(inv)
      local id = nextInvite
      nextInvite = nextInvite + 1
      -- upd6: THE CALLBACK'S INVITE IS ONLY BORROWED. The SDK frees it when
      -- this callback returns; we used to keep its raw pointer
      -- (keep.opaque = inv.opaque), so the AcceptActivityInvite seconds
      -- later sent Discord a freed object -- no valid message / channel id --
      -- and Discord answered "404: Not Found" while its own Join button,
      -- which needs no invite object, worked. Clone it into one we own.
      local keep = ffi.new("Discord_ActivityInvite")
      local cloned = pcall(function() C.Discord_ActivityInvite_Clone(keep, inv) end)
      if not cloned then keep.opaque = inv.opaque end -- an SDK without Clone: the old way
      invites[id] = keep
      local function u(fn) local ok, v = pcall(function() return C[fn](keep) end) return ok and v ~= nil and u64s(v) or nil end
      local okV, valid = pcall(function() return C.Discord_ActivityInvite_IsValid(keep) end)
      lib.lastInviteFields = { cloned = cloned, channel = u("Discord_ActivityInvite_ChannelId") ~= "0",
                               message = u("Discord_ActivityInvite_MessageId") ~= "0",
                               app = u("Discord_ActivityInvite_ApplicationId"), valid = okV and valid and true or false }
      -- type 5 = JoinRequest (a friend asks to join US), 1 = Join (an invite)
      local kind = tonumber(C.Discord_ActivityInvite_Type(keep)) == 5 and "request" or "invite"
      local ps = ffi.new("Discord_String")
      C.Discord_ActivityInvite_PartyId(keep, ps)
      local fl = lib.lastInviteFields or {}
      push({ ev = "invite", id = id, kind = kind, party = take(ps), sender = u64s(C.Discord_ActivityInvite_SenderId(keep)),
             cloned = fl.cloned, hasChannel = fl.channel, hasMessage = fl.message, valid = fl.valid, app = fl.app })
    end), nil, nil)
    C.Discord_Client_SetActivityJoinCallback(client, cb("Discord_Client_ActivityJoinCallback", function(a1, a2)
      push({ ev = "join", secret = secretArg(a1, a2) })
    end), nil, nil)
    local rel = cb("Discord_Client_RelationshipCallback", function(uid) push({ ev = "friends", user = u64s(uid) }) end)
    C.Discord_Client_SetRelationshipCreatedCallback(client, rel, nil, nil)
    C.Discord_Client_SetRelationshipDeletedCallback(client, rel, nil, nil)
    C.Discord_Client_SetUserUpdatedCallback(client, cb("Discord_Client_UserUpdatedCallback", function(uid)
      push({ ev = "user", user = u64s(uid) })
    end), nil, nil)
    onToken = cb("Discord_Client_ResultCallback", function(r)
      local ok, err = result(r)
      push({ ev = "token", ok = ok, error = err })
      if ok then C.Discord_Client_Connect(client) end
    end)
    onPresence = cb("Discord_Client_ResultCallback", function(r)
      local ok, err = result(r)
      push({ ev = "presence", ok = ok, error = err })
    end)
    onSent = cb("Discord_Client_ResultCallback", function(r, ud)
      local ok, err = result(r)
      push({ ev = "invite_sent", to = lib._lastInviteTo, ok = ok, error = err })
    end)
    onAccepted = cb("Discord_Client_AcceptActivityInviteCallback", function(r, a1, a2)
      local s = secretArg(a1, F.SECRET_BY_POINTER and nil or a2)
      local ok, err = result(r)
      push({ ev = "accepted", ok = ok, secret = s, error = err })
    end)
    return 1
  end

  function lib.rds_shutdown()
    if not client then return end
    for id, inv in pairs(invites) do C.Discord_ActivityInvite_Drop(inv) invites[id] = nil end
    C.Discord_Client_Disconnect(client)
    C.Discord_Client_Drop(client)
    client = nil
  end

  function lib.rds_update_token(token)
    if not client then return end
    local d, keep = dstr(token)
    C.Discord_Client_UpdateToken(client, TOKEN_BEARER, d, onToken, nil, nil)
    local _ = keep
  end
  function lib.rds_connect() if client then C.Discord_Client_Connect(client) end end
  function lib.rds_disconnect() if client then C.Discord_Client_Disconnect(client) end end
  function lib.rds_run_callbacks() if client then C.Discord_RunCallbacks() end end

  local function put(buf, cap, text)
    if #text >= cap then return -(#text + 1) end
    ffi.copy(buf, text)
    return #text
  end
  function lib.rds_status(buf, cap) return put(buf, cap, status) end
  function lib.rds_poll_event(buf, cap)
    if #queue == 0 then return 0 end
    local n = put(buf, cap, queue[1])
    if n >= 0 then table.remove(queue, 1) end
    return n
  end

  function lib.rds_friends_json(buf, cap)
    if not client then return put(buf, cap, "[]") end
    local span = ffi.new("Discord_RelationshipHandleSpan")
    C.Discord_Client_GetRelationships(client, span)
    local out = {}
    for i = 0, tonumber(span.size) - 1 do
      local rel = span.ptr + i
      local user = ffi.new("Discord_UserHandle")
      if C.Discord_RelationshipHandle_DiscordRelationshipType(rel) == REL_FRIEND and C.Discord_RelationshipHandle_User(rel, user) then
        local s = ffi.new("Discord_String")
        local f = { id = u64s(C.Discord_RelationshipHandle_Id(rel)) }
        C.Discord_UserHandle_DisplayName(user, s) f.name = take(s)
        C.Discord_UserHandle_Username(user, s) f.username = take(s)
        f.status = PRESENCE[tonumber(C.Discord_UserHandle_Status(user))] or "unknown"
        local act = ffi.new("Discord_Activity")
        if C.Discord_UserHandle_GameActivity(user, act) then
          local app = ffi.new("uint64_t[1]")
          if C.Discord_Activity_ApplicationId(act, app) then f.app = u64s(app[0]) end
          if C.Discord_Activity_Details(act, s) then f.details = take(s) end
          if C.Discord_Activity_State(act, s) then f.state = take(s) end
          local party = ffi.new("Discord_ActivityParty")
          if C.Discord_Activity_Party(act, party) then
            f.party = { tonumber(C.Discord_ActivityParty_CurrentSize(party)), tonumber(C.Discord_ActivityParty_MaxSize(party)) }
            C.Discord_ActivityParty_Drop(party)
          end
          C.Discord_Activity_Drop(act)
        end
        C.Discord_UserHandle_Drop(user)
        out[#out + 1] = f
      end
      C.Discord_RelationshipHandle_Drop(rel)
    end
    if span.ptr ~= nil then C.Discord_Free(span.ptr) end
    return put(buf, cap, Json.encode(out))
  end

  function lib.rds_set_activity(details, state, partyId, partySize, partyMax, joinSecret, largeImage, largeText, start)
    if not client then return 0 end
    local keep = {}
    local function sp(v) local d, k = dstr(v) keep[#keep + 1] = k local p = ffi.new("Discord_String[1]") p[0] = d return p end
    local a = ffi.new("Discord_Activity")
    C.Discord_Activity_Init(a)
    C.Discord_Activity_SetType(a, ACTIVITY_PLAYING)
    -- upd4: required for invites / joins (see F.PLATFORMS_DESKTOP)
    local okP = pcall(function() C.Discord_Activity_SetSupportedPlatforms(a, F.PLATFORMS_DESKTOP) end)
    lib.lastPlatforms = nil
    if okP then
      local okR, v = pcall(function() return tonumber(C.Discord_Activity_SupportedPlatforms(a)) end)
      lib.lastPlatforms = okR and v or F.PLATFORMS_DESKTOP
    end
    if details ~= "" then C.Discord_Activity_SetDetails(a, sp(details)) end
    if state ~= "" then C.Discord_Activity_SetState(a, sp(state)) end
    local party, secrets, assets, ts
    if partyId ~= "" and (partyMax or 0) > 0 then
      party = ffi.new("Discord_ActivityParty")
      C.Discord_ActivityParty_Init(party)
      local d, k = dstr(partyId) keep[#keep + 1] = k
      C.Discord_ActivityParty_SetId(party, d)
      C.Discord_ActivityParty_SetCurrentSize(party, partySize)
      C.Discord_ActivityParty_SetMaxSize(party, partyMax)
      C.Discord_ActivityParty_SetPrivacy(party, PARTY_PRIVATE)
      C.Discord_Activity_SetParty(a, party)
    end
    if joinSecret ~= "" then
      secrets = ffi.new("Discord_ActivitySecrets")
      C.Discord_ActivitySecrets_Init(secrets)
      local d, k = dstr(joinSecret) keep[#keep + 1] = k
      C.Discord_ActivitySecrets_SetJoin(secrets, d)
      C.Discord_Activity_SetSecrets(a, secrets)
    end
    if largeImage ~= "" or largeText ~= "" then
      assets = ffi.new("Discord_ActivityAssets")
      C.Discord_ActivityAssets_Init(assets)
      if largeImage ~= "" then C.Discord_ActivityAssets_SetLargeImage(assets, sp(largeImage)) end
      if largeText ~= "" then C.Discord_ActivityAssets_SetLargeText(assets, sp(largeText)) end
      C.Discord_Activity_SetAssets(a, assets)
    end
    if (start or 0) > 0 then
      ts = ffi.new("Discord_ActivityTimestamps")
      C.Discord_ActivityTimestamps_Init(ts)
      C.Discord_ActivityTimestamps_SetStart(ts, ffi.new("uint64_t", start) * 1000)
      C.Discord_Activity_SetTimestamps(a, ts)
    end
    C.Discord_Client_UpdateRichPresence(client, a, onPresence, nil, nil)
    if party then C.Discord_ActivityParty_Drop(party) end
    if secrets then C.Discord_ActivitySecrets_Drop(secrets) end
    if assets then C.Discord_ActivityAssets_Drop(assets) end
    if ts then C.Discord_ActivityTimestamps_Drop(ts) end
    C.Discord_Activity_Drop(a)
    return 1
  end

  function lib.rds_clear_activity() if client then C.Discord_Client_ClearRichPresence(client) end end

  function lib.rds_send_invite(userId, content)
    if not client then return 0 end
    local to = ffi.new("uint64_t", 0)
    for d in tostring(userId):gmatch("%d") do to = to * 10 + tonumber(d) end
    lib._lastInviteTo = tostring(userId)
    local d, keep = dstr(content)
    C.Discord_Client_SendActivityInvite(client, to, d, onSent, nil, nil)
    local _ = keep
    return 1
  end

  function lib.rds_accept_invite(id)
    local inv = invites[tonumber(id)]
    if not (client and inv) then return 0 end
    invites[tonumber(id)] = nil
    C.Discord_Client_AcceptActivityInvite(client, inv, onAccepted, nil, nil)
    C.Discord_ActivityInvite_Drop(inv)
    return 1
  end

  local onRequest, onReply
  -- ask a friend's game to let us in (their game shows it under INVITES)
  function lib.rds_send_join_request(userId)
    if not client then return 0 end
    local to = ffi.new("uint64_t", 0)
    for d in tostring(userId):gmatch("%d") do to = to * 10 + tonumber(d) end
    lib._lastRequestTo = tostring(userId)
    onRequest = onRequest or cb("Discord_Client_ResultCallback", function(r)
      local ok, err = result(r)
      push({ ev = "request_sent", to = lib._lastRequestTo, ok = ok, error = err })
    end)
    C.Discord_Client_SendActivityJoinRequest(client, to, onRequest, nil, nil)
    return 1
  end
  -- let a friend who asked in: Discord sends them our join secret as an invite
  function lib.rds_join_request_reply(id)
    local inv = invites[tonumber(id)]
    if not (client and inv) then return 0 end
    invites[tonumber(id)] = nil
    onReply = onReply or cb("Discord_Client_ResultCallback", function(r)
      local ok, err = result(r)
      push({ ev = "request_answered", ok = ok, error = err })
    end)
    C.Discord_Client_SendActivityJoinRequestReply(client, inv, onReply, nil, nil)
    C.Discord_ActivityInvite_Drop(inv)
    return 1
  end
  function lib.rds_drop_invite(id)
    local inv = invites[tonumber(id)]
    if inv then invites[tonumber(id)] = nil C.Discord_ActivityInvite_Drop(inv) end
    return 1
  end

  function lib.rds_register_launch_command(cmd)
    if not client then return 0 end
    local d, keep = dstr(cmd)
    local ok = C.Discord_Client_RegisterLaunchCommand(client, appId, d)
    local _ = keep
    return ok and 1 or 0
  end

  -- the SDK's own default presence scopes (a check that the library answers)
  function lib.defaultScopes()
    local s = ffi.new("Discord_String")
    C.Discord_Client_GetDefaultPresenceScopes(s)
    return take(s)
  end

  -- callbacks may run inside these: never from compiled code
  local okJ, jitLib = pcall(require, "jit")
  if okJ and jitLib and jitLib.off then
    for _, fn in pairs(lib) do if type(fn) == "function" then jitLib.off(fn, true) end end
  end
  return lib
end

return F
