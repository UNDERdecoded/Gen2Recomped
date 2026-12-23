-- adl2: the Discord sign-in's loopback listener, in a love.thread
-- (src/online/discord/LoopbackListen.lua; started by Auth.listenThread). It
-- keeps answering the browser while the game's main loop is paused (a phone
-- with the browser in front).
local args, out, inbox = ...
package.path = args.packagePath or package.path
require("love.timer")
local socket = require("socket")
local L = require("src.online.discord.LoopbackListen")
local ok, err = pcall(L.run, args, out, inbox, socket, love.timer.getTime)
if not ok then out:push({ kind = "error", why = tostring(err) }) end
